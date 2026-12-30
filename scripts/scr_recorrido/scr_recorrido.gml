/// scr_recorrido — visita guiada del laboratorio y del hábitat: un cursor toca los botones y una tarjeta los explica.
/// La primera vez se ofrece con una invitación; después se repite con el botón ? RECORRIDO.
/// Cada paso lleva una lista de órdenes: ["say", texto], ["hl", [zonas]], ["move", zona], ["tap", zona, acción], ["gate"], ["fn", función], ["undo", función].
/// Una zona es "m:nombre" (rectángulo apuntado con ui_mark) o el principio de la acción de uno o varios botones.
/// En los textos, *así* se resalta y [W] se dibuja como tecla.

global.tour = { active: false, kind: "lab", i: 0, steps: [], ph: [], ops: [], hl: [], text: "", gate: false, wait: 0, ok: false, undo: undefined, t0: 0, top: false, placed: false, peek: false, goal: "", cur: undefined, act: undefined, base: [0, 0], card: [0, 0, 0, 0], tame: false, demo: false, lab_t: -1, menu: false, solo: false };

/// Apunta dónde está una zona sin botón propio, para poder señalarla. sk: clave del panel con desplazamiento que la contiene
function ui_mark(key, X, Y, W, H, sk = undefined) {
	if (!global.tour.active) return;
	global.hud_rects[$ key] = [X, Y, W, H, current_time, sk, sk != undefined ? global.ui_clip : undefined];
}
function tour_rect(z) {
	if (string_copy(z, 1, 2) == "m:") {
		var R = global.hud_rects[$ string_delete(z, 1, 2)];
		if (R == undefined || current_time - R[4] > 250) return undefined;
		var C = R[6];
		if (C == undefined) return R;
		var y1 = max(R[1], C[1]), y2 = min(R[1] + R[3], C[1] + C[3]);
		return y2 - y1 > 4 ? [R[0], y1, R[2], y2 - y1] : undefined;
	}
	var B = global.ui_btns, n = string_length(z), x1 = infinity, y0 = infinity, x2 = -infinity, y3 = -infinity;
	for (var i = 0; i < array_length(B); i++) { var b = B[i];
		if (string_copy(b.act, 1, n) == z) { x1 = min(x1, b.x); y0 = min(y0, b.y); x2 = max(x2, b.x + b.w); y3 = max(y3, b.y + b.h); } }
	return x2 > x1 ? [x1, y0, x2 - x1, y3 - y0] : undefined;
}
/// Desplaza su panel lo justo para que la zona se vea
function tour_ver(z) {
	if (string_copy(z, 1, 2) != "m:") return;
	var R = global.hud_rects[$ string_delete(z, 1, 2)];
	if (R == undefined || R[5] == undefined || R[6] == undefined || current_time - R[4] > 250) return;
	var C = R[6], d = 0;
	if (R[1] < C[1]) d = R[1] - C[1]; else if (R[1] + R[3] > C[1] + C[3]) d = min(R[1] - C[1], R[1] + R[3] - C[1] - C[3]);
	if (d != 0) global.ui_scroll[$ R[5]] = max(0, ui_scroll_get(R[5]) + d);
}

