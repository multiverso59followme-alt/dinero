// Multijugador de Missing Archives: partidas con código, hasta 3 jugadores.
//
// - Agrega a la pantalla de inicio: nombre, "Crear partida" y "Unirse" con código.
// - Conecta a los jugadores entre sí (WebRTC con PeerJS; el anfitrión hace de centro).
// - Le pasa los mensajes al juego a través de window.MA_Red, que lee el autoload
//   "Multijugador" de Godot (multijugador.gd).
//
// Para usarlo, en index.html, antes de </body>:  <script src="multijugador.js"></script>
(() => {
  const MAX_JUGADORES = 3;
  const PREFIJO = 'missing-archives-v1-'; // para no chocar con otras apps del servidor público
  const LETRAS = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // sin O/0 ni I/1 para que no se confundan
  const LARGO_CODIGO = 5;
  const COLORES = { 1: '#2fb3a6', 2: '#e8a33d', 3: '#c86bd6' };
  const PEERJS = 'https://cdnjs.cloudflare.com/ajax/libs/peerjs/1.5.4/peerjs.min.js';

  const home = document.getElementById('home');
  const play = document.getElementById('play');
  if (!home || !play) return;

  // ---------- estado ----------
  let peer = null;
  let anfitrion = false;
  let codigo = '';
  let miId = 0;
  let conectado = false;
  const jugadores = new Map(); // id -> {id, nombre, color}
  const conexiones = new Map(); // anfitrión: id -> DataConnection · invitado: 1 -> conexión al anfitrión
  let cola = []; // eventos para el juego

  const guardar = (k, v) => { try { localStorage.setItem('ma_' + k, v); } catch (e) {} };
  const leer = (k, d) => { try { const v = localStorage.getItem('ma_' + k); return v == null ? d : v; } catch (e) { return d; } };

  // ---------- interfaz ----------
  const css = document.createElement('style');
  css.textContent = `
    #home{overflow-y:auto;justify-content:safe center}
    #mp{display:flex;flex-direction:column;align-items:center;gap:8px;width:min(360px,100%)}
    #mp .fila{display:flex;gap:8px;width:100%;justify-content:center}
    #mp-sala{display:flex;flex-direction:column;align-items:center;gap:8px;width:100%}
    #mp [hidden]{display:none!important}
    #mp input{font:inherit;color:#eee;background:#1c1c1c;border:1px solid #444;border-radius:10px;padding:10px 12px;min-height:44px;box-sizing:border-box;min-width:0;flex:1;-webkit-user-select:text;user-select:text}
    #mp-cod{text-transform:uppercase;letter-spacing:.2em;text-align:center;max-width:140px}
    #mp button{font:inherit;color:#eee;background:#2a2a2a;border:1px solid #444;border-radius:10px;padding:10px 14px;min-height:44px}
    #mp .titulo{font-size:13px;color:#9a9a9a}
    #mp-codigo{font:700 34px/1 ui-monospace,monospace;letter-spacing:.18em;color:#2fb3a6}
    #mp-lista{list-style:none;margin:0;padding:0;display:flex;gap:6px;flex-wrap:wrap;justify-content:center}
    #mp-lista li{padding:4px 10px;border-radius:999px;border:1px solid #444;font-size:14px}
    #mp-lista li i{display:inline-block;width:9px;height:9px;border-radius:50%;margin-right:6px}
    #mp-error{font-size:14px;color:#e88;text-align:center}
    @media (max-height:520px){#home{gap:8px}#home img{width:56px;height:56px}#home h1{font-size:22px}}
  `;
  document.head.appendChild(css);

  const mp = document.createElement('div');
  mp.id = 'mp';
  mp.innerHTML = `
    <div class="fila"><input id="mp-nombre" maxlength="12" placeholder="Tu nombre" autocomplete="off"></div>
    <div id="mp-inicio" class="fila">
      <button id="mp-crear">Crear partida</button>
      <input id="mp-cod" maxlength="${LARGO_CODIGO}" placeholder="CÓDIGO" autocomplete="off" autocapitalize="characters">
      <button id="mp-unir">Unirse</button>
    </div>
    <div id="mp-sala" hidden>
      <div class="titulo">Código de la partida (máximo ${MAX_JUGADORES} jugadores)</div>
      <div id="mp-codigo"></div>
      <ul id="mp-lista"></ul>
      <div class="fila"><button id="mp-copiar">Copiar enlace</button><button id="mp-salir">Salir de la partida</button></div>
    </div>
    <div id="mp-error"></div>`;
  play.insertAdjacentElement('afterend', mp);

  const $ = (id) => document.getElementById(id);
  const nombreEl = $('mp-nombre'), codEl = $('mp-cod'), errorEl = $('mp-error');
  nombreEl.value = leer('nombre', '');
  nombreEl.addEventListener('input', () => guardar('nombre', nombreEl.value.trim()));
  codEl.addEventListener('input', () => { codEl.value = codEl.value.toUpperCase().replace(/[^A-Z0-9]/g, ''); });
  const enlace = new URLSearchParams(location.search).get('partida');
  if (enlace) codEl.value = enlace.toUpperCase().slice(0, LARGO_CODIGO);

  function miNombre() { return (nombreEl.value.trim() || 'Jugador').slice(0, 12); }
  function error(t) { errorEl.textContent = t || ''; }
  function ocupado(b) { for (const id of ['mp-crear', 'mp-unir']) $(id).disabled = b; }

  function pintar() {
    $('mp-inicio').hidden = conectado;
    $('mp-sala').hidden = !conectado;
    nombreEl.parentElement.hidden = conectado;
    $('mp-codigo').textContent = codigo;
    $('mp-lista').innerHTML = [...jugadores.values()].sort((a, b) => a.id - b.id).map((j) =>
      `<li><i style="background:${j.color}"></i>${escapar(j.nombre)}${j.id === miId ? ' (vos)' : ''}${j.id === 1 ? ' ★' : ''}</li>`).join('');
  }
  function escapar(t) { return String(t).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c])); }

  // ---------- PeerJS (se carga solo si se usa el multijugador) ----------
  let cargaPeer = null;
  function cargarPeer() {
    if (window.Peer) return Promise.resolve();
    if (!cargaPeer) cargaPeer = new Promise((ok, mal) => {
      const s = document.createElement('script');
      s.src = PEERJS; s.onload = ok; s.onerror = () => { cargaPeer = null; mal(new Error('sin red')); };
      document.head.appendChild(s);
    });
    return cargaPeer;
  }
  function nuevoCodigo() {
    let c = '';
    const r = crypto.getRandomValues(new Uint32Array(LARGO_CODIGO));
    for (const n of r) c += LETRAS[n % LETRAS.length];
    return c;
  }

  // ---------- eventos para el juego ----------
  function avisar(ev) { cola.push(ev); }
  function avisarEntro(j) { if (j.id !== miId) avisar({ ev: 'entro', id: j.id, nombre: j.nombre, color: j.color }); }

  // ---------- anfitrión ----------
  async function crear() {
    error(''); ocupado(true);
    try { await cargarPeer(); } catch (e) { error('No se pudo conectar. Revisá internet.'); ocupado(false); return; }
    const intentar = (vueltas) => {
      const c = nuevoCodigo();
      const p = new Peer(PREFIJO + c, { debug: 0 });
      p.on('open', () => {
        peer = p; anfitrion = true; codigo = c; miId = 1; conectado = true;
        jugadores.clear(); jugadores.set(1, { id: 1, nombre: miNombre(), color: COLORES[1] });
        avisar({ ev: 'inicio' });
        ocupado(false); pintar();
      });
      p.on('connection', recibirInvitado);
      p.on('disconnected', () => { if (peer === p && conectado) p.reconnect(); });
      p.on('error', (e) => {
        if (e.type === 'unavailable-id' && vueltas < 5) { p.destroy(); intentar(vueltas + 1); return; }
        if (peer !== p) { p.destroy(); error('No se pudo crear la partida. Probá de nuevo.'); ocupado(false); }
      });
    };
    intentar(0);
  }

  function recibirInvitado(conn) {
    let id = 0;
    const plazo = setTimeout(() => { if (!id) conn.close(); }, 10000);
    conn.on('data', (m) => {
      if (!m || typeof m !== 'object') return;
      if (!id) {
        if (m.t !== 'hola') return;
        clearTimeout(plazo);
        const libre = [2, 3].find((n) => !jugadores.has(n));
        if (!libre || jugadores.size >= MAX_JUGADORES) { conn.send({ t: 'lleno' }); setTimeout(() => conn.close(), 500); return; }
        id = libre;
        const j = { id, nombre: String(m.nombre || 'Jugador').slice(0, 12), color: COLORES[id] };
        jugadores.set(id, j); conexiones.set(id, conn);
        conn.send({ t: 'bienvenido', tuId: id, codigo, jugadores: [...jugadores.values()] });
        difundir({ t: 'entro', j }, id);
        avisarEntro(j); pintar();
        return;
      }
      if (m.t === 'msg') entregar(id, Number(m.a) || 0, m.tipo, m.datos);
    });
    conn.on('close', () => salioInvitado(id, conn));
    conn.on('error', () => salioInvitado(id, conn));
  }
  function salioInvitado(id, conn) {
    if (!id || conexiones.get(id) !== conn) return;
    conexiones.delete(id); jugadores.delete(id);
    difundir({ t: 'salio', id });
    avisar({ ev: 'salio', id }); pintar();
  }
  function difundir(m, menos) {
    for (const [id, c] of conexiones) if (id !== menos && c.open) c.send(m);
  }
  // El anfitrión reparte cada mensaje: a = 0 es para todos, si no, para ese jugador.
  function entregar(de, a, tipo, datos) {
    if ((a === 0 || a === miId) && de !== miId) avisar({ ev: 'msg', de, tipo, datos });
    const m = { t: 'msg', de, tipo, datos };
    if (a === 0) difundir(m, de);
    else if (a !== miId) { const c = conexiones.get(a); if (c && c.open) c.send(m); }
  }

  // ---------- invitado ----------
  async function unirse() {
    const c = codEl.value.trim().toUpperCase();
    if (c.length !== LARGO_CODIGO) { error(`El código tiene ${LARGO_CODIGO} letras.`); return; }
    error(''); ocupado(true);
    try { await cargarPeer(); } catch (e) { error('No se pudo conectar. Revisá internet.'); ocupado(false); return; }
    const p = new Peer({ debug: 0 });
    let listo = false;
    const fallar = (t) => { if (listo) return; listo = true; p.destroy(); error(t); ocupado(false); };
    const plazo = setTimeout(() => fallar('No hubo respuesta. Revisá el código o probá de nuevo.'), 15000);
    p.on('error', (e) => {
      if (e.type === 'peer-unavailable') fallar('No existe una partida con ese código.');
      else if (!conectado) fallar('No se pudo conectar. Probá de nuevo.');
    });
    p.on('open', () => {
      const conn = p.connect(PREFIJO + c, { reliable: true });
      conn.on('open', () => conn.send({ t: 'hola', nombre: miNombre() }));
      conn.on('data', (m) => {
        if (!m || typeof m !== 'object') return;
        if (m.t === 'lleno') { clearTimeout(plazo); fallar(`La partida ya tiene ${MAX_JUGADORES} jugadores.`); return; }
        if (m.t === 'bienvenido') {
          clearTimeout(plazo); listo = true;
          peer = p; anfitrion = false; codigo = m.codigo || c; miId = m.tuId; conectado = true;
          conexiones.set(1, conn);
          jugadores.clear();
          for (const j of m.jugadores) jugadores.set(j.id, j);
          avisar({ ev: 'inicio' });
          for (const j of jugadores.values()) avisarEntro(j);
          ocupado(false); pintar();
        } else if (m.t === 'entro') { jugadores.set(m.j.id, m.j); avisarEntro(m.j); pintar(); }
        else if (m.t === 'salio') { jugadores.delete(m.id); avisar({ ev: 'salio', id: m.id }); pintar(); }
        else if (m.t === 'msg') avisar({ ev: 'msg', de: m.de, tipo: m.tipo, datos: m.datos });
      });
      conn.on('close', () => { if (conectado && peer === p) terminar('Se cortó la conexión con el anfitrión.'); });
    });
  }

  // ---------- salir ----------
  function terminar(motivo) {
    const p = peer;
    peer = null; conectado = false; anfitrion = false; codigo = ''; miId = 0;
    for (const c of conexiones.values()) { try { c.close(); } catch (e) {} }
    conexiones.clear(); jugadores.clear();
    if (p) setTimeout(() => p.destroy(), 300);
    avisar({ ev: 'fin', motivo: motivo || '' });
    error(motivo || ''); ocupado(false); pintar();
  }

  $('mp-crear').addEventListener('click', crear);
  $('mp-unir').addEventListener('click', unirse);
  codEl.addEventListener('keydown', (e) => { if (e.key === 'Enter') unirse(); });
  $('mp-salir').addEventListener('click', () => terminar(''));
  $('mp-copiar').addEventListener('click', () => {
    const url = location.origin + location.pathname + '?partida=' + codigo;
    const ok = () => { $('mp-copiar').textContent = '¡Copiado!'; setTimeout(() => { $('mp-copiar').textContent = 'Copiar enlace'; }, 1500); };
    if (navigator.share) navigator.share({ title: 'Missing Archives', text: 'Unite a mi partida: ' + codigo, url }).catch(() => {});
    else if (navigator.clipboard) navigator.clipboard.writeText(url).then(ok, () => {});
  });
  window.addEventListener('pagehide', () => { if (peer) peer.destroy(); });

  // ---------- puente con Godot (autoload Multijugador) ----------
  window.MA_Red = {
    activo: () => conectado,
    info: () => JSON.stringify({ codigo, miId, anfitrion, jugadores: [...jugadores.values()] }),
    // datos: texto JSON · a: 0 = todos, o el número de un jugador
    enviar: (tipo, datos, a) => {
      if (!conectado) return false;
      let d = null;
      try { d = JSON.parse(datos); } catch (e) { return false; }
      a = Number(a) || 0;
      if (anfitrion) entregar(miId, a, String(tipo), d);
      else { const c = conexiones.get(1); if (!c || !c.open) return false; c.send({ t: 'msg', a, tipo: String(tipo), datos: d }); }
      return true;
    },
    recibir: () => { if (!cola.length) return '[]'; const s = JSON.stringify(cola); cola = []; return s; },
  };

  pintar();
})();
