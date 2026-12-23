# CLAUDE.md · MSP Management

Guía para trabajar este repo con Claude Code. Idioma de la interfaz y de las respuestas: **español**.

## Qué es
ERP de una sola página para negocios avícolas peruanos. El dueño (usuario MSPM) administra varios negocios;
cada negocio puede tener su propio usuario. Todo el código de la app está en `public/index.html` (~290 KB:
CSS + HTML + un `<script>` grande). No hay framework ni build.

## Regla de negocio para cambios
- Un cambio "general" se aplica a **todos** los negocios.
- Si el dueño dice **"SOLO en <negocio>"** (o lo pide para un negocio concreto), se hace con una **bandera en
  `S.config`** de ese negocio (documento `negocios/<id>/ajustes/general`), nunca con `if (negocio === ...)`.

## Negocios actuales (revisado en Supabase el 17/12/2026)
| id | negocio | dueño | usuario | particularidades (S.config) |
|---|---|---|---|---|
| n-kevin-melgarejo | AVICOLA PICO DE ORO | KEVIN MELGAREJO | avpico | vivo + beneficiado; compraModo neto; taraBandeja 4.8; gastosFijos; ganancia = (precio − costo puesto en local) × kg; **kardexEstado** + logo (gallo, arriba a la izquierda del estado de cuenta) |
| n-jenrry-alava-o46 | AVICOLA RODRIGUEZ | JENRRY ALAVA | avrod | soloProd beneficiado, soloLimpio, compraModo pesadas, gananciaSimple (sobrantes/repesaje), ocultarPollos, ocultarTaraPesaje, pesajeSinAves, gastosFijos, kardexSimple, **kardexTicket + ticketSinPesadas** (ticket sin tabla de jabas/bruto/tara; P. Neto antes que Devolución), logo (gallo como marca de agua); **avrod es usuario solo de pesaje** (rol `pesaje`, desde 22/12/2026; el resto del negocio solo lo ve MSPM), con altaPesaje (+ Nuevo cliente), despachosTarjetas, cerrarTeclado y seleccionarJabas; **taraAlPesar** (casilla «Tara por bandeja» al pesar, manda sobre ocultarTaraPesaje; en el celular la tabla muestra bandejas, bruto, tara y neto); **pavo** (producto PAVO con cuenta aparte del pollo: despacho y compra solo con peso neto y precio, `producto:'pavo'`; pagos de clientes y proveedores de pavo llevan `linea:'pavo'`, sin `linea` = pollo; los mismos clientes sirven para los dos, con saldo y kardex separados: `linD`, `lineas()`, parámetro `L` en `diasKardex`/`saldoCliente`/`saldoAl`; Proveedores con pestañas Pollo/Pavo (`pvL`); el saldo inicial es del pollo; la ganancia del pollo no cambia y la del pavo va aparte, sumadas en `total`; Gastos con pestañas Pollo/Pavo (`gasL`; los de pavo llevan `linea:'pavo'` y sus fijos van en `gastosFijosPavo`) y cada producto descuenta los suyos; en Reportes, Ganancia por producto por periodo con PDF: `ganPeriodo`, `ganPDF`) |
| n-franco-pacheco-pkx | DISTRIBUIDORA JAN | FRANCO PACHECO | distjan | como Rodríguez pero con **kardexTicket** completo (con pesadas), logo (marca de agua), rucKardex, pesajeTaraEditable; sin ocultarTaraPesaje; usuario de pesaje **pesajan** con **pesajeCobranza** = "Efectivo", **pesajeSaldos**, **comprobante** (botón Comprobante en Cobros de hoy: imagen de recibo para WhatsApp, `verRecibo`), **altaPesaje** (+ Nuevo cliente para el usuario de pesaje, con el tipo del producto), **despachosTarjetas** (despachos de hoy en tarjetas en celular), editarCliente, cerrarTeclado y seleccionarJabas |
| n-luis-valladares-slw | DISTRIBUIDORA AAROM V. | LUIS VALLADARES | aaromv | desde 08/12/2026; subBenef merma, compraModo pesadas, taraJaba 5.5, taraBandeja 3, **kardexEstado** (sin logo); **factoresMerma [0.2, 0.35]** (selector de merma por pollo en Pesaje); **clientesTodos** (cualquier cliente compra vivo o beneficiado); **gananciaSimple** (venta − compras − gastos con sobrante, sin costo puesto en local); **prods [vivo, beneficiado, gallina] + gallinaSimple** (gallina = n° de gallinas en `aves` + merma por gallina + peso bruto; neto = bruto + merma × gallinas, sin tara); **mermaGallina 0.15** (merma por gallina fija, no editable) |
| n-ethel-cadillo-ro6 | AVICOLA ZEVALLOS | ETHEL CADILLO | avizeva | desde 12/12/2026; subBenef merma, compraModo pesadas, gastosFijos, **kardexEstado** (sin logo); **gananciaSimple** (como Rodríguez: venta − compras − gastos con sobrante, sin costo puesto en local); **clientesTodos** (cualquier cliente compra cualquier producto, sin separar por tipo); **ocultarTarasAjustes** (Ajustes sin tara de jaba/bandeja ni merma por pollo; se ponen al pesar); **factoresMerma [0.2, 0.35]** (en beneficiado + merma se elige 0.20 o 0.35 kg por pollo); **prods [beneficiado, huevo]** (sin pollo vivo; huevo = n° de huevos en `envases`/`huevos` + peso neto, sin tara ni devolución; tipo rosado o pardo en `sub`) |
| n-snr-zevallos-qd3 | AGRO AVICOLA G & R (antes GOÑI) | GIOVANNI GOÑI | agrogoni | desde 17/12/2026; **prods [huevo]** (solo huevo, rosado/pardo, peso neto); **huevoJabas 0.5** (el huevo se anota en n° de jabas, por defecto 0.5 por pesada, en vez de n° de huevos; se guarda en `envases`); clientesTodos, ocultarTarasAjustes, **kardexTicket** como JAN pero para huevo (columnas Jabas y Peso Neto, sin bruto/tara/devolución; sin logo ni RUC), gananciaSimple; **compraHuevo** (compras siempre por pesadas con jabas, n° de huevos y peso neto, más devolución; sin Neto directo, aves, bruto, tara ni merma; se guarda `huevos` en la compra y en cada pesada); **stockHuevo** (panel Stock de huevo en Inicio: acumulado de todas las compras − todos los despachos hasta la fecha, en jabas, huevos y kg; agrega N° de huevos **opcional** en Pesaje, guardado en `nHuevos`; ojo: `huevos` del despacho guarda las jabas); **despachosHuevo** (tabla y PDF de despachos solo con fecha, cliente, producto, N° jabas, N° huevos, peso neto, precio e importe); **ticketLineas** (kardex ticket sin línea entre P. Neto y Precio ni debajo de A cuenta; con línea antes de Saldo total; la suma de jabas y peso solo sale con 2 o más pesadas); **ticketUnDia** (todos los despachos de huevo del mismo día en un solo kardex ticket; si hay precios o tipos distintos, un bloque por cada uno y al final el Monto a Pagar del día); **pesajeSaldos** (el usuario solo de pesaje tiene además la pestaña Saldos: lista de clientes con su saldo y buscador por nombre, solo lectura); **editarCliente** (en Editar despacho se puede pasar el despacho a otro cliente; toma el precio de ese cliente); **cerrarTeclado** (usuario de pesaje: al elegir cliente se cierra el teclado del celular); **seleccionarJabas** (usuario de pesaje: al tocar el n° de jabas se selecciona todo el número); **pesajeCobranza** = "Efectivo a Jimmy G." (pestaña Cobranza del usuario de pesaje: solo cliente y monto, fecha de hoy; ese texto queda como `medio` del pago; el pago guarda `por`; con Editar/Eliminar en Cobros de hoy, solo los suyos y de hoy: `cobroPropio`, `editarCobro`, `eliminarCobro`); **comprobante** (recibo en imagen, como JAN); **logoArriba** (data URL del logo: va encima de cada kardex ticket en vez del nombre del negocio, sin marca de agua; es aparte de `logo`); **pesajeMedios** (en Cobranza del usuario de pesaje se elige medio y N° operación / nota; «Efectivo» se guarda con el texto de pesajeCobranza); **depositosPesaje** + **usuarioPesaje** "JIMMYPESA" (pestaña **Depósitos** del usuario de pesaje, `V.deposp`, entre Cobranza y Saldos; colección `depositos`; en Cuentas por cobrar el negocio ve en vivo lo cobrado en efectivo, lo depositado, la diferencia del día y lo que le queda en total; el saldo se arrastra de un día a otro: `efectivoDatos`); **huevoTipos** (compras con tipo rosado/pardo en `sub` y stock separado por tipo; las compras antiguas sin `sub` salen como «Sin tipo» hasta editarlas); **pagosUsuario** (en Cuentas por cobrar, Pagos recibidos muestra qué usuario registró cada pago y la hora; el usuario va en `por`; los pagos antiguos sin `por` dicen «Sin dato»); **huevoPrecios** (precio base y precio por cliente separados para huevo rosado y pardo: claves `rosado` y `pardo` en `precios/<fecha>` y en `c.difs`; si no existen vale lo de `huevo`; `prodsPr()` = productos con precio, `claveD(despacho)`/`claveP(prod,sub)` = clave de precio; al cambiar el tipo en Pesaje o en Editar despacho se toma el precio de ese tipo); **ticketDespacho** (usuario de pesaje: al guardar un despacho, y con el botón Ticket de Despachos de hoy, sale la imagen del kardex ticket de ese despacho sin saldo, a cuenta ni saldo total, para copiar o compartir: `verTicketDespacho`, `modalImagen`); **reporteStock** (en el PDF Reporte del día, en vez de Rendimiento del día, sale Stock general por tipo en jabas y kg, y debajo Efectivo de usuarioPesaje si hay depositosPesaje); **sinNumHuevos** (no se pide ni se muestra el n° de huevos en pesaje, despachos, compras, stock ni PDF; manda sobre lo que digan stockHuevo, compraHuevo y despachosHuevo; lo ya anotado queda guardado: `sinNH()`, `chNH()`); **sinSobrante** (sin Sobrante de hoy, Repesar sobrante de ayer ni Rendimiento en la ganancia y el PDF); **pesajePrecios** (JIMMYPESA cambia el precio de cualquier cliente al despachar: `precioLibre()`; queda como precio de ese cliente para ese tipo); **saldosCompartir** (en Saldos del usuario de pesaje, botón Compartir entre el nombre y el saldo: imagen del estado de cuenta de hoy (kardex ticket de la fecha de hoy) para copiar o compartir por WhatsApp: `verEstadoHoy`, `estadoHoyHTML`); **saldosKardex** (la pestaña Saldos del usuario de pesaje se llama «Kardex»); **precioCerrado** (el despacho queda con el precio con que se hizo: cambiar el precio base o el de un cliente nunca recalcula despachos ya hechos, vale para los siguientes; en Precio del día no salen «Recalcular» ni «Actualizar despachos»: `pCerrado()`, `planRecalc`); **pesajeStock** (pestaña Stock del usuario de pesaje, `V.stockh`, solo lectura) |