/// Abre una pestaña como lo haría el jugador: primero su apartado y, si no es la primera, la pestaña de arriba
function tour_nav(t) {
	return ["fn", method({ t: t }, function() {
		var H = global.LAB_HUBS[lab_hub_de(t)], O = [["tap", "m:nav_" + H.id, "lab:tab:" + H.tabs[0][0]]];
		if (H.tabs[0][0] != t) array_push(O, ["tap", "m:tab_" + t, "lab:tab:" + t]);
		return O; })];
}
function tour_a_jugar() { if (global.lab.modal != undefined && global.lab.modal.kind == "rolestats") global.lab.modal = undefined; global.lab.tab = "play"; }
function tour_pasos_lab() {
	return [
		{ ph: 0, t: "BIENVENIDO AL LABORATORIO", hl: ["m:perfil"], say: "Aquí preparas tu célula antes de cada partida. Yo toco los botones por ti y tú solo miras. Cuando sea *tu turno*, te aviso." },
		{ ph: 1, t: "TU CÉLULA", hl: ["m:escenario"], say: "Esta es la pestaña *JUGAR*: tu célula, vista al microscopio.",
			demo: [["move", "lab:poke"], ["gate"], ["say", "Arriba están su *nombre* y su *rol*. Para cambiarlos, abre *PERSONAJES*."], ["hl", ["m:titulo"]], ["move", "m:titulo"]] },
		{ ph: 1, t: "TUS PERSONAJES", hl: ["m:nav_char"], say: "En *PERSONAJES* están todos los organismos del juego.",
			demo: [["undo", tour_a_jugar], tour_nav("races"), ["hl", ["gal:usa:"]], ["say", "*ELEGIR* lo pone en tu célula. Los que faltan se consiguen con *cartas* en los cofres."], ["move", "gal:usa:"], ["gate"],
				["hl", ["gal:col:"]], ["say", "Los *colores* son gratis para todos."], ["move", "gal:col:"], ["gate"], ["hl", ["gal:ver:r_"]], ["say", "*FICHA* enseña sus estadísticas, sus habilidades en movimiento y tus *builds*."], ["move", "gal:ver:r_"]] },
		{ ph: 1, t: "ORGANISMO Y ROL", hl: ["m:nav_char"], say: "Abro *ROL Y NIVEL*, donde eliges *organismo* y *rol*.",
			demo: [["undo", tour_a_jugar], tour_nav("char"), ["hl", ["lab:inspect:"]], ["say", "Cada *organismo* tiene su propia habilidad y sus propias estadísticas."], ["move", "lab:inspect:"], ["gate"],
				["hl", ["m:c_hab"]], ["say", "Esta es su *habilidad especial*: la usarás con una tecla durante la partida."], ["move", "m:c_hab"], ["gate"],
				["hl", ["m:c_barras"]], ["say", "Estas barras resumen qué tan fuerte es *con tu rol*: lo que sube se ve en verde y lo que baja, en rojo."], ["move", "m:c_barras"]] },
		{ ph: 1, t: "ELIGE UN ORGANISMO", tab: "char", hl: ["lab:inspect:"], say: "*TU TURNO:* toca un organismo. Cada uno tiene otra habilidad y otras estadísticas.",
			goal: "Toca un organismo", watch: "lab:inspect:",
			demo: [["fn", function() { var L = lab_owned_races(), r = L[0]; for (var i = 0; i < array_length(L); i++) if (L[i] != ST.inspectRace) { r = L[i]; break; } return [["tap", "lab:inspect:" + r, "lab:inspect:" + r]]; }]],
			ok: "Mira cómo cambia su *habilidad* y sus barras. La ★ marca buena afinidad con tu rol; el número de un candado es su costo en *ADN*.", ok_hl: ["m:c_hab", "m:c_barras"] },
		{ ph: 1, t: "ESTADÍSTICAS DEL ROL", hl: ["m:nav_char"], say: "Ahora los *roles*, en la misma pantalla.",
			demo: [["undo", tour_a_jugar], tour_nav("char"), ["hl", ["m:c_barras"]], ["say", "Cada rol mueve tus barras: lo *verde* sube y lo *rojo* baja, con la misma escala que VEL, VID y ATQ. Toca un rol y mira cómo se mueven."], ["move", "m:c_barras"], ["gate"],
				["hl", ["lab:rolestats"]], ["say", "Si quieres los valores exactos, pulso *NÚMEROS*…"], ["tap", "lab:rolestats", "lab:rolestats"],
				["fn", function() {
					var S = [["VELOCIDAD", "qué tan rápido nadas"], ["VIDA MÁX.", "cuánto aguantas antes de caer"], ["DAÑO / TIRO", "lo que quita cada disparo"], ["DAÑO / SEG.", "el daño total por segundo"], ["CADENCIA", "cada cuántos segundos disparas"], ["CAPACIDAD", "cuánta biomasa puedes cargar"], ["VISIÓN", "qué tan lejos ves"]], O = [];
					for (var i = 0; i < 7; i++) array_push(O, ["say", "*" + S[i][0] + "*: " + S[i][1] + "."], ["hl", ["mod:none", "m:rs_" + string(i)]], ["move", "m:rs_" + string(i)], ["gate"]);
					return O; }],
				["say", "Eso es todo: *base → con rol*. La vida no cambia por rol."], ["gate"], ["fn", function() { global.lab.modal = undefined; }], ["hl", ["m:c_barras"]]] },
		{ ph: 1, t: "ELIGE UN ROL", tab: "char", hl: ["lob:role:"], say: "*TU TURNO:* toca un rol. Cada rol cambia qué haces en el equipo.",
			goal: "Toca un rol", watch: "lob:role:",
			demo: [["fn", function() { var r = ST.custom.role == "scout" ? "harvester" : "scout"; return [["tap", "lob:role:" + r, "lob:role:" + r]]; }]],
			ok: "¡Bien! Cada rol da una *ventaja propia* (la franja de abajo) y cambia tus estadísticas.", ok_hl: ["m:c_ventaja"] },
		{ ph: 2, t: "DIFICULTAD", hl: ["lab:diff"], say: "La *IA rival* tiene 4 niveles de dureza.",
			demo: [["undo", function() { global.lab.diffOpen = false; }], ["tap", "lab:diff", "lab:diff"], ["fn", function() { global.lab.diffOpen = true; }], ["hl", ["lob:diff:"]],
				["say", "*NORMAL*: ideal para aprender. Recompensa: ADN x1."], ["move", "lob:diff:normal"], ["gate"],
				["say", "*DIFÍCIL*: la IA manda más cazadores. Recompensa: ADN x1.5."], ["move", "lob:diff:hard"], ["gate"],
				["say", "*PESADILLA*: la IA es más rápida y las criaturas más fuertes. Recompensa: ADN x2.2."], ["move", "lob:diff:nightmare"], ["gate"],
				["say", "*EXTINCIÓN*: el máximo desafío. Recompensa: ADN x3."], ["move", "lob:diff:extinction"], ["gate"]] },
		{ ph: 2, t: "¡A JUGAR!", hl: ["lob:play"], say: "Al terminar de prepararte, empiezas aquí.",
			demo: [["say", "*JUGAR*: empieza una partida contra la IA rival."], ["move", "lob:play"], ["gate"], ["say", "*JUGAR CON ALIADOS*: sumas compañeros controlados por la IA a tu equipo."], ["hl", ["m:aliados"]], ["move", "m:aliados"]] },
		{ ph: 3, t: "ADN Y NÚCLEOS", hl: ["m:p_dna", "m:p_gem"], say: "Aquí está tu dinero.",
			demo: [["say", "*ADN*: lo ganas jugando. Sirve para comprar y desbloquear organismos."], ["move", "m:p_dna"], ["gate"], ["say", "*NÚCLEOS*: la moneda especial de la tienda."], ["move", "m:p_gem"]] },
		{ ph: 3, t: "LA TIENDA", hl: ["m:nav_shop"], say: "Voy a abrir la *TIENDA*.",
			demo: [["undo", tour_a_jugar], tour_nav("shop"), ["say", "Aquí todo funciona con *cofres*: cuanto más raro el cofre, mejor el botín. Te enseño las secciones:"], ["fn", tour_tienda], ["tap", "m:tab_bank", "lab:tab:bank"], ["fn", tour_tienda]] },
		{ ph: 3, t: "TIENDA DEL HÁBITAT", hl: ["m:nav_deco"], say: "En *HÁBITAT* compras lo que pones en tu placa.",
			demo: [["undo", tour_a_jugar], tour_nav("deco"), ["hl", ["gal:f:deco:"]], ["say", "*Cultivos*, *comida*, sustratos, pasto, tierra y líquidos, árboles y decoración."], ["move", "gal:f:deco:"], ["gate"], tour_nav("pets"), ["hl", ["m:tab_pets"]], ["say", "En *CRIATURAS* están los huevos de mascota y los objetos."], ["gate"], ["hl", ["m:p_hab"]], ["say", "Con la *flor* de arriba entras a tu hábitat."], ["move", "m:p_hab"]] },
		{ ph: 3, t: "MI CÉLULA", hl: ["m:nav_char"], say: "Ahora, el *editor* de tu célula.",
			demo: [["undo", tour_a_jugar], tour_nav("locker"), ["hl", ["lab:ecat:"]], ["say", "Cada categoría cambia una parte de tu célula. Pruebo algunas:"],
				["fn", function() { var O = []; for (var i = 0; i < 4; i++) { var C = global.EDITOR_CATS[i], a = "lab:ecat:" + C.id;
					array_push(O, ["say", "*" + C.label + "*: toca una opción de abajo y la verás aplicada al instante."], ["tap", a, a], ["hl", ["lab:ecat:", "lab:opt:", "m:editor"]], ["gate"]); } return O; }],
				["say", "*ALEATORIO* prueba combinaciones al azar. Es solo estético: no cambia tus estadísticas."], ["hl", ["lab:random"]], ["move", "lab:random"]] },
		{ ph: 3, t: "MI COLECCIÓN", hl: ["m:nav_char"], say: "Todo lo que has conseguido queda en *MI COLECCIÓN*.",
			demo: [["undo", tour_a_jugar], tour_nav("coll"), ["hl", ["gal:f:coll:"]], ["say", "El corazón de una tarjeta la guarda en *DESEOS*. En *TALLER* canjeas tus repetidos."], ["move", "gal:f:coll:wish"]] },
		{ ph: 3, t: "ESCUADRÓN", hl: ["m:tab_squad"], say: "Esta pestaña es tu *escuadrón*.",
			demo: [["undo", tour_a_jugar], tour_nav("squad"), ["hl", ["lab:addbot"]], ["say", "Aquí sumas *aliados* de la IA y eliges su organismo y su rol."], ["move", "lab:addbot"]] },
		{ ph: 4, t: "MISIONES DIARIAS", hl: ["m:nav_quests"], say: "En *PREMIOS* están las misiones diarias y los logros.",
			demo: [["undo", tour_a_jugar], tour_nav("quests"), ["say", "Cada misión da una *recompensa* por jugar. Vuelve cada día por otras nuevas."], ["hl", ["m:misiones"]]] },
		{ ph: 4, t: "¡LISTO!", hl: ["lob:play"], extra: ["TUTORIAL DE PARTIDA ▶", function() { tour_fin(true); tutorial_start(); }],
			say: "Ya conoces el laboratorio. Este recorrido se repite cuando quieras desde el botón *? RECORRIDO* de arriba. Tu hábitat tiene el suyo: entra con la *flor* de arriba y pulsa *? RECORRIDO* allí dentro. Lo siguiente es el *tutorial de partida*: es sin riesgo, aquí no puedes perder." }
	];
}
/// Secciones que tiene hoy la tienda (MIS COFRES solo aparece si hay alguno)
function tour_tienda() {
	var H = { "OFERTAS DIARIAS": "Ofertas diarias: un cofre gratis cada pocas horas y tres ofertas que cambian cada día.", "MIS COFRES": "Mis cofres: los cofres que ganaste. Ábrelos cuando quieras.",
		"COFRES": "Cofres: cada categoría tiene su propia tabla de recompensas. La rareza mejora la calidad y la cantidad.", "TALLER": "Taller: los repetidos de cosméticos y tecnología se convierten en recursos propios que puedes canjear.",
		"ADN": "ADN: sirve para subir de nivel a tus personajes y para cofres normales. Puedes canjearlo por núcleos o comprarlo.", "NÚCLEOS": "Núcleos: la moneda premium para cofres épicos y legendarios.", "APOYA EL JUEGO": "Donar: apoya el desarrollo del juego con un aporte voluntario." };
	var O = [], S = global.shop_secs;
	for (var i = 0; i < array_length(S); i++) array_push(O, ["say", H[$ S[i][0]] ?? ""], ["hl", ["m:sec_" + string(i)]], ["gate"]);
	return O;
}
function tour_pasos_hab() {
	var T = global.IS_TOUCH, R = [["crops", "*CULTIVOS*: dan comida y EXP."], ["fauna", "*CRIANZA*: tus mascotas."], ["eggs", "*HUEVOS*: se incuban aquí."], ["enclosure", "*DEFENSA*: Corral y muros."], ["decor", "*DECORACIÓN*: dale estilo."], ["theme", "*SUSTRATO*: cambia el fondo."]];
	var cerrar = function() { ST.habitatTrayOpen = false; }, O = [["undo", cerrar], ["fn", cerrar]];
	for (var i = 0; i < 6; i++) { var a = "hab:cat:" + R[i][0]; array_push(O, ["say", R[i][1]], ["tap", a, a], ["hl", [a, "m:bandeja"]], ["gate"]); }
	array_push(O, ["fn", cerrar], ["hl", ["m:muelle"]], ["say", "Elige un objeto y toca la placa."]);
	return [
		{ ph: 0, t: "BIENVENIDO A TU HÁBITAT", hl: ["m:h_estado"], say: "Esta es tu *Placa de Petri*: tu base privada. Yo toco los botones y tú miras. Cuando sea *tu turno*, te aviso." },
		{ ph: 1, t: "MUÉVETE POR LA PLACA", hl: T ? [] : ["m:h_pista"], say: T ? "*TU TURNO:* arrastra un dedo para *nadar*. Un toque corto interactúa." : "*TU TURNO:* [W] [A] [S] [D] para caminar. Clic interactúa.",
			goal: "Muévete un poco", poll: true, ok: "¡Eso es! Tu célula recorre toda la placa.", ok_hl: [] },
		{ ph: 2, t: "BARRA DE HERRAMIENTAS", hl: ["m:muelle"], say: "Cada categoría abre una bandeja de objetos.", demo: O },
		{ ph: 3, t: "SALUD Y ATAJOS", hl: ["m:h_estado"], say: "Aquí ves la *vida* de tu placa.",
			demo: [["move", "m:h_estado"], ["gate"], ["say", "*¡PARÁSITOS!* = ataque. Defiéndete con tus mascotas."], ["gate"], ["hl", ["hab:feed"]], ["say", "*ALIMENTAR* [F] : comida para tus mascotas."], ["tap", "hab:feed", "hab:feed"], ["gate"],
				["say", "*TIENDA*: compra sin salir."], ["hl", ["hab:shop"]], ["move", "hab:shop"], ["gate"], ["say", "*OLEADA*: llama un ataque (2 núcleos)."], ["hl", ["hab:raid"]], ["move", "hab:raid"], ["gate"], ["say", "*QUITAR*: borra objetos."], ["hl", ["hab:erase"]], ["move", "hab:erase"], ["gate"]] },
		{ ph: 3, t: "DOMESTICAR", hl: [], say: "Sale al meter una criatura *salvaje* en un Corral.",
			demo: [["undo", function() { global.tour.tame = false; }], ["fn", function() { global.tour.tame = true; }], ["hl", ["m:h_doma"]], ["move", "m:h_doma"], ["gate"], ["say", "Dale su *comida favorita* para subir la *PROB.* Tienes 5 intentos."], ["gate"], ["say", "Pulsa *DOMESTICAR* [T] ."], ["hl", ["hab:tame"]], ["move", "hab:tame"]] },
		{ ph: 3, t: "ALIMENTAR Y FUERZA", hl: ["m:h_estado"], say: "Una salvaje o parásita *pura* conserva toda su fuerza si crece comiendo a los suyos. La comida normal la alimenta, pero no basta." },
		{ ph: 3, t: "APAREAMIENTO", hl: ["m:h_estado"], say: "Coloca el *Corral de Apareamiento* (pestaña DEFENSA) y une dos adultas de la misma especie. La cría puede heredar sus habilidades." },
		{ ph: 4, t: "VOLVER AL LABORATORIO", hl: ["hab:exit"], extra: ["VOLVER AL LAB ▶", function() { tour_fin(true); if (ST.habitatMode) habitat_toggle(false); }],
			say: "Para salir usa el botón *VOLVER AL LAB* de arriba (o [Esc] ). Este recorrido se repite con *? RECORRIDO* cuando estés en el hábitat." }
	];
}

