/// scr_inicio — Primer arranque y ayudas del laboratorio: selector de personaje inicial, REINICIAR TODO y manual de campo.

// ---------- selector de personaje inicial ----------
global.STARTERS = [["amoeba", "CAZADOR"], ["virus", "EXPLORADOR"], ["leukocyte", "RECOLECTOR"], ["fungus", "INGENIERO"]];
global.STARTER_INFO = {
	amoeba:    { color: "#ffd45e", rol: "Más daño y botín",       hab: "Dispara triple" },
	virus:     { color: "#ff7390", rol: "Ve lejos y va rápido",   hab: "Ráfaga de 8 tiros alrededor" },
	leukocyte: { color: "#ffa766", rol: "Carga mucho más",        hab: "Absorbe daño y repele rivales" },
	fungus:    { color: "#6dffad", rol: "El único que construye", hab: "Nube que cura y daña" }
};
global.starter = { tried: [], training: false, warn: 0 };

function starter_open() { return PF[$ "starter"] == undefined; }
/// Vida, velocidad y daño por segundo con el rol afín y su sinergia, para comparar las cuatro tarjetas
function starter_stat(rid, k) {
	var R = global.RACES[$ rid], ro = R.affinities[0], RO = global.ROLES[$ ro], sy = raceSynergy(rid, ro);
	if (k == "hp") return R.baseHp * syn_get(sy, "hp");
	if (k == "spd") return R.baseSpeed * RO.speedMult * syn_get(sy, "spd");
	return R.bulletDmg * RO.dmgMult * syn_get(sy, "dmg") / (R.fireRate * (RO[$ "fireMult"] ?? 1) * syn_get(sy, "rate"));
}
function starter_draw(vw, vh) {
	ui_btn(0, 0, vw, vh, "ini:none");
	fill_r(0, 0, vw, vh, "#1d0e36");
	var S = global.STARTERS, n = 4, cw = 195, gap = 8, ch = 408, tw = n * cw + (n - 1) * gap;
	var x0 = round(vw / 2 - tw / 2), y0 = round(max(10, vh / 2 - (ch + 62) / 2)), T = global.starter.tried;
	ui_text(array_length(T) > 0 ? "¿Probar otro o quedarte con uno?" : "Elige un personaje", vw / 2, y0, "#ffffff", 18, "center", "silkb");
	ui_text("ENTRENAR prueba · ELEGIR va al lobby", vw / 2, y0 + 30, "#cbb8ee", 11, "center", "silk");
	y0 += 58;
	var K = ["hp", "spd", "dps"], KL = ["VIDA", "VEL", "DAÑO"], mx = [0, 0, 0], i, k;
	for (i = 0; i < n; i++) for (k = 0; k < 3; k++) mx[k] = max(mx[k], starter_stat(S[i][0], K[k]));
	for (i = 0; i < n; i++) {
		var rid = S[i][0], R = global.RACES[$ rid], I = global.STARTER_INFO[$ rid], ro = R.affinities[0], RO = global.ROLES[$ ro];
		var X = x0 + i * (cw + gap), Y = y0, cx = X + cw / 2, iw = cw - 20;
		fill_r(X, Y, cw, ch, "#0a0611"); fill_r(X + 3, Y + 3, cw - 6, ch - 6, "#321b55");
		var lk = look_copy(global.LOOK_BASE); lk.race = rid; lk.role = ro;
		drawPolishedPixelCell(cx, Y + 40, 17, lk, 0.35, 0);
		ui_text(R.name + (arr_includes(T, rid) ? " +" : ""), cx, Y + 74, I.color, 14, "center", "silkb");
		ui_text(R.species, cx, Y + 90, "#a992d6", 8, "center", "silk");
		var by = Y + 102;
		fill_r(X + 10, by, iw, 82, "#1d0e36");
		ui_text("ROL", cx, by + 6, "#a992d6", 8, "center", "silk");
		cv_font("silkb", 11); var rw = cv_measure_text(S[i][1]);
		role_icon_draw(ro, round(cx - rw / 2 - 18), by + 19, 16); ui_text(S[i][1], cx + 6, by + 21, RO.color, 11, "center", "silkb");
		starter_para(I.rol, cx, by + 42, iw - 8, "#d9ccf5", 9);
		by += 89;
		fill_r(X + 10, by, iw, 100, "#1d0e36");
		ui_text("HABILIDAD RACIAL", cx, by + 6, "#a992d6", 8, "center", "silk");
		ui_text(R.skillName, cx, by + 21, "#ffffff", 12, "center", "silkb");
		starter_para(I.hab, cx, by + 42, iw - 8, "#d9ccf5", 9);
		ui_text("RECARGA " + string(R.cooldown) + " S · NV. 2", cx, by + 84, "#a992d6", 8, "center", "silk");
		by += 110;
		for (k = 0; k < 3; k++) { ui_text(KL[k], X + 10, by + k * 16, "#cbb8ee", 8, "left", "silk");
			fill_r(X + 52, by + 2 + k * 16, iw - 42, 7, "#0a0611"); fill_r(X + 52, by + 2 + k * 16, round((iw - 42) * starter_stat(rid, K[k]) / mx[k]), 7, "#7dffc3"); }
		by += 52; var bw = (iw - 7) / 2;
		px_button(X + 10, by, bw, 34, "ENTRENAR", "#ffd45e", "#281b04", "ini:train:" + rid, true, 7);
		px_button(X + 17 + bw, by, bw, 34, "ELEGIR", "#7dffc4", "#062113", "ini:pick:" + rid, true, 7);
	}
}
function starter_para(s, cx, yy, w, col, px) {
	var L = ui_wrap(s, "silk", px, w);
	for (var i = 0; i < array_length(L); i++) ui_text(L[i], cx, yy + i * (px + 4), col, px, "center", "silk");
}
function starter_pick(rid) {
	PF.starter = rid; PF.unlockedRaces = [rid];
	switchRace(rid); ST.inspectRace = rid; ST.custom.role = global.RACES[$ rid].affinities[0]; PF.lookRace = rid;
	global.starter.training = false; global.lab.tab = "play";
	saveProfile(); sfx_play("win");
}
/// Entrena con el rol de su tarjeta; al cerrar el tutorial vuelve a esta pantalla
function starter_train(rid) {
	if (!arr_includes(global.starter.tried, rid)) array_push(global.starter.tried, rid);
	switchRace(rid); ST.custom.role = global.RACES[$ rid].affinities[0];
	tutorial_start();
	global.starter.training = true;
	var p = runPlayer(); if (p != undefined) p.raceLvl = 2;   // para probar la habilidad racial
}
/// Límite de la zona de entrenamiento mientras se prueba un personaje
function starter_guard() {
	if (!global.starter.training) return;
	if (!global.tut.active) { global.starter.training = false; return; }
	var p = runPlayer(); if (p == undefined) return;
	var LR = 1100, dx = p.x - global.ALLY_BASE.x, dy = p.y - global.ALLY_BASE.y, d = point_distance(0, 0, dx, dy);
	if (d <= LR) return;
	p.x = global.ALLY_BASE.x + dx / d * LR; p.y = global.ALLY_BASE.y + dy / d * LR; p.vx = 0; p.vy = 0;
	if (current_time - global.starter.warn > 4000) { global.starter.warn = current_time; pushToast("Límite de la zona de entrenamiento."); }
}

