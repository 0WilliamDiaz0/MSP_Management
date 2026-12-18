-- =====================================================================
-- MSP Management · esquema Supabase
-- Una tabla "docs" guarda todos los documentos con su ruta:
--   negocios/<negocio>                      (datos del negocio)
--   negocios/<negocio>/<coleccion>/<id>     (clientes, despachos, pagos, proveedores,
--                                            compras, pagosprov, gastos, precios, ajustes)
-- Ejecuta este archivo en Supabase > SQL Editor.
-- =====================================================================

create table if not exists public.docs (
  path       text primary key,            -- ruta completa del documento
  col        text not null,               -- ruta de la colección (path sin el último segmento)
  id         text not null,               -- último segmento
  data       jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);
create index if not exists docs_col_idx on public.docs (col);

-- col e id deben coincidir con path: evita que un usuario guarde una fila con path de su
-- negocio pero col de otro negocio (o 'negocios') y así "inyecte" datos en listados ajenos.
do $$ begin
  alter table public.docs add constraint docs_path_coherente check (path = col || '/' || id);
exception when duplicate_object then null; end $$;

-- negocio al que pertenece una ruta: 'negocios/<id>/...' -> '<id>'
create or replace function public.msp_negocio_de(p text) returns text
language sql immutable set search_path = public as $$ select split_part(p, '/', 2) $$;

-- ¿el usuario conectado puede tocar esta ruta?
--   rol 'master'  -> todo
--   usuario de negocio -> solo su negocio (app_metadata.neg)
create or replace function public.msp_puede(p text) returns boolean
language sql stable set search_path = public as $$
  select coalesce(auth.jwt() -> 'app_metadata' ->> 'rol', '') = 'master'
      or (p like 'negocios/%'
          and public.msp_negocio_de(p) = coalesce(auth.jwt() -> 'app_metadata' ->> 'neg', '#'))
$$;

-- permisos de tabla para usuarios con sesión (RLS decide qué filas). Sin sesión (anon): nada.
grant select, insert, update, delete on public.docs to authenticated;
grant all on public.docs to service_role;   -- scripts de importar / crear usuarios
revoke all on public.docs from anon;
grant usage on schema public to authenticated;
grant execute on function public.msp_puede(text), public.msp_negocio_de(text) to authenticated;

alter table public.docs enable row level security;

-- las políticas (quién ve y guarda cada fila) están al final, en ACCESOS

-- tiempo real (los cambios se ven al instante en todos los equipos)
alter table public.docs replica identity full;
do $$ begin
  alter publication supabase_realtime add table public.docs;
exception when duplicate_object then null; end $$;

-- ===================== ACCESOS (igual que accesos.sql) =====================
-- quién está suspendido: clave 'neg:<id del negocio>' o 'usr:<uid del usuario>'.
-- Nadie la lee ni la escribe directamente: solo las funciones de abajo.
create table if not exists public.accesos (
  clave       text primary key,
  suspendido  boolean not null default false,
  actualizado timestamptz not null default now()
);
alter table public.accesos enable row level security;
revoke all on public.accesos from anon, authenticated;
grant all on public.accesos to service_role;

create or replace function public.msp_es_master() returns boolean
language sql stable set search_path = public as $$
  select coalesce(auth.jwt() -> 'app_metadata' ->> 'rol', '') = 'master'
$$;

-- ¿el usuario conectado está suspendido (él o todo su negocio)? El master nunca.
create or replace function public.msp_suspendido() returns boolean
language sql stable security definer set search_path = public as $$
  select not public.msp_es_master() and exists (
    select 1 from public.accesos a where a.suspendido and a.clave in (
      'neg:' || coalesce(auth.jwt() -> 'app_metadata' ->> 'neg', '#'),
      'usr:' || coalesce(auth.uid()::text, '#')))
$$;

-- lista para el menú principal (solo master): negocios suspendidos y usuarios con su estado
create or replace function public.msp_accesos() returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if not public.msp_es_master() then raise exception 'solo el master' using errcode = '42501'; end if;
  return jsonb_build_object(
    'negocios', (select coalesce(jsonb_agg(substr(a.clave, 5)), '[]'::jsonb) from public.accesos a
                  where a.suspendido and a.clave like 'neg:%'),
    'usuarios', (select coalesce(jsonb_agg(jsonb_build_object(
                    'id', u.id, 'usuario', upper(split_part(u.email, '@', 1)),
                    'rol', u.raw_app_meta_data ->> 'rol', 'neg', u.raw_app_meta_data ->> 'neg',
                    'suspendido', coalesce(a.suspendido, false))
                    order by u.raw_app_meta_data ->> 'rol', u.email), '[]'::jsonb)
                  from auth.users u left join public.accesos a on a.clave = 'usr:' || u.id::text
                  where coalesce(u.raw_app_meta_data ->> 'neg', '') <> ''
                    and coalesce(u.raw_app_meta_data ->> 'rol', '') <> 'master'));
end $$;

-- suspender o permitir (solo master). p_tipo: 'neg' o 'usr'
create or replace function public.msp_cambiar_acceso(p_tipo text, p_id text, p_suspender boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.msp_es_master() then raise exception 'solo el master' using errcode = '42501'; end if;
  if p_tipo = 'neg' then
    if not exists (select 1 from public.docs where path = 'negocios/' || p_id) then raise exception 'el negocio no existe'; end if;
  elsif p_tipo = 'usr' then
    if not exists (select 1 from auth.users where id::text = p_id and coalesce(raw_app_meta_data ->> 'rol', '') <> 'master')
      then raise exception 'ese usuario no se puede suspender'; end if;
  else raise exception 'tipo no válido'; end if;
  insert into public.accesos (clave, suspendido) values (p_tipo || ':' || p_id, coalesce(p_suspender, false))
    on conflict (clave) do update set suspendido = excluded.suspendido, actualizado = now();
end $$;

revoke execute on function public.msp_accesos(), public.msp_cambiar_acceso(text, text, boolean), public.msp_suspendido() from public, anon;
grant execute on function public.msp_es_master(), public.msp_accesos(), public.msp_cambiar_acceso(text, text, boolean), public.msp_suspendido() to authenticated;

-- un suspendido no lee ni guarda nada ("(select …)" = se revisa una sola vez por consulta)
drop policy if exists docs_select on public.docs;
drop policy if exists docs_insert on public.docs;
drop policy if exists docs_update on public.docs;
drop policy if exists docs_delete on public.docs;
create policy docs_select on public.docs for select to authenticated
  using (public.msp_puede(path) and not (select public.msp_suspendido()));
create policy docs_insert on public.docs for insert to authenticated
  with check (public.msp_puede(path) and not (select public.msp_suspendido()));
create policy docs_update on public.docs for update to authenticated
  using (public.msp_puede(path) and not (select public.msp_suspendido()))
  with check (public.msp_puede(path) and not (select public.msp_suspendido()));
-- solo el master borra la ficha de un negocio; cada negocio puede borrar sus propios registros
create policy docs_delete on public.docs for delete to authenticated
  using (public.msp_puede(path) and not (select public.msp_suspendido())
    and (path like 'negocios/%/%' or public.msp_es_master()));

notify pgrst, 'reload schema';