// ---------- marcha ----------
/// menu: abre la lista de temas en lugar de empezar por el primer paso
function lab_tour_start(menu = false) {
	var T = global.tour;
	if (T.active || ST.mode != "lobby") return;
	T.kind = ST.habitatMode ? "hab" : "lab";
	T.ph = T.kind == "hab" ? ["BIENVENIDA", "MOVERSE", "HERRAMIENTAS", "TU PLACA", "FINAL"] : ["BIENVENIDA", "TU CÉLULA", "A JUGAR", "PERSONALIZA", "FINAL"];
	T.steps = T.kind == "hab" ? tour_pasos_hab() : tour_pasos_lab();
	T.active = true; T.i = 0; T.t0 = current_time; T.undo = undefined; T.cur = undefined;
	ayuda_guardar(T.kind);
	T.solo = false; T.menu = false;
	tour_mostrar();
	if (menu) tour_menu();
}
/// Lista de temas: el recorrido completo o un solo paso
function tour_menu() {
	var T = global.tour;
	tour_deshacer(); T.menu = true; T.hl = []; T.cur = undefined; T.act = undefined; T.ops = []; T.gate = false; T.tame = false;
	if (T.kind == "lab") { global.lab.tab = "play"; global.lab.modal = undefined; }
}
function tour_deshacer() { var u = global.tour.undo; global.tour.undo = undefined; if (u != undefined) u(); }
function tour_ir(i) { var T = global.tour; if (T.solo && i > T.i) { T.solo = false; tour_menu(); return; } if (i >= array_length(T.steps)) { tour_fin(true); return; } T.i = max(0, i); tour_mostrar(); }
function tour_mostrar() {
	var T = global.tour, s = T.steps[T.i];
	tour_deshacer();
	T.ok = false; T.gate = false; T.act = undefined; T.cur = undefined; T.placed = false; T.peek = false; T.text = s.say; T.goal = s[$ "goal"] ?? ""; T.demo = false;
	T.hl = s.hl; T.place = true; T.wait = 0.16; T.ops = [];
	if (T.kind == "lab") { global.lab.tab = s[$ "tab"] ?? "play"; global.lab.modal = undefined; global.lab.diffOpen = false;
		if (s[$ "goal"] != undefined && s[$ "tab"] != undefined) global.ui_scroll[$ s.tab] = 0; }   // "tu turno": lo que hay que tocar está arriba del panel
	if (s[$ "poll"] != undefined) T.base = [ST.habitatPlayer.x, ST.habitatPlayer.y];
	if (s[$ "goal"] == undefined && s[$ "demo"] != undefined) T.ops = array_concat([], s.demo);
}
function tour_exito() {
	var T = global.tour, s = T.steps[T.i];
	if (T.ok) return;
	T.ok = true; sfx_play("levelUp"); T.goal = "✓ ¡MUY BIEN!";
	if (s[$ "ok"] != undefined) T.text = s.ok;
	if (array_length(s[$ "ok_hl"] ?? []) > 0) { T.hl = s.ok_hl; T.place = true; tour_ver(T.hl[0]); }
}
/// Avisa de cada botón pulsado (por el jugador o por el cursor de la visita)
function tour_pulsado(act) {
	var T = global.tour;
	if (!T.active || T.ok || T.menu) return;
	var w = T.steps[T.i][$ "watch"];
	if (w != undefined && string_copy(act, 1, string_length(w)) == w) tour_exito();
}
function tour_fin(finished) {
	var T = global.tour;
	if (!T.active) return;
	T.active = false; tour_deshacer(); T.cur = undefined; T.ops = []; T.tame = false;
	if (T.kind == "lab" && ST.mode == "lobby" && !ST.habitatMode) { global.lab.tab = "play"; global.lab.modal = undefined; }
	if (finished) pushToast(T.kind == "hab" ? "Recorrido del hábitat terminado." : "Recorrido terminado. ¡Buena suerte!");
}
function tour_mover(z) {
	var T = global.tour, c = T.cur;
	tour_ver(z);
	if (c == undefined) c = { x: view_w() / 2, y: view_h() - 40 };
	T.cur = { x: c.x, y: c.y, sx: c.x, sy: c.y, t: 0, z: z, tap: -1 };
}
function tour_paso(dt) {
	var T = global.tour;
	if (!T.active) return;
	var enHab = sget(ST, "habitatMode", false);
	if (ST.mode != "lobby" || global.tut.active || keyboard_check_pressed(vk_escape) || (current_time - T.t0 > 300 && enHab != (T.kind == "hab"))) { tour_fin(false); return; }
	if (T.menu) return;
	var s = T.steps[T.i], c = T.cur;
	if (s[$ "poll"] != undefined && !T.ok) {
		var d = dist(ST.habitatPlayer.x, ST.habitatPlayer.y, T.base[0], T.base[1]);
		T.goal = string(min(140, floor(d))) + "/140 de distancia"; if (d >= 140) tour_exito();
	}
	if (c != undefined) {
		c.t += dt; if (c.tap >= 0) c.tap += dt;
		var R = tour_rect(c.z);
		if (R != undefined) { var k = tour_curva(clamp(c.t / 0.9, 0, 1)); c.x = lerp(c.sx, R[0] + R[2] / 2, k); c.y = lerp(c.sy, R[1] + R[3] / 2, k); }
	}
	if (T.gate) return;
	if (T.wait > 0) { T.wait -= dt; return; }
	if (T.act != undefined) {   // toque en curso: llega, pulsa y espera a que se vea el resultado
		if (T.act.n == 0) { if (tour_rect(T.act.z) == undefined) { T.ops = []; T.act = undefined; return; } c.tap = 0; T.act.n = 1; T.wait = 0.5; return; }
		var a = T.act.a; T.act = undefined; T.wait = 0.9; sfx_play("click"); ui_action(a); return;
	}
	while (array_length(T.ops) > 0) {
		var o = T.ops[0]; array_delete(T.ops, 0, 1);
		switch (o[0]) {
			case "say": T.text = o[1]; break;
			case "hl": T.hl = o[1]; T.place = true; if (array_length(T.hl) > 0) tour_ver(T.hl[0]); break;
			case "move": tour_mover(o[1]); break;
			case "tap": tour_mover(o[1]); T.act = { z: o[1], a: o[2], n: 0 }; T.wait = 1.06; return;
			case "gate": T.gate = true; return;
			case "undo": T.undo = o[1]; break;
			case "fn": var f = o[1], r = f(); if (is_array(r)) T.ops = array_concat(r, T.ops); break;
		}
	}
}
/// cubic-bezier(.4, 0, .2, 1)
function tour_curva(v) {
	var a = 0, b = 1, m = v;
	for (var i = 0; i < 12; i++) { m = (a + b) / 2; var u = 1 - m; if (3 * u * u * m * 0.4 + 3 * u * m * m * 0.2 + m * m * m < v) a = m; else b = m; }
	return 3 * (1 - m) * m * m + m * m * m;
}
function lab_tour_action(parts) {
	var T = global.tour;
	if (parts[1] == "si") { lab_tour_start(); return; }
	if (parts[1] == "no") { ayuda_guardar(ST.habitatMode ? "hab" : "lab"); return; }
	if (!T.active) return;
	var s = T.steps[T.i];
	switch (parts[1]) {
		case "exit": tour_fin(false); break;
		case "menu": tour_menu(); sfx_play("tab"); break;
		case "tema": var te = real(parts[2]); T.menu = false; T.solo = false; T.i = 0; T.cur = undefined; if (te >= 0) { T.i = te; T.solo = true; } sfx_play("tab"); tour_mostrar(); break;
		case "phase": var j = T.i; while (j < array_length(T.steps) && T.steps[j].ph <= s.ph) j++; tour_ir(j); break;
		case "again": tour_mostrar(); break;
		case "back": tour_ir(T.i - 1); break;
		case "demo": T.demo = true; T.ops = array_concat([], s.demo); break;
		case "skip": tour_ir(T.i + 1); break;
		case "next": if (T.gate) T.gate = false; else tour_ir(T.i + 1); break;
		case "extra": var f = s.extra[1]; f(); break;
		case "peek": T.peek = !T.peek; break;
	}
}

