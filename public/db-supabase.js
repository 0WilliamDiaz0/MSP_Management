/* =====================================================================
   MSP Management · adaptador Supabase
   Imita la API de base de datos que usa la app dentro de Claude
   (db.collection(path).doc(id).set/delete/get/onSnapshot, collection.get/onSnapshot)
   sobre una sola tabla "docs" con columnas: path, col, id, data (jsonb).
   Ruta de un documento: "negocios/<negocio>/<coleccion>/<id>".
   ===================================================================== */
(function () {
  const cfg = window.MSP_CONFIG || {};
  if (!cfg.SUPABASE_URL || !cfg.SUPABASE_ANON_KEY || !window.supabase) {
    console.warn('[MSP] Falta configurar public/config.js (SUPABASE_URL / SUPABASE_ANON_KEY)');
    return;
  }
  const sb = window.supabase.createClient(cfg.SUPABASE_URL, cfg.SUPABASE_ANON_KEY, {
    auth: { persistSession: true, autoRefreshToken: true }
  });
  const DOMINIO = cfg.EMAIL_DOMINIO || 'mspm.app';
  const T = 'docs';

  const snapDocs = rows => ({
    docs: rows.map(r => ({ id: r.id, data: () => r.data })),
    size: rows.length, empty: !rows.length
  });
  const snapDoc = r => ({ id: r ? r.id : null, exists: !!r, data: () => (r ? r.data : undefined) });

  async function leerColeccion(col) {
    const out = []; let desde = 0; const paso = 1000;
    for (;;) {
      const { data, error } = await sb.from(T).select('id,data').eq('col', col).range(desde, desde + paso - 1);
      if (error) throw error;
      out.push(...data);
      if (data.length < paso) break;
      desde += paso;
    }
    return out;
  }

  /* un solo canal realtime; cada suscripción filtra por su colección / documento */
  const oyentes = new Set();
  let canal = null;
  function asegurarCanal() {
    if (canal) return;
    canal = sb.channel('msp-docs')
      .on('postgres_changes', { event: '*', schema: 'public', table: T }, p => {
        const fila = p.new && p.new.path ? p.new : p.old || {};
        oyentes.forEach(o => { try { o(fila, p.eventType) } catch (e) { console.error(e) } });
      })
      .subscribe();
  }

  function debounce(fn, ms) { let t; return () => { clearTimeout(t); t = setTimeout(fn, ms) } }

  function coleccion(col) {
    return {
      doc(id) { return documento(col, id) },
      async get() { return snapDocs(await leerColeccion(col)) },
      onSnapshot(ok, err) {
        let vivo = true;
        const cargar = async () => { try { const r = await leerColeccion(col); if (vivo) ok(snapDocs(r)) } catch (e) { err && err(e) } };
        const recargar = debounce(cargar, 120);
        const o = fila => { if (fila.col === col || (fila.path && fila.path.startsWith(col + '/'))) recargar() };
        asegurarCanal(); oyentes.add(o); cargar();
        return () => { vivo = false; oyentes.delete(o) };
      }
    };
  }

  function documento(col, id) {
    const path = col + '/' + id;
    return {
      id,
      async get() {
        const { data, error } = await sb.from(T).select('id,data').eq('path', path).maybeSingle();
        if (error) throw error; return snapDoc(data);
      },
      async set(data) {
        const { error } = await sb.from(T).upsert({ path, col, id, data, updated_at: new Date().toISOString() });
        if (error) throw error;
      },
      async update(data) {
        const cur = await this.get();
        await this.set({ ...(cur.exists ? cur.data() : {}), ...data });
      },
      async delete() {
        const { error } = await sb.from(T).delete().eq('path', path);
        if (error) throw error;
      },
      onSnapshot(ok, err) {
        let vivo = true;
        const cargar = async () => { try { const s = await this.get(); if (vivo) ok(s) } catch (e) { err && err(e) } };
        const recargar = debounce(cargar, 120);
        const o = fila => { if (fila.path === path) recargar() };
        asegurarCanal(); oyentes.add(o); cargar();
        return () => { vivo = false; oyentes.delete(o) };
      }
    };
  }

  window.mspSupabase = {
    client: sb,
    async db() { return { collection: coleccion } },
    /* usuario "MSPM" -> correo "mspm@mspm.app"; el negocio y el rol van en app_metadata */
    async login(usuario, password) {
      const { data, error } = await sb.auth.signInWithPassword({ email: usuario.toLowerCase() + '@' + DOMINIO, password });
      if (error) throw error;
      const m = data.user.app_metadata || {};
      return { u: usuario.toUpperCase(), neg: m.rol === 'master' ? null : (m.neg || null), solo: m.rol === 'pesaje' ? 'pesaje' : null };
    },
    async sesion() {
      const { data } = await sb.auth.getSession();
      const u = data.session && data.session.user; if (!u) return null;
      const m = u.app_metadata || {};
      return { u: (u.email || '').split('@')[0].toUpperCase(), neg: m.rol === 'master' ? null : (m.neg || null), solo: m.rol === 'pesaje' ? 'pesaje' : null };
    },
    /* suspensión de acceso (supabase/accesos.sql) */
    async suspendido() { const { data, error } = await sb.rpc('msp_suspendido'); if (error) throw error; return data === true },
    async accesos() { const { data, error } = await sb.rpc('msp_accesos'); if (error) throw error; return data },
    async cambiarAcceso(tipo, id, suspender) {
      const { error } = await sb.rpc('msp_cambiar_acceso', { p_tipo: tipo, p_id: id, p_suspender: suspender });
      if (error) throw error;
    },
    async logout() { await sb.auth.signOut() }
  };
})();
