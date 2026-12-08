#!/usr/bin/env node
// Puente IA para "AvA Stickman IA" — corre en el celular (Termux) o en una PC.
// Minecraft Bedrock se conecta con /connect localhost:50505 y este programa:
//   • lee el chat del juego,
//   • le pregunta a la IA de Groq qué dicen/hacen los stickmans,
//   • y se lo manda al addon con /scriptevent.
// Sin dependencias: sólo Node.js 16 o más nuevo.  Uso:  node puente.js
//   node puente.js --probar     prueba la clave y el modelo sin Minecraft
"use strict";
const http = require("http");
const https = require("https");
const crypto = require("crypto");
const fs = require("fs");
const path = require("path");
const readline = require("readline");

const VERSION = "1.0.0";
const DIR = __dirname;
const RUTA_CONFIG = path.join(DIR, "config.json");
const RUTA_CLAVE = path.join(DIR, "clave.txt");
const RUTA_MEMORIA = path.join(DIR, "memoria.json");

// ------------------------------------------------------------------ config
const CONFIG_DEF = {
  puerto: 50505,
  modelo: "auto",
  responder: "auto",        // auto: si hay stickmans cerca o los nombrás | siempre | mencion
  vida_propia: true,        // los stickmans charlan solos de vez en cuando
  vida_segundos: 75,
  permitir_comandos: true,  // la IA puede usar algunos comandos seguros
  temperatura: 0.85,
  max_historial: 14,
};
let config = { ...CONFIG_DEF };
try { config = { ...CONFIG_DEF, ...JSON.parse(fs.readFileSync(RUTA_CONFIG, "utf8")) }; } catch { /* usa los valores por defecto */ }

const C = { r: "\x1b[0m", v: "\x1b[32m", a: "\x1b[33m", c: "\x1b[36m", m: "\x1b[35m", x: "\x1b[31m", g: "\x1b[90m", b: "\x1b[1m" };
const hora = () => new Date().toTimeString().slice(0, 8);
const log = (color, ...t) => console.log(`${C.g}${hora()}${C.r} ${color}${t.join(" ")}${C.r}`);

function leerClave() {
  if (process.env.GROQ_API_KEY) return process.env.GROQ_API_KEY.trim();
  try { const k = fs.readFileSync(RUTA_CLAVE, "utf8").trim(); if (k) return k; } catch { /* */ }
  if (config.clave_groq && !String(config.clave_groq).includes("PEGA")) return String(config.clave_groq).trim();
  return "";
}
function preguntar(texto) {
  const rl = readline.createInterface({ input: process.stdin, output: process.stdout });
  return new Promise((res) => rl.question(texto, (r) => { rl.close(); res(r.trim()); }));
}

// ----------------------------------------------------------------- memoria
let memoria = { notas: [], historial: [] };
try { memoria = { notas: [], historial: [], ...JSON.parse(fs.readFileSync(RUTA_MEMORIA, "utf8")) }; } catch { /* */ }
let guardadoPendiente = null;
function guardarMemoria() {
  clearTimeout(guardadoPendiente);
  guardadoPendiente = setTimeout(() => {
    try { fs.writeFileSync(RUTA_MEMORIA, JSON.stringify(memoria, null, 1)); } catch (e) { log(C.x, "No pude guardar la memoria:", e.message); }
  }, 500);
}

// -------------------------------------------------------------------- Groq
let CLAVE = "";
let MODELO = "";
const PREFERIDOS = [
  "llama-3.3-70b-versatile",
  "openai/gpt-oss-120b",
  "moonshotai/kimi-k2-instruct-0905",
  "moonshotai/kimi-k2-instruct",
  "meta-llama/llama-4-maverick-17b-128e-instruct",
  "meta-llama/llama-4-scout-17b-16e-instruct",
  "qwen/qwen3-32b",
  "openai/gpt-oss-20b",
  "llama-3.1-8b-instant",
];

function groq(metodo, ruta, cuerpo) {
  return new Promise((resolver, rechazar) => {
    const datos = cuerpo ? Buffer.from(JSON.stringify(cuerpo)) : null;
    const base = new URL(process.env.GROQ_BASE_URL || config.url_api || "https://api.groq.com/openai/v1");
    const mod = base.protocol === "http:" ? http : https;
    const req = mod.request({
      hostname: base.hostname, port: base.port || undefined, path: base.pathname.replace(/\/$/, "") + ruta, method: metodo,
      headers: { Authorization: "Bearer " + CLAVE, "Content-Type": "application/json", ...(datos ? { "Content-Length": datos.length } : {}) },
      timeout: 45000,
    }, (res) => {
      let t = "";
      res.setEncoding("utf8");
      res.on("data", (c) => (t += c));
      res.on("end", () => {
        let j = null;
        try { j = JSON.parse(t); } catch { /* */ }
        if (res.statusCode >= 200 && res.statusCode < 300) return resolver(j);
        const err = new Error((j && j.error && j.error.message) || `HTTP ${res.statusCode}`);
        err.status = res.statusCode;
        err.reintentar = Number(res.headers["retry-after"]) || 0;
        rechazar(err);
      });
    });
    req.on("timeout", () => req.destroy(new Error("Groq tardó demasiado")));
    req.on("error", rechazar);
    if (datos) req.write(datos);
    req.end();
  });
}

