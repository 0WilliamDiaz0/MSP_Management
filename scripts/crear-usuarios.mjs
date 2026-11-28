// OPCIONAL: crea o actualiza los usuarios en Supabase Auth desde tu computadora.
// No tiene contraseñas escritas: te las pide al ejecutarlo (o las lee de tu .env, que NO se sube a GitHub).
// Uso:  node --env-file=.env scripts/crear-usuarios.mjs
// Alternativa sin script: crear los usuarios en el panel de Supabase y ejecutar supabase/usuarios.sql.
import { createClient } from '@supabase/supabase-js';
import { createInterface } from 'node:readline/promises';

const URL = process.env.SUPABASE_URL, KEY = process.env.SUPABASE_SERVICE_ROLE_KEY;
const DOMINIO = process.env.EMAIL_DOMINIO || 'mspm.app';
if (!URL || !KEY) { console.error('Falta SUPABASE_URL o SUPABASE_SERVICE_ROLE_KEY en .env'); process.exit(1); }
const sb = createClient(URL, KEY, { auth: { persistSession: false } });

// Solo quién es quién; las contraseñas NO van aquí.
const USUARIOS = [
  { usuario: 'MSPM',    rol: 'master',  neg: null },
  { usuario: 'DISTJAN', rol: 'negocio', neg: 'n-franco-pacheco-pkx' }, // DISTRIBUIDORA JAN
  { usuario: 'AVROD',   rol: 'negocio', neg: 'n-jenrry-alava-o46' },   // AVICOLA RODRIGUEZ
  { usuario: 'AVPICO',  rol: 'negocio', neg: 'n-kevin-melgarejo' },    // AVICOLA PICO DE ORO
];

const rl = createInterface({ input: process.stdin, output: process.stdout });
const { data: lista } = await sb.auth.admin.listUsers({ perPage: 1000 });
for (const u of USUARIOS) {
  const password = process.env['PASS_' + u.usuario] || (await rl.question(`Contraseña para ${u.usuario} (mín. 6, Enter = no cambiar): `)).trim();
  const email = `${u.usuario.toLowerCase()}@${DOMINIO}`;
  const app_metadata = { rol: u.rol, neg: u.neg };
  const ya = lista.users.find(x => x.email === email);
  if (!ya && password.length < 6) { console.warn(`⚠ ${u.usuario}: no creado (contraseña de 6+ caracteres requerida)`); continue; }
  const r = ya
    ? await sb.auth.admin.updateUserById(ya.id, { app_metadata, ...(password ? { password } : {}) })
    : await sb.auth.admin.createUser({ email, password, email_confirm: true, app_metadata });
  console.log(r.error ? `✗ ${u.usuario}: ${r.error.message}` : `✓ ${u.usuario} (${email}) ${ya ? 'actualizado' : 'creado'}`);
}
rl.close();
