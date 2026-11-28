// Importa a Supabase el archivo que exporta la app ("Exportar todo (JSON para migrar)").
// Uso:  SUPABASE_URL=... SUPABASE_SERVICE_ROLE_KEY=... node scripts/importar.mjs msp-export-AAAA-MM-DD.json
import { createClient } from '@supabase/supabase-js';
import { readFileSync } from 'node:fs';

const URL = process.env.SUPABASE_URL, KEY = process.env.SUPABASE_SERVICE_ROLE_KEY, archivo = process.argv[2];
if (!URL || !KEY || !archivo) { console.error('Uso: SUPABASE_URL=... SUPABASE_SERVICE_ROLE_KEY=... node scripts/importar.mjs archivo.json'); process.exit(1); }
const sb = createClient(URL, KEY, { auth: { persistSession: false } });

const { docs } = JSON.parse(readFileSync(archivo, 'utf8'));
const filas = docs.map(({ path, data }) => {
  const i = path.lastIndexOf('/');
  return { path, col: path.slice(0, i), id: path.slice(i + 1), data, updated_at: new Date().toISOString() };
});
console.log(`Importando ${filas.length} documentos…`);
for (let i = 0; i < filas.length; i += 500) {
  const { error } = await sb.from('docs').upsert(filas.slice(i, i + 500));
  if (error) { console.error('Error en el lote', i, error.message); process.exit(1); }
  console.log(`  ${Math.min(i + 500, filas.length)} / ${filas.length}`);
}
console.log('Listo.');
