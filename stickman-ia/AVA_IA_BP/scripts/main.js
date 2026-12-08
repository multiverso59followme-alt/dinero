// AvA Stickman IA — complemento del addon "Alan Becker Stick Figures".
// Stickmans de Animator vs Animation con cerebro: IA real (Groq, vía el puente
// del celular) o bot local cuando no hay puente. Carteles, construcciones,
// poderes, batallas, órdenes y charla.
import { world, system, ItemStack, BlockPermutation } from "@minecraft/server";
import { ActionFormData, ModalFormData, MessageFormData } from "@minecraft/server-ui";

const TIPO = "ava:stickman";
const TABLETA = "ava:tableta";
const VERSION = "1.0.0";

// ---------------------------------------------------------------- personajes
// El orden coincide con minecraft:variant del pack (no cambiarlo).
const PJ = [
  { k: "red", n: "Red", c: "§c", conc: "red_concrete", alias: ["rojo", "roja"],
    si: ["¡Dale, vamos!", "¡Hecho! Nadie me gana.", "¡A la orden, jefe!"],
    hola: ["¡Hola! Soy Red, el más valiente de los cuatro.", "¡Ey! ¿Armamos algo épico?"],
    frases: ["¿Alguien vio a Blue? Siempre se pierde.", "Tengo ganas de pelear con algo.", "Este mundo cuadrado es rarísimo... ¡me encanta!", "Si aparece un creeper, lo saco volando."],
    pres: "Soy Red. Impulsivo, valiente y el primero en saltar a la acción." },
  { k: "blue", n: "Blue", c: "§b", conc: "light_blue_concrete", alias: ["azul"],
    si: ["Ok, lo calculo y lo hago.", "Entendido. Dame un segundo.", "Tranqui, yo me encargo."],
    hola: ["Hola. Soy Blue. ¿Construimos algo?", "Buenas. Estaba pensando en un invento nuevo."],
    frases: ["Con un poco de redstone podríamos hacer una puerta automática.", "Red no planifica nada, por eso lo planifico yo.", "Me gustan los bloques: todo encaja."],
    pres: "Soy Blue. Tranquilo, inventor, me encanta construir y planificar." },
  { k: "green", n: "Green", c: "§a", conc: "lime_concrete", alias: ["verde"],
    si: ["¡Jaja, dale!", "¡Eso va a estar buenísimo!", "¡Ya voy, ya voy!"],
    hola: ["¡Holaaa! Soy Green. ¿Jugamos?", "¡Ey! ¿Querés escuchar un chiste?"],
    frases: ["Le escondí la espada a Red, no le digas.", "¿Y si hacemos una carrera?", "Me aburro... ¿alguien juega a algo?"],
    pres: "Soy Green, el bromista del grupo. Gamer y fan de las carreras." },
  { k: "yellow", n: "Yellow", c: "§e", conc: "yellow_concrete", alias: ["amarillo"],
    si: ["¡Sí! ¡Lo intento!", "Uy, ok... ¡espero no romper nada!", "¡Voy!"],
    hola: ["¡Hola! Soy Yellow. ¡Qué lindo verte!", "Hola, ¿sabías que la redstone es como electricidad?"],
    frases: ["Uy, creo que rompí algo...", "¿Qué hace este botón?", "Me gusta este lugar."],
    pres: "Soy Yellow. Curioso, amable y un poquito torpe. ¡Amo la redstone!" },
  { k: "tco", n: "The Chosen One", c: "§8", conc: "black_concrete", alias: ["chosen one", "chosen", "el elegido", "elegido", "tco"],
    si: ["...Hecho.", "Como quieras.", "No me molesta ayudar."],
    hola: ["...Hola. Soy The Chosen One.", "Hmm. No esperaba visitas."],
    frases: ["Antes era el villano. Ahora intento ser mejor.", "Mi hermano... The Dark Lord... no confíes en él.", "El poder no lo es todo."],
    pres: "Soy The Chosen One. Poderoso, serio. Fui villano, ahora busco redención." },
  { k: "tdl", n: "The Dark Lord", c: "§4", conc: "red_concrete", alias: ["dark lord", "señor oscuro", "senor oscuro", "tdl"],
    si: ["Hmph. Lo haré... por ahora.", "Considerate afortunado.", "Bien. Pero me debés una."],
    hola: ["¿Un mortal? Qué aburrido.", "Soy The Dark Lord. Arrodillate... es broma. O no."],
    frases: ["Este mundo será mío.", "Mi hermano se cree el héroe. Ridículo.", "Los bloques tiemblan ante mí."],
    pres: "Soy The Dark Lord. Arrogante, sarcástico y destinado a gobernar todo." },
  { k: "tsc", n: "The Second Coming", c: "§6", conc: "orange_concrete", alias: ["second coming", "tsc", "el segundo", "naranja"],
    si: ["¡Claro! Lo hago.", "¡Vamos!", "Ok, ¡a la obra!"],
    hola: ["¡Hola! Soy The Second Coming. ¿Vos sos el Animador?", "¡Hey! ¿Qué hacemos hoy?"],
    frases: ["La computadora del Animador es enorme... este mundo también.", "Me gusta ayudar a mis amigos.", "¿Viste lo que puedo hacer con las flechas del cursor? ¡Acá no hay!"],
    pres: "Soy The Second Coming. Nací en el escritorio del Animador. Curioso y valiente." },
  { k: "victim", n: "Victim", c: "§7", conc: "gray_concrete", alias: ["victima"],
    si: ["Ay... bueno, lo intento.", "¿Seguro? Ok...", "Esto va a salir mal, pero dale."],
    hola: ["H-hola... soy Victim. ¿No me vas a borrar, no?", "Hola... ¿es seguro acá?"],
    frases: ["Todo me sale mal...", "Creo que me persigue la mala suerte.", "Si algo explota, seguro me pega a mí."],
    pres: "Soy Victim. Nervioso, desafortunado... pero muy leal." },
  { k: "king_orange", n: "King Orange", c: "§6", conc: "orange_concrete", alias: ["rey naranja", "rey", "king"],
    si: ["Un rey no recibe órdenes... pero lo haré.", "Bien, súbdito.", "Que conste que es por mi reino."],
    hola: ["¡Inclinate ante King Orange!", "Saludos, plebeyo."],
    frases: ["Todo este mundo debería ser mi reino.", "Necesito más poder... y una corona más grande.", "¿Dónde están mis súbditos?"],
    pres: "Soy King Orange. Rey, vanidoso y con hambre de poder." },
  { k: "purple", n: "Purple", c: "§5", conc: "purple_concrete", alias: ["violeta", "morado"],
    si: ["¡Ok!", "¡Bueno!", "Vamos, ¡aventura!"],
    hola: ["Hola... soy Purple.", "¡Hola! ¿Explorás conmigo?"],
    frases: ["Mamá Pink dice que no me aleje mucho.", "Quiero ser fuerte como papá Deep Blue.", "¿Qué habrá detrás de esa montaña?"],
    pres: "Soy Purple, hijo de Deep Blue y Pink. Tímido pero aventurero." },
  { k: "pink", n: "Pink", c: "§d", conc: "pink_concrete", alias: ["rosa", "rosado"],
    si: ["Claro, tesoro.", "Con gusto.", "Lo hago, pero con cuidado."],
    hola: ["Hola, querido. Soy Pink.", "¡Hola! ¿Comiste algo hoy?"],
    frases: ["¿Alguien vio a Purple?", "Hay que cuidarse entre todos.", "Qué lindo día para un picnic."],
    pres: "Soy Pink, mamá de Purple. Cariñosa, sabia y protectora." },
  { k: "deep_blue", n: "Deep Blue", c: "§9", conc: "blue_concrete", alias: ["azul oscuro", "deep"],
    si: ["Hecho.", "Entendido.", "Yo me ocupo."],
    hola: ["Hola. Deep Blue.", "..."],
    frases: ["Protejo a mi familia.", "Pocas palabras, muchos hechos.", "Purple, no te alejes."],
    pres: "Soy Deep Blue, papá de Purple. Fuerte y de pocas palabras." },
  { k: "cdg", n: "Corn Dog Guy", c: "§g", conc: "brown_concrete", alias: ["corn dog", "panchero", "cdg"],
    si: ["¡Sale con mostaza!", "¡Claro que sí, cliente!", "¡Ya mismo!"],
    hola: ["¡Corn dogs! ¡Corn dogs calentitos!", "¡Hola! ¿Querés un corn dog?"],
    frases: ["¡Corn dogs! ¡Dos por uno!", "Nada como un corn dog después de una pelea.", "¿Sabías que los corn dogs curan la tristeza?"],
    pres: "¡Soy Corn Dog Guy! Vendo los mejores corn dogs de toda la línea de tiempo." },
];
const PJ_CLAVE = {};
PJ.forEach((p, i) => { p.i = i; PJ_CLAVE[p.k] = p; });

const CHISTES = [
  "¿Por qué el creeper no tiene amigos? Porque cuando se emociona, explota.",
  "¿Qué le dijo un bloque de tierra a otro? Nada, la tierra no habla. Yo sí.",
  "El Animador me dibujó sin orejas y aun así escucho todo.",
  "Fui a comprar pan y volví con 64 bloques de piedra. Pasa.",
  "¿Cómo se llama un esqueleto que no trabaja? Hueso-vago.",
];

const MOBS_ES = {
  zombi: "zombie", zombie: "zombie", zombies: "zombie", esqueleto: "skeleton", esqueletos: "skeleton",
  arana: "spider", aranas: "spider", creeper: "creeper", creepers: "creeper", enderman: "enderman",
  vaca: "cow", cerdo: "pig", chancho: "pig", oveja: "sheep", gallina: "chicken", aldeano: "villager_v2",
  bruja: "witch", slime: "slime", lobo: "wolf", golem: "iron_golem", phantom: "phantom",
  ahogado: "drowned", pillager: "pillager", saqueador: "pillager", blaze: "blaze", piglin: "piglin",
};

const ALIAS_BLOQUES = {
  piedra: "stone", roca: "cobblestone", adoquin: "cobblestone", madera: "oak_planks", tablas: "oak_planks",
  tronco: "oak_log", vidrio: "glass", cristal: "glass", ladrillo: "bricks", ladrillos: "bricks",
  tierra: "dirt", pasto: "grass_block", cesped: "grass_block", arena: "sand", arenisca: "sandstone",
  oro: "gold_block", diamante: "diamond_block", hierro: "iron_block", esmeralda: "emerald_block",
  lana: "white_wool", obsidiana: "obsidian", cuarzo: "quartz_block", aire: "air", agua: "water",
  hielo: "ice", nieve: "snow", luz: "glowstone", piedra_luminosa: "glowstone", hoja: "oak_leaves",
  hojas: "oak_leaves", piedra_labrada: "stone_bricks", ladrillos_de_piedra: "stone_bricks",
  hormigon: "white_concrete", concreto: "white_concrete", antorcha: "torch", valla: "oak_fence",
};
const BLOQUES_PROHIBIDOS = ["tnt", "lava", "flowing_lava", "fire", "soul_fire", "command_block",
  "chain_command_block", "repeating_command_block", "structure_block", "jigsaw", "bedrock", "barrier",
  "end_portal", "end_gateway", "portal", "respawn_anchor", "allow", "deny", "border_block"];
