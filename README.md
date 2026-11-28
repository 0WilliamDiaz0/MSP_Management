# MSP Management

ERP web para negocios avícolas (pollo vivo, beneficiado y gallina): pesaje y despacho, kardex por cliente,
cuentas por cobrar, proveedores y compras, gastos (con gastos fijos), precio del día, ganancia diaria,
sobrantes y reportes (PDF / Excel / imagen para WhatsApp). Varios negocios en un solo sistema, con usuario
master y un usuario por negocio.

Toda la aplicación es **una sola página**: `public/index.html` (HTML + CSS + JavaScript, sin compilación).

## Estructura

```
public/
  index.html          la app completa
  db-supabase.js      adaptador: la API de base de datos de la app → tabla "docs" de Supabase
  config.js           URL y anon key de Supabase (se edita; la anon key es pública)
  config.example.js
supabase/schema.sql   tabla, reglas de seguridad (RLS) y tiempo real
scripts/
  crear-usuarios.mjs  (opcional) crea los usuarios pidiéndote las contraseñas al ejecutarlo
supabase/usuarios.sql asigna rol y negocio a los usuarios creados en el panel
  importar.mjs        carga en Supabase el JSON exportado desde la versión de Claude
vercel.json           publica la carpeta public/ tal cual
CLAUDE.md             notas técnicas para trabajar con Claude Code
```

## Puesta en marcha

### 1. Supabase
1. Crea un proyecto en https://supabase.com.
2. **SQL Editor** → pega y ejecuta `supabase/schema.sql`.
3. **Project Settings → API**: copia la *Project URL*, la *anon public key* y la *service_role key* (esta última es secreta).
4. Edita `public/config.js` con la URL y la anon key.

### 2. Usuarios (las contraseñas NUNCA van en el código)
Las contraseñas viven solo en Supabase Auth. El repo no contiene ninguna.

**Opción A · desde el panel (recomendada):**
1. Supabase → **Authentication → Users → Add user → Create new user** (marca *Auto Confirm User*).
   Crea: `mspm@mspm.app`, `distjan@mspm.app`, `avrod@mspm.app`, `avpico@mspm.app`, cada uno con su contraseña (mínimo 6 caracteres).
2. **SQL Editor** → ejecuta `supabase/usuarios.sql` (le dice a cada usuario qué negocio puede ver).

**Opción B · con script:** `npm install`, copia `.env.example` a `.env`, y `node --env-file=.env scripts/crear-usuarios.mjs`.
El script te pide cada contraseña al ejecutarlo; no las guarda en ningún archivo del repo.

En la app se escribe el usuario corto (MSPM, DISTJAN…); por dentro se usa `usuario@mspm.app`.

| Usuario | Acceso |
|---|---|
| MSPM | master: todos los negocios |
| DISTJAN | solo DISTRIBUIDORA JAN (`n-franco-pacheco-pkx`) |
| AVROD | solo AVICOLA RODRIGUEZ (`n-jenrry-alava-o46`) |
| AVPICO | solo AVICOLA PICO DE ORO (`n-kevin-melgarejo`) |

Para cambiar una contraseña: Authentication → Users → el usuario → *Send password recovery* o *Update password*.
Las reglas RLS hacen cumplir los permisos en el servidor.

### 3. Pasar los datos actuales
1. En la versión de Claude, entra como **MSPM** → pantalla de negocios → **Exportar todo (JSON para migrar)**.
2. `node --env-file=.env scripts/importar.mjs msp-export-AAAA-MM-DD.json`

### 4. Probar en tu computadora
```bash
npm run dev     # abre http://localhost:3000
```

### 5. Vercel
1. Sube este repo a GitHub.
2. En https://vercel.com → *Add New Project* → importa el repo. Framework: **Other**. No necesita build: `vercel.json` publica `public/`.
3. Listo: cada `git push` vuelve a publicar.

## Cómo funciona la base de datos
La app guarda todo como documentos con ruta, igual que en Claude:
`negocios/<negocio>/<colección>/<id>`, con estas colecciones: clientes, despachos, pagos, proveedores, compras, pagosprov, gastos, precios y ajustes.
En Supabase es una sola tabla `docs (path, col, id, data jsonb)`. Si `window.claude` no existe (fuera de Claude), la app usa `db-supabase.js` automáticamente.