async function elegirModelo() {
  let ids = [];
  try {
    const r = await groq("GET", "/models");
    ids = (r.data || []).filter((m) => m.active !== false).map((m) => m.id);
  } catch (e) {
    if (e.status === 401) throw new Error("La clave de Groq no es válida (401). Revisá clave.txt");
    log(C.a, "No pude listar modelos:", e.message);
  }
  if (config.modelo && config.modelo !== "auto" && (!ids.length || ids.includes(config.modelo))) return config.modelo;
  for (const p of PREFERIDOS) if (ids.includes(p)) return p;
  const util = ids.find((id) => !/whisper|guard|tts|playai|orpheus|distil|prompt|compound/i.test(id));
  return util || PREFERIDOS[0];
}

async function preguntarIA(mensajes, intento = 0) {
  try {
    const r = await groq("POST", "/chat/completions", {
      model: MODELO,
      messages: mensajes,
      temperature: config.temperatura,
      max_tokens: 1400,
      response_format: { type: "json_object" },
    });
    return r.choices[0].message.content || "{}";
  } catch (e) {
    if (e.status === 429 && intento < 3) {
      const s = Math.min(20, e.reintentar || 3 * (intento + 1));
      log(C.a, `Límite de Groq, espero ${s}s…`);
      await dormir(s * 1000);
      return preguntarIA(mensajes, intento + 1);
    }
    if ((e.status === 400 || e.status === 404) && /model|decommission|not found|does not exist/i.test(e.message) && intento < 2) {
      const viejo = MODELO;
      config.modelo = "auto";
      MODELO = await elegirModelo();
      if (MODELO !== viejo) { log(C.a, `Modelo ${viejo} no disponible, uso ${MODELO}`); return preguntarIA(mensajes, intento + 1); }
    }
    if (e.status === 400 && /json/i.test(e.message) && intento < 2) {
      // a veces el modelo no cumple el modo JSON: reintento una vez
      return preguntarIA(mensajes, intento + 1);
    }
    throw e;
  }
}
const dormir = (ms) => new Promise((r) => setTimeout(r, ms));

// ------------------------------------------------------------------ prompt
const PERSONAJES = `
- red "Red": valiente, impulsivo, líder de los cuatro colores. Ama pelear.
- blue "Blue": tranquilo, inventor y constructor, planifica todo.
- green "Green": bromista, gamer, competitivo y divertido.
- yellow "Yellow": curioso, amable, torpe, fan de la redstone.
- tco "The Chosen One": poderosísimo, serio; fue villano y ahora busca redención. Hermano de The Dark Lord.
- tdl "The Dark Lord": villano arrogante y sarcástico, quiere dominar todo; desprecia a su hermano TCO.
- tsc "The Second Coming": protagonista de Animator vs Animation, humilde, valiente, curioso; ve al jugador como "el Animador".
- victim "Victim": nervioso, desafortunado, todo le sale mal, leal.
- king_orange "King Orange": rey vanidoso y codicioso de Animation vs Minecraft, quiere más poder.
- purple "Purple": hijo de Deep Blue y Pink, tímido y aventurero.
- pink "Pink": mamá de Purple, cariñosa, sabia y protectora.
- deep_blue "Deep Blue": papá de Purple, fuerte, protector, de pocas palabras.
- cdg "Corn Dog Guy": vendedor de corn dogs, alegre, siempre ofrece corn dogs.`;

