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
global.lab = { tab: "play", editorCat: "palette", diffOpen: false, editName: false, modal: undefined, hoverInfo: "", lastTab: "" };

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
	var lr = sget(PF, "lookRace", "");
	applyLook((lr != "" && global.RACES[$ lr] != undefined && arr_includes(PF.unlockedRaces, lr)) ? lr : (arr_includes(PF.unlockedRaces, ST.custom.race) ? ST.custom.race : PF.unlockedRaces[0]));
	ST.inspectRace = ST.custom.race;
}
/// Vista previa pequeña de una célula (renderMiniCellPreview del original), con estela opcional.
function lab_mini_cell(cx, cy, box, look, withTrail = false) {
	var k = box / 72;
	var tr = arr_find_by(global.TRAILS_CATALOG, "id", look.trail);
	if (withTrail && tr != undefined && tr.id != "none") {
		var Q = [[10, 58, 15], [13, 38, 10], [27, 63, 10]];
		for (var i = 0; i < 3; i++) drawTrailShape(tr.id, cx - box / 2 + Q[i][0] * k, cy - box / 2 + Q[i][1] * k, Q[i][2] * k, tr.color);
		drawPolishedPixelCell(cx + 9 * k, cy - 6 * k, 16 * k, look, 0.35, 0);
	} else drawPolishedPixelCell(cx, cy, 22 * k, look, 0.35, 0);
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
	// fondo del laboratorio: #0f0620 con resplandor violeta y rombos diagonales
	fill_r(0, 0, vw, vh, "#0f0620");
	var g = cv_radial(vw / 2, vh * 0.42, 10, vw / 2, vh * 0.42, max(vw, vh) * 0.7).add(0, "rgba(106,47,214,0.42)").add(1, "rgba(106,47,214,0)");
	cv_fill_style(g); cv_fill_rect(0, 0, vw, vh);
	var W = min(vw - 24, 1180), X = round((vw - W) / 2);
	var topY = 11, topH = 53, bodyY = 72, bodyH = vh - 8 - bodyY;
	// cuerpo
	cr_rrect(X, bodyY, W, bodyH, 6, CR_OL);
	cr_rrect(X + 3, bodyY + 3, W - 6, bodyH - 6, 4, "#3a1a6b", "#2a1250");
	var g2 = cv_radial(X + W * 0.55, bodyY + bodyH * 0.35, 10, X + W * 0.55, bodyY + bodyH * 0.35, W * 0.6).add(0, "rgba(140,80,230,0.35)").add(1, "rgba(140,80,230,0)");
	cv_fill_style(g2); cv_fill_rect(X + 3, bodyY + 3, W - 6, bodyH - 6);
	ui_clip_begin(X + 3, bodyY + 3, W - 6, bodyH - 6);
	cv_stroke_style("rgba(255,255,255,0.035)"); cv_line_width(2); cv_begin();
	for (var d = -bodyH; d < W; d += 54) { cv_move(X + d, bodyY); cv_line(X + d + bodyH, bodyY + bodyH); cv_move(X + d + bodyH, bodyY); cv_line(X + d, bodyY + bodyH); }
	cv_stroke();
	ui_clip_end();
	lab_topbar(X, topY, W, topH);
	lab_nav(X + 3, bodyY + 3, 92, bodyH - 6);
	var cx = X + 108, cy = bodyY + 9, cw = W - 108 - 12, ch = bodyH - 18;
	if (L.tab != L.lastTab) { L.lastTab = L.tab; L.diffOpen = false; }
	var HB = global.LAB_HUBS[lab_hub_de(L.tab)];
	if (array_length(HB.tabs) > 1) { hub_tabs(cx, cy, cw, 36, HB.tabs, L.tab); cy += 46; ch -= 46; }
	switch (L.tab) {
		case "races": lab_tab_races(cx, cy, cw, ch); break;
		case "coll": lab_tab_coll(cx, cy, cw, ch); break;
		case "craft": lab_tab_craft(cx, cy, cw, ch); break;
		case "deco": lab_tab_deco(cx, cy, cw, ch); break;
		case "pets": lab_tab_pets(cx, cy, cw, ch); break;
		case "shop": case "bank": shop_draw(cx, cy, cw, ch, L.tab == "bank"); break;
		case "locker": lab_tab_locker(cx, cy, cw, ch); break;
		case "char": lab_tab_char(cx, cy, cw, ch); break;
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

function lab_topbar(X, Y, W, H) {
	cr_rrect(X, Y, W, H, 6, CR_OL);
	cr_rrect(X + 3, Y + 3, W - 6, H - 6, 4, "#4b2394", "#2a1250");
	cv_alpha(0.12); cr_rrect(X + 3, Y + 3, W - 6, round((H - 6) * 0.45), 4, "#ffffff"); cv_alpha(1);
	// avatar con la célula del jugador
	var ax = X + 8, ay = Y + 5;
	ui_mark("perfil", ax, ay, 162, 43);
	cr_rrect(ax, ay, 43, 43, 8, CR_OL);
	cr_rrect(ax + 3, ay + 3, 37, 37, 6, "#7dffc4", "#2fd196");
	cr_rrect(ax + 5, ay + 5, 33, 33, 5, "#ffd6e6", "#ff9ac4");
	ui_clip_begin(ax + 5, ay + 5, 33, 33);
	drawPolishedPixelCell(ax + 21.5, ay + 26, 17, ST.custom, 0.35, 0);
	ui_clip_end();
	// nivel + XP
	var lx = ax + 50;
	cr_rrect(lx, Y + 15, 46, 22, 7, CR_OL); cr_rrect(lx + 2, Y + 17, 42, 18, 6, "#8d5cf0", "#5a2bc0");
	cr_text("NV. " + string(PF.level), lx + 23, Y + 26, "#ffffff", 11, "center", "middle");
	cr_bar(lx + 52, Y + 21, 58, 10, PF.xp / max(1, PF.level * 150), "#7dffc4");
	// píldoras de moneda
	var px0 = X + 230, pr = X + W - 250, gap = 8, pw = floor((pr - px0 - gap) / 2);
	lab_pill(px0, Y + 5, pw, 42, "spr_cur_dna", PF.dna);
	ui_mark("p_dna", px0, Y + 5, pw, 42); ui_mark("p_gem", px0 + pw + gap, Y + 5, pw, 42);
	lab_pill(px0 + pw + gap, Y + 5, pw, 42, "spr_cur_gem", PF.gems);
	// hábitat, sonido y recorrido
	var bx = X + W - 244;
	cr_btn(bx, Y + 4, 40, 38, "", "pink", "lab:habitat", 10);
	lab_spr("spr_cur_habitat", bx + 6, Y + 8, 28, lab_cur_frame()); ui_mark("p_hab", bx, Y + 4, 40, 42);
	cr_btn(bx + 48, Y + 7, 34, 32, "", "violet", "hud:mute", 10);
	lab_speaker(bx + 65, Y + 23, global.audio_cfg.muted);
	if (!ayuda_vista("lab")) cr_rrect(bx + 86, Y + 3, 42, 40, 10, cv_rgba(125, 255, 196, 0.25 + 0.25 * sin(current_time / 160)));
	cr_btn(bx + 90, Y + 7, 34, 32, "?", "mint", "lab:tour", 14);
	reset_btn_draw(bx + 132, Y + 7, 106, 34);
}
function lab_pill(xx, yy, w, h, spr, val) {
	cr_rrect(xx, yy, w, h, 14, CR_OL);
	cr_rrect(xx + 2, yy + 2, w - 4, h - 4, 12, "#2c1556", "#1a0b2e");
	cr_rstroke(xx + 2, yy + 2, w - 4, h - 4, 12, "rgba(180,108,255,0.35)", 2);
	var s = string(val);
	cv_font("lilita", 14); var tw = cv_measure_text(s);
	var ix = round(xx + w / 2 - (30 + 6 + tw) / 2);
	lab_spr(spr, ix, yy + 6, 30, lab_cur_frame());
	cr_text(s, ix + 36, yy + h / 2, "#ffffff", 14, "left", "middle");
}
function lab_speaker(cx, cy, muted) {
	fill_r(cx - 7, cy - 3, 4, 6, "#ffffff");
	cv_fill_style("#ffffff"); cv_begin(); cv_move(cx - 3, cy - 3); cv_line(cx + 2, cy - 7); cv_line(cx + 2, cy + 7); cv_line(cx - 3, cy + 3); cv_close(); cv_fill();
	if (muted) { cv_stroke_style("#ff576d"); cv_line_width(2); cv_begin(); cv_move(cx + 4, cy - 4); cv_line(cx + 9, cy + 4); cv_move(cx + 9, cy - 4); cv_line(cx + 4, cy + 4); cv_stroke(); }
	else { fill_r(cx + 4, cy - 2, 2, 4, "#ffffff"); fill_r(cx + 7, cy - 4, 2, 8, "#ffffff"); }
}
function lab_nav(X, Y, W, H) {
	fill_r(X, Y, W, H, "#241046");
	fill_r(X + W, Y, 5, H, "#4a2a8a");
	fill_r(X + W + 5, Y, 2, H, CR_OL);
	var n = array_length(global.LAB_HUBS), ih = H / n, act = lab_hub_de(global.lab.tab);
	for (var i = 0; i < n; i++) {
		var T = global.LAB_HUBS[i], iy = round(Y + i * ih), on = act == i;
		var hov = ui_btn(X, iy, W, ih, "lab:tab:" + T.tabs[0][0]);
		ui_mark("nav_" + T.id, X + 4, iy + 4, W - 8, ih - 8);
		if (on) {
			fill_r(X, iy, W, ceil(ih), "#4a2a8a");
			var gg = cv_linear(X, 0, X + W, 0).add(0, "rgba(125,255,196,0.30)").add(0.92, "rgba(125,255,196,0)");
			cv_fill_style(gg); cv_fill_rect(X, iy, W, ceil(ih));
			fill_r(X, iy, 4, ceil(ih), "#7dffc4");
		} else if (hov && !lab_modal_open()) fill_r(X, iy, W, ceil(ih), "rgba(255,255,255,0.05)");
		if (i > 0) fill_r(X + 6, iy, W - 12, 2, "rgba(10,4,22,0.55)");
		var sz = on ? 32 : 28;
		lab_spr(T.spr, X + W / 2 - sz / 2, iy + ih * 0.42 - sz / 2, sz);
		cr_plain(T.label, X + W / 2, iy + ih * 0.42 + sz / 2 + 5, on ? "#7dffc4" : "#efe6ff", 7, "center", "top", "crs");
		if (T.id == "shop" || T.id == "quests") { var nb = T.id == "shop" ? shop_badge_count() : lab_ready_quests(); if (nb > 0) { cr_rrect(X + W - 24, iy + 6, 16, 16, 3, "#ff576d"); cr_plain(string(nb), X + W - 16, iy + 14, "#ffffff", 8, "center", "middle", "crs"); } }
	}
}

// =====================================================================================
// JUGAR
// =====================================================================================
function lab_tab_play(X, Y, W, H) {
	var L = global.lab, T = current_time / 1000;
	var sw = round(W * 0.47), sh = clamp(H, 162, 460);
	ui_mark("escenario", X, Y, sw, sh);
	// escenario con la célula
	cr_rrect(X, Y, sw, sh, 10, CR_OL);
	cr_rrect(X + 3, Y + 3, sw - 6, sh - 6, 8, "#cfc4ee");
	cr_rrect(X + 6, Y + 6, sw - 12, sh - 12, 6, "#2b1559", "#1a0b2e");
	var ps = min(sw, sh) - 26, pxx = round(X + sw / 2 - ps / 2), pyy = round(Y + sh / 2 - ps / 2);
	lab_agua(X + 6, Y + 6, sw - 12, sh - 12, T);
	var M = ST.mouse, aim = point_direction(pxx + ps / 2, pyy + ps / 2, M.x, M.y);
	ui_btn(pxx, pyy, ps, ps, "lab:poke");
	drawPolishedPixelCell(pxx + ps / 2, pyy + ps / 2 + round(sin(T * 2) * 3) * 2, clamp(ps * .24, 40, 92), ST.custom, -degtorad(aim), T, { anim: ST.scopeAnim });
	cr_btn(X + sw - 46, Y + 10, 34, 32, "=", "violet", "lab:more", 14);
	var rq = lab_ready_quests();
	if (rq > 0) { cr_rrect(X + sw - 20, Y + 4, 16, 16, 8, "#ff576d"); cr_plain(string(rq), X + sw - 12, Y + 12, "#fff", 8, "center", "middle", "crs"); }
	// columna derecha
	var rx = X + round(W * 0.52), rw = X + W - rx;
	if (!global.IS_TOUCH) cr_plain("ENTER · JUGAR · M · SONIDO", rx + rw / 2, Y + 4, "#c5b4ec", 7, "center", "top", "crs");
	var R = global.RACES[$ ST.custom.race], RO = global.ROLES[$ ST.custom.role];
	var by = Y + 30;
	ui_mark("titulo", rx, by, rw, 40);
	cr_rrect(rx, by, rw, 40, 9, CR_OL);
	cr_rrect(rx + 3, by + 3, rw - 6, 34, 7, "#b98cff", "#7a3fe0");
	cv_alpha(0.3); cr_rrect(rx + 3, by + 3, rw - 6, 15, 7, "#ffffff"); cv_alpha(1);
	cr_text(R.name, rx + 12, by + 13, "#ffffff", 15, "left", "middle"); cr_plain(R.species, rx + 12, by + 27, "#efe6ff", 8, "left", "middle", "crs");
	cv_font("lilita", 13); var bw = cv_measure_text(RO.name) + 16;
	cr_rrect(rx + rw - bw - 10, by + 7, bw, 26, 8, CR_OL);
	cr_text(RO.name, rx + rw - bw / 2 - 10, by + 20, "#7dffc4", 13, "center", "middle");
	lab_level_strip(rx, Y + 74, rw);
	// JUGAR + JUGAR CON ALIADOS
	var jy = Y + 142, jw = round(rw * 0.66);
	cr_btn(rx, jy, jw, 56, "JUGAR", "mint", "lob:play", 22);
	var ax = rx + jw + 8, aw = rw - jw - 8;
	var ah = ui_btn(ax, jy, aw, 56, "lab:tab:squad");
	ui_mark("aliados", ax, jy, aw, 56);
	cr_rrect(ax, jy, aw, 56, 10, "#ff7ab8"); cr_rrect(ax + 3, jy + 3, aw - 6, 50, 8, ah ? "#4a1f5e" : "#3a1a6b");
	cr_plain("⚑ JUGAR CON ALIADOS", ax + aw / 2, jy + 28, "#ff9ac9", 7, "center", "middle", "crs", aw - 10);
	cr_btn(rx, Y + 104, rw, 34, "ESTADÍSTICAS Y HABILIDADES", "violet", "fic:abrir", 14);
	// dificultad
	var dy = Y + 202;
	cr_btn(rx, dy, rw, 34, "DIFICULTAD: " + global.DIFF_LABEL[$ ST.difficulty] + " ▾", "violet", "lab:diff", 13);
	// nombre
	var ny = Y + 240;
	ui_btn(rx, ny, rw, 34, "lab:name");
	cr_rrect(rx, ny, rw, 34, 8, CR_OL);
	cr_rrect(rx + 3, ny + 3, rw - 6, 28, 6, L.editName ? "#ffffff" : "#f4ecff");
	var nm = string(PF.name) + ((L.editName && (current_time div 400) mod 2 == 0) ? "|" : "");
	cr_plain(nm, rx + rw / 2, ny + 17, "#2a1250", 14, "center", "middle", "lilita");
	// tutorial
	if (!ayuda_vista("tutorial")) cr_rrect(rx - 4, Y + 280, rw + 8, 50, 12, cv_rgba(125, 255, 196, 0.25 + 0.25 * sin(current_time / 160)));   // brilla hasta hacerlo una vez
	cr_btn(rx, Y + 284, rw, 42, "> TUTORIAL DE PARTIDA", "mint", "lab:tutorial", 14);
	// desplegable de dificultad (por encima del resto)
	if (L.diffOpen) {
		var D = ["normal", "hard", "nightmare", "extinction"];
		var oy = dy + 38;
		var tip = ST.difficulty;
		cr_rrect(rx, oy, rw, 4 * 34 + 10, 8, CR_OL); cr_rrect(rx + 3, oy + 3, rw - 6, 4 * 34 + 4, 6, "#2b1559");
		for (var i = 0; i < 4; i++) {
			var on = ST.difficulty == D[i];
			if (point_in_rectangle(ST.mouse.x, ST.mouse.y, rx + 8, oy + 7 + i * 34, rx + rw - 8, oy + 35 + i * 34)) tip = D[i];
			cr_btn(rx + 8, oy + 7 + i * 34, rw - 16, 28, global.DIFF_LABEL[$ D[i]], on ? "gold" : "dark", "lob:diff:" + D[i], 12);
		}
		cr_rrect(rx, oy + 150, rw, 58, 8, CR_OL); cr_rrect(rx + 3, oy + 153, rw - 6, 52, 6, "#1d0e36");
		cr_para(global.DIFF_TEXT[$ tip], rx + 12, oy + 161, "#efe6ff", 8, rw - 24, "crs", 13);
	}
}
/// Agua del Abismo detrás de la célula: sedimento, destellos y burbujas
function lab_agua(X, Y, W, H, t) {
	ui_clip_begin(X, Y, W, H);
	cr_rrect(X, Y, W, H, 6, "#10233a", "#0b1220");
	var g = cv_radial(X + W / 2, Y + H * .45, 6, X + W / 2, Y + H * .45, max(W, H) * .6).add(0, "rgba(60,140,190,.45)").add(1, "rgba(10,20,40,0)"); cv_fill_style(g); cv_fill_rect(X, Y, W, H);
	var R = function(n) { return frac(abs(sin(n * 127.1) * 43758.5)); }, i, xx, yy;
	for (i = 0; i < 34; i++) { var d = i mod 10 < 7 ? 1 : (i mod 10 < 9 ? 2 : 3); xx = (R(i) * W + t * (5 + d * 5) + sin(t + i) * 5) mod W; yy = (R(i + 60) * H + 4 * d * t) mod H; cv_alpha((d == 1 ? .32 : (d == 2 ? .5 : .65)) * (.6 + .4 * sin(t * 1.5 + i))); fill_r(X + floor(xx / 2) * 2, Y + floor(yy / 2) * 2, d > 2 ? 4 : 2, d > 2 ? 4 : 2, "#bef0ff"); }
	for (i = 0; i < 7; i++) { xx = X + floor(((R(i + 7) * W + sin(t * .8 + i) * 16 + W) mod W) / 2) * 2; yy = Y + floor(((R(i + 31) * H - t * 9) mod H + H) mod H / 2) * 2; var c = i mod 2 ? "#ff8cc8" : "#5fffdc", al = .45 + .4 * sin(t * 2 + i * 2); cv_alpha(al * .35); fill_r(xx - 2, yy, 6, 2, c); fill_r(xx, yy - 2, 2, 6, c); cv_alpha(al); fill_r(xx, yy, 2, 2, c); }
	for (var k = 0; k < 2; k++) for (i = 0; i < 4; i++) { var p = frac(t * .22 + i / 4 + k * .4), rr = 4 + (i mod 3) * 3; cv_alpha(min(1, p * 6) * (1 - p) * .8); ring_stroke(X + W * (k ? .84 : .15) + sin(p * 12.5 + i) * 9, Y + H * .97 - p * H * .8, rr, "#aaebff", 2); }
	cv_alpha(1); ui_clip_end();
}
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

// =====================================================================================
// PERSONAJE (organismo + rol)
// =====================================================================================
function lab_tab_char(X, Y, W, H) {
	var R = global.RACES[$ ST.inspectRace], RO = global.ROLES[$ ST.custom.role];
	if (!arr_includes(PF.unlockedRaces, R.id)) { ST.inspectRace = ST.custom.race; R = global.RACES[$ ST.inspectRace]; }
	var sc = ui_scroll_get("char");
	ui_clip_begin(X - 4, Y - 4, W + 8, H + 8);
	var y0 = Y - sc;
	cr_band(X, y0, W - 10, 30, "PERSONAJE");
	// resumen
	var iy = y0 + 38;
	cr_box(X, iy, W - 10, 76, "#24113f");
	lab_dark_square(X + 10, iy + 10, 56);
	ui_clip_begin(X + 10, iy + 10, 56, 56);
	lab_mini_cell(X + 38, iy + 38, 56, lookOf(R.id));
	ui_clip_end();
	cr_text(R.name, X + 78, iy + 12, "#ffffff", 13);
	cv_font("crs", 8); var rbw = cv_measure_text(RO.name) + 14;
	cr_rrect(X + 78, iy + 32, rbw, 18, 3, "#0d0618"); cr_plain(RO.name, X + 85, iy + 41, RO.color, 8, "left", "middle", "crs");
	cr_plain("LO QUE ELIJAS AQUÍ SE VE EN JUGAR", X + 78, iy + 56, "#c5b4ec", 6, "left", "top", "crs");
	// tarjeta principal
	var nwe = array_length(PF.inventory.eggs);
	var ky = iy + 86, kw = W - 10, kh = 368;
	cr_box(X, ky, kw, kh, "#2b1559");
	cr_plain("ORGANISMO", X + 12, ky + 10, "#ff7ab8", 7, "left", "top", "crs");
	cr_plain("ELIGE LIBREMENTE · ★ AFINIDAD", X + kw - 12, ky + 10, "#c5b4ec", 6, "right", "top", "crs");
	var races = lab_owned_races();   // los bloqueados no se muestran
	for (var i = 0; i < array_length(races); i++) {
		var rid = races[i], rr = global.RACES[$ rid], own = arr_includes(PF.unlockedRaces, rid), sel = ST.inspectRace == rid;
		var aff = arr_includes(rr[$ "affinities"] ?? [], ST.custom.role);
		var tstep = min(76, (kw - 24) / array_length(races)), tx = X + 12 + i * tstep, ty = ky + 24;
		var hv = ui_btn(tx, ty, 68, 72, "lab:inspect:" + rid);
		cv_alpha(own ? 1 : 0.75);
		cr_rrect(tx, ty, 68, 72, 9, CR_OL);
		cr_rrect(tx + 3, ty + 3, 62, 66, 7, hv ? "#5a2ea8" : "#4a2a8a", "#2b1559");
		cv_alpha(1);
		ui_clip_begin(tx + 3, ty + 3, 62, 50);
		lab_mini_cell(tx + 34, ty + 30, 50, lookOf(rid));
		ui_clip_end();
		cr_text(rr.name, tx + 34, ty + 62, sel ? "#ffffff" : global.RACE_PALETTES[$ rid].main, 10, "center", "middle");
		if (aff) cr_text("★", tx + 58, ty + 12, "#ffd45e", 11, "center", "middle");
		if (sel) cr_rstroke(tx - 1, ty - 1, 70, 74, 10, "#7dffc4", 4);
	}
	// roles
	var ry = ky + 112;
	cr_plain("ROL", X + 12, ry, "#ff7ab8", 7, "left", "top", "crs");
	cr_plain("CAMBIA TUS ESTADÍSTICAS", X + kw - 12, ry, "#c5b4ec", 6, "right", "top", "crs");
	var roles = ["scout", "harvester", "hunter", "engineer"], chw = floor((kw - 24 - 30) / 4);
	for (var k = 0; k < 4; k++) {
		var ro = global.ROLES[$ roles[k]], on = ST.custom.role == roles[k];
		var cxk = X + 12 + k * (chw + 10), cyk = ry + 14;
		var hv2 = ui_btn(cxk, cyk, chw, 46, "lob:role:" + roles[k]);
		cr_rrect(cxk, cyk, chw, 46, 9, CR_OL);
		cr_rrect(cxk + 3, cyk + 3, chw - 6, 40, 7, hv2 ? "#5a2ea8" : "#4a2a8a", "#2b1559");
		role_icon_draw(roles[k], cxk + chw / 2 - 10, cyk + 4, 20);
		cr_text(ro.tag, cxk + chw / 2, cyk + 34, on ? ro.color : "#ffffff", 13, "center", "middle");
		if (on) cr_rstroke(cxk - 1, cyk - 1, chw + 2, 48, 10, "#7dffc4", 4);
	}
	// efecto del rol en barras
	var by = ry + 72;
	cr_plain("CON ROL", X + 12, by, "#c5b4ec", 6, "left", "top", "crs");
	cv_font("lilita", 8); cr_plain(RO.name, X + 16 + cv_measure_text("CON ROL"), by, RO.color, 6, "left", "top", "crs");
	cr_btn(X + kw - 76, by - 6, 62, 18, "NÚMEROS >", "dark", "lab:rolestats", 6, true, "crs", false);
	ui_mark("c_ventaja", X + 8, by + 12, kw - 16, 20, "char"); ui_mark("c_barras", X + 8, by + 32, kw - 16, 98, "char"); ui_mark("c_hab", X + 12, ky + kh - 28, kw - 24, 22, "char");
	cr_plain(RO.shortPerk, X + 12, by + 18, "#efe6ff", 9, "left", "top", "crs", kw - 24);
	lab_role_bars(X + 12, by + 38, kw - 24, R, RO);
	// habilidad
	fill_r(X + 12, ky + kh - 30, kw - 24, 1, "rgba(180,108,255,0.3)");
	cr_plain("[ESP] " + R.skillName + " · " + R.shortSkill, X + kw / 2, ky + kh - 18, "#ff7ab8", 7, "center", "middle", "crs");
	// botón inferior
	var fy = ky + kh + 10;
	fy += lab_level_panel(X, fy, kw) + 10;
	if (nwe > 0) { cr_btn(X, fy, kw, 34, "INCUBAR HUEVO SALVAJE (" + string(nwe) + ")", "gold", "lab:eggs", 12); fy += 46; }
	cr_btn(X, fy, kw, 38, "> LISTO, IR A JUGAR", "mint", "lab:tab:play", 11, true, "crs", true);
	var contentH = fy + 48 - y0;
	ui_clip_end();
	ui_scroll_update("char", X, Y, W, H, contentH);
}
/// Nivel del personaje en la pestaña JUGAR: cinco casillas y lo que cuesta el siguiente; abre la ventana para subirlo
function lab_level_strip(X, Y, W) {
	var rid = ST.custom.race, lv = raceLevel(rid), nx = lv < global.RACE_LV_MAX ? lv + 1 : 0, listo = false, s = "MÁXIMO", h = ui_btn(X, Y, W, 26, "lab:nivel");
	if (nx > 0) {
		var cost = global.RACE_LV_COST[$ string(nx)], need = global.RACE_LV_CARDS[$ string(nx)];
		listo = PF.dna >= cost && raceCardsOf(rid) >= need;
		s = tr("SUBIR") + " · " + string(cost) + " " + tr("ADN") + (need > 0 ? " · " + string(raceCardsOf(rid)) + "/" + string(need) + " " + tr("CARTAS") : "");
	}
	cr_rrect(X, Y, W, 26, 6, CR_OL); cr_rrect(X + 2, Y + 2, W - 4, 22, 5, h ? "#2c1650" : "#1c0f33");
	for (var i = 0; i < 5; i++) fill_r(X + 10 + i * 12, Y + 8, 10, 10, i < lv ? "#ffd45e" : "#3a2866");
	cr_crudo(tr("NIVEL") + " " + string(lv), X + 76, Y + 13, "#ffffff", 12, "left", "middle", "lilita", 70);
	var bx = X + 150, bw = W - 154;
	cr_rrect(bx, Y + 4, bw, 18, 4, nx > 0 ? "#ffd45e" : "#4b3a8a"); if (!listo) cr_rrect(bx + 1, Y + 5, bw - 2, 16, 3, "#1c0f33");
	cr_crudo(nx > 0 ? s : tr(s), bx + bw / 2, Y + 13, listo ? "#231a05" : "#ffd45e", 11, "center", "middle", "lilita", bw - 8);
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
function lab_owned_races() { var K = lab_race_all(), out = []; for (var i = 0; i < array_length(K); i++) if (arr_includes(PF.unlockedRaces, K[i])) array_push(out, K[i]); return out; }

/// Barras de fuerza (rbModel/rbUpdate): 7 casillas; las 2 últimas, punteadas, solo se alcanzan con bonos de rol.
function lab_role_bars(X, Y, W, race, role) {
	var capMax = 0, rn = struct_get_names(global.RACES);
	for (var i = 0; i < array_length(rn); i++) capMax = max(capMax, global.RACES[$ rn[i]].baseCap);
	var rows = [
		["VEL", race.stats.spd, role.speedMult], ["VID", race.stats.hp, 1],
		["ATQ", race.stats.dmg, role.dmgMult / (role[$ "fireMult"] ?? 1)],
		["CARGA", race.baseCap / capMax * 4, role.cargoMult], ["VISIÓN", 3, role.visionMult]
	];
	var SL = global.RB_SLOTS, lw = 46, aw = 18, gap = 3;
	var cw = (W - lw - aw - gap * (SL - 1)) / SL;
	for (var r = 0; r < 5; r++) {
		var nm = rows[r][0], base = rows[r][1], mult = rows[r][2];
		var fin = min(SL, base * mult), lo = min(base, fin), delta = fin - base, same = abs(delta) < 0.005;
		var yy = Y + r * 15;
		cr_plain(nm, X, yy + 4, same ? "#8d76b8" : "#efe6ff", 6, "left", "middle", "crs");
		for (var c = 0; c < SL; c++) {
			var cx = X + lw + c * (cw + gap);
			fill_r(cx, yy, cw, 9, CR_OL);
			fill_r(cx + 1, yy + 1, cw - 2, 7, c >= 5 ? "#160a2a" : "#2b1559");
			if (c >= 5) { cv_stroke_style("rgba(207,196,238,0.25)"); cv_line_width(1); cv_line_dash([3, 3]); cv_begin(); cv_rect(cx + 1.5, yy + 1.5, cw - 3, 6); cv_stroke(); cv_line_dash([]); }
			var b0 = clamp(lo - c, 0, 1);
			if (b0 > 0) fill_r(cx + 1, yy + 1, (cw - 2) * b0, 7, global.RB_BASE);
			if (delta > 0) { var g0 = clamp(base - c, 0, 1), g1 = clamp(fin - c, 0, 1); if (g1 > g0) fill_r(cx + 1 + (cw - 2) * g0, yy + 1, (cw - 2) * (g1 - g0), 7, "#3ee08a"); }
			if (delta < 0) { var l0 = clamp(fin - c, 0, 1), l1 = clamp(base - c, 0, 1); if (l1 > l0) fill_r(cx + 1 + (cw - 2) * l0, yy + 1, (cw - 2) * (l1 - l0), 7, "#ff576d"); }
		}
		cr_plain(same ? "=" : (delta > 0 ? "▲" : "▼"), X + W - aw / 2, yy + 4, same ? "#8d76b8" : (delta > 0 ? "#3ee08a" : "#ff576d"), 8, "center", "middle", "crs");
	}
	var ly = Y + 5 * 15 + 8;
	fill_r(X, ly, 10, 6, "#3ee08a"); cr_plain("sube", X + 14, ly + 3, "#c5b4ec", 6, "left", "middle", "crs");
	fill_r(X + 50, ly, 10, 6, "#ff576d"); cr_plain("baja", X + 64, ly + 3, "#c5b4ec", 6, "left", "middle", "crs");
	cv_stroke_style("rgba(207,196,238,0.45)"); cv_line_width(1); cv_line_dash([2, 2]); cv_begin(); cv_rect(X + 100.5, ly + 0.5, 10, 6); cv_stroke(); cv_line_dash([]);
	cr_plain("solo con rol", X + 116, ly + 3, "#c5b4ec", 6, "left", "middle", "crs");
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
function lab_modal(kind, data = {}) { global.lab.modal = { kind: kind, data: data }; global.lab.diffOpen = false; sfx_play("menuOpen"); }
function lab_modal_close() { global.lab.modal = undefined; sfx_play("menuClose"); }
function lab_modal_draw(vw, vh) {
	var Mo = global.lab.modal;
	if (Mo == undefined) return;
	if (Mo.kind == "ficha") { ficha_draw(vw, vh); return; }
	cv_alpha(0.72); fill_r(0, 0, vw, vh, "#07030f"); cv_alpha(1);
	ui_btn(0, 0, vw, vh, "mod:bg");
	var D = Mo.data, bw = min(D[$ "w"] ?? 560, vw - 40), rc = D[$ "rc"] ?? "#b46cff", title = D[$ "title"] ?? "";
	if (Mo.kind == "more") { title = "MÁS"; bw = min(380, vw - 40); }
	if (Mo.kind == "rolestats") title = "ESTADÍSTICAS DEL ROL";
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
		case "rolestats":
			if (!measure) {
				var R = global.RACES[$ ST.inspectRace], RO = global.ROLES[$ ST.custom.role];
				var fm = RO[$ "fireMult"] ?? 1;
				var sy = raceSynergy(R.id, RO.id);
				var bS = R.baseSpeed, fS = bS * RO.speedMult * syn_get(sy, "spd"), bD = round(R.bulletDmg * raceLvMult(R.id, "dmg")), fD = round(bD * RO.dmgMult * syn_get(sy, "dmg"));
				var bH = round(R.baseHp * raceLvMult(R.id, "hp")), fH = round(bH * syn_get(sy, "hp"));
				var bI = R.fireRate, fI = bI * fm * syn_get(sy, "rate"), bDps = bD / bI, fDps = fD / fI, bC = round(R.baseCap * raceLvMult(R.id, "cargo")), fC = round(bC * RO.cargoMult * syn_get(sy, "cargo")), bV = 330, fV = round(330 * RO.visionMult * syn_get(sy, "vis"));
				var iv = (bI / fI - 1) * 100;
				var rows = [
					["VELOCIDAD", string(round(bS)), string(round(fS)), lab_pct(bS, fS)], ["VIDA MÁX.", string(bH), string(fH), lab_pct(bH, fH)],
					["DAÑO / TIRO", string(bD), string(fD), lab_pct(bD, fD)], ["DAÑO / SEG.", fmt1(bDps), fmt1(fDps), lab_pct(bDps, fDps)],
					["CADENCIA", fmt2(bI) + " s/tiro", fmt2(fI) + " s/tiro", (iv > 0 ? "+" : "") + string(round(iv)) + "% rápido"],
					["CAPACIDAD", string(bC), string(fC), lab_pct(bC, fC)], ["VISIÓN", string(bV), string(fV), lab_pct(bV, fV)]
				];
				var TR = global.RACE_TRAITS[$ R.id] ?? { pros: [], cons: [] }, syt = raceSynergyText(R.id, RO.id);
				var S3 = [["FORTALEZAS", "#4ddb8f", string_join_ext(" · ", TR.pros)], ["DEFECTOS", "#ff8795", string_join_ext(" · ", TR.cons)], ["SINERGIA " + RO.tag, RO.color, syt != "" ? "★ " + syt : (arr_includes(R.affinities, RO.id) ? "★ afín" : "sin sinergia especial (sin castigo)")]];
				cr_box(X, yy, W, 92, "#24113f");
				for (var q3 = 0; q3 < 3; q3++) { cr_plain(S3[q3][0], X + 12, yy + 10 + q3 * 26, S3[q3][1], 7, "left", "top", "crs"); cr_para(S3[q3][2], X + 118, yy + 10 + q3 * 26, "#efe6ff", 7, W - 130, "crs", 11); }
				yy += 100;
				cr_box(X, yy, W, 58, "#24113f");
				cr_plain("EFECTO DEL ROL · " + RO.name, X + 12, yy + 14, RO.color, 8, "left", "middle", "crs");
				cr_plain("Base → con rol", X + W - 12, yy + 14, "#c5b4ec", 7, "right", "middle", "crs");
				cr_plain("Daño " + string(bD) + " → " + string(fD) + " (" + lab_pct(bD, fD) + ")", X + 12, yy + 32, "#ffffff", 11, "left", "middle", "lilita");
				cr_plain("Daño/seg. " + fmt1(bDps) + " → " + fmt1(fDps), X + 12, yy + 47, "#c5b4ec", 7, "left", "middle", "crs");
				var ty = yy + 70;
				cr_plain("ESTADÍSTICA", X, ty, "#8cd9f8", 7, "left", "middle", "crs"); cr_plain("BASE → CON ROL", X + W * 0.42, ty, "#8cd9f8", 7, "left", "middle", "crs");
				for (var i = 0; i < array_length(rows); i++) {
					var r = rows[i], ly = ty + 18 + i * 18;
					ui_mark("rs_" + string(i), X - 2, ly - 8, W + 4, 16);
					var up = string_char_at(r[3], 1) == "+" && string_copy(r[3], 1, 3) != "+0%", dn = string_char_at(r[3], 1) == "-";
					cr_plain(r[0], X, ly, "#efe6ff", 8, "left", "middle", "crs");
					cr_plain(r[1] + " → " + r[2], X + W * 0.42, ly, "#ffffff", 8, "left", "middle", "crs");
					cr_plain(r[3], X + W, ly, up ? "#3ee08a" : (dn ? "#ff576d" : "#c5b4ec"), 8, "right", "middle", "crs");
				}
				cr_para("Base = valor propio de la raza. Con rol = valor efectivo al elegir ese rol. La vida no cambia por rol. ★ indica afinidad: ese personaje tiene una sinergia con el rol (bonus pequeño, mostrado arriba). Los roles no afines no tienen castigo.", X, ty + 18 + 7 * 18 + 4, "#a586d3", 7, W, "crs", 12);
				cr_btn(X, yy + 304, W, 30, "CERRAR", "dark", "mod:close", 10, true, "crs");
			}
			return 415;
		case "guide": return guide_body(X, Y, W, measure);
		default:
			return shop_modal_body(Mo, X, Y, W, measure);
	}
}
function lab_pct(a, b) { var n = a != 0 ? (b / a - 1) * 100 : 0; return (n > 0 ? "+" : "") + string(round(n)) + "%"; }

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
			case "role": ST.custom.role = parts[2]; sfx_play("tab"); break;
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
		case "diff": L.diffOpen = !L.diffOpen; break;
		case "name": if (!L.editName) { L.editName = true; keyboard_string = PF.name; if (os_type == os_android || os_type == os_ios) keyboard_virtual_show(kbv_type_default, kbv_returnkey_done, kbv_autocapitalize_none, false); } break;
		case "poke": ST.scopeAnim.hitFlash = 0.4; sfx_play("bounce"); break;
		case "more": lab_modal("more"); break;
		case "rolestats": lab_modal("rolestats", { w: 520 }); break;
		case "inspect":
			var rid = parts[2];
			ST.inspectRace = rid;
			if (arr_includes(PF.unlockedRaces, rid)) switchRace(rid);
			sfx_play("tab");
			break;
		case "nivel": lab_modal("nivel", { w: 520, title: "SUBIR DE NIVEL", rc: "#ffd45e" }); break;
		case "lvup":
			if (raceLevelUp(ST.custom.race) && L.modal != undefined && L.modal.kind == "nivel") {
				var rl = raceLevel(ST.custom.race), rr = global.RACES[$ ST.custom.race];
				L.modal.data.msg = rl == 2 ? "¡HABILIDAD RACIAL DESBLOQUEADA: " + rr.skillName + "!" : "¡" + rr.name + " SUBE A NIVEL " + string(rl) + "!";
			}
			break;
		case "eggs": ST.habitatCat = "eggs"; ST.habitatTrayOpen = true; habitat_open(); break;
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
