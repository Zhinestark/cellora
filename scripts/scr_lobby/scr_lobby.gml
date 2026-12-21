/// scr_lobby — Pantalla de laboratorio (elegir raza, rol y dificultad, y empezar partida),
/// cofres ganados jugando y arte provisional de las mascotas en batalla.

global.CHEST_CATS = [
	{ id: "habitat", label: "HÁBITAT" }, { id: "creatures", label: "CRIATURAS" }, { id: "cosmetic", label: "COSMÉTICO" },
	{ id: "tech", label: "TECNOLÓGICO" }, { id: "resources", label: "RECURSOS" }
];
global.CHEST_LBL = ["Común", "Raro", "Épico", "Legendario"];
global.DIFF_LABEL = { normal: "NORMAL", hard: "DIFÍCIL", nightmare: "PESADILLA", extinction: "EXTINCIÓN" };

// Cofres ganados (jugando, misiones, eventos): quedan guardados en el perfil hasta que el jugador los abra.
function randomCategory() { return global.CHEST_CATS[irandom(array_length(global.CHEST_CATS) - 1)].id; }
function chest_cat(cid) { for (var i = 0; i < array_length(global.CHEST_CATS); i++) if (global.CHEST_CATS[i].id == cid) return global.CHEST_CATS[i]; return global.CHEST_CATS[0]; }
function grantEarnedChest(source, category, ri) {
	var arr = PF.chests[$ category];
	if (arr == undefined) { arr = [0, 0, 0, 0]; PF.chests[$ category] = arr; }
	arr[@ ri] += 1;
	saveProfile();
	var srcMap = { play: "partida", quest: "misión", event: "evento" };
	var src = srcMap[$ source] ?? source;
	var msg = "Cofre " + string_lower(global.CHEST_LBL[ri]) + " de " + string_lower(chest_cat(category).label) + " (" + src + "). Ábrelo en la tienda.";
	pushToast(msg);
	return msg;
}
/// Desactivado en el original: el hábitat no sufre ataques mientras el jugador no está dentro.
function simulateAwayHabitatRaid(matchSeconds) { return; }

/// Arte provisional de mascotas en batalla (el hábitat completo llega en la fase 4).
function drawFaunaBase(type, art, r, col, acc, hit, t, wild, dom) {
	if (wild) { drawWildBeast(art, r, col, hit, t); return; }
	var dark = "#12101a", body = hit ? "#fff" : col;
	var g = cv_radial(-r * 0.3, -r * 0.35, r * 0.1, 0, 0, r * 1.2).add(0, hit ? "#fff" : mixHex(col, "#ffffff", 0.45)).add(1, hit ? "#fff" : shadeHex(col, 0.55));
	for (var s = -1; s <= 1; s += 2) artStroke(body, r * 0.14, -r * 0.7, s * r * 0.3, -r * 1.2, s * r * (0.5 + 0.15 * sin(t * 8)), -r * 1.5, s * r * 0.2);
	cv_begin();
	for (var i = 0; i < 18; i++) { var a = i / 18 * TAU, k = r * (1 + 0.06 * sin(t * 3 + i * 1.7)); cv_line(cos(a) * k * 1.08, sin(a) * k * 0.92); }
	cv_close(); art_end(g, dark, 2.2);
	artOval(hit ? "#fff" : acc, "rgba(0,0,0,.25)", -r * 0.25, r * 0.2, r * 0.22, r * 0.18, 1);
	for (var e = -1; e <= 1; e += 2) { artOval("#fef5d7", dark, r * 0.42, e * r * 0.3, r * 0.17, r * 0.17, 1); artOval("#11262d", "#11262d", r * 0.48, e * r * 0.3, r * 0.08, r * 0.09, 0.5); }
	artOval("rgba(255,255,255,.55)", "rgba(255,255,255,0)", -r * 0.35, -r * 0.45, r * 0.22, r * 0.12, 0.1);
}

