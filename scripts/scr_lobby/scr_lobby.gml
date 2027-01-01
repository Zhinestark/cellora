/// scr_lobby — Laboratorio (lobby) con la estructura y el tema "cr-theme" del original:
/// barra superior (avatar, nivel, ADN, núcleos, hábitat, sonido, recorrido), navegación lateral de 5 apartados
/// (JUGAR, PERSONAJES, HÁBITAT, TIENDA, PREMIOS: global.LAB_HUBS, en scr_galeria) y el contenido de cada pestaña.
/// La tienda y los cofres están en scr_tienda; el selector inicial, el manual y REINICIAR TODO, en scr_inicio.

global.DIFF_LABEL = { normal: "NORMAL", hard: "DIFÍCIL", nightmare: "PESADILLA", extinction: "EXTINCIÓN" };
global.DIFF_TEXT = {
	normal: "Rival tranquilo, ideal para aprender. Recompensa: ADN x1",
	hard: "Rival más listo y rápido. Los invasores van directos a las Madres. Recompensa: ADN x1.5",
	nightmare: "Rival muy agresivo. Invasores defienden el centro y otros merodean por el mapa. Recompensa: ADN x2.2",
	extinction: "El reto máximo: el centro está fortificado y las hordas merodean antes de caer sobre las Madres. Recompensa: ADN x3"
};
global.EDITOR_CATS = [
	{ id: "palette", label: "COLOR" }, { id: "patterns", label: "PATRÓN" }, { id: "eyes", label: "OJOS" }, { id: "mouths", label: "BOCA" },
	{ id: "hats", label: "ACCESORIO" }, { id: "morphs", label: "MORFOLOGÍA" }, { id: "trails", label: "ESTELA" }
];
global.lab = { tab: "play", editorCat: "palette", diffOpen: false, rolOpen: false, editName: false, modal: undefined, hoverInfo: "", lastTab: "" };

/// Desactivado en el original: el hábitat no sufre ataques mientras el jugador no está dentro.
function simulateAwayHabitatRaid(matchSeconds) { return; }

function lab_modal_open() { return global.lab.modal != undefined || (variable_global_exists("reveal") && global.reveal != undefined); }
function lab_ui_sprite(name) { var s = asset_get_index(name); return (s >= 0 && asset_get_type(name) == asset_sprite) ? s : -1; }
function lab_spr(name, xx, yy, size, frame = 0) { var s = lab_ui_sprite(name); if (s < 0) return; cv_draw_sprite(s, frame, round(xx), round(yy), size, size); }
function lab_cur_frame() { return floor(current_time / 250) mod 4; }

/// Aspecto inicial: el original carga el aspecto guardado del personaje equipado la primera vez que se abre el laboratorio.
function lab_init_look() {
	if (ST._lookInit) return;
	ST._lookInit = true;
	var lr = sget(PF, "lookRace", ""), ro = sget(PF, "rol", "");
	if (is_string(ro) && ro != "" && global.ROLES[$ ro] != undefined) ST.custom.role = ro;
	applyLook((lr != "" && global.RACES[$ lr] != undefined && arr_includes(PF.unlockedRaces, lr)) ? lr : (arr_includes(PF.unlockedRaces, ST.custom.race) ? ST.custom.race : PF.unlockedRaces[0]));
	ST.inspectRace = ST.custom.race;
}
/// Vista previa pequeña de una célula (renderMiniCellPreview del original), con estela opcional.
function lab_mini_cell(cx, cy, box, look, withTrail = false) {
	var k = box / 72, t = current_time / 1000 + cx * .013;   // desfase por columna para que no vayan todas a la vez
	var vivo = { anim: { bobPhase: t * 4.5, hitFlash: 0, isBlinking: (t mod 3.4) < .12 } };
	var tr = arr_find_by(global.TRAILS_CATALOG, "id", look.trail);
	if (withTrail && tr != undefined && tr.id != "none") {
		var Q = [[10, 58, 15], [13, 38, 10], [27, 63, 10]];
		for (var i = 0; i < 3; i++) drawTrailShape(tr.id, cx - box / 2 + Q[i][0] * k, cy - box / 2 + Q[i][1] * k, Q[i][2] * k, tr.color);
		drawPolishedPixelCell(cx + 9 * k, cy - 6 * k, 16 * k, look, 0.35, t, vivo);
	} else drawPolishedPixelCell(cx, cy, 22 * k, look, 0.35, t, vivo);
}
function lab_dark_square(xx, yy, s) { cr_rrect(xx - 2, yy - 2, s + 4, s + 4, 6, CR_OL); cr_rrect(xx, yy, s, s, 4, "#0d0618", "#160a2a"); }

// =====================================================================================
// Marco general
// =====================================================================================
function lobby_draw() {
	lab_init_look();
	commitLook();
	var vw = view_w(), vh = view_h(), L = global.lab;
	if (ST.inspectRace == undefined || global.RACES[$ ST.inspectRace] == undefined) ST.inspectRace = ST.custom.race;
	if (sget(ST, "habitatMode", false)) { var ty = habitat_draw(vw, vh); lab_tour_draw(vw, vh); hud_toasts(vw, ty); return; }
	// marco de la 1.9.184: barra de arriba, menú de 92 px y zona de trabajo con rombos; 1180 px como mucho
	var W = min(vw, 1180), X = round((vw - W) / 2), bodyY = 74, bodyH = vh - 8 - bodyY, mx = X + 100, mw = W - 100;
	fill_r(0, 0, vw, vh, "#150a28");
	cr_rrect(X, 0, W, vh, 0, "#3d2168", "#24123f");
	lab_fondo(mx, bodyY, mw, bodyH);
	lab_topbar(X, 8, W, 58);
	lab_nav(X, bodyY, 92, bodyH);
	var cx = mx + 14, cy = bodyY + 14, cw = mw - 28, ch = bodyH - 28;
	if (L.tab != L.lastTab) { L.lastTab = L.tab; L.diffOpen = false; L.rolOpen = false; }
	var HB = global.LAB_HUBS[lab_hub_de(L.tab)];
	if (array_length(HB.tabs) > 1 && L.tab != "play") { hub_tabs(cx, cy, cw, 36, HB.tabs, L.tab); cy += 46; ch -= 46; }
	switch (L.tab) {
		case "races": lab_tab_races(cx, cy, cw, ch); break;
		case "coll": lab_tab_coll(cx, cy, cw, ch); break;
		case "craft": lab_tab_craft(cx, cy, cw, ch); break;
		case "deco": lab_tab_deco(cx, cy, cw, ch); break;
		case "pets": lab_tab_pets(cx, cy, cw, ch); break;
		case "shop": case "bank": shop_draw(cx, cy, cw, ch, L.tab == "bank"); break;
		case "locker": lab_tab_locker(cx, cy, cw, ch); break;
		case "squad": lab_tab_squad(cx, cy, cw, ch); break;
		case "quests": lab_tab_quests(cx, cy, cw, ch); break;
		default: lab_tab_play(cx, cy, cw, ch); break;
	}
	if (starter_open()) { starter_draw(vw, vh); hud_toasts(vw); return; }
	lab_modal_draw(vw, vh);
	if (variable_global_exists("reveal") && global.reveal != undefined) reveal_draw(vw, vh);
	lab_tour_draw(vw, vh);
	lab_name_input();
	hud_toasts(vw);
}