- Los negocios se crean desde la app (usuario MSPM); un negocio sin usuario propio solo lo abre MSPM.
- Para darle usuario a un negocio: crear el usuario en Supabase (Authentication → Users) y asignarle
  `app_metadata` `{"rol":"negocio","neg":"<id>"}` (ver `supabase/usuarios.sql`). Las contraseñas las pone el dueño, nunca Claude.
- **Usuario solo de pesaje** (para celular): `app_metadata` `{"rol":"pesaje","neg":"<id>"}` → `SES.solo='pesaje'`;
  la app solo muestra Pesaje y despacho (`go()` siempre lleva ahí, clase `body.solo-pesaje` con diseño para celular),
  ve saldo; **no cambia precios** (salvo con `S.config.pesajePrecios`) excepto de clientes que creó hoy con "+ Nuevo cliente" (`altaRapida`, `precioLibre()`); despachos siempre con fecha de hoy (sin casilla Fecha); y solo edita/anula despachos de hoy. Con `S.config.pesajeSaldos` ve además `V.saldos`, y con `S.config.pesajeCobranza` la pestaña `V.cobropes`. Usuarios: **pesaarom** (AAROM V.), **jimmypesa** (AGRO AVICOLA GOÑI), **pesajan** (DISTRIBUIDORA JAN), **avrod** (AVICOLA RODRIGUEZ). Link: `/pesaje` (rewrite en `vercel.json` y
  `public/serve.json`). Ojo: la RLS no distingue este rol; a nivel de base tiene el mismo acceso que el usuario del negocio.