// ---------- dibujo ----------
/// Reparte un texto con *resaltado* y [teclas] en líneas de [palabra, tipo, ancho]
/// Traduce por trozos (entre * y [teclas]), como los nodos de texto del original
function tour_tr(t) {
	if (global.lang == "es") return t;
	var out = "", seg = "", n = string_length(t);
	// la frase entera primero (el resaltado va donde le toca en cada idioma); si no está, trozo a trozo
	if (global.tr_dic != undefined) {
		var K = tr_up(t), e = global.tr_dic[$ K];
		if (e != undefined) return e[0];
		var num = string_digits(t);
		if (string_length(num) > 0 && string_length(num) < 4 && string_pos(num, K) > 0) {
			e = global.tr_dic[$ string_replace(K, num, "#")];
			if (e != undefined) return string_replace(e[0], "#", num);
		}
	}
	for (var i = 1; i <= n; i++) {
		var c = string_char_at(t, i), q = c == "[" ? string_pos_ext("]", t, i) : 0;
		if (c == "*" || q > 0) { out += tr(seg); seg = ""; if (q > 0) { out += "[" + tr(string_copy(t, i + 1, q - i - 1)) + "]"; i = q; } else out += c; }
		else seg += c;
	}
	return out + tr(seg);
}
function tour_lineas(t, px, W) {
	var P = string_split(tour_tr(t), "*"), L = [], cur = [], cw = 0, junto = false;
	global.tr_off++;
	cv_font("ps2p", px); var sp = cv_measure_text(" ");
	for (var i = 0; i < array_length(P); i++) {
		var S = tr_trozos(P[i]), suelto = S != undefined;   // chino y japonés: letra a letra, sin espacios
		if (!suelto) S = string_split(P[i], " ");
		for (var j = 0; j < array_length(S); j++) {
			if (j > 0 && !suelto) junto = false;
			var w = S[j], esp = suelto && string_char_at(w, string_length(w)) == " "; if (esp) w = string_trim(w);
			if (w == "") { junto = false; continue; }
			var n = string_length(w), key = n > 2 && string_char_at(w, 1) == "[" && string_char_at(w, n) == "]", ty = key ? 2 : (i mod 2);
			if (key) w = string_copy(w, 2, n - 2);
			var ww = cv_measure_text(w) + (key ? px * 0.9 + 4 : 0), g = (cw > 0 && !junto) ? sp : 0;
			if (cw + g + ww > W && cw > 0) { array_push(L, cur); cur = []; cw = 0; g = 0; }
			array_push(cur, [w, ty, cw + g, ww]); cw += g + ww; junto = !esp;
		}
	}
	if (array_length(cur) > 0) array_push(L, cur);
	global.tr_off--;
	return L;
}
function tour_texto(L, X, Y, px, lh) {
	global.tr_off++;
	for (var i = 0; i < array_length(L); i++) for (var j = 0; j < array_length(L[i]); j++) { var w = L[i][j], xx = X + w[2], yy = Y + i * lh + lh / 2;
		if (w[1] == 2) { fill_r(xx, yy - lh / 2 + 1, w[3], lh, "#0a0611"); fill_r(xx + 2, yy - lh / 2 + 3, w[3] - 4, lh - 6, "#321b55"); cr_plain(w[0], xx + w[3] / 2, yy, "#ffffff", px, "center", "middle", "ps2p"); }
		else cr_plain(w[0], xx, yy, w[1] ? "#7dffc4" : "#e4d8f5", px, "left", "middle", "ps2p"); }
	global.tr_off--;
}
/// Fila de botones: dos grupos a los lados, o en dos filas si no caben. Con measure solo devuelve la altura
function tour_botones(A, B, X, Y, W, measure) {
	var G = [A, B], ws = [-6, -6], g, i;
	cv_font("ps2p", 7.4);
	for (g = 0; g < 2; g++) for (i = 0; i < array_length(G[g]); i++) { G[g][i][4] = ceil(cv_measure_text(G[g][i][0])) + 24; ws[g] += G[g][i][4] + 6; }
	var dos = ws[0] + ws[1] + 8 > W;
	if (measure) return dos ? 62 : 27;
	for (g = 0; g < 2; g++) { var xx = (g == 1 && !dos) ? X + W - ws[1] : X, yy = Y + ((g == 1 && dos) ? 35 : 0);
		for (i = 0; i < array_length(G[g]); i++) { var b = G[g][i], hv = ui_btn(xx, yy, b[4], 27, b[1], b[3]) && b[3], bg = b[2] ? "#ffd45e" : "#321b55";
			cv_alpha(b[3] ? 1 : 0.35); fill_r(xx, yy, b[4], 27, "#0a0611"); fill_r(xx + 2, yy + 2, b[4] - 4, 23, hv ? mixHex(bg, "#ffffff", 0.2) : bg);
			cr_plain(b[0], xx + b[4] / 2, yy + 14, b[2] ? "#281b04" : "#c9b6e6", 7.4, "center", "middle", "ps2p"); cv_alpha(1); xx += b[4] + 6; } }
	return 0;
}
function tour_caja(X, Y, W, H, al = 0.97) {
	fill_r(X, Y + 4, W, H, "rgba(0,0,0,.5)");
	fill_r(X, Y, W, 3, "#7dffc4"); fill_r(X, Y + H - 3, W, 3, "#7dffc4"); fill_r(X, Y, 3, H, "#7dffc4"); fill_r(X + W - 3, Y, 3, H, "#7dffc4");
	fill_r(X + 3, Y + 3, W - 6, H - 6, cv_rgba(26, 11, 46, al));
	ui_btn(X, Y, W, H, "tour:none", false);
}
function lab_tour_draw(vw, vh) {
	var T = global.tour;
	if (!T.active) { tour_invitacion(vw, vh); return; }
	if (T.menu) { tour_temas(vw, vh); return; }
	var s = T.steps[T.i], hab = T.kind == "hab", i, col = (current_time div 300) mod 3 == 1 ? "#fff6c8" : "#ffd45e", first = undefined;
	for (i = 0; i < array_length(T.hl); i++) { var R = tour_rect(T.hl[i]); if (R == undefined) continue;
		if (first == undefined) first = R;
		cv_stroke_style(col); cv_line_width(3); cv_stroke_rect(R[0] - 4.5, R[1] - 4.5, R[2] + 9, R[3] + 9); }
	// tarjeta
	var W = hab ? min(560, vw - 240) : min(520, floor(vw * 0.94)), px = hab ? 9 : 8.3, lh = hab ? 14.4 : 15, IW = W - 34, P = T.peek ? [] : tour_lineas(T.text, px, IW), goal = T.peek ? "" : T.goal, tp = hab ? 9.6 : 11.8;
	var A = [["SALIR", "tour:exit", false, true, 0], ["TEMAS", "tour:menu", false, true, 0]], B = [["◀", "tour:back", false, T.i > 0 && !T.solo, 0]], fin = T.i == array_length(T.steps) - 1;
	if (!hab && !T.solo) array_push(A, ["SALTAR FASE ▶", "tour:phase", false, true, 0]);
	if (s[$ "demo"] != undefined || s[$ "goal"] != undefined) array_push(A, ["↻ REPETIR", "tour:again", false, true, 0]);
	if (s[$ "goal"] != undefined && s[$ "demo"] != undefined && !T.ok && !T.demo) array_push(B, ["HAZLO POR MÍ", "tour:demo", false, true, 0]);
	if (T.gate) array_push(B, ["SALTAR PASO ▶", "tour:skip", false, true, 0]);
	if (s[$ "extra"] != undefined) array_push(B, [s.extra[0], "tour:extra", true, true, 0]);
	array_push(B, [T.gate ? "CONTINUAR ▶" : (fin || T.solo ? "TERMINAR ✓" : "SIGUIENTE ▶"), "tour:next", true, true, 0]);
	var gap = hab ? 5 : 8, pad = hab ? 10 : 15, H = pad * 2 + (hab ? 0 : 8 + gap + 10 + gap) + 14 + gap + array_length(P) * lh + (array_length(P) > 0 ? gap : 0) + (goal != "" ? 24 + gap : 0) + tour_botones(A, B, 0, 0, IW, true);
	var X = hab ? 100 : round((vw - W) / 2), Y = hab ? 112 : (T.top ? 70 : vh - 82 - H);
	if (!hab && T.place && first != undefined) {   // arriba o abajo, donde no tape lo que señala
		if (!T.placed) { T.top = first[1] + first[3] / 2 > vh * 0.5; T.placed = true; }
		else if (first[1] + first[3] > Y && first[1] < Y + H && first[0] + first[2] > X && first[0] < X + W) T.top = !T.top;
		T.place = false; Y = T.top ? 70 : vh - 82 - H;
	}
	H = round(H); Y = round(Y);
	tour_caja(X, Y, W, H, hab ? 0.9 : 0.97);
	var yy = Y + pad, xx = X + 17, n = array_length(T.steps);
	if (!hab) {
		cr_plain("FASE " + string(s.ph + 1) + "/" + string(array_length(T.ph)) + " · " + T.ph[s.ph], xx, yy + 4, "#8cd9f8", 7.4, "left", "middle", "ps2p");
		cr_plain("PASO " + string(T.i + 1) + "/" + string(n), xx + IW, yy + 4, "#8cd9f8", 7.4, "right", "middle", "ps2p"); yy += 8 + gap;
		fill_r(xx, yy, IW, 10, "#08040f"); fill_r(xx + 2, yy + 2, IW - 4, 6, "#060b14"); fill_r(xx + 2, yy + 2, round((IW - 4) * T.i / n), 6, "#ffd45e"); yy += 10 + gap;
	}
	cr_plain(s.t + (hab ? (T.peek ? " ▲" : " ▼") : ""), xx, yy + 7, "#7dffc4", tp, "left", "middle", "ps2p"); if (hab) ui_btn(xx, yy - 2, IW, 18, "tour:peek"); yy += 14 + gap;
	tour_texto(P, xx, yy, px, lh); yy += array_length(P) * lh + (array_length(P) > 0 ? gap : 0);
	if (goal != "") { fill_r(xx, yy, IW, 24, T.ok ? "#7dffc4" : "#34195d"); fill_r(xx + 2, yy + 2, IW - 4, 20, "#0a1424"); cr_plain(T.ok ? goal : "TU TURNO · " + goal, xx + 10, yy + 12, T.ok ? "#7dffc4" : "#b092f7", 7.7, "left", "middle", "ps2p"); yy += 24 + gap; }
	tour_botones(A, B, xx, yy, IW, false);
	// cursor de demostración
	var c = T.cur;
	if (c != undefined) {
		if (c.tap >= 0 && c.tap < 0.45) { var k = c.tap / 0.45; k = 1 - sqr(1 - k); cv_alpha(1 - k); ring_stroke(c.x, c.y, 13 * (0.3 + 1.4 * k), "#ffd45e", 3); cv_alpha(1); }
		var V = [0, 0, 0, 14, 4, 10.5, 7, 16.5, 9.3, 15.4, 6.4, 9.6, 11.5, 9.2];
		for (var q = 0; q < 2; q++) { var ox = c.x + (q == 0 ? 2 : 0), oy = c.y + (q == 0 ? 3 : 0);
			cv_begin(); for (i = 0; i < 7; i++) { if (i == 0) cv_move(ox, oy); else cv_line(ox + V[i * 2] * 2.5, oy + V[i * 2 + 1] * 2.5); } cv_close();
			cv_fill_style(q == 0 ? "rgba(0,0,0,.55)" : "#ffffff"); cv_fill(); if (q == 1) { cv_stroke_style("#05080e"); cv_line_width(3); cv_stroke(); } }
	}
}
function tour_temas(vw, vh) {
	var T = global.tour, n = array_length(T.steps), W = min(620, floor(vw * .94)), cols = W > 480 ? 3 : 2, g = 6, IW = W - 34, bw = floor((IW - (cols - 1) * g) / cols), filas = ceil((n + 1) / cols), bh = min(34, floor((vh - 170) / filas) - g), H = 15 + 12 + 8 + 20 + 8 + filas * (bh + g) + 8 + 27 + 15, X = round((vw - W) / 2), Y = round(max(8, vh / 2 - H / 2)), yy = Y + 15;
	cv_alpha(.55); fill_r(0, 0, vw, vh, "#07030f"); cv_alpha(1); ui_btn(0, 0, vw, vh, "tour:none", false);
	tour_caja(X, Y, W, H);
	cr_plain("ELIGE UN TEMA", X + 17, yy + 5, "#8cd9f8", 7.4, "left", "middle", "ps2p"); yy += 20;
	cr_plain("¿QUÉ QUIERES SABER?", X + 17, yy + 9, "#7dffc4", 11.8, "left", "middle", "ps2p"); yy += 28;
	for (var i = -1; i < n; i++) { var k = i + 1, xx = X + 17 + (k mod cols) * (bw + g), y2 = yy + (k div cols) * (bh + g), hv = ui_btn(xx, y2, bw, bh, "tour:tema:" + string(i)), bg = i < 0 ? "#ffd45e" : "#321b55";
		fill_r(xx, y2, bw, bh, "#0a0611"); fill_r(xx + 2, y2 + 2, bw - 4, bh - 4, hv ? mixHex(bg, "#ffffff", .2) : bg);
		cr_plain(i < 0 ? "RECORRIDO COMPLETO" : T.steps[i].t, xx + bw / 2, y2 + bh / 2 + 1, i < 0 ? "#281b04" : "#e4d8f5", 7.4, "center", "middle", "ps2p", bw - 10); }
	yy += filas * (bh + g) + 8;
	tour_botones([["SALIR", "tour:exit", false, true, 0]], [], X + 17, yy, IW, false);
}
/// Primera visita: se ofrece, no se impone (una para el laboratorio y otra para el hábitat)
function tour_invitacion(vw, vh) {
	var T = global.tour, hab = sget(ST, "habitatMode", false), k = hab ? "hab" : "lab";
	if (T.lab_t < 0 || T.kind != k) { T.lab_t = current_time; T.kind = k; }
	if (ayuda_vista(k) || current_time - T.lab_t < 1200 || (global.selftest >= 0 && !global.prueba_rec)) return;
	var W = hab ? min(400, vw - 260) : min(520, floor(vw * 0.94)), IW = W - 34, L = tour_lineas(hab ? "Te enseño la *barra de herramientas*, la salud de tu placa y cómo domesticar. *Yo toco los botones* y tú miras." : "Te enseño el laboratorio. *Yo toco los botones* y tú miras. Puedes salir cuando quieras.", 8.3, IW);
	var tt = ui_wrap(hab ? "¿UN RECORRIDO POR TU HÁBITAT?" : "¿UN RECORRIDO RÁPIDO?", "ps2p", 11.8, IW), H = 30 + array_length(tt) * 16 + 8 + array_length(L) * 15 + 8 + 27, X = hab ? 100 : round((vw - W) / 2), Y = hab ? 116 : vh - 14 - H, yy = Y + 15;
	tour_caja(X, Y, W, H);
	for (var i = 0; i < array_length(tt); i++) { cr_plain(tt[i], X + 17, yy + 7, "#7dffc4", 11.8, "left", "middle", "ps2p"); yy += 16; }
	yy += 8; tour_texto(L, X + 17, yy, 8.3, 15); yy += array_length(L) * 15 + 8;
	tour_botones([["AHORA NO", "tour:no", false, true, 0]], [["SÍ, ENSÉÑAME ▶", "tour:si", true, true, 0]], X + 17, yy, IW, false);
}