const RESPALDO_BLOQUES = {
  stone_bricks: "stonebrick", oak_planks: "planks", spruce_planks: "planks", oak_fence: "fence",
  smooth_stone: "stone", oak_log: "log", white_wool: "wool",
};
const ITEMS_PROHIBIDOS = ["command_block", "chain_command_block", "repeating_command_block",
  "structure_block", "jigsaw", "barrier", "bedrock", "border_block", "allow", "deny", "light_block"];

// ------------------------------------------------------------------ utilidades
const esperar = (t) => new Promise((r) => system.runTimeout(r, Math.max(1, t | 0)));
const azar = (a) => a[Math.floor(Math.random() * a.length)];
const limitar = (v, a, b) => Math.max(a, Math.min(b, v));
const num = (v, def = 0) => (Number.isFinite(Number(v)) ? Number(v) : def);

function valido(e) {
  try {
    if (!e) return false;
    return typeof e.isValid === "function" ? e.isValid() : !!e.isValid;
  } catch { return false; }
}
function norm(s) {
  s = String(s ?? "").toLowerCase().replace(/§./g, "");
  try { s = s.normalize("NFD").replace(/[̀-ͯ]/g, ""); } catch {
    s = s.replace(/[áà]/g, "a").replace(/[éè]/g, "e").replace(/[íì]/g, "i").replace(/[óò]/g, "o").replace(/[úùü]/g, "u");
  }
  return s.replace(/ñ/g, "n").replace(/\s+/g, " ").trim();
}
function dist(a, b) {
  const dx = a.x - b.x, dy = a.y - b.y, dz = a.z - b.z;
  return Math.sqrt(dx * dx + dy * dy + dz * dz);
}
function envolver(texto, ancho = 28, maxLineas = 4) {
  const palabras = String(texto).replace(/\s+/g, " ").trim().split(" ");
  const lineas = [];
  let l = "";
  for (let p of palabras) {
    while (p.length > ancho) { if (l) { lineas.push(l); l = ""; } lineas.push(p.slice(0, ancho)); p = p.slice(ancho); }
    if (!l) l = p;
    else if ((l + " " + p).length <= ancho) l += " " + p;
    else { lineas.push(l); l = p; }
  }
  if (l) lineas.push(l);
  if (maxLineas && lineas.length > maxLineas) {
    const r = lineas.slice(0, maxLineas);
    r[maxLineas - 1] = r[maxLineas - 1].slice(0, ancho - 1) + "…";
    return r;
  }
  return lineas;
}
// UTF-8 → hex (para mandar datos al puente por etiquetas)
function aHex(s) {
  const u = encodeURIComponent(s);
  let out = "";
  for (let i = 0; i < u.length; i++) {
    if (u[i] === "%") { out += u.substr(i + 1, 2).toLowerCase(); i += 2; }
    else out += u.charCodeAt(i).toString(16).padStart(2, "0");
  }
  return out;
}
function log(...a) { console.warn("[AvA IA]", ...a); }

// ------------------------------------------------------------------- ajustes
const AJ_DEF = { natural: true, charla: true, burbujas: true };
let ajustes = { ...AJ_DEF };
function cargarAjustes() {
  try { ajustes = { ...AJ_DEF, ...JSON.parse(world.getDynamicProperty("ava:ajustes") ?? "{}") }; } catch { ajustes = { ...AJ_DEF }; }
}
function guardarAjustes() { world.setDynamicProperty("ava:ajustes", JSON.stringify(ajustes)); }

// ------------------------------------------------------------------ jugadores
let hostId = null;           // jugador que tiene el puente conectado
let ultimoLatido = 0;        // Date.now() del último latido del puente
let infoPuente = { modelo: "?", version: "?" };
const puenteActivo = () => Date.now() - ultimoLatido < 25000;

const jugadores = () => world.getAllPlayers();
const host = () => (hostId ? jugadores().find((p) => p.id === hostId) : undefined);
function jugadorPorNombre(n) { const t = norm(n); return t ? jugadores().find((p) => norm(p.name) === t) : undefined; }
function jugadorRef(nombre) { return jugadorPorNombre(nombre) || host() || jugadores()[0]; }

// ------------------------------------------------------------------ stickmans
function stickmansCerca(ref, r = 64) {
  try { return ref.dimension.getEntities({ type: TIPO, location: ref.location, maxDistance: r }); } catch { return []; }
}
function todosStickmans() {
  const m = new Map();
  for (const p of jugadores()) for (const e of stickmansCerca(p, 128)) m.set(e.id, e);
  return [...m.values()];
}
function pjDe(e) {
  try {
    const k = e.getDynamicProperty("ava:pj");
    if (k && PJ_CLAVE[k]) return PJ_CLAVE[k];
    return PJ[e.getComponent("minecraft:variant")?.value ?? 0] ?? PJ[0];
  } catch { return PJ[0]; }
}
function nombreDe(e) {
  try { return e.getDynamicProperty("ava:nombre") || pjDe(e).n; } catch { return "Stickman"; }
}
function etiqueta(e) { return pjDe(e).c + nombreDe(e); }
function modoDe(e) { try { return e.getDynamicProperty("ava:modo") || "libre"; } catch { return "libre"; } }
function actDe(e) { try { return e.getDynamicProperty("ava:act") || "neutral"; } catch { return "neutral"; } }
function vidaDe(e) {
  try { const h = e.getComponent("minecraft:health"); return `${Math.round(h.currentValue)}/${Math.round(h.effectiveMax)}`; } catch { return "?"; }
}
function masCercano(lista, ref) {
  if (!lista.length) return undefined;
  if (!ref) return lista[0];
  return lista.slice().sort((a, b) => dist(a.location, ref.location) - dist(b.location, ref.location))[0];
}
function pjPorTexto(t) {
  const q = norm(t);
  if (!q) return undefined;
  return PJ.find((p) => p.k === q || norm(p.n) === q || p.alias.some((a) => norm(a) === q));
}
function pjEnFrase(t) {
  const q = " " + norm(t).replace(/[^a-z0-9 ]/g, " ") + " ";
  return PJ.find((p) => [p.k, p.n, ...p.alias].some((a) => q.includes(" " + norm(a) + " ")));
}
// Devuelve stickmans que coinciden con "quien" (nombre, personaje, "todos"...)
function resolver(quien, ref, todosLosDelPersonaje = true) {
  const lista = ref ? stickmansCerca(ref, 96) : todosStickmans();
  const ordenar = (l) => (ref ? l.sort((a, b) => dist(a.location, ref.location) - dist(b.location, ref.location)) : l);
  const q = norm(quien);
  if (!q || ["cercano", "el mas cercano", "alguno", "nearest", "uno"].includes(q)) return ordenar(lista).slice(0, 1);
  if (["todos", "all", "todo", "everyone", "cualquiera", "ellos"].includes(q)) return ordenar(lista).slice(0, 30);
  let r = lista.filter((e) => norm(nombreDe(e)) === q);
  if (!r.length) {
    const p = pjPorTexto(q);
    if (p) r = lista.filter((e) => pjDe(e).k === p.k);
  }
  if (!r.length) r = lista.filter((e) => { const n = norm(nombreDe(e)); return n && (n.includes(q) || q.includes(n)); });
  r = ordenar(r);
  return todosLosDelPersonaje ? r : r.slice(0, 1);
}

// --------------------------------------------------------- animación y habla
const tokAnim = new Map();
function ponerAnim(e, n, ticks = 0) {
  if (!valido(e)) return;
  try { e.setProperty("ava:anim", n); } catch { return; }
  const tok = (tokAnim.get(e.id) ?? 0) + 1;
  tokAnim.set(e.id, tok);
  if (ticks > 0) system.runTimeout(() => {
    if (valido(e) && tokAnim.get(e.id) === tok) try { e.setProperty("ava:anim", 0); } catch { /* */ }
  }, ticks);
}
function animDe(e) { try { return e.getProperty("ava:anim") ?? 0; } catch { return 0; } }

const tokHabla = new Map();
function decir(e, texto) {
  texto = String(texto ?? "").replace(/\s+/g, " ").trim().slice(0, 260);
  if (!texto) return;
  if (!valido(e)) return;
  const p = pjDe(e), base = nombreDe(e);
  world.sendMessage(`§7[${p.c}${base}§7]§r ${texto}`);
  const dur = limitar(50 + texto.length * 2, 70, 240);
  if (ajustes.burbujas) {
    const tok = (tokHabla.get(e.id) ?? 0) + 1;
    tokHabla.set(e.id, tok);
    try { e.nameTag = `${p.c}${base}\n§f${envolver(texto, 26, 4).join("\n")}`; } catch { /* */ }
    system.runTimeout(() => {
      if (valido(e) && tokHabla.get(e.id) === tok) try { e.nameTag = etiqueta(e); } catch { /* */ }
    }, dur);
  }
  if (animDe(e) === 0) ponerAnim(e, 4, dur);
  try {
    for (const j of jugadores()) if (j.dimension.id === e.dimension.id && dist(j.location, e.location) < 24)
      j.playSound("random.pop", { location: e.location, volume: 0.4, pitch: 1.4 + Math.random() * 0.4 });
  } catch { /* */ }
}
function mensajeSistema(t) { world.sendMessage(`§8[§bIA§8]§7 ${t}`); }
function hablarLinea(h, ref) {
  if (!h || !h.texto) return;
  const quien = String(h.quien ?? "");
  const es = resolver(quien, ref, false);
  if (es.length && quien) return decir(es[0], h.texto);
  const p = pjPorTexto(quien);
  const n = quien || "IA";
  world.sendMessage(`§7[${p ? p.c : "§b"}${n}§7]§r ${String(h.texto).slice(0, 260)}`);
}

