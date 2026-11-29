# CLAUDE.md · MSP Management

Guía para trabajar este repo con Claude Code. Idioma de la interfaz y de las respuestas: **español**.

## Qué es
ERP de una sola página para negocios avícolas peruanos. El dueño (usuario MSPM) administra varios negocios;
cada negocio tiene su propio usuario. Todo el código de la app está en `public/index.html` (~260 KB:
CSS + HTML + un `<script>` grande). No hay framework ni build.

## Regla de negocio para cambios
- Un cambio "general" se aplica a **todos** los negocios.
- Si el dueño dice **"SOLO en <negocio>"** (o lo pide para un negocio concreto), se hace con una **bandera en
  `S.config`** de ese negocio (documento `negocios/<id>/ajustes/general`), nunca con `if (negocio === ...)`.

## Negocios actuales
| id | negocio | dueño | particularidades (S.config) |
|---|---|---|---|
| n-kevin-melgarejo | AVICOLA PICO DE ORO | KEVIN MELGAREJO | vivo + beneficiado; ganancia = (precio − costo puesto en local) × kg; kardexEstado (kardex tipo estado de cuenta: encabezado con logo y saldo a pagar, saldo anterior / saldo total por día) |
| n-jenrry-alava-o46 | AVICOLA RODRIGUEZ | JENRRY ALAVA | soloProd beneficiado, compraModo pesadas, gananciaSimple (sobrantes/repesaje), kardexSimple, ocultarPollos, soloLimpio, ocultarTaraPesaje, pesajeSinAves, gastosFijos, kardexTicket + ticketSinPesadas (ticket sin tabla de jabas/bruto/tara; P. Neto antes que Devolución) |
| n-franco-pacheco-pkx | DISTRIBUIDORA JAN | FRANCO PACHECO | como Jenrry + kardexTicket (kardex tipo ticket), logo (marca de agua), rucKardex, pesajeTaraEditable |

## Arquitectura del script
- Estado en memoria: `S` = `{clientes, despachos, pagos, proveedores, compras, pagosprov, gastos, precios, config}`;
  cada colección es un mapa `id → doc`. `list('col')` devuelve el arreglo.
- `COLS` = colecciones por negocio. Ruta: `NP(col)` = `negocios/<NEG>/<col>`. Escritura: `put(col,id,data)` / `del(col,id)`.
- Vistas en el objeto `V` (`V.inicio`, `V.pesaje`, `V.clientes`, `V.cobranzas`, `V.proveedores`, `V.gastos`, `V.precios`, `V.reportes`, `V.ajustes`), cada una con
  `mount(el)` (una vez) y `refresh(el)` (en cada cambio). Navegación: `go(vista, arg)`; repintado: `refresh()`.
- Fecha de trabajo global: `WD` / `setWD()`.
- Precios: base del día en `precios/<fecha>` + diferencial por cliente (`c.difs[prod]`); `precioCliente(cid,prod,fecha)`.
- Kardex: `diasKardex(cid)` arma los días con saldo anterior, importe, a cuenta y saldo total;
  `kardexPlanilla` / `kardexSimple` / `kardexTicket` lo pintan. Imagen con html2canvas, PDF con jsPDF.
- Ganancia: `costoLocal(F)` + `gananciaHTML` (Kevin) o `gananciaSimpleDatos/HTML` (sobrante/repesaje).
- Productos: `PROD`, `ENV`, `PRODC`; productos del negocio `prodsNeg()`; `nombreBenef` renombra el beneficiado.
- Sesión: Supabase Auth (`window.mspSupabase`); el rol/negocio está en `app_metadata` (ver `supabase/usuarios.sql`). **Nunca** pongas contraseñas ni hashes en el repo (`USERS` queda vacío aquí; solo la versión dentro de Claude lo usa). Usuario de negocio
  queda fijo en su negocio (`SES.neg`).

## Base de datos
- Dentro de Claude: `window.claude.use('db')`. Fuera: `public/db-supabase.js` imita la misma API sobre la tabla `docs`.
- La API usada por la app es solo: `db.collection(path)` → `.doc(id).set/get/delete/onSnapshot`, `.get()`, `.onSnapshot()`.
  Si agregas una llamada nueva (where, orderBy…), impleméntala también en `db-supabase.js`.
- Seguridad real: RLS en `supabase/schema.sql` (`app_metadata.rol` y `app_metadata.neg` del usuario).

## Probar
`npm run dev` y abrir http://localhost:3000. Para pruebas automáticas sirve Playwright cargando `public/index.html`
con un `window.claude` falso (ver ejemplos en el historial) o contra un proyecto Supabase de prueba.

## Pendientes conocidos
- Al abrir un negocio se carga todo su historial; con años de datos conviene cargar solo los últimos meses.
- Saldos del kardex se recalculan desde el inicio; con mucho historial conviene guardar cierres mensuales.