// ---------- laboratorio ----------
function lobby_draw() {
	var vw = view_w(), vh = view_h(), T = ST.timeElapsed;
	fill_r(0, 0, vw, vh, "#150a28");
	cv_stroke_style("rgba(90,61,160,0.22)"); cv_line_width(2); cv_begin();
	var off = (T * 12) mod 64;
	for (var gx = -off; gx < vw; gx += 64) { cv_move(round(gx), 0); cv_line(round(gx), vh); }
	for (var gy = -off; gy < vh; gy += 64) { cv_move(0, round(gy)); cv_line(vw, round(gy)); }
	cv_stroke();
	// células de ambiente
	var amb = ST.ambientCells;
	for (var i = 0; i < array_length(amb); i++) { var c = amb[i];
		c.x += c.vx * delta_time / 1000000; c.y += c.vy * delta_time / 1000000;
		if (c.x < -60) c.x = vw + 60; if (c.x > vw + 60) c.x = -60; if (c.y < -60) c.y = vh + 60; if (c.y > vh + 60) c.y = -60;
		cv_alpha(0.28); drawPolishedPixelCell(c.x, c.y, c.r, { race: c.race, colorId: "race" }, c.angle + T * 0.3, T, { anim: c.anim }); }
	cv_alpha(1);
	// título
	ui_text_sh("CELLORA", vw / 2, 40, "#7dffc4", 34, "center", "lilita");
	ui_text("LABORATORIO", vw / 2, 92, "#c5b4ec", 9, "center");
	ui_text("ADN " + string(PF.dna) + "   NÚCLEOS " + string(PF.gems), vw - 20, 20, "#ffd45e", 8, "right");
	// panel central
	var pw = min(vw * 0.94, 860), px = round(vw / 2 - pw / 2), py = 124, ph = vh - py - 30;
	px_box(px, py, pw, ph, "rgba(34,18,63,0.92)");
	// vista previa
	var cx = px + 150, cy = py + 150;
	fill_r(cx - 120, py + 24, 240, 250, "#0a0611"); fill_r(cx - 117, py + 27, 234, 244, "#0d0618");
	drawPolishedPixelCell(cx, cy, 58, ST.custom, sin(T) * 0.6, T, { anim: ST.scopeAnim });
	var rc = global.RACES[$ ST.custom.race];
	ui_text(PF.name, cx, py + 226, "#f9f7fd", 9, "center");
	ui_text(rc.name + " · " + rc.skillName, cx, py + 244, "#ff7ab8", 7, "center");
	// raza
	var lx = px + 300, ly = py + 26;
	ui_text("RAZA", lx, ly, "#8cd9f8", 8); ly += 16;
	var races = ["amoeba", "virus", "fungus", "parasite", "leukocyte"];
	for (var r = 0; r < 5; r++) {
		var rid = races[r], unlocked = array_contains(PF.unlockedRaces, rid), sel = ST.custom.race == rid;
		var bx = lx + (r mod 3) * 176, by = ly + floor(r / 3) * 40;
		px_button(bx, by, 170, 34, global.RACES[$ rid].name + (unlocked ? "" : " (BLOQ.)"), sel ? "#7dffc4" : "#46217e", sel ? "#062113" : "#f9f7fd", "lob:race:" + rid, unlocked, 7);
	}
	ly += 92;
	ui_text("ROL", lx, ly, "#8cd9f8", 8); ly += 16;
	var roles = ["scout", "harvester", "hunter", "engineer"];
	for (var k = 0; k < 4; k++) {
		var ro = global.ROLES[$ roles[k]], sel2 = ST.custom.role == roles[k];
		px_button(lx + (k mod 2) * 264, ly + floor(k / 2) * 40, 258, 34, ro.name, sel2 ? ro.color : "#46217e", sel2 ? "#0a0611" : "#f9f7fd", "lob:role:" + roles[k], true, 7);
	}
	ly += 84;
	var rsel = global.ROLES[$ ST.custom.role];
	var lines = ui_wrap(rsel.shortPerk, "silk", 10, 520);
	for (var l = 0; l < array_length(lines); l++) ui_text(lines[l], lx, ly + l * 12, rsel.color, 10, "left", "silk");
	ly += 34;
	ui_text("DIFICULTAD", lx, ly, "#8cd9f8", 8); ly += 16;
	var D = ["normal", "hard", "nightmare", "extinction"];
	for (var d = 0; d < 4; d++) { var sel3 = ST.difficulty == D[d];
		px_button(lx + d * 132, ly, 126, 30, global.DIFF_LABEL[$ D[d]], sel3 ? "#ffd45e" : "#46217e", sel3 ? "#281b04" : "#f9f7fd", "lob:diff:" + D[d], true, 7); }
	// jugar
	var jw = 300, jx = round(vw / 2 - jw / 2), jy = py + ph - 74;
	px_button(jx, jy, jw, 52, "JUGAR", "#ffd45e", "#281b04", "lob:play", true, 14);
	if (!global.IS_TOUCH) ui_text("WASD mover · Clic disparar · Espacio habilidad · Shift impulso · V mejoras", vw / 2, jy - 22, "#b5a2dd", 10, "center", "silk");
	hud_toasts(vw);
}
function lobby_action(parts) {
	if (parts[0] != "lob") return;
	switch (parts[1]) {
		case "race": ST.custom.race = parts[2]; sfx_play("tab"); break;
		case "role": ST.custom.role = parts[2]; sfx_play("tab"); break;
		case "diff": ST.difficulty = parts[2]; sfx_play("tab"); break;
		case "play": sfx_play("start"); startMatch(); break;
	}
}