// ---------- REINICIAR TODO (dos toques) ----------
global.reset_t = -1;
function reset_btn_draw(X, Y, W, H) {
	var on = global.reset_t >= 0 && current_time - global.reset_t < 4000;
	if (!on) global.reset_t = -1;
	var hv = ui_btn(X, Y, W, H, "lab:reset");
	cr_rrect(X, Y, W, H, 8, "#2b0710"); cr_rrect(X + 3, Y + 3, W - 6, H - 6, 6, hv ? mixHex(on ? "#d12b3f" : "#7a1e2c", "#ffffff", 0.12) : (on ? "#d12b3f" : "#7a1e2c"));
	if (on) { cr_plain("¿SEGURO?", X + W / 2, Y + 11, "#ffffff", 6, "center", "middle", "crs"); cr_plain("TOCA OTRA VEZ", X + W / 2, Y + 23, "#ffffff", 6, "center", "middle", "crs"); }
	else cr_plain("REINICIAR TODO", X + W / 2, Y + H / 2, "#ffffff", 7, "center", "middle", "crs", W - 10);
}
function reset_btn_press() {
	if (global.reset_t < 0) { global.reset_t = current_time; return; }
	global.reset_t = -1; reset_everything();
}
/// Borra el progreso y vuelve a la selección de personaje. Los ajustes de audio y el idioma se conservan.
function reset_everything() {
	global.profile = perfil_normalizar(defaultProfile());
	ST.custom.role = "hunter"; applyLook("amoeba"); ST.inspectRace = "amoeba";
	ST.difficulty = "normal"; ST.habitatFauna = []; ST.habitatParasites = []; ST.habitatFood = []; global.hab.listo = false;
	global.starter = { tried: [], training: false, warn: 0 }; global.lab.tab = "play"; global.lab.modal = undefined; global.reveal = undefined;
	ayudas_borrar();
	saveProfile(); sfx_play("menuClose");
}
function inicio_action(parts) {
	switch (parts[1]) {
		case "train": starter_train(parts[2]); break;
		case "pick": starter_pick(parts[2]); break;
	}
}