/// Prueba automática (-recorrido): sigue las dos visitas pulsando CONTINUAR y guarda capturas
function rec_prueba_paso() {
	var f = global.selftest++, T = global.tour;
	if (f == 0) { global.recp = { k: 0, i: -1, n: 0, s: 0 }; PF.starter = PF[$ "starter"] ?? "amoeba"; ayudas().lab = false; ayudas().hab = false; }
	var P = global.recp; P.n++;
	if (!T.active) {
		if (P.n == 100) screen_save("selftest_rec_inv" + string(P.k) + ".png");
		if (P.n < 110) return;
		if (P.k == 2) { show_debug_message("RECORRIDO FIN"); game_end(); return; }
		if (P.k == 1 && !ST.habitatMode) { habitat_open(); P.n = 0; return; }
		P.k++; P.i = -1; lab_tour_action(["tour", "si"]); return;
	}
	if (T.i != P.i) { P.i = T.i; P.n = 0; P.s = 0; show_debug_message("RECORRIDO " + T.kind + " paso " + string(T.i) + " " + T.steps[T.i].t); }
	var s = T.steps[T.i], sig = false;
	if (P.n > 1500) { show_debug_message("ERROR recorrido atascado"); game_end(); return; }
	if (P.n == 40 && s[$ "goal"] != undefined && s[$ "demo"] != undefined) lab_tour_action(["tour", "demo"]);
	if (s[$ "poll"] != undefined && !T.ok) ST.habitatPlayer.x += 3;
	var listo = (T.gate || (P.n > 60 && array_length(T.ops) == 0 && T.act == undefined && T.wait <= 0 && (s[$ "goal"] == undefined || T.ok)));
	if (!listo) { P.w = 0; return; }
	P.w = (P[$ "w"] ?? 0) + 1;
	if (P.w == 55) { for (var i = 0; i < array_length(T.hl); i++) if (tour_rect(T.hl[i]) == undefined) show_debug_message("ERROR zona sin encontrar: " + T.hl[i]); screen_save("selftest_rec" + string(P.k) + "_" + string_replace(string_format(T.i, 2, 0), " ", "0") + "_" + string(P.s++) + ".png"); }
	if (P.w == 60) { P.w = 0; lab_tour_action(["tour", "next"]); }
}