// ------------------------------------------------------------------ invocar
function frente(p, distancia = 3) {
  const v = p.getViewDirection();
  const l = Math.hypot(v.x, v.z) || 1;
  return { x: p.location.x + (v.x / l) * distancia, y: p.location.y + 0.2, z: p.location.z + (v.z / l) * distancia };
}
function aplicarModo(e, modo) {
  if (!["seguir", "libre", "quieto"].includes(modo)) return;
  try { e.triggerEvent("ava:m_" + modo); e.setDynamicProperty("ava:modo", modo); } catch { /* */ }
}
function aplicarAct(e, act) {
  if (!["amigo", "neutral", "hostil", "rojo", "azul"].includes(act)) return;
  try {
    e.triggerEvent("ava:a_" + act);
    e.setDynamicProperty("ava:act", act);
    if (act === "amigo") e.addTag("ava_amigo"); else e.removeTag("ava_amigo");
  } catch { /* */ }
}
function domar(e, p) {
  if (!p) return;
  try { e.setDynamicProperty("ava:dueno", p.name); } catch { /* */ }
  try { e.getComponent("minecraft:tameable")?.tame(p); } catch { /* sin API: el script lo sigue igual */ }
  try { e.triggerEvent("ava:domado"); } catch { /* */ }
}
function invocar(clave, ref, opc = {}) {
  let p = clave === "aleatorio" || !clave ? azar(PJ) : (PJ_CLAVE[clave] || pjPorTexto(clave) || pjEnFrase(clave));
  if (!p) p = azar(PJ);
  const loc = opc.loc ?? frente(ref, 3 + Math.random() * 1.5);
  let e;
  try { e = ref.dimension.spawnEntity(TIPO, loc); } catch (err) { log("spawn", err); return undefined; }
  try {
    e.setDynamicProperty("ava:propio", true);
    e.setDynamicProperty("ava:pj", p.k);
    if (opc.nombre) e.setDynamicProperty("ava:nombre", String(opc.nombre).slice(0, 24));
    e.triggerEvent("ava:c_" + p.k);
    aplicarAct(e, opc.act ?? "amigo");
    if (opc.domar !== false) domar(e, ref);
    aplicarModo(e, opc.modo ?? "seguir");
    e.nameTag = etiqueta(e);
    e.dimension.spawnParticle("minecraft:knockback_roar_particle", { x: loc.x, y: loc.y + 1, z: loc.z });
  } catch (err) { log("config spawn", err); }
  return e;
}

// ----------------------------------------------------------------- objetivos
function buscarObjetivo(texto, ref, desde) {
  const base = desde && valido(desde) ? desde : ref;
  const q = norm(texto);
  if (!q || ["jugador", "yo", "mi", "me", "player", "a mi"].includes(q)) return ref;
  const pl = jugadorPorNombre(q);
  if (pl) return pl;
  const s = resolver(q, ref, true).filter((x) => !desde || x.id !== desde.id);
  if (s.length) return s[0];
  try {
    if (["monstruo", "monstruos", "hostil", "enemigo", "enemigos", "cercano", "mob", "mobs", "bicho"].includes(q)) {
      const es = base.dimension.getEntities({ families: ["monster"], location: base.location, maxDistance: 40, closest: 2 });
      return es.find((x) => !desde || x.id !== desde.id);
    }
    let id = MOBS_ES[q.replace(/ /g, "_")] ?? q.replace(/ /g, "_");
    if (!id.includes(":")) id = "minecraft:" + id;
    const es = base.dimension.getEntities({ type: id, location: base.location, maxDistance: 48, closest: 1 });
    if (es.length) return es[0];
  } catch { /* */ }
  return undefined;
}
// Hace que "e" persiga a "objetivo" (truco: el objetivo lo "golpea" y hurt_by_target reacciona).
function provocar(e, objetivo) {
  if (!valido(e) || !valido(objetivo) || e.id === objetivo.id) return;
  try {
    e.applyDamage(1, { cause: "entityAttack", damagingEntity: objetivo });
    const h = e.getComponent("minecraft:health");
    if (h) h.setCurrentValue(Math.min(h.effectiveMax, h.currentValue + 1));
  } catch (err) { log("provocar", err); }
}

// --------------------------------------------------------------- bloques
const cachePerm = new Map();
function idBloque(b) {
  let id = norm(b ?? "stone").replace(/ /g, "_");
  id = ALIAS_BLOQUES[id] ?? id;
  if (id.startsWith("minecraft:")) id = id.slice(10);
  if (BLOQUES_PROHIBIDOS.includes(id)) id = "stone";
  return id;
}
function permDe(b) {
  const id = idBloque(b);
  if (cachePerm.has(id)) return cachePerm.get(id);
  let perm;
  for (const intento of [id, RESPALDO_BLOQUES[id], id.endsWith("_concrete") ? "concrete" : null, "stone"]) {
    if (!intento) continue;
    try { perm = BlockPermutation.resolve("minecraft:" + intento); break; } catch { /* probar el siguiente */ }
  }
  cachePerm.set(id, perm);
  return perm;
}
// Sistema de coordenadas local del jugador: x = derecha, y = arriba, z = adelante.
function marco(p, adelante = 3) {
  const v = p.getViewDirection();
  const f = Math.abs(v.x) > Math.abs(v.z) ? { x: Math.sign(v.x), z: 0 } : { x: 0, z: Math.sign(v.z) || 1 };
  const r = { x: -f.z, z: f.x };
  const o = { x: Math.floor(p.location.x) + f.x * adelante, y: Math.floor(p.location.y), z: Math.floor(p.location.z) + f.z * adelante };
  return { o, f, r, a: (dx, dy, dz) => ({ x: o.x + r.x * dx + f.x * dz, y: o.y + dy, z: o.z + r.z * dx + f.z * dz }) };
}

const obras = [];
function caja(ops, x1, y1, z1, x2, y2, z2, b, hueco = false) {
  const [ax, bx] = [Math.min(x1, x2), Math.max(x1, x2)];
  const [ay, by] = [Math.min(y1, y2), Math.max(y1, y2)];
  const [az, bz] = [Math.min(z1, z2), Math.max(z1, z2)];
  for (let y = ay; y <= by; y++) for (let x = ax; x <= bx; x++) for (let z = az; z <= bz; z++) {
    if (hueco && x > ax && x < bx && z > az && z < bz && y > ay && y < by) continue;
    ops.push([x, y, z, b]);
  }
}
function paredes(ops, x1, z1, x2, z2, y1, y2, b) {
  for (let y = y1; y <= y2; y++) for (let x = x1; x <= x2; x++) for (let z = z1; z <= z2; z++)
    if (x === x1 || x === x2 || z === z1 || z === z2) ops.push([x, y, z, b]);
}

const ESTRUCTURAS = {
  casa(m = "oak_planks") {
    const o = [];
    caja(o, -3, -1, 0, 3, -1, 6, "cobblestone");
    caja(o, -3, 0, 0, 3, 3, 6, "air");
    paredes(o, -3, 0, 3, 6, 0, 3, m);
    for (const [x, z] of [[-3, 0], [3, 0], [-3, 6], [3, 6]]) caja(o, x, 0, z, x, 3, z, "oak_log");
    o.push([0, 0, 0, "air"], [0, 1, 0, "air"]);
    for (const [x, y, z] of [[-3, 1, 2], [-3, 1, 4], [3, 1, 2], [3, 1, 4], [-1, 1, 6], [1, 1, 6], [-2, 1, 0], [2, 1, 0]]) o.push([x, y, z, "glass"]);
    for (let k = 0; k <= 3; k++) caja(o, -3 + k, 4 + k, 0 + k, 3 - k, 4 + k, 6 - k, "spruce_planks");
    o.push([2, 0, 5, "torch"], [-2, 0, 5, "crafting_table"], [-2, 0, 4, "chest"], [2, 0, 1, "torch"]);
    return o;
  },
  torre(m = "stone_bricks") {
    const o = [];
    caja(o, -2, -1, 0, 2, -1, 4, m);
    caja(o, -2, 0, 0, 2, 12, 4, "air");
    paredes(o, -2, 0, 2, 4, 0, 11, m);
    o.push([0, 0, 0, "air"], [0, 1, 0, "air"]);
    for (const y of [4, 8]) o.push([0, y, 0, "glass"], [0, y, 4, "glass"], [-2, y, 2, "glass"], [2, y, 2, "glass"]);
    caja(o, 1, 0, 3, 1, 11, 3, "scaffolding");
    caja(o, -2, 12, 0, 2, 12, 4, m);
    o.push([1, 12, 3, "air"]);
    for (let x = -2; x <= 2; x++) for (let z = 0; z <= 4; z++)
      if ((x === -2 || x === 2 || z === 0 || z === 4) && (x + z) % 2 === 0) o.push([x, 13, z, m]);
    o.push([0, 13, 2, "glowstone"]);
    return o;
  },
  muro(m = "cobblestone") {
    const o = [];
    caja(o, -6, 0, 1, 6, 3, 1, m);
    for (let x = -6; x <= 6; x += 2) o.push([x, 4, 1, m]);
    return o;
  },
  puente(m = "oak_planks") {
    const o = [];
    caja(o, -2, -1, 0, 2, -1, 15, m);
    caja(o, -1, 0, 0, 1, 2, 15, "air");
    for (let z = 0; z <= 15; z++) { o.push([-2, 0, z, "oak_fence"], [2, 0, z, "oak_fence"]); }
    for (let z = 0; z <= 15; z += 4) { o.push([-2, 1, z, "torch"], [2, 1, z, "torch"]); }
    return o;
  },
  piramide(m = "sandstone") {
    const o = [];
    for (let k = 0; k <= 5; k++) caja(o, -5 + k, k, k, 5 - k, k, 10 - k, m);
    o.push([0, 6, 5, "gold_block"]);
    return o;
  },
  refugio(m = "cobblestone") {
    const o = [];
    caja(o, -2, -1, 0, 2, -1, 4, m);
    caja(o, -2, 0, 0, 2, 3, 4, "air");
    paredes(o, -2, 0, 2, 4, 0, 2, m);
    caja(o, -2, 3, 0, 2, 3, 4, m);
    o.push([0, 0, 0, "air"], [0, 1, 0, "air"], [1, 0, 3, "torch"], [-2, 1, 2, "glass"], [2, 1, 2, "glass"]);
    return o;
  },
  faro() {
    const o = [];
    caja(o, -2, -1, 0, 2, -1, 4, "stone_bricks");
    for (let y = 0; y <= 13; y++) caja(o, -1, y, 1, 1, y, 3, Math.floor(y / 2) % 2 ? "white_concrete" : "red_concrete");
    caja(o, -1, 14, 1, 1, 14, 3, "glass");
    o.push([0, 14, 2, "glowstone"]);
    caja(o, -1, 15, 1, 1, 15, 3, "red_concrete");
    return o;
  },
  estatua(_m, pj) {
    const c = (pj ?? azar(PJ)).conc;
    const o = [];
    caja(o, -4, -1, 2, 4, -1, 4, "stone_bricks");
    const px = [
      [-1, 13], [0, 13], [1, 13], [-2, 12], [2, 12], [-2, 11], [2, 11], [-2, 10], [2, 10], [-1, 9], [0, 9], [1, 9],
      [0, 8], [0, 7], [0, 6], [0, 5], [0, 4],
      [-1, 7], [-2, 6], [-3, 5], [1, 7], [2, 8], [3, 9],
      [-1, 3], [-2, 2], [-2, 1], [-3, 0], [1, 3], [2, 2], [2, 1], [3, 0],
    ];
    for (const [x, y] of px) o.push([x, y, 3, c]);
    if (pj?.k === "king_orange") o.push([-2, 14, 3, "gold_block"], [0, 14, 3, "gold_block"], [2, 14, 3, "gold_block"]);
    return o;
  },
  arena() {
    const o = [];
    caja(o, -7, -1, 0, 7, -1, 14, "smooth_stone");
    caja(o, -7, 0, 0, 7, 4, 14, "air");
    paredes(o, -7, 0, 7, 14, 0, 0, "oak_fence");
    o.push([0, 0, 0, "air"]);
    for (const [x, z] of [[-7, 0], [7, 0], [-7, 14], [7, 14]]) o.push([x, 1, z, "torch"]);
    return o;
  },
  fogata() {
    const o = [[0, 0, 2, "campfire"], [-2, 0, 2, "oak_log"], [2, 0, 2, "oak_log"], [0, 0, 4, "oak_log"], [0, 0, 0, "air"]];
    return o;
  },
};
const NOMBRES_ESTRUCTURAS = {
  casa: "Casa", torre: "Torre", muro: "Muro", puente: "Puente", piramide: "Pirámide",
  refugio: "Refugio", faro: "Faro", estatua: "Estatua de stickman", arena: "Arena de pelea", fogata: "Fogata",
};

