-- =====================================================================
-- Asignar rol y negocio a los usuarios creados en el panel de Supabase
-- (Authentication > Users > Add user > Create new user, con "Auto Confirm User").
-- Correos: mspm@mspm.app, distjan@mspm.app, avrod@mspm.app, avpico@mspm.app
-- Las contraseñas las pones en el panel; nunca en el código.
-- Ejecuta esto en SQL Editor DESPUÉS de crear los 4 usuarios.
-- =====================================================================
update auth.users set raw_app_meta_data = coalesce(raw_app_meta_data,'{}'::jsonb) || '{"rol":"master"}'::jsonb
  where email = 'mspm@mspm.app';
update auth.users set raw_app_meta_data = coalesce(raw_app_meta_data,'{}'::jsonb) || '{"rol":"negocio","neg":"n-franco-pacheco-pkx"}'::jsonb
  where email = 'distjan@mspm.app';   -- DISTRIBUIDORA JAN
update auth.users set raw_app_meta_data = coalesce(raw_app_meta_data,'{}'::jsonb) || '{"rol":"pesaje","neg":"n-jenrry-alava-o46"}'::jsonb
  where email = 'avrod@mspm.app';     -- AVICOLA RODRIGUEZ (solo pesaje y despacho)
update auth.users set raw_app_meta_data = coalesce(raw_app_meta_data,'{}'::jsonb) || '{"rol":"negocio","neg":"n-kevin-melgarejo"}'::jsonb
  where email = 'avpico@mspm.app';    -- AVICOLA PICO DE ORO
update auth.users set raw_app_meta_data = coalesce(raw_app_meta_data,'{}'::jsonb) || '{"rol":"negocio","neg":"n-ethel-cadillo-ro6"}'::jsonb
  where email = 'avizeva@mspm.app';   -- AVICOLA ZEVALLOS (desde 13/12/2026)
update auth.users set raw_app_meta_data = coalesce(raw_app_meta_data,'{}'::jsonb) || '{"rol":"negocio","neg":"n-luis-valladares-slw"}'::jsonb
  where email = 'aaromv@mspm.app';    -- DISTRIBUIDORA AAROM V. (desde 13/12/2026)
update auth.users set raw_app_meta_data = coalesce(raw_app_meta_data,'{}'::jsonb) || '{"rol":"negocio","neg":"n-snr-zevallos-qd3"}'::jsonb
  where email = 'agrogoni@mspm.app';  -- AGRO AVICOLA GOÑI (desde 17/12/2026)
-- usuario SOLO DE PESAJE (link /pesaje, para celular): rol "pesaje"
update auth.users set raw_app_meta_data = coalesce(raw_app_meta_data,'{}'::jsonb) || '{"rol":"pesaje","neg":"n-luis-valladares-slw"}'::jsonb
  where email = 'pesaarom@mspm.app';  -- pesador de DISTRIBUIDORA AAROM V. (desde 14/12/2026)
update auth.users set raw_app_meta_data = coalesce(raw_app_meta_data,'{}'::jsonb) || '{"rol":"pesaje","neg":"n-snr-zevallos-qd3"}'::jsonb
  where email = 'jimmypesa@mspm.app';  -- pesador de AGRO AVICOLA GOÑI (pesaje + cobranza + saldos)
update auth.users set raw_app_meta_data = coalesce(raw_app_meta_data,'{}'::jsonb) || '{"rol":"pesaje","neg":"n-franco-pacheco-pkx"}'::jsonb
  where email = 'pesajan@mspm.app';  -- pesador de DISTRIBUIDORA JAN (pesaje + cobranza + saldos)

-- comprobar
select email, raw_app_meta_data from auth.users order by email;
