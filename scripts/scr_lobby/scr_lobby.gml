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
global.lab = { tab: "play", editorCat: "todo", diffOpen: false, rolOpen: false, editName: false, modal: undefined, lastTab: "" };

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
	var cx = mx + 14, cy = bodyY, cw = mw - 28, ch = bodyH;
	if (L.tab != L.lastTab) { L.lastTab = L.tab; L.diffOpen = false; L.rolOpen = false; }
	var HB = global.LAB_HUBS[lab_hub_de(L.tab)];
	if (array_length(HB.tabs) > 1 && L.tab != "play") { hub_tabs(mx, cy, mw, HB.tabs, L.tab); cy += 59; ch -= 59; }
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
		default: lab_tab_play(cx, cy + 14, cw, ch - 28); break;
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
	cr_rrect(X - 3, Y - 3, W + 6, H + 6, 0, "#12081f");
	ui_hoja("fondo", X, Y, W, H, function(W, H) {
		fill_r(0, 0, W, H, "#3a1a6b");
		cv_stroke_style("rgba(255,255,255,0.055)"); cv_line_width(2); cv_begin();
		for (var d = -H; d < W; d += 36.8) { cv_move(d, 0); cv_line(d + H, H); cv_move(d + H, 0); cv_line(d, H); }
		cv_stroke();
		var r = point_distance(0, 0, W / 2, H * .7);
		cv_fill_style(cv_radial(W / 2, H * .3, 0, W / 2, H * .3, r).add(0.000, "rgba(180,108,255,0.38)").add(0.205, "rgba(118,68,177,0.52)").add(0.410, "rgba(82,44,131,0.65)").add(0.615, "rgba(59,29,101,0.79)").add(0.820, "rgba(42,18,80,0.92)").add(1, "rgba(42,18,80,0.92)")); cv_fill_rect(0, 0, W, H); });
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
	cv_save(); cv_translate(ax + 24, ay + 24); cv_scale(.5, .5); drawPolishedPixelCell(0, round(sin(current_time / 500) * 3), 28, ST.custom, sin(current_time / 1430) * 2.5, current_time / 1000, { hd: true }); cv_restore();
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
	var yy = pag_abre("squad", X, Y, W, H), L = [{ i: -1, b: { name: PF.name, race: ST.custom.race, role: ST.custom.role }, name: "", tit: string(PF.name), desc: "ANFITRIÓN" }], n = array_length(ST.squadBots);
	pag_boton(X + W - 250, yy + 40, 100, 35, "COPIAR", "lab:copy"); pag_boton(X + W - 142, yy + 40, 142, 35, "+ ALIADO IA", "lab:addbot", "oro", n < 3);
	yy += pag_cab(X, yy, W - 262, "ESCUADRÓN", tr("SALA:") + " " + ST.hostCode);
	for (var i = 0; i < n; i++) array_push(L, { i: i, b: ST.squadBots[i], name: "", tit: ST.squadBots[i].name, desc: "ALIADO IA" });
	yy = pag_rejilla(L, X, yy, W, Y, Y + H, function(C, W) { return pag_alto(C, W) + 139; }, function(C, X, Y, W, H) {
		var b = C.b, R = global.ROLES[$ b.role] ?? global.ROLES.scout, y1 = Y + H - 132, k = string(C.i), yo = C.i < 0;
		pag_marco(X, Y, W, H, 155, "#6a5a86", "#342351", yo ? "#7dffc4" : "#140a24");
		ui_clip_begin(X + 3, Y + 3, W - 6, 155); gal_celula(X + W / 2, Y + 80, 30, look_copy(lookOf(b.race)), false); ui_clip_end();
		pag_rotulos(C, X, Y); role_icon_draw(b.role, X + W - 36, Y + 168, 22);
		pag_boton(X + 14, y1, W - 28, 35, tr("ROL:") + " " + tr(R.name), yo ? "lab:tab:play" : "lab:botrole:" + k); pag_boton(X + 14, y1 + 41.5, W - 28, 35, global.RACES[$ b.race].name, yo ? "lab:tab:races" : "lab:botrace:" + k);
		if (yo) pag_boton(X + 14, y1 + 83, W - 28, 35, "JUGAR", "lob:play", "oro"); else pag_boton(X + 14, y1 + 83, W - 28, 35, "QUITAR", "lab:botdel:" + k);
	});
	pag_cierra("squad", X, Y, W, H, yy - 12);
}