/// Zona de trabajo: violeta con rombos tenues y luz arriba en el centro
function lab_fondo(X, Y, W, H) {
	cr_rrect(X - 3, Y - 3, W + 6, H + 6, 0, "#12081f"); fill_r(X, Y, W, H, "#3a1a6b");
	ui_clip_begin(X, Y, W, H);
	cv_stroke_style("rgba(255,255,255,0.055)"); cv_line_width(2); cv_begin();
	for (var d = -H; d < W; d += 36.8) { cv_move(X + d, Y); cv_line(X + d + H, Y + H); cv_move(X + d + H, Y); cv_line(X + d, Y + H); }
	cv_stroke();
	var r = point_distance(0, 0, W / 2, H * .7), g = cv_radial(X + W / 2, Y + H * .3, 0, X + W / 2, Y + H * .3, r).add(0.000, "rgba(180,108,255,0.38)").add(0.205, "rgba(118,68,177,0.52)").add(0.410, "rgba(82,44,131,0.65)").add(0.615, "rgba(59,29,101,0.79)").add(0.820, "rgba(42,18,80,0.92)").add(1, "rgba(42,18,80,0.92)");
	cv_fill_style(g); cv_fill_rect(X, Y, W, H);
	ui_clip_end();
}
/// 189644 -> "189.644"
function lab_miles(n) { var s = string(floor(n)), o = ""; while (string_length(s) > 3) { o = "." + string_copy(s, string_length(s) - 2, 3) + o; s = string_copy(s, 1, string_length(s) - 3); } return s + o; }
function lab_topbar(X, Y, W, H) {
	cr_rrect(X, Y + 3, W, H, 0, "rgba(0,0,0,0.35)");
	cr_rrect(X, Y, W, H, 0, "#4b2394", "#2a1250");
	// avatar con la célula del jugador
	var ax = X + 10, ay = Y + 5;
	ui_mark("perfil", ax, ay, 213, 48);
	cr_rrect(ax, ay, 48, 48, 10, "#7be6b4"); cr_rrect(ax + 3, ay + 3, 42, 42, 8, "#1c0f33");
	ui_clip_begin(ax + 3, ay + 3, 42, 42);
	drawPolishedPixelCell(ax + 24, ay + 24, 13, ST.custom, 0.35, current_time / 1000, { hd: true });
	ui_clip_end();
	// nivel + XP
	cr_rrect(X + 66, Y + 16, 69, 26, 7, "#7c4dd8"); cr_plain("NV. " + string(PF.level), X + 100, Y + 29, "#ffffff", PF.level > 99 ? 11 : 14, "center", "middle", "silkb");
	cr_rrect(X + 143, Y + 24, 80, 10, 5, "#140a24"); var xw = 80 * clamp(PF.xp / max(1, PF.level * 150), 0, 1); if (xw >= 4) cr_rrect(X + 143, Y + 24, xw, 10, 5, "#7dffc4");
	// píldoras de moneda
	var px0 = X + 231, pw = floor((W - 479) / 2);
	lab_pill(px0, Y + 8, pw, 42, "spr_cur_dna", PF.dna, "ADN"); lab_pill(px0 + pw + 8, Y + 8, pw, 42, "spr_cur_gem", PF.gems, "NÚCLEOS");
	ui_mark("p_dna", px0, Y + 8, pw, 42); ui_mark("p_gem", px0 + pw + 8, Y + 8, pw, 42);
	// hábitat, sonido y recorrido
	var bx = X + W - 232, hv = ui_btn(bx, Y + 6, 48, 46, "lab:habitat");
	cr_plano(bx, Y + 6, 48, 46, hv ? "#ee78ae" : "#df5c99", 10, "#140a24", "#bc4e81"); lab_spr("spr_cur_habitat", bx + 5, Y + 10, 38, lab_cur_frame()); ui_mark("p_hab", bx, Y + 6, 48, 46);
	hv = ui_btn(bx + 56, Y + 6, 48, 46, "hud:mute");
	cr_plano(bx + 56, Y + 6, 48, 46, hv ? "#8a60de" : "#774ad0", 10, "#140a24", "#643eaf"); lab_altavoz(bx + 66, Y + 15, global.audio_cfg.muted);
	if (!ayuda_vista("lab")) cr_rrect(bx + 108, Y + 4, 118, 50, 12, cv_rgba(125, 255, 196, 0.25 + 0.25 * sin(current_time / 160)));
	hv = ui_btn(bx + 112, Y + 8, 110, 42, "lab:tour");
	cr_plano(bx + 112, Y + 8, 110, 42, hv ? "#3fcf9a" : "#2db885", 10, "#140a24", "#27a073"); cr_plain("? RECORRIDO", bx + 167, Y + 29, "#ffffff", 14, "center", "middle", "lob", 100);
}
function lab_pill(xx, yy, w, h, spr, val, nom = "") {
	cr_rrect(xx, yy, w, h, 14, "#1a0b2e");
	cr_rrect(xx + 2, yy + 2, w - 4, h - 4, 12, "#5b318f", "#50287d"); cr_rrect(xx + 4, yy + 4, w - 8, h - 8, 10, "#2c1556", "#1a0b2e");
	var s = lab_miles(val) + (nom == "" ? "" : " " + tr(nom)), px = 17;
	cv_font("lob", px); var tw = cv_measure_text(s);
	if (tw > w - 48) { px = 17 * (w - 48) / tw; tw = w - 48; }
	var ix = round(xx + w / 2 - (30 + tw) / 2);
	lab_spr(spr, ix, yy + 10, 22, lab_cur_frame());
	cr_crudo(s, ix + 30, yy + h / 2, "#ffffff", px, "left", "middle", "lob");
}
/// Altavoz de píxeles de 28 x 28
function lab_altavoz(X, Y, mudo) {
	static P = [[10, 0, 8, 28], [7, 3, 11, 22], [0, 7, 18, 14]], B = [[12, 2, 4, 24], [9, 5, 7, 18], [2, 9, 14, 10]];
	for (var i = 0; i < 3; i++) fill_r(X + P[i][0], Y + P[i][1], P[i][2], P[i][3], "#180c28");
	for (var j = 0; j < 3; j++) fill_r(X + B[j][0], Y + B[j][1], B[j][2], B[j][3], "#eeecf0");
	fill_r(X + 12, Y + 19, 4, 7, "#bda9d8");
	if (mudo) { for (var k = 0; k < 4; k++) { fill_r(X + 19 + k * 2, Y + 10 + k * 2, 3, 3, "#ff576d"); fill_r(X + 25 - k * 2, Y + 10 + k * 2, 3, 3, "#ff576d"); } }
	else { fill_r(X + 19, Y + 9, 4, 10, "#77eebb"); fill_r(X + 23, Y + 5, 3, 4, "#77eebb"); fill_r(X + 23, Y + 19, 3, 4, "#6cdcaa"); fill_r(X + 25, Y + 9, 3, 10, "#77eebb"); }
}
function lab_speaker(cx, cy, muted) {
	fill_r(cx - 7, cy - 3, 4, 6, "#ffffff");
	cv_fill_style("#ffffff"); cv_begin(); cv_move(cx - 3, cy - 3); cv_line(cx + 2, cy - 7); cv_line(cx + 2, cy + 7); cv_line(cx - 3, cy + 3); cv_close(); cv_fill();
	if (muted) { cv_stroke_style("#ff576d"); cv_line_width(2); cv_begin(); cv_move(cx + 4, cy - 4); cv_line(cx + 9, cy + 4); cv_move(cx + 9, cy - 4); cv_line(cx + 4, cy + 4); cv_stroke(); }
	else { fill_r(cx + 4, cy - 2, 2, 4, "#ffffff"); fill_r(cx + 7, cy - 4, 2, 8, "#ffffff"); }
}
function lab_nav(X, Y, W, H) {
	cr_rrect(X, Y, W + 4, H, 0, "#372661", "#20133c"); fill_r(X + W + 4, Y, 4, H, "#12081f");
	var n = array_length(global.LAB_HUBS), ih = min(104, H / n), act = lab_hub_de(global.lab.tab);
	for (var i = 0; i < n; i++) {
		var T = global.LAB_HUBS[i], iy = round(Y + i * ih), h = round(Y + (i + 1) * ih) - iy, on = act == i;
		var hov = ui_btn(X, iy, W, h, "lab:tab:" + T.tabs[0][0]);
		ui_mark("nav_" + T.id, X + 4, iy + 4, W - 8, h - 8);
		if (on) {
			fill_r(X, iy, W, h, "#4a2a8a");
			var gg = cv_linear(X, 0, X + W, 0).add(0, "rgba(125,255,196,0.30)").add(0.92, "rgba(125,255,196,0)");
			cv_fill_style(gg); cv_fill_rect(X, iy, W, h);
			fill_r(X, iy, 5, h, "#7dffc4");
		} else if (hov && !lab_modal_open()) fill_r(X, iy, W, h, "rgba(255,255,255,0.06)");
		fill_r(X, iy + h - 2, W, 2, "rgba(18,8,31,0.5)");
		var ty = iy + (h - 60) / 2;
		lab_spr(T.spr, X + 32, ty, 40);
		cr_plain(T.label, X + 46, ty + 50, on ? "#7dffc4" : "#d9c9f5", 10, "center", "middle", "lob", W - 10);
		if (T.id == "shop" || T.id == "quests") { var nb = T.id == "shop" ? shop_badge_count() : lab_ready_quests(); if (nb > 0) { cr_rrect(X + W - 24, iy + 6, 18, 18, 9, "#140a24"); cr_rrect(X + W - 22, iy + 8, 14, 14, 7, "#ff576d"); cr_plain(string(nb), X + W - 15, iy + 15, "#ffffff", 10, "center", "middle", "lob"); } }
	}
}