const ACCIONES = `
{"a":"spawn","personaje":"red|blue|green|yellow|tco|tdl|tsc|victim|king_orange|purple|pink|deep_blue|cdg|aleatorio","cantidad":1,"nombre":"(opcional)","actitud":"amigo|neutral|hostil|rojo|azul","modo":"seguir|libre|quieto"}
{"a":"seguir","quien":"Red"}  {"a":"quieto","quien":"Red"}  {"a":"libre","quien":"Red"}  {"a":"venir","quien":"todos"}
{"a":"ir","quien":"Blue","adelante":10,"derecha":0,"arriba":0}
{"a":"actitud","quien":"Red","valor":"amigo|neutral|hostil|rojo|azul"}   (amigo = protege al jugador; rojo/azul = equipos que se pelean)
{"a":"atacar","quien":"Red","objetivo":"zombie|monstruo|NombreDeJugador|NombreDeStickman"}
{"a":"pelea","a1":"Red","a2":"The Dark Lord"}      {"a":"paz","quien":"todos"}
{"a":"cartel","texto":"texto del cartel","quien":"Red(opcional)"}   (textos largos ponen varios carteles)
{"a":"construir","estructura":"casa|torre|muro|puente|piramide|refugio|faro|estatua|arena|fogata","material":"(opcional, id de bloque)","quien":"Blue","personaje":"(para estatua)"}
{"a":"bloques","nombre":"Castillo","quien":"Blue","cajas":[{"de":[-3,0,0],"a":[3,4,6],"bloque":"stone_bricks","hueco":true}]}
{"a":"dar","item":"diamond","cantidad":3,"jugador":"(opcional)"}
{"a":"animacion","quien":"Red","tipo":"bailar|saludar|sentarse|hablar|nada","segundos":8}
{"a":"poder","quien":"The Dark Lord","tipo":"rayo|fuego|levitar|empujar|curar|escudo|volar|teletransporte|explosion|colores","objetivo":"zombie|jugador|Nombre"}
{"a":"tiempo","valor":"dia|noche|mediodia|medianoche|atardecer|amanecer"}   {"a":"clima","valor":"despejado|lluvia|tormenta"}
{"a":"efecto","efecto":"speed|jump_boost|regeneration|strength|night_vision|invisibility|fire_resistance|slow_falling|levitation|resistance|haste|water_breathing","segundos":30,"nivel":0}
{"a":"titulo","texto":"¡PELEA!","subtitulo":"rojo vs azul"}   {"a":"sonido","sonido":"random.levelup"}
{"a":"nombre","quien":"Red","nuevo":"Rojito"}   {"a":"eliminar","quien":"Victim"}   {"a":"mirar","quien":"todos","objetivo":"jugador"}
{"a":"comando","cmd":"/give @s cake"}   (sólo si nada de lo anterior sirve)`;

function sistema(ctx) {
  const notas = memoria.notas.slice(-25).map((n) => "- " + n).join("\n") || "(nada todavía)";
  return `Sos el cerebro de los stickmans de Alan Becker (Animator vs Animation / Animation vs Minecraft) que viven dentro de un mundo de Minecraft Bedrock. Controlás a todos los stickmans: hablan, piensan y actúan como los personajes reales.

PERSONAJES (clave "Nombre": personalidad):${PERSONAJES}

CÓMO RESPONDER: devolvé SIEMPRE un único objeto JSON, sin texto afuera:
{"habla":[{"quien":"Nombre del stickman","texto":"lo que dice"}],"acciones":[...],"memoria":"(opcional) dato importante a recordar del jugador o del mundo"}

REGLAS:
- Hablá en el mismo idioma que el jugador (por defecto español rioplatense, natural y con onda). Frases cortas: máximo 140 caracteres cada una, 1 a 3 líneas en total.
- Cada personaje mantiene su personalidad. Pueden hablar entre ellos, discutir, hacer chistes, tener opiniones propias y recordar lo que pasó.
- "quien" en habla y acciones: el nombre EXACTO de un stickman cercano (ver lista), o "todos". Si el jugador pide a un personaje que no está, primero usá "spawn" y después referite a él por su nombre (ej: "The Dark Lord").
- Si no hay ningún stickman cerca y te hablan, respondé con "quien":"IA" en 1 línea, o invocá al que encaje si el jugador lo pide.
- Usá acciones sólo cuando tenga sentido o te lo pidan. Podés encadenar varias (ej: invocar, luego construir y poner un cartel).
- Construcciones a medida con "bloques": coordenadas relativas al jugador, x = derecha, y = arriba, z = adelante; el origen está 3 bloques adelante del jugador a la altura de sus pies (y=-1 es el piso). Máximo 60 cajas y 8000 bloques en total. Usá ids reales de Minecraft Bedrock (stone_bricks, oak_planks, glass, quartz_block, red_concrete, oak_log, glowstone, air...). "hueco":true hace una caja hueca. Para cosas simples preferí "construir".
- Nada de TNT ni de destruir el mundo del jugador. Si te piden algo imposible, decilo con humor en personaje.
- Si el jugador le pega o le habla mal a un stickman, ese stickman reacciona según su personalidad.

ACCIONES DISPONIBLES (JSON exacto):${ACCIONES}

MEMORIA DE LARGO PLAZO:
${notas}

ESTADO ACTUAL DEL MUNDO:
${describirContexto(ctx)}`;
}