- El logo de un negocio (`S.config.logo`) se guarda en sus ajustes como data URL (WebP o PNG); se usa como marca de
  agua del kardex ticket/planilla y como logo del encabezado en kardexEstado.

## Arquitectura del script
- Estado en memoria: `S` = `{clientes, despachos, pagos, proveedores, compras, pagosprov, gastos, precios, depositos, config}`;
  cada colección es un mapa `id → doc`. `list('col')` devuelve el arreglo.
- `COLS` = colecciones por negocio. Ruta: `NP(col)` = `negocios/<NEG>/<col>`. Escritura: `put(col,id,data)` / `del(col,id)`.
- Vistas en el objeto `V` (`V.inicio`, `V.pesaje`, `V.clientes`, `V.cobranzas`, `V.proveedores`, `V.gastos`, `V.precios`, `V.reportes`, `V.ajustes`), cada una con
  `mount(el)` (una vez) y `refresh(el)` (en cada cambio). Navegación: `go(vista, arg)`; repintado: `refresh()`.
- Fecha de trabajo global: `WD` / `setWD()`.
- Precios: base del día en `precios/<fecha>` + diferencial por cliente (`c.difs[prod]`); `precioCliente(cid,prod,fecha)`.
- Kardex: `diasKardex(cid)` arma los días con saldo anterior, importe, a cuenta y saldo total.
  `kardexPlanilla` decide el formato según banderas: `kardexEstado` → `kardexEstado()` (estado de cuenta),
  `kardexTicket` → `kardexTicket()` (con `ticketSinPesadas` oculta las pesadas), `kardexSimple` → `kardexSimple()`,
  si no, la planilla de colores. Imagen con html2canvas (`renderKardex`), PDF con jsPDF.