// =====================================================================================
// JUGAR
// =====================================================================================
function lab_tab_play(X, Y, W, H) {
	var L = global.lab, T = current_time / 1000;
	var sw = round((W - 18) * .5556), sh = min(H, 270), rx = X + sw + 18, rw = W - sw - 18, y0 = Y;
	ui_mark("escenario", X, Y, sw, sh);
	// escenario con la célula
	cr_rrect(X, Y + 4, sw, sh, 12, "rgba(0,0,0,0.40)");
	cr_rrect(X, Y, sw, sh, 12, "#1a0b2e"); cr_rrect(X + 3, Y + 3, sw - 6, sh - 6, 9, "#87789d"); cr_rrect(X + 6, Y + 6, sw - 12, sh - 12, 6, "#180b2c");
	var ccx = X + sw / 2, ccy = Y + sh / 2, g = cv_radial(ccx, Y + sh * .45, 0, ccx, Y + sh * .45, point_distance(0, 0, sw / 2, sh * .55)).add(0, "#3d1b66").add(1, "#150a28");
	cv_fill_style(g); cv_fill_rect(X + 7, Y + 7, sw - 14, sh - 14);
	var ps = min(sw, sh) - 14;
	lab_agua(ccx - ps / 2, ccy - ps / 2, ps, ps, T);
	var M = ST.mouse, aim = point_direction(ccx, ccy, M.x, M.y);
	ui_btn(ccx - ps / 2, ccy - ps / 2, ps, ps, "lab:poke");
	drawPolishedPixelCell(ccx, ccy + round(sin(T * 2) * 2) * 2, 50 * sh / 270, ST.custom, -degtorad(aim), T, { anim: ST.scopeAnim, hd: true });
	var hm = ui_btn(X + sw - 48, Y + 12, 36, 34, "lab:more");
	cr_plano(X + sw - 48, Y + 12, 36, 34, hm ? "#8a60de" : "#7046c4"); for (var b = 0; b < 3; b++) fill_r(X + sw - 38, Y + 22 + b * 5, 16, 3, "#ffffff");
	var rq = lab_ready_quests();
	if (rq > 0) { cr_rrect(X + sw - 20, Y + 6, 16, 16, 8, "#ff576d"); cr_plain(string(rq), X + sw - 12, Y + 14, "#fff", 10, "center", "middle", "lob"); }
	// columna derecha: si no cabe (móvil) se desliza
	ui_clip_begin(rx - 6, Y - 10, rw + 12, H + 24);
	Y -= ui_scroll_get("jugar");
	if (!global.IS_TOUCH) { cr_plain("ENTER ▸ JUGAR · M ▸ SONIDO", rx + rw / 2, Y + 8, "#cdb8f2", 11, "center", "middle", "silk"); Y += 40; }
	var R = global.RACES[$ ST.custom.race], RO = global.ROLES[$ ST.custom.role];
	ui_mark("titulo", rx, Y, rw, 107);
	cr_placa(rx, Y, rw, 107, "violet");
	cr_text(R.name, rx + 15, Y + 23, "#ffffff", 20, "left", "middle", "lob"); cr_text(R.species, rx + 15, Y + 45, "#ffffff", 11, "left", "middle", "silkb");
	var rt = tr(RO.name) + " ▾"; cv_font("silkb", 13); var bw = cv_measure_text(rt) + 20, rh = ui_btn(rx + rw - bw - 24, Y + 6, bw + 20, 44, "lab:rol");
	cr_rrect(rx + rw - bw - 15, Y + 19, bw, 24, 8, rh ? "#35195c" : "#180c28");
	cr_crudo(rt, rx + rw - bw / 2 - 15, Y + 31, "#8cf3c8", 13, "center", "middle", "silkb");
	lab_level_strip(rx + 15, Y + 56, rw - 30);
	Y += 121;
	if (L.rolOpen) Y += lab_opciones(rx, Y, rw, "rol");
	var he = ui_btn(rx, Y, rw, 42, "fic:abrir");
	cr_plano(rx, Y, rw, 42, he ? "#3d2a62" : "#311f4f", 12); cr_sombra("ESTADÍSTICAS Y HABILIDADES", rx + rw / 2, Y + 21, "#ffffff", 18, "center", "middle", "lob", rw - 16);
	Y += 56;
	// JUGAR + JUGAR CON ALIADOS
	var aw = clamp(round(rw * .283), 90, 130), jw = rw - aw - 12, ax = rx + jw + 12;
	cr_btn(rx, Y, jw, 88, "JUGAR", "mint", "lob:play", 28, true, "lob");
	var ah = ui_btn(ax, Y, aw, 88, "lab:tab:squad");
	ui_mark("aliados", ax, Y, aw, 88);
	cr_rstroke(ax, Y, aw, 88, 12, "#f07fb4", 3); cr_rrect(ax + 3, Y + 3, aw - 6, 82, 9, ah ? "rgba(90,40,110,0.55)" : "rgba(26,11,46,0.35)");
	var AL = ui_wrap("⚑ JUGAR CON ALIADOS", "lob", 13, aw - 26), na = array_length(AL);
	for (var i = 0; i < na; i++) cr_plain(AL[i], ax + aw / 2, Y + 44 + (i - (na - 1) / 2) * 18, "#f5a3c9", 13, "center", "middle", "lob");
	Y += 130;
	// dificultad
	cr_btn(rx, Y, rw, 55, "DIFICULTAD: " + global.DIFF_LABEL[$ ST.difficulty] + " ▾", "violet", "lab:diff", 18, true, "lob");
	Y += 70;
	if (L.diffOpen) Y += lab_opciones(rx, Y, rw, "dif");
	// nombre
	ui_btn(rx, Y, rw, 52, "lab:name");
	cr_plano(rx, Y, rw, 52, L.editName ? "#ffffff" : "#f4ecff", 12);
	var nm = string(PF.name) + ((L.editName && (current_time div 400) mod 2 == 0) ? "|" : "");
	cr_crudo(nm, rx + rw / 2, Y + 26, "#2a1250", 18, "center", "middle", "lob");
	Y += 66;
	// tutorial
	if (!ayuda_vista("tutorial")) cr_rrect(rx - 4, Y - 4, rw + 8, 64, 13, cv_rgba(125, 255, 196, 0.25 + 0.25 * sin(current_time / 160)));   // brilla hasta hacerlo una vez
	cr_btn(rx, Y, rw, 52, "▶ TUTORIAL DE PARTIDA", "mint", "lab:tutorial", 18, true, "lob");
	Y += 70;
	reset_btn_draw(rx + rw - 130, Y, 130, 34);
	Y += 34 + ui_scroll_get("jugar");
	ui_clip_end();
	ui_scroll_update("jugar", rx - 6, y0 - 10, rw + 12, H + 24, Y - y0 + 22, false, "rgba(214,190,140,0.5)", 3);
}
/// Lista que se abre en la columna de JUGAR (dos por fila, con la explicación debajo). Devuelve la altura usada.
function lab_opciones(X, Y, W, que) {
	var esR = que == "rol", K = esR ? ["scout", "harvester", "hunter", "engineer"] : ["normal", "hard", "nightmare", "extinction"], act = esR ? ST.custom.role : ST.difficulty, tip = act, bw = (W - 8) / 2, af = global.RACES[$ ST.custom.race].affinities;
	static COL = { normal: "#7dffc4", hard: "#ffd45e", nightmare: "#ff9ecb", extinction: "#ff8795" };
	for (var i = 0; i < 4; i++) {
		var xx = X + (i mod 2) * (bw + 8), yy = Y + (i div 2) * 56, on = K[i] == act, h = ui_btn(xx, yy, bw, 48, (esR ? "lob:role:" : "lob:diff:") + K[i]);
		if (h) tip = K[i];
		cr_rrect(xx, yy + 4, bw, 48, 12, "#0c0616"); cr_plano(xx, yy, bw, 48, h ? "#452488" : "#35196b", 12, on ? "#7dffc4" : "#140a24");
		cr_crudo(esR ? (arr_includes(af, K[i]) ? "★ " : "") + tr(global.ROLES[$ K[i]].name) : tr(global.DIFF_LABEL[$ K[i]]), xx + bw / 2 + (esR ? 12 : 0), yy + 24, esR ? "#ffffff" : COL[$ K[i]], 15, "center", "middle", "lob", bw - 20);
		if (esR) role_icon_draw(K[i], xx + 12, yy + 13, 22);
	}
	var tx = esR ? global.ROLES[$ tip].shortPerk : global.DIFF_TEXT[$ tip], n = array_length(ui_wrap(tx, "silk", 11, W - 26)), ih = n * 16 + 18;
	cr_plano(X, Y + 114, W, ih, "#1d0e36", 10); cr_para(tx, X + 13, Y + 123, "#efe6ff", 11, W - 26, "silk", 16);
	return 114 + ih + 14;
}
/// Agua del Abismo alrededor de la célula: sedimento, destellos, burbujas y corrientes (s = lado, r = radio de la célula)
function lab_agua(X, Y, s, _h, t, r = 50) {
	ui_clip_begin(X, Y, s, _h);
	static R = function(n) { return lab_mod(sin(n * 127.1) * 43758.5, 1); };
	static P = function(xx, yy, w, h, c, al) { cv_alpha(clamp(al, 0, 1)); fill_r(round(xx / 2) * 2, round(yy / 2) * 2, w * 2, h * 2, c); };
	static ves = function(xx, yy, n, al, P) { for (var j = 0; j < n * 7; j++) { var q = j / (n * 7) * TAU; P(xx + round(cos(q) * n) * 2, yy + round(sin(q) * n) * 2, 1, 1, "#aaebff", al * .7); } P(xx - n * .8, yy - n * .8, 1, 1, "#ffffff", al); };
	var n, p, xx, yy, al, k, j;
	for (n = 0; n < 20; n++) { var d = n mod 10 < 7 ? 1 : (n mod 10 < 9 ? 2 : 3); P(X + lab_mod(R(n) * s + t * (5 + d * 5) + sin(t + n) * 5, s), Y + lab_mod(R(n + 60) * s + 4 * d * t, s), d > 2 ? 2 : 1, d > 2 ? 2 : 1, "#bef0ff", (d == 1 ? .32 : (d == 2 ? .5 : .65)) * (.6 + .4 * sin(t * 1.5 + n))); }
	for (n = 0; n < 5; n++) { xx = X + lab_mod(R(n + 7) * s + sin(t * .8 + n) * 16, s); yy = Y + lab_mod(R(n + 31) * s - t * 9, s); var c = n mod 2 ? "#ff8cc8" : "#5fffdc"; al = .45 + .4 * sin(t * 2 + n * 2); P(xx - 2, yy, 3, 1, c, al * .3); P(xx, yy - 2, 1, 3, c, al * .3); P(xx, yy, 1, 1, c, al); }
	for (k = 0; k < 2; k++) for (n = 0; n < 3; n++) { p = frac(t * .35 + n / 3 + k * .4); ves(X + s * (k ? .82 : .16) + sin(p * 12.5 + n) * 7, Y + s * .95 - p * 150, 1 + n mod 3, min(1, p * 6) * (1 - p), P); }
	for (n = 0; n < 3; n++) { p = frac(t * .2 + n / 3); xx = X + R(n + 90) * s + p * 130 - 40; al = sin(pi * p) * .24; for (j = 0; j < 14; j++) P(xx + j * 4, Y + s * (.2 + n * .3) + sin((j + p * 16) * .45) * 5, 2, 1, "#beF0ff", al * j / 14); }
	for (n = 0; n < 6; n++) { p = frac(t / 1.1 + n / 6); xx = X + s / 2 + (R(n + 3) - .5) * r * 1.6 + sin(p * 9 + n) * 4; yy = Y + s / 2 + r * .7 - p * 38; al = .7 * (1 - p); P(xx, yy - 2, 1, 1, "#cdf0ff", al); P(xx - 2, yy, 1, 1, "#cdf0ff", al); P(xx + 2, yy, 1, 1, "#cdf0ff", al); P(xx, yy + 2, 1, 1, "#cdf0ff", al); }
	cv_alpha(1); ui_clip_end();
}
function lab_mod(v, m) { var q = v mod m; return q < 0 ? q + m : q; }
function lab_ready_quests() {
	var n = 0;
	for (var i = 0; i < array_length(PF.quests); i++) { var q = PF.quests[i]; if (!q.claimed && q.progress >= q.target) n++; }
	return n;
}
/// Edición del nombre con el teclado (input del original). Enter o Esc terminan; un clic fuera también.
function lab_name_input() {
	var L = global.lab;
	if (!L.editName) return;
	var s = keyboard_string;
	if (string_length(s) > 16) { s = string_copy(s, 1, 16); keyboard_string = s; }
	PF.name = s;
	if (keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_escape)) lab_name_end();
}
function lab_name_end() {
	var L = global.lab;
	if (!L.editName) return;
	L.editName = false;
	PF.name = string_trim(PF.name);
	if (PF.name == "") PF.name = "Célula Alfa";
	saveProfile();
}