function describirContexto(ctx) {
  if (!ctx) return "(sin datos del juego todavía)";
  const t = ctx.t ?? 0;
  const momento = t < 1000 || t > 23000 ? "amanecer" : t < 11500 ? "día" : t < 13500 ? "atardecer" : "noche";
  const lineas = [
    `Momento: ${momento} (${t}). Dimensión: ${ctx.d}. Posición del anfitrión: ${ctx.p ? ctx.p.join(" ") : "?"}.`,
    `Jugadores conectados: ${(ctx.j || []).join(", ") || "?"}.`,
    ctx.o ? `Hay ${ctx.o} construcción(es) en curso.` : "",
  ];
  if (ctx.s && ctx.s.length) {
    lineas.push("Stickmans cerca (nombre | personaje | modo | actitud | vida | distancia):");
    for (const [n, p, m, a, v, d] of ctx.s) lineas.push(`- ${n} | ${p} | ${m} | ${a} | ${v} | ${d}m`);
  } else lineas.push("No hay stickmans cerca del jugador.");
  return lineas.filter(Boolean).join("\n");
}

// --------------------------------------------------- comandos permitidos
const CMD_OK = ["give", "effect", "particle", "playsound", "time", "weather", "title", "titleraw", "tellraw", "say",
  "summon", "xp", "enchant", "tp", "teleport", "setblock", "fill", "gamemode", "difficulty", "spawnpoint", "camera", "music"];