// =====================================================================================
// MISIONES
// =====================================================================================
/// Tarjeta de un premio: { tit, desc, v, m, pr (premio), hecho, a (acción), arte(cx, cy) }
function premio_carta(C, X, Y, W, H) {
	var ok = C.v >= C.m, w = W - 28, yb = Y + H - 73;
	pag_marco(X, Y, W, H, 125, ok && !C.hecho ? "#a58a4a" : "#6a5a86", ok && !C.hecho ? "#5a4438" : "#342351", ok && !C.hecho ? "#f5d677" : "#140a24");
	ui_clip_begin(X + 3, Y + 3, W - 6, 125); C.arte(X + W / 2, Y + 65); ui_clip_end();
	pag_rotulos(C, X, Y, 125);
	cr_rrect(X + 14, yb, w, 8, 2, "#33204f"); var f = round(w * clamp(C.v / C.m, 0, 1));
	if (f > 0) for (var q = 0; q < f; q += 8) fill_r(X + 14 + q, yb, min(8, f - q), 8, mixHex("#7a4fd0", "#ffd45e", q / w));
	if (C.hecho) pag_boton(X + 14, yb + 18, w, 40, "COMPLETADA", "gal:nada", "oro", false);
	else if (ok) pag_boton(X + 14, yb + 18, w, 40, "RECLAMAR", C.a, "oro", true, 13);
	else {
		var t = string(floor(C.v)) + " / " + string(C.m); cv_font("silk", 9); var tw = cv_measure_text(t) + 14;
		cr_rrect(X + 14, yb + 18, tw, 19, 4, "#4a346f"); cr_rrect(X + 15, yb + 19, tw - 2, 17, 3, "#20113b"); cr_crudo(t, X + 14 + tw / 2, yb + 27, "#9edbd1", 9, "center", "middle", "silk");
		cr_crudo(C.pr, X + 14, yb + 50, "#e6c779", 11, "left", "middle", "silkb", w);
	}
}
function lab_tab_quests(X, Y, W, H) {
	refreshDailyQuests();
	var yy = pag_abre("quests", X, Y, W, H) + 10, top = Y, bot = Y + H, L = [], i, alto = function(C, W) { return pag_alto(C, W, 125) + 83; };
	ui_mark("misiones", X, Y, W, H);
	static moneda = function(cx, cy) { lab_spr("spr_cur_dna", cx - 28, cy - 28 + sin(current_time / 500) * 3, 56, lab_cur_frame()); };
	static paleta = function(cx, cy) { lab_spr("spr_ico_palette", cx - 32, cy - 32, 64); };
	yy += pag_cab(X, yy, W, "RECOMPENSAS", "Premios por jugar, completar objetivos y participar en actividades.");
	yy += pag_seccion(X, yy, W, "MISIONES DIARIAS");
	for (i = 0; i < array_length(PF.quests); i++) { var q = PF.quests[i]; array_push(L, { tit: q.title, desc: "Misión de hoy. También ganas un cofre.", v: min(q.progress, q.target), m: q.target, pr: "+" + string(q.reward) + " ADN", hecho: q.claimed, a: "lab:qclaim:" + string(i), arte: moneda }); }
	yy = pag_rejilla(L, X, yy, W, top, bot, alto, premio_carta) + 8;
	var role = ST.custom.role, df = global.ROLE_QUESTS[$ role], rq = PF.roleQuests[$ role], fr = " " + tr("fragmentos");
	if (df != undefined && rq != undefined) {
		var ar = function(cx, cy) { role_icon_draw(ST.custom.role, cx - 32, cy - 32, 64); }, XD = global.ROLE_QUEST_EXTRA[$ role] ?? [];
		yy += pag_seccion(X, yy, W, "MISIONES DE ROL", global.ROLES[$ role].name);
		L = [{ tit: df.title, desc: df.detail, v: min(rq.progress, df.target), m: df.target, pr: "+3" + fr, hecho: rq.claimed, a: "lab:rqclaim", arte: ar }];
		for (i = 0; i < array_length(XD); i++) { var xd = XD[i], xq = sget(sget(rq, "extra", {}), xd.id, { progress: 0, claimed: false }); array_push(L, { tit: xd.title, desc: xd.detail, v: min(xq.progress, xd.target), m: xd.target, pr: "+" + string(xd.shards) + fr, hecho: xq.claimed, a: "lab:rxclaim:" + xd.id, arte: ar }); }
		yy = pag_rejilla(L, X, yy, W, top, bot, alto, premio_carta) + 8;
	}
	yy += pag_seccion(X, yy, W, "LOGROS PERMANENTES");
	var A = global.PERMANENT_ACHIEVEMENTS; L = [];
	for (i = 0; i < array_length(A); i++) {
		var ac = A[i], arc = sget(ac, "race", "");
		if (arc != "" && arr_includes(PF.unlockedRaces, arc)) continue;   // el logro que da un personaje se oculta al tenerlo
		array_push(L, { tit: ac.title, desc: ac.description, v: min(PF.achievements.progress[$ ac.key] ?? 0, ac.target), m: ac.target, pr: arc != "" ? tr("desbloquea") + " " + global.RACES[$ arc].name : "+" + string(ac.shards) + fr, hecho: arr_includes(PF.achievements.claimed, ac.id), a: "lab:achclaim:" + ac.id,
			arte: arc == "" ? paleta : method({ r: arc }, function(cx, cy) { gal_celula(cx, cy, 28, look_copy(lookOf(r)), false); }) });
	}
	yy = pag_rejilla(L, X, yy, W, top, bot, alto, premio_carta);
	pag_cierra("quests", X, Y, W, H, yy - 12);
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
	var D = Mo.data, bw = min(D[$ "w"] ?? 560, vw - 40), title = D[$ "title"] ?? "";
	if (Mo.kind == "more") { title = "MÁS"; bw = min(380, vw - 40); }
	var bh = lab_modal_body(Mo, 0, 0, bw - 36, true);
	var bx = round(vw / 2 - bw / 2), by = round(max(14, vh / 2 - (bh + 64) / 2));
	ui_btn(bx, by, bw, bh + 64, "mod:none");
	cr_rrect(bx, by, bw, bh + 64, 10, D[$ "rc"] ?? "#c9a95f"); cr_rrect(bx + 1, by + 1, bw - 2, bh + 62, 9, "#22123f");
	cr_plain(title, bx + 18, by + 29, "#e8edf2", 18, "left", "middle", "silkb", bw - 80);
	pag_boton(bx + bw - 52, by + 14, 34, 34, "", "mod:close"); for (var k = 0; k < 4; k++) { fill_r(bx + bw - 39 + k * 2, by + 27 + k * 2, 2, 2, "#e8edf2"); fill_r(bx + bw - 33 - k * 2, by + 27 + k * 2, 2, 2, "#e8edf2"); }
	lab_modal_body(Mo, bx + 18, by + 54, bw - 36, false);
}
/// Dibuja (o mide, si measure) el cuerpo de la ventana; devuelve la altura.
function lab_modal_body(Mo, X, Y, W, measure) {
	var yy = Y;
	switch (Mo.kind) {
		case "more":
			if (!measure) {
				pag_boton(X, yy, W, 40, "MANUAL DE CAMPO", "lab:guide", "gris", true, 12);
				var nq = lab_ready_quests();
				pag_boton(X, yy + 50, W, 40, "PREMIOS" + (nq > 0 ? " (" + string(nq) + ")" : ""), "lab:tab:quests", "gris", true, 12);
				var ab = sget(global.lab, "idiomas", false);
				pag_boton(X, yy + 100, W, 40, "IDIOMA", "lab:idiomas", "gris", true, 12);
				cr_plain(ab ? "▲" : "▼", X + W - 16, yy + 120, "#ffffff", 10, "right", "middle", "crs");
				if (ab) { global.fb_lista = true; global.tr_off++;
					for (var li = 0; li < array_length(global.LANGS); li++) { var LG = global.LANGS[li];
						px_button(X + (li mod 3) * (W + 6) / 3, yy + 150 + (li div 3) * 36, (W - 12) / 3, 30, LG[1], LG[0] == global.lang ? "#7dffc4" : "#321b55", LG[0] == global.lang ? "#08110c" : "#f9f7fd", "lab:idioma:" + LG[0], true, 8); }
					global.fb_lista = false; global.tr_off--; }
				if (!ab) pag_boton(X, yy + 150, W, 40, "CRÉDITOS", "lab:creditos", "gris", true, 12);   // con la lista de idiomas abierta no cabe en móvil
				pag_boton(X, yy + (ab ? 338 : 204), W, 30, "CERRAR", "mod:close");
			}
			return sget(global.lab, "idiomas", false) ? 374 : 240;
		case "creditos":
			if (!measure) {
				for (var ci = 0; ci < array_length(global.CREDITOS); ci++) { var CR = global.CREDITOS[ci];
					cr_box(X, yy, W, 72, "#24113f");
					cr_para(CR[0], X + 14, yy + 12, "#8cd9f8", 11, W - 28, "lilita", 13);
					cr_crudo(CR[1], X + 14, yy + 53, "#ffffff", 16, "left", "middle", "lilita", W - 28); yy += 80; }
				pag_boton(X, yy + 4, W, 40, "POLÍTICA DE PRIVACIDAD", "lab:privacidad", "gris", true, 12);
				pag_boton(X, yy + 54, W, 30, "CERRAR", "mod:close");
			}
			return array_length(global.CREDITOS) * 80 + 90;
		case "nivel":
			if (!measure) {
				yy += lab_level_panel(X, yy, W) + 8;
				var fal = lab_level_falta(ST.custom.race), av = Mo.data[$ "msg"] ?? "";
				if (av != "") cr_plain(av, X + W / 2, yy + 8, "#7dffc4", 11, "center", "middle", "lilita", W);
				else if (fal != "") cr_crudo(tr("FALTAN") + " " + fal, X + W / 2, yy + 8, "#ff8795", 11, "center", "middle", "lilita", W);
				pag_boton(X, yy + 22, W, 30, "CERRAR", "mod:close");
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