/// Nivel del personaje en la pestaña JUGAR: cinco casillas y lo que cuesta el siguiente; abre la ventana para subirlo
function lab_level_strip(X, Y, W) {
	var rid = ST.custom.race, lv = raceLevel(rid), nx = lv < global.RACE_LV_MAX ? lv + 1 : 0, listo = false, s = "MÁXIMO", h = ui_btn(X, Y, W, 42, "lab:nivel");
	if (nx > 0) {
		var cost = global.RACE_LV_COST[$ string(nx)], need = global.RACE_LV_CARDS[$ string(nx)];
		listo = PF.dna >= cost && raceCardsOf(rid) >= need;
		s = tr("SUBIR") + " · " + string(cost) + " " + tr("ADN") + (need > 0 ? " · " + string(raceCardsOf(rid)) + "/" + string(need) + " " + tr("CARTAS") : "");
	}
	cr_plano(X, Y, W, 42, h ? "#2c1650" : "#1a0e2e", 12);
	for (var i = 0; i < 5; i++) fill_r(X + 11 + i * 11, Y + 17, 9, 9, i < lv ? "#f5d677" : "#392b61");
	var nv = tr("NIVEL") + " " + string(lv), t = nx > 0 ? s : tr(s), px = 18;
	cv_font("lob", 18); var nw = cv_measure_text(nv), tw = cv_measure_text(t), cabe = W - 102 - nw;
	if (tw > cabe) { px = max(9, 18 * cabe / tw); tw *= px / 18; }
	cr_crudo(nv, X + 72, Y + 21, "#ffffff", 18, "left", "middle", "lob");
	var bw = tw + 18, bx = X + W - 6 - bw;
	fill_r(bx, Y + 5, bw, 32, nx > 0 ? "#f5d677" : "#4b3a8a"); if (!listo) fill_r(bx + 2, Y + 7, bw - 4, 28, "#1a0e2e");
	cr_crudo(t, bx + bw / 2, Y + 21, listo ? "#231a05" : "#f5d677", px, "center", "middle", "lob");
}
/// Lo que falta para el siguiente nivel ("" si ya se puede o es el máximo)
function lab_level_falta(rid) {
	var lv = raceLevel(rid), F = [];
	if (lv >= global.RACE_LV_MAX) return "";
	var cost = global.RACE_LV_COST[$ string(lv + 1)], need = global.RACE_LV_CARDS[$ string(lv + 1)];
	if (PF.dna < cost) array_push(F, string(cost - PF.dna) + " " + tr("ADN"));
	if (raceCardsOf(rid) < need) array_push(F, string(need - raceCardsOf(rid)) + " " + tr("CARTAS"));
	return string_join_ext(" + ", F);
}
/// Panel "NIVEL DE <personaje>": lo que da cada nivel (1-5) y la mejora con cartas y ADN
function lab_level_panel(X, Y, W) {
	var rid = ST.custom.race, R = global.RACES[$ rid], lv = raceLevel(rid), nx = lv < global.RACE_LV_MAX ? lv + 1 : 0;
	var t = global.RACE_LV_STATS[$ rid] ?? ["hp", "dmg"], kit = kitOf(rid);
	var pct = function(st) { return "+" + string(round(global.RACE_LV_BONUS[$ st] * 100)) + "% " + global.RACE_LV_STAT_NAME[$ st]; };
	var L = ["DISPARO, HABILIDAD DE ROL Y ÁRBOL DE LA PARTIDA", "HABILIDAD RACIAL: " + R.skillName, pct(t[0]), pct(t[1]), "HABILIDAD RACIAL MEJORADA: " + string_upper(global.RACE_LV5_TEXT[$ kit] ?? "Más potencia y recarga −10%.")];
	var H = 34 + 5 * 34 + 52;
	cr_box(X, Y, W, H, "#2b1559");
	cr_plain("NIVEL DE " + R.name, X + 12, Y + 18, "#ff7ab8", 8, "left", "middle", "crs");
	cr_plain("CARTAS + ADN", X + W - 118, Y + 18, "#c5b4ec", 6, "right", "middle", "crs");
	for (var i = 0; i < 5; i++) { var px = X + W - 108 + i * 20;
		fill_r(px, Y + 10, 16, 16, "#12081f"); fill_r(px + 2, Y + 12, 12, 12, i < lv ? "#f3c349" : "#2a1850"); if (i < lv) fill_r(px + 2, Y + 20, 12, 4, "#b7781f"); }
	for (var k = 0; k < 5; k++) { var n = k + 1, dn = n <= lv, on = n == nx, ry = Y + 34 + k * 34;
		fill_r(X + 12, ry, W - 24, 30, on ? "#f3c349" : "#12081f"); fill_r(X + 14, ry + 2, W - 28, 26, "#1d1036");
		fill_r(X + 18, ry + 4, 22, 22, "#12081f"); fill_r(X + 20, ry + 6, 18, 18, dn ? "#4ddb8f" : (on ? "#f3c349" : "#2a1850"));
		cr_plain(string(n), X + 29, ry + 15, (dn || on) ? "#12081f" : "#8b7bb0", 8, "center", "middle", "crs");
		cr_plain(L[k], X + 48, ry + 15, dn ? "#e9e1f7" : (on ? "#fbe88d" : "#8b7bb0"), 7, "left", "middle", "crs", W - 74); }
	var by = Y + H - 46;
	if (nx > 0) {
		var cost = global.RACE_LV_COST[$ string(nx)], need = global.RACE_LV_CARDS[$ string(nx)];
		var tx = "SUBIR A NIVEL " + string(nx) + (need > 0 ? " · CARTAS " + string(raceCardsOf(rid)) + "/" + string(need) : "") + " · ";
		cr_btn(X + 12, by, W - 24, 32, "", (PF.dna < cost || raceCardsOf(rid) < need) ? "dark" : "gold", "lab:lvup", 11);
		cv_font("lilita", 11); var tw = cv_measure_text(tx), cw = cv_measure_text(string(cost)), x0 = round(X + W / 2 - (tw + 22 + cw) / 2);
		cr_text(tx, x0, by + 16, "#ffffff", 11, "left", "middle"); lab_spr("spr_cur_dna", x0 + tw, by + 6, 20); cr_text(string(cost), x0 + tw + 23, by + 16, "#ffffff", 11, "left", "middle");
	} else cr_plain("NIVEL MÁXIMO ALCANZADO", X + W / 2, by + 16, "#a586d3", 8, "center", "middle", "crs");
	return H;
}
// =====================================================================================
// CÉLULA (editor de aspecto)
// =====================================================================================
function lab_tab_locker(X, Y, W, H) {
	var L = global.lab;
	L.hoverInfo = "";
	var infoH = 108, topH = H - infoH - 12;
	// panel izquierdo
	var lw = 188;
	cr_card(X, Y, lw, topH);
	ui_mark("editor", X, Y, lw, topH);
	cr_text("EDITOR CELULAR", X + lw / 2, Y + 18, "#8cd9f8", 12, "center", "middle");
	var ps = clamp(topH - 180, 80, 162), px = round(X + lw / 2 - ps / 2);
	lab_dark_square(px, Y + 36, ps);
	drawPolishedPixelCell(px + ps / 2, Y + 36 + ps / 2, ps * 0.27, ST.custom, 0.35 + sin(current_time / 900) * 0.2, current_time / 1000, { anim: ST.scopeAnim });
	cr_para("PERSONALIZA TU ORGANISMO", X + 16, Y + 36 + ps + 46, "#c5b4ec", 11, lw - 32, "lilita", 18, "center");
	cr_btn(X + 12, Y + topH - 52, lw - 24, 34, "ALEATORIO", "pink", "lab:random", 12);
	// subpestañas
	var gx = X + lw + 12, gw = W - lw - 12, sx = gx;
	for (var i = 0; i < array_length(global.EDITOR_CATS); i++) {
		var C = global.EDITOR_CATS[i], on = L.editorCat == C.id;
		cv_font("lilita", 11); var bw = cv_measure_text(C.label) + 22;
		var hv = ui_btn(sx, Y, bw, 34, "lab:ecat:" + C.id);
		cr_rrect(sx, Y + 3, bw, 32, 8, "rgba(10,4,22,0.6)");
		cr_rrect(sx, Y, bw, 32, 8, CR_OL);
		cr_rrect(sx + 3, Y + 3, bw - 6, 26, 6, hv ? "#5a2ea8" : "#4a2a8a", "#2b1559");
		if (on) cr_rstroke(sx, Y, bw, 32, 8, "#7dffc4", 3);
		cr_text(C.label, sx + bw / 2, Y + 16, "#ffffff", 11, "center", "middle");
		sx += bw + 6;
	}
	// rejilla
	var items = lab_editor_items();
	var gy = Y + 44, gh = topH - 44;
	var cols = max(2, floor((gw) / 156)), cwid = floor((gw - 12 - (cols - 1) * 12) / cols), chgt = 148;
	var key = "locker:" + L.editorCat, sc = ui_scroll_get(key);
	ui_clip_begin(gx, gy, gw, gh);
	for (var k = 0; k < array_length(items); k++) {
		var it = items[k], col = k mod cols, row = k div cols;
		var cx = gx + col * (cwid + 12), cy = gy + 2 + row * (chgt + 12) - sc;
		if (cy > gy + gh || cy + chgt < gy) continue;
		lab_option_card(cx, cy, cwid, chgt, it);
	}
	var rowsN = ceil(array_length(items) / cols), contentH = rowsN * (chgt + 12) + 4;
	var hidden = lab_editor_hidden();
	if (hidden > 0) {
		var hy = gy + 2 + rowsN * (chgt + 12) - sc;
		cr_plain(string(hidden) + " POR DESCUBRIR EN LOS COFRES DE LA TIENDA", gx + (gw - 12) / 2, hy + 10, "#f3c349", 8, "center", "middle", "crs");
		contentH += 30;
	}
	ui_clip_end();
	ui_scroll_update(key, gx, gy, gw, gh, contentH);
	// caja de información
	var iy = Y + topH + 12;
	cr_card(X, iy, W, infoH);
	cr_para(L.hoverInfo != "" ? L.hoverInfo : "Elige un objeto para verlo y equiparlo.", X + 14, iy + 16, "#efe6ff", 8, W - 28, "crs", 14);
}
/// Opciones de la categoría del editor (mismos filtros que refreshLab: lo que tienes y aquello de lo que ya tienes fragmentos).
function lab_editor_items() {
	var cat = global.lab.editorCat, out = [];
	if (cat == "palette") {
		for (var i = 0; i < array_length(global.EXTRA_PALETTES); i++) {
			var p = global.EXTRA_PALETTES[i];
			var lk = look_copy(ST.custom); lk.colorId = p.id; lk.pattern = "solid";
			array_push(out, { kind: "palette", id: p.id, name: p.label, look: lk, equipped: ST.custom.colorId == p.id, owned: true });
		}
		return out;
	}
	var list = lab_cat_list(cat), owned = cosOwned(cat), own = [], frag = [];
	for (var j = 0; j < array_length(list); j++) {
		var it = list[j], o = arr_includes(owned, it.id);
		var have = o ? 1 : fragCount(cat, it);
		if (!o && have <= 0) continue;
		var lk2 = look_copy(ST.custom);
		switch (cat) {
			case "patterns": lk2.pattern = it.id; break;
			case "eyes": lk2.eyeStyle = it.id; break;
			case "mouths": lk2.mouthStyle = it.id; break;
			case "hats": lk2.hatStyle = it.id; break;
			case "morphs": lk2.morph[$ it.id] = true; break;
			case "trails": lk2.trail = it.id; break;
		}
		var need = global.FRAG_NEED[$ it.rarity] ?? 1;
		var e = { kind: cat, id: it.id, name: it.name, item: it, look: lk2, equipped: lab_is_equipped(cat, it.id), owned: o, have: o ? need : have, need: need };
		array_push(o ? own : frag, e);
	}
	return array_concat(own, frag);
}
function lab_editor_hidden() {
	var cat = global.lab.editorCat;
	if (cat == "palette") return 0;
	var list = lab_cat_list(cat), owned = cosOwned(cat), n = 0;
	for (var j = 0; j < array_length(list); j++) if (!arr_includes(owned, list[j].id) && fragCount(cat, list[j]) <= 0) n++;
	return n;
}
function lab_cat_list(cat) {
	switch (cat) {
		case "patterns": return global.PATTERNS_CATALOG; case "eyes": return global.EYES_CATALOG; case "mouths": return global.MOUTHS_CATALOG;
		case "hats": return global.HATS_CATALOG; case "morphs": return global.MORPHS_CATALOG; case "trails": return global.TRAILS_CATALOG;
	}
	return [];
}
function lab_is_equipped(cat, iid) {
	var c = ST.custom;
	switch (cat) {
		case "patterns": return c.pattern == iid; case "eyes": return c.eyeStyle == iid; case "mouths": return c.mouthStyle == iid;
		case "hats": return c.hatStyle == iid; case "morphs": return sget(c.morph, iid, false) == true; case "trails": return c.trail == iid;
	}
	return false;
}
function lab_option_card(X, Y, W, H, it) {
	var hv = ui_btn(X, Y, W, H, "lab:opt:" + it.kind + ":" + it.id);
	if (hv && !lab_modal_open()) {
		if (it.kind == "palette") global.lab.hoverInfo = it.name + " · color de la membrana. Gratis para todos los personajes.";
		else {
			var t = it.name + " · " + string_upper(it.item.rarity == "Mítico" ? "Legendario" : it.item.rarity) + ". ";
			if (it.owned) t += it.equipped ? (it.kind == "morphs" ? "Activada: toca para desactivarla." : "Equipado.") : (it.kind == "morphs" ? "Toca para activarla." : "Toca para equiparlo.");
			else t += "Tienes " + string(it.have) + "/" + string(it.need) + " fragmentos. Consigue el resto en los cofres de la TIENDA.";
			global.lab.hoverInfo = t;
		}
	}
	cr_card(X, Y, W, H, it.equipped);
	var s = 68, sx = round(X + W / 2 - s / 2);
	lab_dark_square(sx, Y + 12, s);
	ui_clip_begin(sx, Y + 12, s, s);
	lab_mini_cell(sx + s / 2, Y + 12 + s / 2, s, it.look, it.kind == "trails");
	ui_clip_end();
	if (!it.owned) { cv_alpha(0.45); cr_rrect(sx, Y + 12, s, s, 4, "#0a0416"); cv_alpha(1); }
	cr_plain(it.name, X + W / 2, Y + 96, "#f9f7fd", 11, "center", "middle", "lilita", W - 12);
	if (it.equipped) { cr_rrect(X + W - 26, Y + 8, 18, 18, 3, CR_OL); cr_rrect(X + W - 24, Y + 10, 14, 14, 2, "#7dffc4"); cr_plain("✓", X + W - 17, Y + 17, CR_OL, 9, "center", "middle", "crs"); }
	if (it.kind == "palette") {
		cr_plain(it.equipped ? "ACTIVO" : "USAR", X + W / 2, Y + 122, it.equipped ? "#4ddb8f" : "#4fc1ee", 11, "center", "middle", "lilita");
		return;
	}
	var rc = global.RARITY_COLORS[$ it.item.rarity];
	cr_plain(string_upper(it.item.rarity == "Mítico" ? "Legendario" : it.item.rarity), X + W / 2, Y + 110, rc, 7, "center", "middle", "crs");
	var bw = W - 30;
	fill_r(X + 15, Y + 118, bw, 9, CR_OL);
	fill_r(X + 16, Y + 119, (bw - 2) * clamp(it.have / it.need, 0, 1), 7, it.owned ? "#4ddb8f" : rc);
	cr_plain(string(it.have) + "/" + string(it.need), X + W / 2, Y + 122, "#ffffff", 6, "center", "middle", "crs");
	var lbl = !it.owned ? "FALTAN " + string(it.need - it.have) : (it.kind == "morphs" ? (it.equipped ? "ACTIVADO" : "ACTIVAR") : (it.equipped ? "EQUIPADO" : "EQUIPAR"));
	cr_plain(lbl, X + W / 2, Y + 137, it.equipped ? "#4ddb8f" : (it.owned ? "#4fc1ee" : "#f3c349"), 9, "center", "middle", "lilita");
}
/// purchaseOrEquipCosmetic del original.
function purchaseOrEquipCosmetic(cat, iid) {
	var list = lab_cat_list(cat), it = arr_find_by(list, "id", iid);
	if (it == undefined) return;
	if (arr_includes(cosOwned(cat), iid)) {
		var c = ST.custom;
		switch (cat) {
			case "eyes": c.eyeStyle = iid; break; case "mouths": c.mouthStyle = iid; break; case "hats": c.hatStyle = iid; break;
			case "patterns": c.pattern = iid; break; case "trails": c.trail = iid; break;
			case "morphs": c.morph[$ iid] = !(sget(c.morph, iid, false) == true); break;
		}
		sfx_play("tab"); commitLook(); saveProfile();
		return;
	}
	var need = global.FRAG_NEED[$ it.rarity] ?? 1, cur = fragCount(cat, it);
	sfx_play("lose");
	pushToast("Te faltan " + string(need - cur) + " fragmentos de \"" + it.name + "\". Consíguelos en los cofres de la TIENDA.");
}
/// randomizeOwnedCell del original: solo elige entre lo que el personaje ya tiene.
function randomizeOwnedCell() {
	var c = ST.custom;
	c.colorId = rand_pick(global.EXTRA_PALETTES).id;
	c.eyeStyle = rand_pick(cosOwned("eyes")); c.mouthStyle = rand_pick(cosOwned("mouths")); c.hatStyle = rand_pick(cosOwned("hats"));
	c.pattern = rand_pick(cosOwned("patterns")); c.trail = rand_pick(cosOwned("trails"));
	ST.scopeAnim.hitFlash = 0.25;
	sfx_play("tab"); commitLook(); saveProfile();
}