// ---------- ayudas ya vistas (tutorial, recorridos e idioma) ----------
#macro AYUDAS_ARCHIVO "ayudas.json"
global.ayudas = undefined;
function ayudas() {
	if (global.ayudas == undefined) {
		global.ayudas = {};
		var raw = archivo_leer_texto(AYUDAS_ARCHIVO);
		if (raw != "") { try { var j = json_parse(raw); if (is_struct(j)) global.ayudas = j; } catch (e) {} }
	}
	return global.ayudas;
}
function ayuda_vista(k) { return sget(ayudas(), k, false) == true; }
function ayuda_guardar(k, v = true) {
	var A = ayudas(); A[$ k] = v;
	if (global.selftest >= 0) return;
	archivo_guardar_texto(AYUDAS_ARCHIVO, json_stringify(A));
}
function ayudas_borrar() {
	var A = ayudas(); A.tutorial = false; A.lab = false; ayuda_guardar("hab", false);
}

// ---------- manual de campo ----------
global.GUIA = [
	["1. TIENDA E INVENTARIO REAL:", "#ffd45e", "Todo lo que usas en tu Hábitat (semillas, corrales de aislamiento, decoraciones, sustratos, huevos e inyectores) y los cosméticos del Editor se consiguen en los COFRES de la TIENDA (cuanto más raro el cofre, mejor el botín). Si no te ha salido en un cofre, no lo tienes."],
	["2. DOMÉSTICAS (NV. 10) VS SALVAJES (NV. 15):", "#7dffc4", "Las mascotas de tienda son domésticas y suben hasta Nivel 10. Las criaturas salvajes que cazas en batalla con [Q] Inyector nacen de huevos y pueden subir hasta Nivel 15."],
	["3. AISLAMIENTO Y DOMESTICACIÓN:", "#ff576d", "Cuando nace una cría salvaje intentará atacarte. Coloca un Corral de Aislamiento antes de eclosionar para evitar que tus otras mascotas la maten al defenderte. Luego bájale la vida disparándole (Clic) sin matarla y presiona [T] DOMESTICAR. ¡Si fallas 5 intentos, escapará!"],
	["4. CONTROLES:", "#ff7ab8", "WASD/Flechas mover, Clic Izq. disparar/interactuar, [E] Auto-disparo, [Q] Inyector, [F] Pasar masa a un aliado cercano; RECLUTAR aparece al acercarte a un minion aliado, [T] Domesticar en Hábitat, Clic Der./Shift Impulso y Espacio Habilidad Racial."],
	["ROLES:", "#4fc1ee", "Cada rol hace su trabajo y solo ese le da experiencia. Explorador: balizas vigía (botón BALIZA, eliges el sitio en el mapa) y niebla descubierta · Recolector: nodos de cosecha (botón NODO, eliges el sitio) y biomasa recogida · Cazador: grito de guerra (botón GRITO) y enemigos abatidos · Ingeniero: curas y reparas solo. [1]-[6] Construcciones: solo las levanta el INGENIERO (los demás roles no construyen)."],
	["NIVELES:", "#b092f7", "El nivel sube solo al desempeñar tu rol y te da 1 punto de habilidad; la carga que llevas no se gasta: es para tu Madre, o puedes pasarla a un aliado cercano. [V] muestra u oculta la pestaña de mejoras (la partida no se pausa). Las mejoras duran solo la partida. Las mascotas desplegadas conservan su nivel del lobby y ganan hasta 5 niveles extra al farmear biomasa; el tiempo por sí solo no las sube."]
];
function guide_open() { global.ui_scroll[$ "guia"] = 0; lab_modal("guide", { title: "MANUAL DE CAMPO", rc: "#8cd9f8", w: 720 }); }
function guide_body(X, Y, W, measure) {
	var hh = min(460, view_h() - 110);
	if (measure) return hh;
	var lh = hh - 86, sc = ui_scroll_get("guia"), yy = Y - sc;
	ui_clip_begin(X, Y, W, lh);
	for (var i = 0; i < array_length(global.GUIA); i++) { var g = global.GUIA[i];
		cr_plain(g[0], X, yy, g[1], 9, "left", "top", "crs"); yy += 18;
		yy += cr_para(g[2], X, yy, "#efe6ff", 8, W - 16, "crs", 15) + 10; }
	ui_clip_end();
	ui_scroll_update("guia", X, Y, W, lh, yy - (Y - sc), true);
	var by = Y + lh + 10, bw = (W - 10) / 2;
	cr_btn(X, by, bw, 32, "> APRENDER JUGANDO (TUTORIAL)", "gold", "lab:tutorial", 9, true, "crs");
	cr_btn(X + bw + 10, by, bw, 32, "> RECORRIDO DEL LABORATORIO", "gold", "lab:tour", 9, true, "crs");
	cr_btn(X, by + 42, W, 28, "CERRAR", "dark", "mod:close", 9, true, "crs");
	return hh;
}