function encolarObra(ref, ops, quien, nombre) {
  const m = marco(ref);
  const lista = [];
  for (const [x, y, z, b] of ops) {
    const perm = permDe(b);
    if (perm) lista.push({ l: m.a(x, y, z), perm });
  }
  if (!lista.length) return;
  obras.push({ dim: ref.dimension, lista, i: 0, quien, nombre });
  if (quien && valido(quien)) {
    ponerAnim(quien, 6);
    try { quien.teleport(m.a(-4, 0, 0), { facingLocation: m.a(0, 1, 3) }); } catch { /* */ }
  }
  mensajeSistema(`Construyendo §f${nombre}§7 (${lista.length} bloques)…`);
}
system.runInterval(() => {
  if (!obras.length) return;
  const obra = obras[0];
  let n = 0;
  while (obra.i < obra.lista.length && n < 28) {
    const { l, perm } = obra.lista[obra.i++];
    try { obra.dim.getBlock(l)?.setPermutation(perm); } catch { /* chunk sin cargar */ }
    n++;
  }
  if (obra.i % 140 < 28 && obra.lista[obra.i]) {
    try { obra.dim.spawnParticle("minecraft:villager_happy", { ...obra.lista[obra.i].l, y: obra.lista[obra.i].l.y + 0.5 }); } catch { /* */ }
  }
  if (obra.i >= obra.lista.length) {
    obras.shift();
    if (obra.quien && valido(obra.quien)) { ponerAnim(obra.quien, 2, 60); }
    mensajeSistema(`§a✔§7 ${obra.nombre} terminada.`);
  }
}, 1);

function construir(a, ref) {
  const nombre = norm(a.estructura ?? a.tipo ?? "casa");
  const clave = Object.keys(ESTRUCTURAS).find((k) => nombre.includes(k)) ?? "casa";
  const quien = resolver(a.quien, ref, false)[0];
  const pj = pjPorTexto(a.personaje) ?? (quien ? pjDe(quien) : undefined);
  const ops = ESTRUCTURAS[clave](a.material ? idBloque(a.material) : undefined, pj);
  encolarObra(ref, ops, quien, NOMBRES_ESTRUCTURAS[clave]);
}
function construirLibre(a, ref) {
  const ops = [];
  let total = 0;
  for (const c of (a.cajas ?? a.bloques ?? []).slice(0, 120)) {
    const d = c.de ?? c.desde ?? c.d ?? [0, 0, 0];
    const h = c.a ?? c.hasta ?? c.h ?? d;
    if (!Array.isArray(d) || !Array.isArray(h)) continue;
    const v = [...d, ...h].map((x) => limitar(Math.round(num(x)), -40, 40));
    v[1] = limitar(v[1], -10, 40); v[4] = limitar(v[4], -10, 40);
    const vol = (Math.abs(v[3] - v[0]) + 1) * (Math.abs(v[4] - v[1]) + 1) * (Math.abs(v[5] - v[2]) + 1);
    if (total + vol > 8000) break;
    total += vol;
    caja(ops, v[0], v[1], v[2], v[3], v[4], v[5], c.bloque ?? c.b ?? "stone", !!c.hueco);
  }
  if (!ops.length) return;
  encolarObra(ref, ops, resolver(a.quien, ref, false)[0], a.nombre ? String(a.nombre).slice(0, 40) : "Construcción de la IA");
}

// ------------------------------------------------------------------- carteles
function lugarLibre(dim, l) {
  for (let dy = 2; dy >= -5; dy--) {
    const pos = { x: Math.floor(l.x), y: Math.floor(l.y) + dy, z: Math.floor(l.z) };
    try {
      const b = dim.getBlock(pos), abajo = dim.getBlock({ ...pos, y: pos.y - 1 });
      if (!b || !abajo) continue;
      const reemplazable = b.isAir || /short_grass|tall_grass|fern|snow_layer|^minecraft:grass$/.test(b.typeId);
      if (reemplazable && !abajo.isAir && !abajo.isLiquid) return pos;
    } catch { /* */ }
  }
  return { x: Math.floor(l.x), y: Math.floor(l.y), z: Math.floor(l.z) };
}
function ponerCartel(a, ref) {
  const texto = String(a.texto ?? a.text ?? "").slice(0, 400);
  if (!texto) return;
  const quien = a.quien ? resolver(a.quien, ref, false)[0] : undefined;
  const lineas = envolver(texto, 15, 0);
  const grupos = [];
  for (let i = 0; i < lineas.length && grupos.length < 5; i += 4) grupos.push(lineas.slice(i, i + 4).join("\n"));
  const yaw = ref.getRotation().y;
  const dir = Math.round(((((yaw + 180) % 360) + 360) % 360) / 22.5) % 16;
  const m = marco(ref, 2);
  let perm;
  try { perm = BlockPermutation.resolve("minecraft:standing_sign", { ground_sign_direction: dir }); } catch { perm = permDe("standing_sign"); }
  grupos.forEach((t, i) => {
    let l = m.a(i - Math.floor(grupos.length / 2) + num(a.derecha), num(a.arriba), num(a.adelante));
    if (quien && valido(quien) && !a.adelante && !a.derecha) {
      // al lado del stickman, un bloque hacia el jugador
      const q = quien.location, k = i - Math.floor(grupos.length / 2);
      l = { x: q.x + m.r.x * k - m.f.x, y: q.y, z: q.z + m.r.z * k - m.f.z };
    }
    const pos = lugarLibre(ref.dimension, l);
    try {
      const abajo = ref.dimension.getBlock({ ...pos, y: pos.y - 1 });
      if (abajo?.isAir) abajo.setPermutation(permDe("oak_fence"));
      const b = ref.dimension.getBlock(pos);
      if (!b || !perm) return;
      b.setPermutation(perm);
      const s = b.getComponent("minecraft:sign");
      if (s) s.setText(t);
      ref.dimension.spawnParticle("minecraft:villager_happy", { x: pos.x + 0.5, y: pos.y + 1, z: pos.z + 0.5 });
    } catch (err) { log("cartel", err); }
  });
  if (quien && valido(quien)) ponerAnim(quien, 6, 40);
}

// ------------------------------------------------------------------- poderes
function poder(a, ref) {
  const tipo = norm(a.tipo ?? a.poder ?? "rayo");
  const quienes = resolver(a.quien, ref, false);
  const e = quienes[0];
  const origen = e && valido(e) ? e : ref;
  const obj = a.objetivo ? buscarObjetivo(a.objetivo, ref, e) : (tipo.includes("cur") || tipo.includes("escudo") || tipo.includes("vol") ? origen : buscarObjetivo("monstruo", ref, e));
  const dim = origen.dimension;
  const lugar = obj && valido(obj) ? obj.location : frente(ref, 6);
  if (e) ponerAnim(e, 5, 50);
  try {
    if (tipo.includes("rayo") || tipo.includes("trueno")) dim.spawnEntity("minecraft:lightning_bolt", lugar);
    else if (tipo.includes("fuego") || tipo.includes("quemar")) { obj?.setOnFire?.(6, true); for (let i = 0; i < 6; i++) dim.spawnParticle("minecraft:basic_flame_particle", { x: lugar.x + Math.random() - 0.5, y: lugar.y + 1 + Math.random(), z: lugar.z + Math.random() - 0.5 }); }
    else if (tipo.includes("levit") || tipo.includes("flot")) obj?.addEffect("levitation", 80, { amplifier: 1 });
    else if (tipo.includes("empuj") || tipo.includes("lanz")) {
      if (obj && valido(obj)) { const dx = obj.location.x - origen.location.x, dz = obj.location.z - origen.location.z, l = Math.hypot(dx, dz) || 1; obj.applyKnockback(dx / l, dz / l, 3.2, 0.7); }
    } else if (tipo.includes("cur") || tipo.includes("sanar")) { obj?.addEffect("regeneration", 120, { amplifier: 2 }); dim.spawnParticle("minecraft:heart_particle", { ...lugar, y: lugar.y + 2 }); }
    else if (tipo.includes("escudo") || tipo.includes("proteg")) { obj?.addEffect("resistance", 300, { amplifier: 2 }); obj?.addEffect("absorption", 300, { amplifier: 1 }); }
    else if (tipo.includes("vol")) { origen.addEffect("levitation", 40, { amplifier: 2 }); origen.addEffect("slow_falling", 200, { amplifier: 0 }); }
    else if (tipo.includes("teletrans") || tipo.includes("tp")) { if (obj && valido(obj) && e) e.teleport({ x: lugar.x + 1, y: lugar.y, z: lugar.z + 1 }); }
    else if (tipo.includes("explos") || tipo.includes("bomba")) dim.createExplosion(lugar, 2.5, { breaksBlocks: false, causesFire: false, source: e && valido(e) ? e : undefined });
    else { // colores / magia
      for (let i = 0; i < 12; i++) dim.spawnParticle(azar(["minecraft:totem_particle", "minecraft:villager_happy", "minecraft:endrod"]), { x: lugar.x + Math.random() * 2 - 1, y: lugar.y + Math.random() * 2, z: lugar.z + Math.random() * 2 - 1 });
    }
  } catch (err) { log("poder", err); }
}

// --------------------------------------------------------------- acciones IA
const EFECTOS_OK = ["speed", "jump_boost", "regeneration", "strength", "night_vision", "invisibility", "fire_resistance",
  "water_breathing", "slow_falling", "levitation", "resistance", "haste", "absorption", "saturation", "health_boost",
  "slowness", "weakness", "blindness", "nausea", "poison", "conduit_power", "glowing"];
const ANIMS = { nada: 0, ninguna: 0, parar: 0, bailar: 1, baile: 1, saludar: 2, saludo: 2, sentarse: 3, sentar: 3, hablar: 4, poder: 5, construir: 6, trabajar: 6 };