// =====================================================================================
// ESCUADRÓN
// =====================================================================================
function lab_tab_squad(X, Y, W, H) {
	cr_text("ESCUADRÓN DE COLONIA", X + 4, Y + 18, "#8cd9f8", 12, "left", "middle");
	cr_btn(X + W - 104, Y + 2, 100, 30, "+ ALIADO IA", "gold", "lab:addbot", 9, true, "crs");
	cr_btn(X + W - 166, Y + 4, 56, 26, "COPIAR", "violet", "lab:copy", 8, true, "crs");
	cr_plain(ST.hostCode, X + W - 176, Y + 18, "#ffd45e", 8, "right", "middle", "crs");
	cv_font("crs", 8); var cw0 = cv_measure_text(ST.hostCode);
	cr_plain("SALA:", X + W - 182 - cw0, Y + 18, "#c5b4ec", 6, "right", "middle", "crs");
	var yy = Y + 44, RO = global.ROLES[$ ST.custom.role];
	cr_card(X, yy, W, 34);
	cr_plain("★ " + string(PF.name) + " (HOST)", X + 12, yy + 17, "#8cd9f8", 10, "left", "middle", "lilita");
	var rname = global.RACES[$ ST.custom.race].name;
	cr_plain(rname, X + W - 12, yy + 17, "#7dffc4", 10, "right", "middle", "lilita");
	cv_font("lilita", 10); var nw = cv_measure_text(rname);
	cr_plain("[" + RO.tag + "]", X + W - 22 - nw, yy + 17, RO.color, 10, "right", "middle", "lilita");
	yy += 44;
	for (var i = 0, _q1 = ST.squadBots; i < array_length(_q1); i++) {
		var b = _q1[i], bro = global.ROLES[$ b.role] ?? global.ROLES.scout;
		cr_card(X, yy, W, 46);
		cr_plain(b.name + " (ALIADO IA)", X + 12, yy + 23, "#f9f7fd", 10, "left", "middle", "lilita");
		var rn = global.RACES[$ b.race].name;
		cv_font("lilita", 10); var rw = cv_measure_text(rn) + 18;
		var bx = X + W - 12 - 30;
		cr_btn(bx, yy + 9, 30, 26, "X", "pink", "lab:botdel:" + string(i), 11);
		bx -= rw + 8;
		cr_btn(bx, yy + 9, rw, 26, rn, "violet", "lab:botrace:" + string(i), 10);
		bx -= 52;
		cr_btn(bx, yy + 9, 44, 26, "", "violet", "lab:botrole:" + string(i), 10);
		cr_text(bro.tag, bx + 22, yy + 22, mixHex(bro.color, "#ffffff", 0.45), 10, "center", "middle");
		yy += 56;
	}
}