- Ganancia: `costoLocal(F)` + `gananciaHTML` (Kevin) o `gananciaSimpleDatos/HTML` (sobrante/repesaje).
- Productos: `PROD`, `ENV`, `PRODC` (vivo, beneficiado, gallina, huevo); productos del negocio `prodsNeg()` (`S.config.prods`); `nombreBenef` renombra el beneficiado.
  Merma por pollo: `factorMerma` o, si hay `S.config.factoresMerma`, un selector en Pesaje y en Editar despacho (`fmPesaje()`).
- Sesión: Supabase Auth (`window.mspSupabase`); el rol/negocio está en `app_metadata` (ver `supabase/usuarios.sql`). **Nunca** pongas contraseñas ni hashes en el repo (`USERS` queda vacío aquí; solo la versión dentro de Claude lo usa). Usuario de negocio
  queda fijo en su negocio (`SES.neg`).

## Base de datos
- Dentro de Claude: `window.claude.use('db')`. Fuera: `public/db-supabase.js` imita la misma API sobre la tabla `docs`.
- La API usada por la app es solo: `db.collection(path)` → `.doc(id).set/get/delete/onSnapshot`, `.get()`, `.onSnapshot()`.
  Si agregas una llamada nueva (where, orderBy…), impleméntala también en `db-supabase.js`.
- Seguridad real: RLS en `supabase/schema.sql` (`app_metadata.rol` y `app_metadata.neg` del usuario).
- **Suspender / permitir acceso** (suscripción mensual): en el menú principal de MSPM, un botón por negocio y por usuario
  (`accHTML`, `cargarAccesos`, `cambiarAcceso`). Se guarda en la tabla `accesos` (`neg:<id>` / `usr:<uid>`), que solo se toca con las
  funciones `msp_accesos` y `msp_cambiar_acceso` (solo master); la RLS de `docs` bloquea leer y guardar con `msp_suspendido()`.
  El cliente suspendido ve el aviso `#susp` (`revisarAcceso()`: al entrar, cada minuto y si falla un guardado). SQL: `supabase/accesos.sql`,
  que se ejecuta a mano en SQL Editor y está repetido al final de `schema.sql`.

## Probar
`npm run dev` y abrir http://localhost:3000 (o el servidor `msp-dev` de `.claude/launch.json`).
Los scripts con la `service_role key` se corren con `node --env-file=.env …` (`.env` está en `.gitignore`). Para pruebas automáticas sirve Playwright cargando `public/index.html`
con un `window.claude` falso (ver ejemplos en el historial) o contra un proyecto Supabase de prueba.

## Versión dentro de Claude
Existe una versión publicada como artifact de Claude ("MSP Management"). Usa la base de datos de Claude (no Supabase)
y lleva `USERS` con hashes: no se copia al repo. Sus datos no se sincronizan con Supabase/Vercel.

## Pendientes conocidos
- Al abrir un negocio se carga todo su historial; con años de datos conviene cargar solo los últimos meses.
- Saldos del kardex se recalculan desde el inicio; con mucho historial conviene guardar cierres mensuales.
