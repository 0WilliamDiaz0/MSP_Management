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

drop policy if exists docs_select on public.docs;
drop policy if exists docs_insert on public.docs;
drop policy if exists docs_update on public.docs;
drop policy if exists docs_delete on public.docs;

create policy docs_select on public.docs for select to authenticated using (public.msp_puede(path));
create policy docs_insert on public.docs for insert to authenticated with check (public.msp_puede(path));
create policy docs_update on public.docs for update to authenticated using (public.msp_puede(path)) with check (public.msp_puede(path));
-- solo el master borra la ficha de un negocio; cada negocio puede borrar sus propios registros
create policy docs_delete on public.docs for delete to authenticated
  using (public.msp_puede(path) and (path like 'negocios/%/%' or coalesce(auth.jwt() -> 'app_metadata' ->> 'rol','') = 'master'));

-- tiempo real (los cambios se ven al instante en todos los equipos)
alter table public.docs replica identity full;
do $$ begin
  alter publication supabase_realtime add table public.docs;
exception when duplicate_object then null; end $$;