// =====================================================================================
// MISIONES
// =====================================================================================
function lab_tab_quests(X, Y, W, H) {
	var sc = ui_scroll_get("quests");
	ui_mark("misiones", X, Y, W, H);
	ui_clip_begin(X - 4, Y - 4, W + 8, H + 8);
	refreshDailyQuests();
	var y0 = Y - sc, yy = y0, cw = W - 14;
	cr_band(X, yy, cw, 30, "MISIONES DIARIAS"); yy += 38;
	for (var i = 0; i < array_length(PF.quests); i++) {
		var q = PF.quests[i], done = q.progress >= q.target;
		var h = (done || q.claimed) ? 78 : 56;
		cr_card(X, yy, cw, h, done && !q.claimed, "#4ddb8f");
		cr_plain(q.title, X + 12, yy + 14, "#f9f7fd", 10, "left", "middle", "lilita");
		cr_plain(string(floor(min(q.progress, q.target))) + "/" + string(q.target), X + 12, yy + 31, "#a586d3", 8, "left", "middle", "crs");
		cr_plain("+" + string(q.reward) + " ADN", X + cw - 12, yy + 31, "#7dffc4", 8, "right", "middle", "crs");
		fill_r(X + 12, yy + 42, cw - 24, 6, "#1a0c30");
		fill_r(X + 12, yy + 42, (cw - 24) * clamp(q.progress / q.target, 0, 1), 6, done ? "#4ddb8f" : "#4fc1ee");
		if (q.claimed) cr_plain("✓ COMPLETADA", X + cw / 2, yy + 62, "#7dffc4", 8, "center", "middle", "crs");
		else if (done) cr_btn(X + 12, yy + 52, cw - 24, 20, "RECLAMAR", "gold", "lab:qclaim:" + string(i), 9, true, "crs");
		yy += h + 8;
	}
	cr_text("MISIONES DE ROL", X + 2, yy + 8, "#f3c349", 10, "left", "middle"); yy += 20;
	var role = ST.custom.role, df = global.ROLE_QUESTS[$ role], rq = PF.roleQuests[$ role];
	if (df != undefined && rq != undefined) {
		var rdone = rq.progress >= df.target, rh = (rq.claimed || rdone) ? 88 : 66;
		cr_card(X, yy, cw, rh, rdone && !rq.claimed, "#4ddb8f");
		cr_plain(df.title, X + 12, yy + 14, "#f9f7fd", 10, "left", "middle", "lilita");
		cr_plain(df.detail, X + 12, yy + 29, "#a9c5ca", 8, "left", "middle", "crs");
		cr_plain(string(floor(min(rq.progress, df.target))) + "/" + string(df.target) + " · +3 fragmentos cosméticos", X + 12, yy + 43, "#a586d3", 8, "left", "middle", "crs");
		fill_r(X + 12, yy + 53, cw - 24, 6, "#1a0c30");
		fill_r(X + 12, yy + 53, (cw - 24) * clamp(rq.progress / df.target, 0, 1), 6, rdone ? "#4ddb8f" : "#4fc1ee");
		if (rq.claimed) cr_plain("✓ COMPLETADA", X + cw / 2, yy + 72, "#7dffc4", 8, "center", "middle", "crs");
		else if (rdone) cr_btn(X + 12, yy + 62, cw - 24, 20, "RECLAMAR", "gold", "lab:rqclaim", 9, true, "crs");
		yy += rh + 8;
		var XD = global.ROLE_QUEST_EXTRA[$ role] ?? [];
		for (var e = 0; e < array_length(XD); e++) {
			var xd = XD[e], xq = sget(sget(rq, "extra", {}), xd.id, { progress: 0, claimed: false }), xok = xq.progress >= xd.target, xh = (xq.claimed || xok) ? 88 : 66;
			cr_card(X, yy, cw, xh, xok && !xq.claimed, "#4ddb8f");
			cr_plain(xd.title, X + 12, yy + 14, "#f9f7fd", 10, "left", "middle", "lilita");
			cr_plain(xd.detail, X + 12, yy + 29, "#a9c5ca", 8, "left", "middle", "crs");
			cr_plain(string(floor(xq.progress)) + "/" + string(xd.target) + " · +" + string(xd.shards) + " fragmentos cosméticos", X + 12, yy + 43, "#a586d3", 8, "left", "middle", "crs");
			fill_r(X + 12, yy + 53, cw - 24, 6, "#1a0c30"); fill_r(X + 12, yy + 53, (cw - 24) * clamp(xq.progress / xd.target, 0, 1), 6, "#4ddb8f");
			if (xq.claimed) cr_plain("✓ COMPLETADA", X + cw / 2, yy + 72, "#7dffc4", 8, "center", "middle", "crs");
			else if (xok) cr_btn(X + 12, yy + 62, cw - 24, 20, "RECLAMAR", "gold", "lab:rxclaim:" + xd.id, 9, true, "crs");
			yy += xh + 8;
		}
	}
	cr_text("LOGROS PERMANENTES", X + 2, yy + 8, "#f3c349", 10, "left", "middle"); yy += 20;
	var A = global.PERMANENT_ACHIEVEMENTS;
	for (var a = 0; a < array_length(A); a++) {
		var ac = A[a], arc = sget(ac, "race", "");
		if (arc != "" && arr_includes(PF.unlockedRaces, arc)) continue;   // el logro que da un personaje se oculta al tenerlo
		var n = PF.achievements.progress[$ ac.key] ?? 0, cl = arr_includes(PF.achievements.claimed, ac.id), ok = n >= ac.target;
		var ah = (cl || ok) ? 84 : 62;
		if (yy + ah > Y - 10 && yy < Y + H + 10) {
			cr_card(X, yy, cw, ah, ok && !cl, "#4ddb8f");
			cr_plain(ac.title, X + 12, yy + 14, "#f9f7fd", 10, "left", "middle", "lilita");
			cr_plain(ac.description, X + 12, yy + 29, "#a9c5ca", 8, "left", "middle", "crs");
			cr_plain(string(min(n, ac.target)) + "/" + string(ac.target) + (arc != "" ? " · desbloquea " + global.RACES[$ arc].name : " · +" + string(ac.shards) + " fragmentos"), X + 12, yy + 44, "#a586d3", 8, "left", "middle", "crs");
			if (cl) cr_plain("✓ DESBLOQUEADO", X + cw / 2, yy + 66, "#7dffc4", 8, "center", "middle", "crs");
			else if (ok) cr_btn(X + 12, yy + 56, cw - 24, 20, "RECLAMAR", "gold", "lab:achclaim:" + ac.id, 9, true, "crs");
		}
		yy += ah + 8;
	}
	ui_clip_end();
	ui_scroll_update("quests", X, Y, W, H, yy - y0);
}
function lab_claim_quest(i) {
	if (i < 0 || i >= array_length(PF.quests)) return;
	var q = PF.quests[i];
	if (q.claimed || q.progress < q.target) return;
	q.claimed = true;
	ecoGrant("dna", q.reward, "daily-quest");
	addLabXp(60);
	saveProfile();
	sfx_play("win");
	pushToast("¡Misión completada: +" + string(q.reward) + " ADN!");
	var M = { q_kills: "creatures", q_defend: "creatures" };
	grantEarnedChest("quest", M[$ q.id] ?? randomCategory(), 0);
}