function ejecutar(a, ref) {
  if (!a || typeof a !== "object" || !ref) return;
  const tipo = norm(a.a ?? a.accion ?? a.tipo_accion ?? a.action ?? "");
  const quienes = () => resolver(a.quien ?? a.stickman ?? "", ref, true);
  switch (tipo) {
    case "spawn": case "invocar": case "aparecer": case "crear": {
      const n = limitar(Math.round(num(a.cantidad, 1)), 1, 6);
      for (let i = 0; i < n; i++) invocar(a.personaje ?? a.quien ?? "aleatorio", ref, {
        nombre: n === 1 ? a.nombre : undefined, act: a.actitud ?? "amigo", modo: a.modo ?? "seguir",
        domar: (a.actitud ?? "amigo") === "amigo",
      });
      break;
    }
    case "decir": case "hablar": hablarLinea({ quien: a.quien, texto: a.texto }, ref); break;
    case "seguir": case "seguime": for (const e of quienes()) { domar(e, jugadorRef(a.jugador) ?? ref); aplicarModo(e, "seguir"); } break;
    case "quieto": case "quedarse": case "esperar": for (const e of quienes()) aplicarModo(e, "quieto"); break;
    case "libre": case "pasear": case "explorar": for (const e of quienes()) aplicarModo(e, "libre"); break;
    case "venir": case "ven": {
      for (const e of quienes()) {
        const l = frente(ref, 2 + Math.random() * 2);
        try { e.teleport(l, { dimension: ref.dimension, facingLocation: ref.location }); e.dimension.spawnParticle("minecraft:knockback_roar_particle", l); } catch { /* */ }
      }
      break;
    }
    case "ir": case "mover": case "teletransportar": {
      const m = marco(ref, 0);
      const l = Number.isFinite(Number(a.x)) && Number.isFinite(Number(a.z))
        ? { x: num(a.x), y: num(a.y, ref.location.y), z: num(a.z) }
        : m.a(limitar(num(a.derecha), -64, 64), limitar(num(a.arriba), -16, 32), limitar(num(a.adelante, 5), -64, 64));
      for (const e of quienes()) try { e.teleport({ x: l.x + 0.5, y: l.y, z: l.z + 0.5 }, { dimension: ref.dimension }); } catch { /* */ }
      break;
    }
    case "actitud": { const v = norm(a.valor ?? a.actitud ?? "amigo"); for (const e of quienes()) aplicarAct(e, v.startsWith("equipo_") ? v.slice(7) : v); break; }
    case "atacar": case "pelear": {
      for (const e of quienes()) { const o = buscarObjetivo(a.objetivo ?? "monstruo", ref, e); if (o) provocar(e, o); }
      break;
    }
    case "pelea": case "batalla": case "duelo": {
      const x = resolver(a.a1 ?? a.uno ?? a.quien1 ?? a.equipo1 ?? "", ref, true);
      const y = resolver(a.a2 ?? a.dos ?? a.quien2 ?? a.equipo2 ?? "", ref, true).filter((e) => !x.some((q) => q.id === e.id));
      for (const e of x) aplicarAct(e, "rojo");
      for (const e of y) aplicarAct(e, "azul");
      if (x[0] && y[0]) { provocar(x[0], y[0]); provocar(y[0], x[0]); }
      break;
    }
    case "paz": case "detener": case "calmar": for (const e of quienes()) aplicarAct(e, e.getDynamicProperty("ava:dueno") ? "amigo" : "neutral"); break;
    case "cartel": case "letrero": case "escribir": ponerCartel(a, ref); break;
    case "construir": case "estructura": construir(a, ref); break;
    case "bloques": case "construir_libre": case "edificar": construirLibre(a, ref); break;
    case "dar": case "regalar": {
      const p = jugadorRef(a.jugador) ?? ref;
      let id = norm(a.item ?? a.objeto ?? "cookie").replace(/ /g, "_").replace(/^minecraft:/, "");
      if (ITEMS_PROHIBIDOS.includes(id)) break;
      if (id === "corn_dog" || id === "pancho") id = "bread";
      try {
        const inv = p.getComponent("minecraft:inventory")?.container;
        let resta = limitar(Math.round(num(a.cantidad, 1)), 1, 64);
        while (resta > 0) {
          const st = new ItemStack("minecraft:" + id, 1);
          const n = Math.min(resta, st.maxAmount);
          st.amount = n;
          const sobra = inv?.addItem(st);
          if (sobra) p.dimension.spawnItem(sobra, p.location);
          resta -= n;
        }
        p.playSound("random.orb");
      } catch (err) { log("dar", err); }
      break;
    }
    case "animacion": case "animar": case "bailar": case "saludar": case "sentarse": {
      const v = ANIMS[norm(a.tipo ?? a.animacion ?? tipo)] ?? 1;
      const seg = limitar(num(a.segundos, v === 3 ? 60 : 6), 1, 300);
      for (const e of quienes()) ponerAnim(e, v, v === 0 ? 0 : seg * 20);
      break;
    }
    case "poder": case "magia": poder(a, ref); break;
    case "tiempo": case "hora": {
      const v = norm(a.valor ?? "dia");
      const t = v.includes("medianoche") ? 18000 : v.includes("noche") ? 13000 : v.includes("mediodia") ? 6000 : v.includes("atardecer") ? 12000 : v.includes("amanecer") ? 23000 : 1000;
      try { world.setTimeOfDay(t); } catch { /* */ }
      break;
    }
    case "clima": {
      const v = norm(a.valor ?? "despejado");
      const c = v.includes("torment") ? "thunder" : v.includes("lluv") || v.includes("nieve") ? "rain" : "clear";
      ref.runCommandAsync(`weather ${c}`).catch(() => { });
      break;
    }
    case "eliminar": case "borrar": case "quitar": {
      for (const e of quienes().slice(0, 30)) {
        try { e.dimension.spawnParticle("minecraft:large_explosion", e.location); world.sendMessage(`§8✎ ${nombreDe(e)} fue borrado por el Animador.`); e.remove(); } catch { /* */ }
      }
      break;
    }
    case "nombre": case "renombrar": {
      const e = quienes()[0];
      if (e && a.nuevo) { e.setDynamicProperty("ava:nombre", String(a.nuevo).slice(0, 24)); e.nameTag = etiqueta(e); }
      break;
    }
    case "efecto": {
      const ef = norm(a.efecto ?? "speed").replace(/ /g, "_");
      if (!EFECTOS_OK.includes(ef)) break;
      const objetivos = a.quien ? quienes() : [jugadorRef(a.jugador) ?? ref];
      for (const o of objetivos) try { o.addEffect(ef, limitar(num(a.segundos, 30), 1, 300) * 20, { amplifier: limitar(num(a.nivel, 0), 0, 3) }); } catch { /* */ }
      break;
    }
    case "titulo": {
      for (const p of jugadores()) try { p.onScreenDisplay.setTitle(String(a.texto ?? "").slice(0, 60), { subtitle: String(a.subtitulo ?? "").slice(0, 80), fadeInDuration: 10, stayDuration: 60, fadeOutDuration: 15 }); } catch { /* */ }
      break;
    }
    case "sonido": for (const p of jugadores()) try { p.playSound(String(a.sonido ?? "random.levelup")); } catch { /* */ } break;
    case "mirar": { const o = buscarObjetivo(a.objetivo ?? "jugador", ref); for (const e of quienes()) try { if (o) e.teleport(e.location, { facingLocation: o.location }); } catch { /* */ } break; }
    case "comando": break; // lo resuelve el puente
    default: if (tipo) log("acción desconocida:", tipo);
  }
}

function procesar(payload) {
  if (!payload) return;
  const ref = jugadorRef(payload.jugador);
  if (!ref) return;
  let t = 1;
  for (const h of (payload.habla ?? []).slice(0, 8)) {
    system.runTimeout(() => hablarLinea(h, jugadorRef(payload.jugador)), t);
    t += limitar(25 + String(h.texto ?? "").length * 1.4, 30, 120);
  }
  let ta = 2;
  for (const a of (payload.acciones ?? []).slice(0, 16)) {
    system.runTimeout(() => { try { ejecutar(a, jugadorRef(payload.jugador) ?? ref); } catch (err) { log("acción", err); } }, ta);
    ta += 4;
  }
}