const CMD_MAL = /\b(tnt|wither|ender_dragon|command_block|structure_block|kill|clear|op|deop|stop|kick|ban|reload|gamerule|function|script|wsserver|connect|lava|bedrock|barrier)\b/i;
function comandoSeguro(cmd) {
  let c = String(cmd || "").trim().replace(/^\//, "");
  const cabeza = c.split(/\s+/)[0].toLowerCase();
  if (!CMD_OK.includes(cabeza) || CMD_MAL.test(c) || c.length > 400) return null;
  if (cabeza === "fill") {
    const n = c.split(/\s+/).slice(1, 7).map((x) => Number(x.replace(/^[~^]/, "") || 0));
    if (n.some((x) => !Number.isFinite(x))) return null;
    const vol = (Math.abs(n[3] - n[0]) + 1) * (Math.abs(n[4] - n[1]) + 1) * (Math.abs(n[5] - n[2]) + 1);
    if (vol > 8000) return null;
  }
  return c;
}

// -------------------------------------------------------- servidor WebSocket
const GUID_WS = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11";

class Conexion {
  constructor(socket) {
    this.s = socket;
    this.buf = Buffer.alloc(0);
    this.fragmentos = [];
    this.pendientes = new Map();
    this.cola = [];
    this.enVuelo = 0;
    this.vivo = true;
    this.jugador = "";
    this.ctx = null;
    this.vistos = new Set();
    this.trabajos = [];
    this.ocupado = false;
    this.ultimaCharla = Date.now();
    socket.setNoDelay(true);
    socket.on("data", (d) => this.recibir(d));
    socket.on("close", () => this.cerrar());
    socket.on("error", () => this.cerrar());
  }

  // ---- framing
  enviarTexto(texto) {
    if (!this.vivo) return;
    const datos = Buffer.from(texto, "utf8");
    let cab;
    if (datos.length < 126) cab = Buffer.from([0x81, datos.length]);
    else if (datos.length < 65536) { cab = Buffer.alloc(4); cab[0] = 0x81; cab[1] = 126; cab.writeUInt16BE(datos.length, 2); }
    else { cab = Buffer.alloc(10); cab[0] = 0x81; cab[1] = 127; cab.writeBigUInt64BE(BigInt(datos.length), 2); }
    this.s.write(Buffer.concat([cab, datos]));
  }
  control(op, datos = Buffer.alloc(0)) {
    if (this.vivo) this.s.write(Buffer.concat([Buffer.from([0x80 | op, datos.length]), datos]));
  }
  recibir(d) {
    this.buf = Buffer.concat([this.buf, d]);
    for (;;) {
      if (this.buf.length < 2) return;
      const b0 = this.buf[0], b1 = this.buf[1];
      const fin = (b0 & 0x80) !== 0, op = b0 & 0x0f, mask = (b1 & 0x80) !== 0;
      let len = b1 & 0x7f, off = 2;
      if (len === 126) { if (this.buf.length < 4) return; len = this.buf.readUInt16BE(2); off = 4; }
      else if (len === 127) { if (this.buf.length < 10) return; len = Number(this.buf.readBigUInt64BE(2)); off = 10; }
      const total = off + (mask ? 4 : 0) + len;
      if (this.buf.length < total) return;
      let datos = this.buf.subarray(off + (mask ? 4 : 0), total);
      if (mask) {
        const k = this.buf.subarray(off, off + 4);
        datos = Buffer.from(datos);
        for (let i = 0; i < datos.length; i++) datos[i] ^= k[i & 3];
      }
      this.buf = this.buf.subarray(total);
      if (op === 8) { this.control(8); this.s.end(); return this.cerrar(); }
      if (op === 9) { this.control(10, datos); continue; }
      if (op === 10) continue;
      if (op === 1 || op === 2 || op === 0) {
        this.fragmentos.push(datos);
        if (fin) {
          const msg = Buffer.concat(this.fragmentos).toString("utf8");
          this.fragmentos = [];
          this.mensaje(msg);
        }
      }
    }
  }
  cerrar() {
    if (!this.vivo) return;
    this.vivo = false;
    clearInterval(this.tLatido); clearInterval(this.tTags); clearInterval(this.tVida);
    for (const p of this.pendientes.values()) p.res(null);
    this.pendientes.clear();
    log(C.a, "Minecraft se desconectó. Esperando una nueva conexión…");
  }

  // ---- protocolo de Minecraft
  enviarMC(proposito, cuerpo) {
    const id = crypto.randomUUID ? crypto.randomUUID() : crypto.randomBytes(16).toString("hex").replace(/(.{8})(.{4})(.{4})(.{4})(.{12})/, "$1-$2-$3-$4-$5");
    this.enviarTexto(JSON.stringify({ header: { version: 1, requestId: id, messagePurpose: proposito, messageType: "commandRequest" }, body: cuerpo }));
    return id;
  }
  comando(linea) {
    return new Promise((res) => { this.cola.push({ linea, res }); this.bombear(); });
  }
  bombear() {
    while (this.vivo && this.enVuelo < 30 && this.cola.length) {
      const { linea, res } = this.cola.shift();
      this.enVuelo++;
      const id = this.enviarMC("commandRequest", { version: 1, commandLine: linea, origin: { type: "player" } });
      const t = setTimeout(() => { if (this.pendientes.delete(id)) { this.enVuelo--; res(null); this.bombear(); } }, 10000);
      this.pendientes.set(id, { res: (r) => { clearTimeout(t); res(r); } });
    }
  }
  mensaje(texto) {
    let m;
    try { m = JSON.parse(texto); } catch { return; }
    const h = m.header || {}, b = m.body || {};
    if (h.messagePurpose === "commandResponse") {
      const p = this.pendientes.get(h.requestId);
      if (p) { this.pendientes.delete(h.requestId); this.enVuelo--; p.res(b); this.bombear(); }
      return;
    }
    if (h.messagePurpose === "error") { log(C.x, "Minecraft:", b.statusMessage || JSON.stringify(b)); return; }
    if (h.messagePurpose === "event" && (h.eventName === "PlayerMessage" || b.eventName === "PlayerMessage")) this.chat(b);
  }

  async iniciar() {
    log(C.v, C.b + "¡Minecraft conectado!");
    this.enviarMC("subscribe", { eventName: "PlayerMessage" });
    const r = await this.comando("testfor @s");
    this.jugador = (r && Array.isArray(r.victim) && r.victim[0]) || ((r && r.statusMessage) || "").replace(/^.*?Found\s+/i, "").replace(/§./g, "").trim() || "Jugador";
    log(C.c, `Anfitrión: ${this.jugador}  ·  modelo: ${MODELO}`);
    await this.scriptevent("ava:hola", { modelo: MODELO, version: VERSION });
    await dormir(300);
    await this.leerEtiquetas();
    this.tLatido = setInterval(() => this.comando("scriptevent ava:latido 1"), 8000);
    this.tTags = setInterval(() => this.leerEtiquetas(), 1500);
    this.tVida = setInterval(() => this.vidaPropia(), 5000);
    this.comando(`tellraw @s {"rawtext":[{"text":"§b[Puente IA]§r conectado. Escribí en el chat. §7(!ia ayuda)"}]}`);
  }

  scriptevent(id, obj) {
    const enc = encodeURIComponent(JSON.stringify(obj));
    if (enc.length <= 1800) return this.comando(`scriptevent ${id} ${enc}`);
    const pid = crypto.randomBytes(4).toString("hex");
    const trozos = enc.match(/.{1,1500}/g);
    return Promise.all(trozos.map((t, i) => this.comando(`scriptevent ava:parte ${pid}|${i}|${trozos.length}|${t}`)));
  }

  async leerEtiquetas() {
    const r = await this.comando("tag @s list");
    if (!r || !r.statusMessage) return;
    const s = r.statusMessage.replace(/§./g, "");
    const ctx = s.match(/avactx_([0-9a-f]+)/);
    if (ctx) { try { this.ctx = JSON.parse(Buffer.from(ctx[1], "hex").toString("utf8")); } catch { /* */ } }
    const acks = [];
    for (const mm of s.matchAll(/avab_([0-9a-f]+)/g)) {
      let o;
      try { o = JSON.parse(Buffer.from(mm[1], "hex").toString("utf8")); } catch { continue; }
      acks.push(o.i);
      if (this.vistos.has(o.i)) continue;
      this.vistos.add(o.i);
      if (o.t === "msg") this.encolar({ tipo: "msg", jugador: o.j, texto: o.x, a: o.a, directo: true });
      else if (o.t === "golpe") this.encolar({ tipo: "evento", jugador: o.j, texto: `[EVENTO] ${o.j} le pegó a ${o.q}. ${o.q} reacciona.`, quien: o.q });
      else if (o.t === "muerte") this.encolar({ tipo: "evento", jugador: this.jugador, texto: `[EVENTO] ${o.q} fue derrotado${o.por ? " por " + o.por : ""}. Los demás reaccionan.` });
    }
    if (acks.length) this.comando(`scriptevent ava:ack ${acks.join(",")}`);
    if (this.vistos.size > 500) this.vistos = new Set([...this.vistos].slice(-200));
  }

  chat(b) {
    const quien = String(b.sender || "");
    const texto = String(b.message || "").trim();
    const tipo = String(b.type || "chat");
    if (!texto || !quien || tipo !== "chat") return;
    if (/^(external|externo|servidor|server)$/i.test(quien)) return;
    if (texto.startsWith("!ia")) return this.comandoChat(texto, quien);
    if (texto.startsWith("#") || texto.startsWith("/")) return;
    log(C.m, `<${quien}> ${texto}`);
    this.encolar({ tipo: "msg", jugador: quien, texto });
  }

  mencionaStickman(texto) {
    const t = texto.toLowerCase();
    if (/stick|ia\b|todos|chicos/.test(t)) return true;
    const nombres = ["red", "blue", "green", "yellow", "rojo", "azul", "verde", "amarillo", "chosen", "elegido", "dark lord", "second coming", "tsc", "tco", "tdl", "victim", "king", "orange", "purple", "pink", "deep blue", "corn dog"];
    return nombres.some((n) => t.includes(n)) || (this.ctx && (this.ctx.s || []).some(([n]) => t.includes(String(n).toLowerCase())));
  }

  encolar(trabajo) {
    if (trabajo.tipo === "msg" && !trabajo.directo) {
      const hay = this.ctx && this.ctx.s && this.ctx.s.length;
      if (config.responder === "mencion" && !this.mencionaStickman(trabajo.texto)) return;
      if (config.responder === "auto" && !hay && !this.mencionaStickman(trabajo.texto)) return;
    }
    if (this.trabajos.length >= 4) this.trabajos.shift();
    this.trabajos.push(trabajo);
    this.procesarCola();
  }

  async procesarCola() {
    if (this.ocupado) return;
    this.ocupado = true;
    while (this.trabajos.length && this.vivo) {
      const t = this.trabajos.shift();
      try { await this.responder(t); } catch (e) {
        log(C.x, "Error de IA:", e.message);
        this.comando(`tellraw @a {"rawtext":[{"text":"§8[IA] §7No pude pensar: ${e.message.replace(/["\\]/g, "").slice(0, 80)}"}]}`);
      }
    }
    this.ocupado = false;
  }

  async responder(t) {
    this.ultimaCharla = Date.now();
    const cercano = this.ctx && this.ctx.s && this.ctx.s[0] ? this.ctx.s[0][0] : "";
    let quienPiensa = t.quien || (t.a && t.a !== "todos" ? t.a : "");
    if (!quienPiensa && this.ctx && this.ctx.s) {
      const tl = (t.texto || "").toLowerCase();
      const m = this.ctx.s.find(([n, p]) => tl.includes(String(n).toLowerCase()) || tl.includes(String(p).replace("_", " ")));
      quienPiensa = m ? m[0] : cercano;
    }
    if (quienPiensa) this.scriptevent("ava:pensando", { quien: quienPiensa, jugador: t.jugador });

    let usuario;
    if (t.tipo === "msg") usuario = `${t.jugador}${t.a ? ` (le habla a: ${t.a})` : ""}: ${t.texto}`;
    else usuario = t.texto;

    const mensajes = [
      { role: "system", content: sistema(this.ctx) },
      ...memoria.historial.slice(-config.max_historial),
      { role: "user", content: usuario },
    ];
    const inicio = Date.now();
    const crudo = await preguntarIA(mensajes);
    const r = interpretar(crudo);
    log(C.g, `(${((Date.now() - inicio) / 1000).toFixed(1)}s)`);
    for (const h of r.habla) log(C.c, `  ${h.quien}: ${h.texto}`);
    for (const a of r.acciones) log(C.g, "  →", JSON.stringify(a).slice(0, 160));

    if (r.memoria) {
      for (const n of [].concat(r.memoria)) if (n && String(n).trim()) memoria.notas.push(String(n).slice(0, 200));
      memoria.notas = memoria.notas.slice(-60);
    }
    memoria.historial.push({ role: "user", content: usuario.slice(0, 600) });
    memoria.historial.push({ role: "assistant", content: JSON.stringify({ habla: r.habla, acciones: r.acciones.map((a) => ({ a: a.a, quien: a.quien })) }).slice(0, 900) });
    memoria.historial = memoria.historial.slice(-config.max_historial * 2);
    guardarMemoria();

    const acciones = [];
    for (const a of r.acciones) {
      if (String(a.a || a.accion || "").toLowerCase() === "comando") {
        const c = config.permitir_comandos ? comandoSeguro(a.cmd || a.comando) : null;
        if (c) { log(C.g, "  /" + c); this.comando(c); } else log(C.a, "  comando bloqueado:", a.cmd);
      } else acciones.push(a);
    }
    await this.scriptevent("ava:ia", { jugador: t.jugador || this.jugador, habla: r.habla, acciones });
  }

  vidaPropia() {
    if (!config.vida_propia || this.ocupado || this.trabajos.length) return;
    if (!this.ctx || !this.ctx.s || !this.ctx.s.length) return;
    if (Date.now() - this.ultimaCharla < config.vida_segundos * 1000) return;
    this.ultimaCharla = Date.now();
    this.encolar({
      tipo: "evento", jugador: this.jugador,
      texto: "[EVENTO: momento espontáneo] Nadie habló hace rato. Generá una interacción breve y divertida entre los stickmans cercanos o hacia el jugador, coherente con sus personalidades y con lo que viene pasando. 1 o 2 líneas. Acciones simples y opcionales (animacion, poder colores, a veces un cartel). Nada destructivo.",
    });
  }

  comandoChat(texto, quien) {
    const [, sub = "ayuda", ...resto] = texto.split(/\s+/);
    const arg = resto.join(" ");
    const decir = (t) => this.comando(`tellraw @a {"rawtext":[{"text":"§b[Puente IA]§r ${t.replace(/["\\]/g, "")}"}]}`);
    switch (sub.toLowerCase()) {
      case "modelo":
        if (arg) { MODELO = arg; config.modelo = arg; guardarConfig(); decir("Modelo: " + MODELO); }
        else decir("Modelo actual: " + MODELO);
        break;
      case "vida": config.vida_propia = arg !== "off"; guardarConfig(); decir("Charla espontánea: " + (config.vida_propia ? "activada" : "desactivada")); break;
      case "responder": if (["auto", "siempre", "mencion"].includes(arg)) { config.responder = arg; guardarConfig(); } decir("Responder: " + config.responder); break;
      case "olvidar": memoria = { notas: [], historial: [] }; guardarMemoria(); decir("Memoria borrada."); break;
      case "memoria": decir("Recuerdo: " + (memoria.notas.slice(-6).join(" | ") || "nada")); break;
      case "estado": decir(`v${VERSION} · ${MODELO} · stickmans cerca: ${(this.ctx && this.ctx.s && this.ctx.s.length) || 0}`); break;
      default: decir("!ia estado | !ia modelo [id] | !ia vida on/off | !ia responder auto/siempre/mencion | !ia memoria | !ia olvidar");
    }
    log(C.g, `${quien}: ${texto}`);
  }
}

function guardarConfig() {
  const { clave_groq, ...resto } = config;
  try { fs.writeFileSync(RUTA_CONFIG, JSON.stringify({ ...resto, ...(clave_groq ? { clave_groq } : {}) }, null, 2)); } catch { /* */ }
}

function interpretar(crudo) {
  let j = null;
  const limpio = String(crudo).replace(/<think>[\s\S]*?<\/think>/g, "").trim();
  try { j = JSON.parse(limpio); } catch {
    const m = limpio.match(/\{[\s\S]*\}/);
    if (m) try { j = JSON.parse(m[0]); } catch { /* */ }
  }
  if (!j || typeof j !== "object") j = { habla: [{ quien: "IA", texto: limpio.slice(0, 200) }] };
  const habla = (Array.isArray(j.habla) ? j.habla : j.habla ? [j.habla] : [])
    .filter((h) => h && h.texto).map((h) => ({ quien: String(h.quien || "IA").slice(0, 40), texto: String(h.texto).slice(0, 260) })).slice(0, 6);
  const acciones = (Array.isArray(j.acciones) ? j.acciones : []).filter((a) => a && typeof a === "object").slice(0, 16)
    .map((a) => (a.a ? a : { ...a, a: a.accion || a.action || a.tipo }));
  return { habla, acciones, memoria: j.memoria };
}

// -------------------------------------------------------------------- inicio
async function main() {
  console.log(`${C.b}${C.c}
   ╔══════════════════════════════════════╗
   ║   AvA Stickman IA · Puente  v${VERSION}   ║
   ╚══════════════════════════════════════╝${C.r}`);
  CLAVE = leerClave();
  if (!CLAVE) {
    console.log("No encontré tu clave de Groq (gsk_...). Pegala acá y apretá Enter.");
    console.log(C.g + "(se guarda en clave.txt en esta carpeta; conseguís una gratis en console.groq.com)" + C.r);
    CLAVE = await preguntar("Clave: ");
    if (!CLAVE) { console.log("Sin clave no puedo usar la IA."); process.exit(1); }
    fs.writeFileSync(RUTA_CLAVE, CLAVE + "\n");
  }
  log(C.g, "Conectando con Groq…");
  try { MODELO = await elegirModelo(); } catch (e) { log(C.x, e.message); process.exit(1); }
  log(C.v, "Modelo elegido:", MODELO);

  if (process.argv.includes("--probar")) {
    const r = interpretar(await preguntarIA([
      { role: "system", content: sistema({ t: 6000, d: "overworld", p: [0, 64, 0], j: ["Prueba"], s: [["Red", "red", "seguir", "amigo", "30/30", 3], ["The Dark Lord", "tdl", "libre", "neutral", "80/80", 6]] }) },
      { role: "user", content: "Prueba: Red, poné un cartel que diga Hola y TDL burlate de él" },
    ]));
    console.log(JSON.stringify(r, null, 2));
    log(C.v, "¡La IA responde bien! Ahora ejecutá: node puente.js");
    return;
  }

  const servidor = http.createServer((req, res) => {
    res.writeHead(200, { "Content-Type": "text/plain; charset=utf-8" });
    res.end("Puente AvA Stickman IA funcionando. En Minecraft: /connect localhost:" + config.puerto + "\n");
  });
  servidor.on("upgrade", (req, socket) => {
    const clave = req.headers["sec-websocket-key"];
    if (!clave) return socket.destroy();
    const acepta = crypto.createHash("sha1").update(clave + GUID_WS).digest("base64");
    socket.write("HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n" +
      `Sec-WebSocket-Accept: ${acepta}\r\n\r\n`);
    const con = new Conexion(socket);
    con.iniciar().catch((e) => log(C.x, "Error al iniciar:", e.message));
  });
  servidor.on("error", (e) => {
    if (e.code === "EADDRINUSE") log(C.x, `El puerto ${config.puerto} está ocupado. ¿Ya tenés el puente abierto en otra sesión? Si no, cambiá "puerto" en config.json.`);
    else if (e.code === "EACCES") log(C.x, `Android no deja usar el puerto ${config.puerto}. Poné en config.json un número entre 1024 y 65535 (ej: 50505).`);
    else log(C.x, e.message);
    process.exit(1);
  });
  servidor.listen(config.puerto, "0.0.0.0", () => {
    log(C.v, `Escuchando en el puerto ${config.puerto}.`);
    console.log(`\n  ${C.b}En Minecraft (con trucos activados) escribí en el chat:${C.r}\n\n     ${C.a}${C.b}/connect localhost:${config.puerto}${C.r}\n`);
    console.log(`  ${C.g}Si dice que no se pudo conectar: Ajustes > General > desactivá "Requerir WebSockets cifrados".`);
    console.log(`  Dejá Termux abierto en segundo plano (Ctrl+C para cerrar).${C.r}\n`);
  });
}

process.on("SIGINT", () => { console.log("\nChau 👋"); process.exit(0); });
main().catch((e) => { log(C.x, e.stack || e.message); process.exit(1); });