// =====================================================================================
// Ventanas emergentes (cr-modal)
// =====================================================================================
#macro URL_PRIVACIDAD "https://zhinestark.xyz/privacy_cellora.html"
global.CREDITOS = [["CREACIÓN Y DISEÑO ORIGINAL", "Juan Angel Gomez Medrano"], ["ADAPTACIÓN A ANDROID, PULIDO, PRUEBAS Y PUBLICACIÓN", "Starky Omar Torres Escobedo"]];
function lab_modal(kind, data = {}) { global.lab.modal = { kind: kind, data: data }; global.lab.diffOpen = false; global.lab.rolOpen = false; sfx_play("menuOpen"); }
function lab_modal_close() { global.lab.modal = undefined; sfx_play("menuClose"); }
function lab_modal_draw(vw, vh) {
	var Mo = global.lab.modal;
	if (Mo == undefined) return;
	if (Mo.kind == "ficha") { ficha_draw(vw, vh); return; }
	cv_alpha(0.72); fill_r(0, 0, vw, vh, "#07030f"); cv_alpha(1);
	ui_btn(0, 0, vw, vh, "mod:bg");
	var D = Mo.data, bw = min(D[$ "w"] ?? 560, vw - 40), rc = D[$ "rc"] ?? "#b46cff", title = D[$ "title"] ?? "";
	if (Mo.kind == "more") { title = "MÁS"; bw = min(380, vw - 40); }
	var bh = lab_modal_body(Mo, 0, 0, bw - 36, true);
	var bx = round(vw / 2 - bw / 2), by = round(max(14, vh / 2 - (bh + 64) / 2));
	ui_btn(bx, by, bw, bh + 64, "mod:none");
	cr_rrect(bx, by, bw, bh + 64, 12, CR_OL);
	cr_rrect(bx + 3, by + 3, bw - 6, bh + 58, 10, "#2b1559", "#1c0d38");
	cr_rstroke(bx + 3, by + 3, bw - 6, bh + 58, 10, rc, 3);
	cr_text(title, bx + bw / 2, by + 24, "#ffffff", 15, "center", "middle");
	lab_modal_body(Mo, bx + 18, by + 46, bw - 36, false);
}
/// Dibuja (o mide, si measure) el cuerpo de la ventana; devuelve la altura.
function lab_modal_body(Mo, X, Y, W, measure) {
	var yy = Y;
	switch (Mo.kind) {
		case "more":
			if (!measure) {
				cr_btn(X, yy, W, 40, "MANUAL DE CAMPO", "violet", "lab:guide", 12);
				var nq = lab_ready_quests();
				cr_btn(X, yy + 50, W, 40, "PREMIOS" + (nq > 0 ? " (" + string(nq) + ")" : ""), "violet", "lab:tab:quests", 12);
				var ab = sget(global.lab, "idiomas", false);
				cr_btn(X, yy + 100, W, 40, "IDIOMA", "violet", "lab:idiomas", 12);
				cr_plain(ab ? "▲" : "▼", X + W - 16, yy + 120, "#ffffff", 10, "right", "middle", "crs");
				if (ab) { global.fb_lista = true; global.tr_off++;
					for (var li = 0; li < array_length(global.LANGS); li++) { var LG = global.LANGS[li];
						px_button(X + (li mod 3) * (W + 6) / 3, yy + 150 + (li div 3) * 36, (W - 12) / 3, 30, LG[1], LG[0] == global.lang ? "#7dffc4" : "#321b55", LG[0] == global.lang ? "#08110c" : "#f9f7fd", "lab:idioma:" + LG[0], true, 8); }
					global.fb_lista = false; global.tr_off--; }
				if (!ab) cr_btn(X, yy + 150, W, 40, "CRÉDITOS", "violet", "lab:creditos", 12);   // con la lista de idiomas abierta no cabe en móvil
				cr_btn(X, yy + (ab ? 338 : 204), W, 30, "CERRAR", "dark", "mod:close", 10, true, "crs");
			}
			return sget(global.lab, "idiomas", false) ? 374 : 240;
		case "creditos":
			if (!measure) {
				for (var ci = 0; ci < array_length(global.CREDITOS); ci++) { var CR = global.CREDITOS[ci];
					cr_box(X, yy, W, 72, "#24113f");
					cr_para(CR[0], X + 14, yy + 12, "#8cd9f8", 11, W - 28, "lilita", 13);
					cr_crudo(CR[1], X + 14, yy + 53, "#ffffff", 16, "left", "middle", "lilita", W - 28); yy += 80; }
				cr_btn(X, yy + 4, W, 40, "POLÍTICA DE PRIVACIDAD", "violet", "lab:privacidad", 12);
				cr_btn(X, yy + 54, W, 30, "CERRAR", "dark", "mod:close", 10, true, "crs");
			}
			return array_length(global.CREDITOS) * 80 + 90;
		case "nivel":
			if (!measure) {
				yy += lab_level_panel(X, yy, W) + 8;
				var fal = lab_level_falta(ST.custom.race), av = Mo.data[$ "msg"] ?? "";
				if (av != "") cr_plain(av, X + W / 2, yy + 8, "#7dffc4", 11, "center", "middle", "lilita", W);
				else if (fal != "") cr_crudo(tr("FALTAN") + " " + fal, X + W / 2, yy + 8, "#ff8795", 11, "center", "middle", "lilita", W);
				cr_btn(X, yy + 22, W, 30, "CERRAR", "dark", "mod:close", 10, true, "crs");
			}
			return 318;
		case "ver": return gal_previa(Mo, X, Y, W, measure);
		case "guide": return guide_body(X, Y, W, measure);
		default:
			return shop_modal_body(Mo, X, Y, W, measure);
	}
}
// =====================================================================================
// Acciones del laboratorio
// =====================================================================================
function lobby_action(parts) {
	var L = global.lab;
	if (parts[0] == "mod") { if (parts[1] == "bg" || parts[1] == "close") lab_modal_close(); return; }
	if (parts[0] == "shop" || parts[0] == "rev") { shop_action(parts); return; }
	if (parts[0] == "hab") { habitat_action(parts); return; }
	if (parts[0] == "fic") { ficha_action(parts); return; }
	if (parts[0] == "gal") { gal_action(parts); return; }
	if (parts[0] == "ini") { inicio_action(parts); return; }
	if (parts[0] == "tour") { lab_tour_action(parts); return; }
	if (L.editName && !(parts[0] == "lab" && parts[1] == "name")) lab_name_end();
	if (parts[0] == "lob") {
		switch (parts[1]) {
			case "race": switchRace(parts[2]); ST.inspectRace = parts[2]; sfx_play("tab"); break;
			case "role": ST.custom.role = parts[2]; L.rolOpen = false; sfx_play("tab"); saveProfile(); break;
			case "diff": ST.difficulty = parts[2]; L.diffOpen = false; sfx_play("tab"); break;
			case "play":
				if (!arr_includes(PF.unlockedRaces, ST.custom.race)) { pushToast("Desbloquea este organismo primero."); return; }
				commitLook(); saveProfile(); sfx_play("start"); startMatch(); break;
		}
		return;
	}
	if (parts[0] != "lab") return;
	switch (parts[1]) {
		case "tab": L.tab = parts[2]; L.modal = undefined; sfx_play("tab"); break;
		case "diff": L.diffOpen = !L.diffOpen; L.rolOpen = false; break;
		case "rol": L.rolOpen = !L.rolOpen; L.diffOpen = false; break;
		case "name": if (!L.editName) { L.editName = true; keyboard_string = PF.name; if (os_type == os_android || os_type == os_ios) keyboard_virtual_show(kbv_type_default, kbv_returnkey_done, kbv_autocapitalize_none, false); } break;
		case "poke": ST.scopeAnim.hitFlash = 0.4; sfx_play("bounce"); break;
		case "more": lab_modal("more"); break;
		case "nivel": lab_modal("nivel", { w: 520, title: "SUBIR DE NIVEL", rc: "#ffd45e" }); break;
		case "lvup":
			if (raceLevelUp(ST.custom.race) && L.modal != undefined && L.modal.kind == "nivel") {
				var rl = raceLevel(ST.custom.race), rr = global.RACES[$ ST.custom.race];
				L.modal.data.msg = rl == 2 ? "¡HABILIDAD RACIAL DESBLOQUEADA: " + rr.skillName + "!" : "¡" + rr.name + " SUBE A NIVEL " + string(rl) + "!";
			}
			break;
		case "reset": reset_btn_press(); break;
		case "ecat": L.editorCat = parts[2]; sfx_play("tab"); break;
		case "opt":
			if (parts[2] == "palette") { ST.custom.colorId = parts[3]; sfx_play("tab"); commitLook(); saveProfile(); }
			else purchaseOrEquipCosmetic(parts[2], parts[3]);
			break;
		case "random": randomizeOwnedCell(); break;
		case "copy": clipboard_set_text(ST.hostCode); pushToast("Código " + ST.hostCode + " copiado."); break;
		case "addbot":
			if (array_length(ST.squadBots) >= 3) { pushToast("Escuadrón completo (máx. 4)."); break; }
			var names = ["Delta-04", "Omega-05", "Sigma-06"], ok = ["scout", "harvester", "hunter", "engineer"];
			var n = array_length(ST.squadBots);
			array_push(ST.squadBots, { name: names[n mod 3], race: lab_race_all()[(n + 1) mod 5], role: ok[n mod 4] });
			sfx_play("tab");
			break;
		case "botdel": array_delete(ST.squadBots, real(parts[2]), 1); sfx_play("lose"); break;
		case "botrole":
			var b = ST.squadBots[real(parts[2])], RK = ["scout", "harvester", "hunter", "engineer"];
			var ix = array_get_index(RK, b.role); b.role = RK[(max(0, ix) + 1) mod 4]; sfx_play("tab");
			break;
		case "botrace":
			var b2 = ST.squadBots[real(parts[2])], K = lab_race_all();
			var ix2 = array_get_index(K, b2.race); b2.race = K[(max(0, ix2) + 1) mod array_length(K)]; sfx_play("tab");
			break;
		case "qclaim": lab_claim_quest(real(parts[2])); break;
		case "rqclaim": claimRoleQuest(ST.custom.role); break;
		case "rxclaim": claimRoleExtraQuest(ST.custom.role, parts[2]); break;
		case "achclaim": claimAchievement(parts[2]); break;
		case "habitat": habitat_open(); break;
		case "tour": L.modal = undefined; lab_tour_start(true); break;
		case "tutorial": L.modal = undefined; tutorial_start(); break;
		case "guide": L.modal = undefined; guide_open(); break;
		case "creditos": lab_modal("creditos", { title: "CRÉDITOS", w: 440 }); break;
		case "privacidad": sfx_play("click"); if (global.selftest < 0) url_open(URL_PRIVACIDAD); break;   // las pruebas no abren el navegador
		case "idiomas": L.idiomas = !sget(L, "idiomas", false); sfx_play("tab"); break;
		case "idioma": idioma_poner(parts[2]); sfx_play("tab"); break;
	}
}
function lab_race_all() { return ["amoeba", "virus", "fungus", "parasite", "leukocyte", "anti", "neutro", "tcell", "bcell", "nk", "plaq"]; }