// ----------------------------------------------------------- bot sin puente
function botLocal(texto, p, elegido) {
  const t = " " + norm(texto).replace(/[^a-z0-9 ]/g, " ").replace(/\s+/g, " ") + " ";
  const original = String(texto);
  const cerca = stickmansCerca(p, 40);
  const mencion = pjEnFrase(texto);
  let e = elegido;
  if (!e && mencion) e = cerca.find((x) => pjDe(x).k === mencion.k);
  if (!e) {
    const porNombre = cerca.find((x) => t.includes(" " + norm(nombreDe(x)) + " "));
    e = porNombre ?? masCercano(cerca, p);
  }
  const todos = / (todos|ustedes|chicos|equipo) /.test(t) && !elegido;
  const quien = todos ? "todos" : e ? nombreDe(e) : "";
  const pj = e ? pjDe(e) : undefined;
  const R = (habla, acciones = []) => ({ jugador: p.name, habla, acciones });
  const dice = (x) => ({ quien: quien === "todos" ? (e ? nombreDe(e) : "IA") : quien, texto: x });

  if (/ (invoca|invocar|spawnea|spawnear|aparece|trae|traeme|crea) /.test(t) && mencion)
    return R([], [{ a: "spawn", personaje: mencion.k }]);
  if (!e) return R([{ quien: "IA", texto: "No hay stickmans cerca. Usá la tableta → Invocar." }]);

  const m = (re) => re.test(t);
  if (m(/ (cartel|letrero|escribi|escribe|anota) /)) {
    let txt = original.replace(/^.*?(que diga|que dice|diciendo|escrib[ií]|anot[aá])\s*:?\s*/i, "");
    if (txt === original) txt = original.replace(/^.*?(cartel|letrero)\s*(con|de)?\s*:?\s*/i, "");
    txt = txt.replace(/^["'«]|["'»]$/g, "").trim() || "Hola!";
    return R([dice(azar(pj.si))], [{ a: "cartel", texto: txt, quien }]);
  }
  for (const k of Object.keys(ESTRUCTURAS))
    if (t.includes(" " + k) && m(/ (construi|construye|construir|hace|haz|hacer|arma|armar|crea) /))
      return R([dice(azar(pj.si))], [{ a: "construir", estructura: k, quien, personaje: pj.k }]);
  if (m(/ (peleen|pelea entre|batalla|duelo) /)) {
    const otros = cerca.filter((x) => x.id !== e.id);
    if (!otros.length) return R([dice("¿Contra quién? Estoy solo...")]);
    const o = masCercano(otros, e);
    return R([dice("¡Prepárate, " + nombreDe(o) + "!")], [{ a: "actitud", quien: nombreDe(e), valor: "rojo" }, { a: "actitud", quien: nombreDe(o), valor: "azul" }, { a: "atacar", quien: nombreDe(e), objetivo: nombreDe(o) }]);
  }
  if (m(/ (atac|ataca|mata|matalo|destrui|pegale) /)) {
    const palabra = Object.keys(MOBS_ES).find((k) => t.includes(" " + k + " ")) ?? "monstruo";
    return R([dice(azar(pj.si))], [{ a: "actitud", quien, valor: "amigo" }, { a: "atacar", quien, objetivo: palabra }]);
  }
  if (m(/ (protegeme|defendeme|cuidame|defende|protege) /)) return R([dice("Nadie te va a tocar.")], [{ a: "actitud", quien, valor: "amigo" }, { a: "seguir", quien }]);
  if (m(/ (paz|calma|basta|tranqui|paren) /)) return R([dice("Ok, ok... paz.")], [{ a: "paz", quien: "todos" }]);
  if (m(/ (seguime|segui|sigueme|vamos|veni conmigo|acompaname) /)) return R([dice(azar(pj.si))], [{ a: "seguir", quien }]);
  if (m(/ (quieto|quedate|espera|esperame|alto|no te muevas) /)) return R([dice(azar(pj.si))], [{ a: "quieto", quien }]);
  if (m(/ (pasea|libre|explora|anda a pasear) /)) return R([dice("¡A explorar!")], [{ a: "libre", quien }]);
  if (m(/ (veni|ven|aca|vengan) /)) return R([dice("¡Voy!")], [{ a: "venir", quien }]);
  if (m(/ (baila|bailen|baile|fiesta) /)) return R([dice("¡Música!")], [{ a: "animacion", quien, tipo: "bailar", segundos: 8 }]);
  if (m(/ (sentate|sienta|descansa) /)) return R([dice("Uf, sí, un descanso.")], [{ a: "animacion", quien, tipo: "sentarse", segundos: 30 }]);
  if (m(/ (rayo|poder|magia|truenos?) /)) return R([dice("¡Mirá esto!")], [{ a: "poder", quien, tipo: t.includes("rayo") || t.includes("trueno") ? "rayo" : "colores" }]);
  if (m(/ (curame|cura|sana) /)) return R([dice("Quedate quieto...")], [{ a: "poder", quien, tipo: "curar", objetivo: "jugador" }]);
  if (m(/ (chiste|gracioso|hazme reir) /)) return R([dice(azar(CHISTES))], [{ a: "animacion", quien, tipo: "bailar", segundos: 3 }]);
  if (m(/ (quien sos|quien eres|presentate|como te llamas) /)) return R([dice(pj.pres)], [{ a: "animacion", quien, tipo: "saludar", segundos: 3 }]);
  if (m(/ (noche) /) && m(/ (hace|pone|que sea|quiero) /)) return R([dice(azar(pj.si))], [{ a: "tiempo", valor: "noche" }]);
  if (m(/ (dia) /) && m(/ (hace|pone|que sea|quiero) /)) return R([dice(azar(pj.si))], [{ a: "tiempo", valor: "dia" }]);
  if (m(/ (lluvia|llueva|tormenta) /)) return R([dice(azar(pj.si))], [{ a: "clima", valor: t.includes("tormenta") ? "tormenta" : "lluvia" }]);
  if (m(/ (corn dog|comida|hambre|pancho) /)) return R([dice(pj.k === "cdg" ? "¡Corn dog para vos, invita la casa!" : "Tomá, comé algo.")], [{ a: "dar", item: "bread", cantidad: 3 }]);
  if (m(/ (gracias|genial|buenisimo|crack) /)) return R([dice(azar(["¡De nada!", "Para eso estamos.", "Cuando quieras."]))], [{ a: "animacion", quien, tipo: "saludar", segundos: 2 }]);
  if (m(/ (chau|adios|nos vemos) /)) return R([dice("¡Chau! Volvé pronto.")], [{ a: "animacion", quien, tipo: "saludar", segundos: 3 }]);
  if (m(/ (hola|buenas|hey|ey|que tal|como estas|holi) /)) return R([dice(azar(pj.hola))], [{ a: "animacion", quien, tipo: "saludar", segundos: 3 }]);
  const extra = Math.random() < 0.25 ? " §8(modo sin IA: conectá el puente para charlar de verdad)" : "";
  return R([dice(azar(pj.frases) + extra)]);
}

// ---------------------------------------------------- canal con el puente
// El puente (Node.js en Termux) manda acciones con /scriptevent y lee datos
// del juego leyendo las etiquetas del jugador anfitrión (/tag @s list).
let seqBuzon = 1;
const buzon = new Map();
function alPuente(obj) {
  const h = host();
  if (!h || !puenteActivo()) return false;
  obj.i = seqBuzon++;
  const tag = "avab_" + aHex(JSON.stringify(obj));
  try { h.addTag(tag); } catch (err) { log("buzon", err); return false; }
  buzon.set(obj.i, { tag, t: Date.now() });
  return true;
}
function quitarDelBuzon(id) {
  const b = buzon.get(id);
  if (!b) return;
  buzon.delete(id);
  try { host()?.removeTag(b.tag); } catch { /* */ }
}
let ultimoCtx = "";
function actualizarContexto() {
  const h = host();
  if (!h || !puenteActivo()) return;
  const sm = stickmansCerca(h, 64).sort((a, b) => dist(a.location, h.location) - dist(b.location, h.location)).slice(0, 10);
  const ctx = {
    t: world.getTimeOfDay(),
    d: h.dimension.id.replace("minecraft:", ""),
    p: [Math.floor(h.location.x), Math.floor(h.location.y), Math.floor(h.location.z)],
    j: jugadores().map((p) => p.name).slice(0, 8),
    o: obras.length,
    s: sm.map((e) => [nombreDe(e), pjDe(e).k, modoDe(e), actDe(e), vidaDe(e), Math.round(dist(e.location, h.location))]),
  };
  const tag = "avactx_" + aHex(JSON.stringify(ctx));
  if (tag === ultimoCtx) return;
  try {
    for (const t of h.getTags()) if (t.startsWith("avactx_")) h.removeTag(t);
    h.addTag(tag);
    ultimoCtx = tag;
  } catch { /* */ }
}

const partes = new Map();
function decodificar(msg) {
  try { return JSON.parse(decodeURIComponent(msg)); } catch (err) { log("json", err); return undefined; }
}
system.afterEvents.scriptEventReceive.subscribe((ev) => {
  const id = ev.id, msg = ev.message ?? "";
  if (!id.startsWith("ava:")) return;
  const fuente = ev.sourceEntity;
  if (id === "ava:hola" || id === "ava:latido") {
    if (fuente?.typeId === "minecraft:player") {
      const nuevo = hostId !== fuente.id || !puenteActivo();
      hostId = fuente.id;
      ultimoLatido = Date.now();
      if (id === "ava:hola") {
        const info = decodificar(msg) ?? {};
        infoPuente = { modelo: info.modelo ?? "?", version: info.version ?? "?" };
        for (const t of fuente.getTags()) if (t.startsWith("avab_") || t.startsWith("avactx_")) fuente.removeTag(t);
        ultimoCtx = "";
      }
      if (nuevo) mensajeSistema(`§aCerebro IA conectado§7 (modelo §f${infoPuente.modelo}§7). Escribí en el chat y los stickmans te contestan.`);
      actualizarContexto();
    }
    return;
  }
  if (id === "ava:ack") { for (const x of msg.split(",")) quitarDelBuzon(Number(x)); return; }
  if (id === "ava:adios") { ultimoLatido = 0; mensajeSistema("Cerebro IA desconectado. Vuelvo al modo local."); return; }
  if (id === "ava:pensando") {
    const d = decodificar(msg) ?? {};
    const ref = jugadorRef(d.jugador);
    const e = ref ? resolver(d.quien ?? "", ref, false)[0] : undefined;
    if (e) { try { e.nameTag = etiqueta(e) + "\n§7§o pensando…"; } catch { /* */ } ponerAnim(e, 4, 40); }
    return;
  }
  if (id === "ava:ia") { procesar(decodificar(msg)); return; }
  if (id === "ava:parte") {
    // id|indice|total|datos
    const [pid, si, sn, ...resto] = msg.split("|");
    const i = Number(si), n = Number(sn);
    if (!partes.has(pid)) partes.set(pid, { n, trozos: [], t: Date.now() });
    const p = partes.get(pid);
    p.trozos[i] = resto.join("|");
    if (p.trozos.filter((x) => x !== undefined).length === n) { partes.delete(pid); procesar(decodificar(p.trozos.join(""))); }
    return;
  }
  if (id === "ava:accion") { const a = decodificar(msg); const ref = fuente?.typeId === "minecraft:player" ? fuente : jugadorRef(); ejecutar(a, ref); }
});

// -------------------------------------------------------------- tableta (UI)
async function mostrar(form, p) {
  for (let i = 0; i < 40; i++) {
    const r = await form.show(p);
    if (r.canceled && r.cancelationReason === "UserBusy") { await esperar(8); continue; }
    return r;
  }
  return { canceled: true };
}
function icono(pj) { return `textures/items/${pj.k}_icon`; }

async function menuPrincipal(p) {
  const cerca = stickmansCerca(p, 48).length;
  const estado = puenteActivo()
    ? `§aIA conectada§r (modelo §f${infoPuente.modelo}§r)\nHablá por el chat o con "Hablar".`
    : "§6Modo local§r (sin IA de Groq). Para IA real abrí el puente en Termux y escribí\n§f/connect localhost:50505";
  const f = new ActionFormData()
    .title("§lTableta IA AvA")
    .body(`${estado}\n\nStickmans cerca: §e${cerca}§r`)
    .button("Hablar con los stickmans", "textures/items/book_writable")
    .button("Invocar stickman", "textures/items/tsc_icon")
    .button("Dar órdenes", "textures/items/lead")
    .button("Poner cartel", "textures/items/sign")
    .button("Construir", "textures/items/iron_pickaxe")
    .button("Batallas", "textures/items/diamond_sword")
    .button("IA y ajustes", "textures/items/redstone_dust")
    .button("Ayuda", "textures/items/book_normal");
  const r = await mostrar(f, p);
  if (r.canceled) return;
  return [menuHablar, menuInvocar, menuOrdenes, menuCartel, menuConstruir, menuBatallas, menuAjustes, menuAyuda][r.selection]?.(p);
}

async function elegirStickman(p, titulo, conTodos = true) {
  const lista = stickmansCerca(p, 48).sort((a, b) => dist(a.location, p.location) - dist(b.location, p.location)).slice(0, 24);
  if (!lista.length) { p.sendMessage("§eNo hay stickmans cerca. Invocá uno con la tableta."); return null; }
  const f = new ActionFormData().title(titulo);
  if (conTodos) f.button("§lTodos los cercanos");
  for (const e of lista) f.button(`${etiqueta(e)}\n§8${modoDe(e)} · ${actDe(e)} · ${vidaDe(e)}`, icono(pjDe(e)));
  const r = await mostrar(f, p);
  if (r.canceled) return null;
  if (conTodos && r.selection === 0) return { todos: true, lista };
  return { e: lista[r.selection - (conTodos ? 1 : 0)], lista };
}

async function menuHablar(p, fijo) {
  const lista = stickmansCerca(p, 48).sort((a, b) => dist(a.location, p.location) - dist(b.location, p.location)).slice(0, 20);
  if (!lista.length && !fijo) { p.sendMessage("§eNo hay stickmans cerca. Invocá uno con la tableta."); return; }
  const opciones = fijo ? [nombreDe(fijo)] : ["Todos", ...lista.map((e) => nombreDe(e))];
  const f = new ModalFormData().title("Hablar").dropdown("¿Con quién?", opciones, 0).textField("Mensaje", "Ej: construí una casa / poné un cartel que diga Hola");
  const r = await mostrar(f, p);
  if (r.canceled) return;
  const [sel, texto] = r.formValues;
  if (!String(texto ?? "").trim()) return;
  const e = fijo ?? (sel === 0 ? undefined : lista[sel - 1]);
  const destino = e ? nombreDe(e) : "todos";
  world.sendMessage(`§7<${p.name} → ${destino}>§f ${texto}`);
  if (puenteActivo() && alPuente({ t: "msg", j: p.name, a: destino, x: String(texto).slice(0, 200) })) return;
  procesar(botLocal(String(texto), p, e));
}

async function menuInvocar(p) {
  const f = new ActionFormData().title("Invocar stickman").body("Aparece adelante tuyo como amigo y te sigue.");
  for (const pj of PJ) f.button(pj.c + pj.n, icono(pj));
  f.button("§l¡Los 4 colores!", "textures/items/red_icon");
  f.button("Opciones avanzadas…", "textures/items/redstone_dust");
  const r = await mostrar(f, p);
  if (r.canceled) return;
  if (r.selection < PJ.length) {
    const e = invocar(PJ[r.selection].k, p);
    if (e) system.runTimeout(() => decir(e, azar(PJ[r.selection].hola)), 10);
  } else if (r.selection === PJ.length) {
    for (const k of ["red", "blue", "green", "yellow"]) invocar(k, p);
  } else {
    const m = new ModalFormData().title("Invocar (avanzado)")
      .dropdown("Personaje", ["Aleatorio", ...PJ.map((x) => x.n)], 0)
      .textField("Nombre (opcional)", "Ej: Pepe")
      .slider("Cantidad", 1, 6, 1, 1)
      .dropdown("Actitud", ["Amigo (me protege)", "Neutral", "Hostil", "Equipo rojo", "Equipo azul"], 0)
      .dropdown("Modo", ["Seguirme", "Pasear libre", "Quedarse quieto"], 0);
    const rr = await mostrar(m, p);
    if (rr.canceled) return;
    const [ip, nombre, cant, ia, im] = rr.formValues;
    const act = ["amigo", "neutral", "hostil", "rojo", "azul"][ia];
    for (let i = 0; i < cant; i++) invocar(ip === 0 ? "aleatorio" : PJ[ip - 1].k, p, {
      nombre: nombre && cant === 1 ? nombre : undefined, act, modo: ["seguir", "libre", "quieto"][im], domar: act === "amigo",
    });
  }
}

async function menuOrdenes(p, fijo) {
  const sel = fijo ? { e: fijo } : await elegirStickman(p, "¿A quién?");
  if (!sel) return;
  const destino = sel.todos ? "todos" : nombreDe(sel.e);
  const ordenes = [
    ["Seguirme", { a: "seguir" }, "textures/items/lead"],
    ["Quedate quieto", { a: "quieto" }, "textures/items/clock_item"],
    ["Pasear libre", { a: "libre" }, "textures/items/map_empty"],
    ["Vení acá", { a: "venir" }, "textures/items/ender_pearl"],
    ["Protegeme (amigo)", { a: "actitud", valor: "amigo" }, "textures/items/iron_sword"],
    ["Neutral", { a: "actitud", valor: "neutral" }, "textures/items/paper"],
    ["Hostil", { a: "actitud", valor: "hostil" }, "textures/items/rotten_flesh"],
    ["Equipo rojo", { a: "actitud", valor: "rojo" }, "textures/items/dye_powder_red"],
    ["Equipo azul", { a: "actitud", valor: "azul" }, "textures/items/dye_powder_blue_new"],
    ["Bailar", { a: "animacion", tipo: "bailar", segundos: 10 }, "textures/items/record_cat"],
    ["Saludar", { a: "animacion", tipo: "saludar", segundos: 4 }, "textures/items/totem"],
    ["Sentarse", { a: "animacion", tipo: "sentarse", segundos: 60 }, "textures/items/saddle"],
    ["Usar poder", { a: "poder", tipo: "colores" }, "textures/items/blaze_powder"],
    ["Curarse", { a: "poder", tipo: "curar", objetivo: "" }, "textures/items/apple_golden"],
    ["Cambiar nombre", null, "textures/items/name_tag"],
    ["§cBorrar", { a: "eliminar" }, "textures/items/flint_and_steel"],
  ];
  const f = new ActionFormData().title(`Órdenes → ${destino}`);
  for (const [t, , i] of ordenes) f.button(t, i);
  const r = await mostrar(f, p);
  if (r.canceled) return;
  const [nombreOrden, accion] = ordenes[r.selection];
  if (!accion) {
    if (sel.todos) return p.sendMessage("§eElegí un solo stickman para renombrarlo.");
    const m = await mostrar(new ModalFormData().title("Nuevo nombre").textField("Nombre", nombreDe(sel.e), nombreDe(sel.e)), p);
    if (!m.canceled && m.formValues[0]) ejecutar({ a: "nombre", quien: nombreDe(sel.e), nuevo: m.formValues[0] }, p);
    return;
  }
  const lista = sel.todos ? sel.lista : [sel.e];
  for (const e of lista) {
    if (!valido(e)) continue;
    const a = { ...accion };
    if (a.a === "poder" && a.tipo === "curar") { e.addEffect("regeneration", 100, { amplifier: 2 }); ponerAnim(e, 5, 40); continue; }
    ejecutarSobre(e, a, p);
  }
  if (!sel.todos && valido(sel.e) && accion.a !== "eliminar") decir(sel.e, azar(pjDe(sel.e).si));
  else if (sel.todos) p.sendMessage(`§7Orden "${nombreOrden}" para ${lista.length} stickmans.`);
}
// Ejecuta una acción sobre una entidad concreta (sin buscar por nombre).
function ejecutarSobre(e, a, ref) {
  switch (a.a) {
    case "seguir": domar(e, ref); aplicarModo(e, "seguir"); break;
    case "quieto": aplicarModo(e, "quieto"); break;
    case "libre": aplicarModo(e, "libre"); break;
    case "venir": try { e.teleport(frente(ref, 2), { dimension: ref.dimension, facingLocation: ref.location }); } catch { /* */ } break;
    case "actitud": aplicarAct(e, a.valor); break;
    case "animacion": ponerAnim(e, ANIMS[a.tipo] ?? 1, (a.segundos ?? 6) * 20); break;
    case "poder": {
      ponerAnim(e, 5, 40);
      for (let i = 0; i < 10; i++) e.dimension.spawnParticle(azar(["minecraft:totem_particle", "minecraft:endrod"]), { x: e.location.x + Math.random() * 2 - 1, y: e.location.y + Math.random() * 2, z: e.location.z + Math.random() * 2 - 1 });
      break;
    }
    case "eliminar": try { e.dimension.spawnParticle("minecraft:large_explosion", e.location); world.sendMessage(`§8✎ ${nombreDe(e)} fue borrado por el Animador.`); e.remove(); } catch { /* */ } break;
  }
}

async function menuCartel(p) {
  const lista = stickmansCerca(p, 24).slice(0, 15);
  const f = new ModalFormData().title("Poner cartel")
    .textField("Texto (si es largo, pone varios carteles)", "Ej: Bienvenidos a la base de los stickmans")
    .dropdown("¿Quién lo pone?", ["Yo (adelante mío)", ...lista.map((e) => nombreDe(e))], 0);
  const r = await mostrar(f, p);
  if (r.canceled || !String(r.formValues[0] ?? "").trim()) return;
  const quien = r.formValues[1] > 0 ? lista[r.formValues[1] - 1] : undefined;
  ponerCartel({ texto: r.formValues[0], quien: quien ? nombreDe(quien) : undefined }, p);
  if (quien) decir(quien, azar(pjDe(quien).si));
}

async function menuConstruir(p) {
  const claves = Object.keys(ESTRUCTURAS);
  const f = new ActionFormData().title("Construir").body("Se construye adelante tuyo (mirá hacia donde la querés). La hace el stickman más cercano.");
  for (const k of claves) f.button(NOMBRES_ESTRUCTURAS[k]);
  const r = await mostrar(f, p);
  if (r.canceled) return;
  const quien = masCercano(stickmansCerca(p, 24), p);
  construir({ estructura: claves[r.selection], quien: quien ? nombreDe(quien) : undefined }, p);
  if (quien) decir(quien, azar(pjDe(quien).si));
}

async function menuBatallas(p) {
  const f = new ActionFormData().title("Batallas")
    .button("Los 4 colores vs The Dark Lord", "textures/items/tdl_icon")
    .button("The Chosen One vs The Second Coming", "textures/items/tco_icon")
    .button("Elegir dos luchadores…", "textures/items/diamond_sword")
    .button("Todos los cercanos: ¡todos contra todos!", "textures/items/minecart_tnt")
    .button("Construir arena", "textures/items/iron_pickaxe")
    .button("§aDetener todas las peleas", "textures/items/totem");
  const r = await mostrar(f, p);
  if (r.canceled) return;
  const lugar = (dx) => { const m = marco(p, 7); const l = m.a(dx, 0, 0); return { x: l.x + 0.5, y: p.location.y + 0.2, z: l.z + 0.5 }; };
  const pelea = (ladoA, ladoB) => {
    const A = ladoA.map((k, i) => invocar(k, p, { loc: lugar(-4 - i), act: "rojo", modo: "libre", domar: false })).filter(Boolean);
    const B = ladoB.map((k, i) => invocar(k, p, { loc: lugar(4 + i), act: "azul", modo: "libre", domar: false })).filter(Boolean);
    system.runTimeout(() => {
      for (const e of [...A, ...B]) aplicarAct(e, A.includes(e) ? "rojo" : "azul");
      if (A[0] && B[0]) { decir(A[0], "¡A pelear!"); decir(B[0], azar(pjDe(B[0]).si)); provocar(A[0], B[0]); provocar(B[0], A[0]); }
      for (const pl of jugadores()) try { pl.onScreenDisplay.setTitle("§c¡PELEA!", { subtitle: "§7rojo vs azul", fadeInDuration: 5, stayDuration: 30, fadeOutDuration: 10 }); } catch { /* */ }
    }, 30);
  };
  switch (r.selection) {
    case 0: pelea(["red", "blue", "green", "yellow"], ["tdl"]); break;
    case 1: pelea(["tco"], ["tsc"]); break;
    case 2: {
      const nombres = PJ.map((x) => x.n);
      const m = await mostrar(new ModalFormData().title("Elegir luchadores").dropdown("Equipo rojo", nombres, 0).slider("Cantidad rojo", 1, 4, 1, 1).dropdown("Equipo azul", nombres, 5).slider("Cantidad azul", 1, 4, 1, 1), p);
      if (m.canceled) return;
      const [a, na, b, nb] = m.formValues;
      pelea(Array(na).fill(PJ[a].k), Array(nb).fill(PJ[b].k));
      break;
    }
    case 3: {
      const lista = stickmansCerca(p, 32);
      lista.forEach((e, i) => aplicarAct(e, i % 2 ? "azul" : "rojo"));
      for (let i = 0; i + 1 < lista.length; i += 2) { provocar(lista[i], lista[i + 1]); provocar(lista[i + 1], lista[i]); }
      break;
    }
    case 4: construir({ estructura: "arena" }, p); break;
    case 5: for (const e of stickmansCerca(p, 64)) aplicarAct(e, e.getDynamicProperty("ava:dueno") ? "amigo" : "neutral"); p.sendMessage("§aPaz restablecida."); break;
  }
}

async function menuAjustes(p) {
  const estado = puenteActivo()
    ? `§aConectado§r\nModelo: §f${infoPuente.modelo}§r\nPuente v${infoPuente.version}\nAnfitrión: ${host()?.name ?? "?"}`
    : "§6Sin conexión.§r\n\nPara IA real (Groq):\n1) Abrí Termux y ejecutá: §fnode puente.js§r\n2) En Ajustes > General desactivá \"Requerir WebSockets cifrados\"\n3) Con trucos activados, escribí en el chat:\n§f/connect localhost:50505";
  const f = new ModalFormData().title("IA y ajustes")
    .toggle(`Estado del cerebro IA:\n${estado}\n\nAparición natural de stickmans`, ajustes.natural)
    .toggle("Charla espontánea en modo local", ajustes.charla)
    .toggle("Burbujas de diálogo sobre la cabeza", ajustes.burbujas)
    .toggle("§cBorrar TODOS los stickmans cargados", false);
  const r = await mostrar(f, p);
  if (r.canceled) return;
  const [nat, ch, bu, borrar] = r.formValues;
  ajustes = { natural: nat, charla: ch, burbujas: bu };
  guardarAjustes();
  if (borrar) {
    const c = await mostrar(new MessageFormData().title("¿Seguro?").body("Se borran todos los stickmans cerca de los jugadores.").button1("No").button2("§cSí, borrar"), p);
    if (!c.canceled && c.selection === 1) { const l = todosStickmans(); l.forEach((e) => { try { e.remove(); } catch { /* */ } }); p.sendMessage(`§7${l.length} stickmans borrados.`); }
  }
  p.sendMessage("§aAjustes guardados.");
}

async function menuAyuda(p) {
  const f = new ActionFormData().title("Ayuda").body([
    "§lQué hace este addon§r",
    "Stickmans de Animator vs Animation (Red, Blue, Green, Yellow, TCO, TDL, TSC, Victim, King Orange, Purple, Pink, Deep Blue y Corn Dog Guy) con cerebro.",
    "",
    "§lCon IA (Groq)§r: abrí el puente en Termux, escribí /connect localhost:50505 y hablales por el chat. Entienden lo que pedís: construir lo que imagines, poner carteles, pelear, seguirte, dar ítems, cambiar el clima, usar poderes y recordar cosas.",
    "",
    "§lSin IA§r: igual funcionan con el bot local y con esta tableta.",
    "",
    "§lTips§r",
    "• Tocá un stickman con la mano vacía para su menú.",
    "• Galletitas, pan o torta los domesticás y curan.",
    "• Ejemplos: \"Red, poné un cartel que diga Base Secreta\", \"construyan una torre\", \"TDL vs TCO a pelear\", \"Blue, armá un castillo de piedra\".",
    "• Chat: !ia ayuda muestra comandos del puente.",
  ].join("\n")).button("Volver");
  const r = await mostrar(f, p);
  if (!r.canceled) menuPrincipal(p);
}

async function menuStickman(p, e) {
  if (!valido(e)) return;
  const pj = pjDe(e);
  const f = new ActionFormData().title(etiqueta(e))
    .body(`${pj.pres}\n\nVida: ${vidaDe(e)} · Modo: ${modoDe(e)} · Actitud: ${actDe(e)}`)
    .button("Hablar", "textures/items/book_writable")
    .button("Órdenes", "textures/items/lead")
    .button(modoDe(e) === "seguir" ? "Quedate acá" : "Seguime", "textures/items/lead")
    .button("Bailar", "textures/items/record_cat");
  const r = await mostrar(f, p);
  if (r.canceled || !valido(e)) return;
  if (r.selection === 0) return menuHablar(p, e);
  if (r.selection === 1) return menuOrdenes(p, e);
  if (r.selection === 2) { ejecutarSobre(e, { a: modoDe(e) === "seguir" ? "quieto" : "seguir" }, p); decir(e, azar(pj.si)); }
  if (r.selection === 3) ponerAnim(e, 1, 200);
}

// -------------------------------------------------------------------- eventos
world.beforeEvents.itemUse.subscribe((ev) => {
  if (ev.itemStack?.typeId !== TABLETA) return;
  const p = ev.source;
  system.run(() => menuPrincipal(p).catch((err) => log("menu", err)));
});

world.beforeEvents.playerInteractWithEntity.subscribe((ev) => {
  if (ev.target?.typeId !== TIPO) return;
  const item = ev.itemStack?.typeId;
  if (item && item !== TABLETA) return;
  ev.cancel = true;
  const p = ev.player, e = ev.target;
  system.run(() => menuStickman(p, e).catch((err) => log("menu stickman", err)));
});

world.afterEvents.entitySpawn.subscribe((ev) => {
  const e = ev.entity;
  if (!valido(e) || e.typeId !== TIPO) return;
  system.runTimeout(() => {
    if (!valido(e)) return;
    if (e.getDynamicProperty("ava:propio")) return;
    if (!ajustes.natural && ev.cause === "Spawned") { try { e.remove(); } catch { /* */ } return; }
    if (!e.getDynamicProperty("ava:act")) {
      e.setDynamicProperty("ava:act", "neutral");
      e.setDynamicProperty("ava:modo", "libre");
    }
    try { e.nameTag = etiqueta(e); } catch { /* */ }
  }, 2);
});

const ultimoGolpe = new Map();
world.afterEvents.entityHurt.subscribe((ev) => {
  const e = ev.hurtEntity;
  if (e?.typeId !== TIPO || !valido(e)) return;
  const atac = ev.damageSource?.damagingEntity;
  if (atac?.typeId !== "minecraft:player") return;
  const ahora = Date.now();
  if (ahora - (ultimoGolpe.get(e.id) ?? 0) < 9000) return;
  ultimoGolpe.set(e.id, ahora);
  if (alPuente({ t: "golpe", q: nombreDe(e), j: atac.name })) return;
  const pj = pjDe(e);
  const frases = pj.k === "tdl" || pj.k === "king_orange" ? ["¿Te atreves a tocarme?", "Error grave, mortal."] : pj.k === "victim" ? ["¡AY! ¿Por qué siempre a mí?", "¡Auch!"] : ["¡Ey! ¿Por qué me pegás?", "¡Auch! Eso dolió.", "¡Pará!"];
  decir(e, azar(frases));
});

world.afterEvents.entityDie.subscribe((ev) => {
  const e = ev.deadEntity;
  if (e?.typeId !== TIPO) return;
  let n = "Un stickman";
  try { n = nombreDe(e); } catch { /* */ }
  const por = ev.damageSource?.damagingEntity;
  let porN = "";
  try { porN = por ? (por.typeId === "minecraft:player" ? por.name : por.typeId === TIPO ? nombreDe(por) : por.typeId.replace("minecraft:", "")) : ""; } catch { /* */ }
  world.sendMessage(`§8☠ ${n} fue derrotado${porN ? " por " + porN : ""}.`);
  alPuente({ t: "muerte", q: n, por: porN });
});

world.afterEvents.playerSpawn.subscribe((ev) => {
  if (!ev.initialSpawn) return;
  const p = ev.player;
  system.runTimeout(() => {
    try {
      if (!p.getDynamicProperty("ava:tableta_dada")) {
        p.getComponent("minecraft:inventory")?.container?.addItem(new ItemStack(TABLETA, 1));
        p.setDynamicProperty("ava:tableta_dada", true);
        p.sendMessage("§b[AvA IA]§r Te di la §bTableta IA AvA§r. Usala para invocar stickmans, darles órdenes y hablarles.");
      }
      p.sendMessage("§b[AvA IA]§r Para IA real: puente en Termux + §f/connect localhost:50505§r (más info en la tableta → Ayuda).");
    } catch (err) { log("bienvenida", err); }
  }, 60);
});

// ------------------------------------------------------------- bucles
// Contexto para el puente + limpieza del buzón
system.runInterval(() => {
  actualizarContexto();
  const ahora = Date.now();
  for (const [id, b] of buzon) if (ahora - b.t > 30000) quitarDelBuzon(id);
  for (const [id, p] of partes) if (ahora - p.t > 20000) partes.delete(id);
  if (hostId && !puenteActivo() && ultimoLatido) { ultimoLatido = 0; mensajeSistema("El cerebro IA dejó de responder. Modo local activado."); }
}, 40);

// Seguir al dueño aunque falle la API de domesticar (teletransporte si queda lejos)
system.runInterval(() => {
  for (const p of jugadores()) {
    for (const e of stickmansCerca(p, 128)) {
      try {
        if (modoDe(e) !== "seguir" || e.getDynamicProperty("ava:dueno") !== p.name) continue;
        if (dist(e.location, p.location) > 18) e.teleport(frente(p, -2), { dimension: p.dimension });
      } catch { /* */ }
    }
  }
}, 30);

// Charla espontánea en modo local
system.runInterval(() => {
  if (puenteActivo() || !ajustes.charla) return;
  const p = azar(jugadores());
  if (!p) return;
  const cerca = stickmansCerca(p, 14);
  if (!cerca.length || Math.random() < 0.5) return;
  const e = azar(cerca);
  decir(e, azar(pjDe(e).frases));
  if (Math.random() < 0.3) ponerAnim(e, azar([1, 2]), 80);
}, 20 * 75);

system.run(() => {
  cargarAjustes();
  log(`v${VERSION} cargado`);
});
