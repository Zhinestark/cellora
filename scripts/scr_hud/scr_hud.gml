/// scr_hud — HUD de partida dibujado con el lienzo: barra de Madres, píldora de objetivo, barras del jugador,
/// habilidades, construcción, panel de MEJORAS, radar con órdenes tácticas, avisos, banner del mapa y fin de partida.
/// Los botones se registran al dibujar y se pulsan en el paso siguiente (ui_click).

global.ui_btns = [];
global.ui_prev = [];
global.ui_hover = undefined;
global.sd = { open: false, pinned: false, sel: undefined, hover: undefined, timer: 0, run: undefined };
global.SD_COLORS = { st_speed: "#4fc1ee", st_hp: "#68d9aa", st_dmg: "#ff7ab8", st_rate: "#ffd45e", st_cargo: "#f9924d", st_cd: "#b092f7", st_regen: "#fa5267", st_magnet: "#7dffc4", st_vision: "#8cd9f8" };
global.SD_LABEL = { st_speed: "VELOCIDAD", st_hp: "VIDA MÁX.", st_dmg: "DAÑO", st_rate: "CADENCIA", st_cargo: "CARGA", st_cd: "ENFRIAMIENTO", st_regen: "REGENERACIÓN", st_magnet: "IMÁN", st_vision: "VISIÓN" };
global.MARKER_NAMES = { support: "APOYO", collect: "BIO", danger: "PELIGRO", rally: "REUNIR", defend: "DEFENSA" };

// ---------- utilidades ----------
/// Quita los caracteres que las fuentes pixel no tienen (emojis y selectores de variante)
function txt_clean(s) {
	s = string(s);
	var out = "", n = string_length(s);
	for (var i = 1; i <= n; i++) { var ch = string_char_at(s, i), o = ord(ch);
		if (o > 0xFFFF || (o >= 0xFE00 && o <= 0xFE0F) || (o >= 0xD800 && o <= 0xDFFF) || o == 0x200D) continue;
		out += ch; }
	return string_trim(out);
}
function ui_btn(xx, yy, w, h, act, enabled = true) {
	array_push(global.ui_btns, { x: xx, y: yy, w: w, h: h, act: act, en: enabled });
	return point_in_rectangle(ST.mouse.x, ST.mouse.y, xx, yy, xx + w, yy + h);
}
function ui_hit(mx, my) {
	var B = global.ui_prev;
	for (var i = array_length(B) - 1; i >= 0; i--) { var b = B[i]; if (point_in_rectangle(mx, my, b.x, b.y, b.x + b.w, b.y + b.h)) return b; }
	return undefined;
}
function px_box(xx, yy, w, h, bg = "rgba(11,19,33,0.9)", border = "#0a0611") {
	fill_r(xx, yy, w, h, border);
	fill_r(xx + 3, yy + 3, w - 6, h - 6, bg);
	fill_r(xx + 3, yy + 3, w - 6, 2, "rgba(255,255,255,0.07)");
	fill_r(xx + 3, yy + h - 5, w - 6, 2, "rgba(0,0,0,0.45)");
}
function ui_text(str, xx, yy, col, px = 8, align = "left", font = "ps2p", base = "top") {
	cv_font(font, px); cv_text_align(align); cv_text_baseline(base); cv_fill_style(col); cv_fill_text(txt_clean(str), xx, yy);
}
function ui_text_sh(str, xx, yy, col, px = 8, align = "left", font = "ps2p") {
	cv_font(font, px); cv_text_align(align); cv_text_baseline("top");
	var s = txt_clean(str);
	cv_fill_style("#0a0611"); cv_fill_text(s, xx + 1, yy + 1); cv_fill_style(col); cv_fill_text(s, xx, yy);
}
function ui_wrap(str, font, px, maxw) {
	cv_font(font, px);
	var words = string_split(txt_clean(str), " "), lines = [], cur = "";
	for (var i = 0; i < array_length(words); i++) {
		var test = cur == "" ? words[i] : cur + " " + words[i];
		if (cv_measure_text(test) > maxw && cur != "") { array_push(lines, cur); cur = words[i]; } else cur = test;
	}
	if (cur != "") array_push(lines, cur);
	return lines;
}
function ui_bar(xx, yy, w, h, frac, col) {
	fill_r(xx, yy, w, h, "#0a0611");
	fill_r(xx + 2, yy + 2, w - 4, h - 4, "#080f1b");
	var fw = round((w - 4) * clamp(frac, 0, 1) * 8) / 8;
	if (fw > 0) fill_r(xx + 2, yy + 2, fw, h - 4, col);
}
/// Botón pixel (px-btn): fondo, sombra inferior y texto centrado. Devuelve true si el ratón está encima.
function px_button(xx, yy, w, h, label, bg, fg, act, enabled = true, px = 8) {
	var hov = ui_btn(xx, yy, w, h, act, enabled);
	cv_alpha(enabled ? 1 : 0.45);
	fill_r(xx, yy, w, h, "#0a0611");
	fill_r(xx + 2, yy + 2, w - 4, h - 4, hov && enabled ? mixHex(bg, "#ffffff", 0.15) : bg);
	fill_r(xx + 2, yy + h - 5, w - 4, 3, "rgba(0,0,0,0.28)");
	fill_r(xx + 2, yy + 2, w - 4, 2, "rgba(255,255,255,0.25)");
	ui_text(label, xx + w / 2, yy + h / 2 - 1, fg, px, "center", "ps2p", "middle");
	cv_alpha(1);
	return hov;
}
function fmt_time(t) { var m = floor(t / 60), s = floor(t mod 60); return (m < 10 ? "0" : "") + string(m) + ":" + (s < 10 ? "0" : "") + string(s); }

// ---------- panel de MEJORAS (stat-dock) ----------
function statDockOnLevelUp() { var S = global.sd; sd_sync(); if (!S.open) S.pinned = false; S.open = true; S.timer = 0; }
function sd_sync() { var S = global.sd; if (ST.run != S.run) { S.run = ST.run; S.open = false; S.pinned = false; S.sel = undefined; S.hover = undefined; } }
function statDockToggle() { var S = global.sd; sd_sync(); if (S.open) { S.open = false; S.pinned = false; } else { S.open = true; S.pinned = true; sfx_play("treeOpen"); } }
function statDockBuy(sid) { var S = global.sd; S.sel = sid; runBuySkill(sid); S.timer = 0; }
function sd_row(xx, yy, w, df, isRole, idx, roleCol, owned, showKeys) {
	var run = ST.run, lv = run.cards[$ df.id] ?? 0, mx = df.max;
	var locked = isRole && lv == 0 && owned >= global.RUN_TUNING.slots;
	var can = run.skillPoints > 0 && lv < mx && !locked;
	var col = isRole ? roleCol : (global.SD_COLORS[$ df.id] ?? "#68d9aa");
	var hov = ui_btn(xx, yy, w, 27, "sd:" + df.id + ":" + (isRole ? "1" : "0"));
	if (hov) global.sd.hover = df.id;
	cv_alpha(locked ? 0.42 : 1);
	var sel = global.sd.sel == df.id;
	fill_r(xx, yy, w, 27, (hov && can) || sel ? col : "#0a0611");
	fill_r(xx + 2, yy + 2, w - 4, 23, (hov && can) || sel ? "rgba(28,18,52,.92)" : "rgba(8,15,27,.78)");
	fill_r(xx + 2, yy + 2, 3, 23, col);
	// icono: casilla de color con su glifo
	fill_r(xx + 6, yy + 5, 17, 17, shadeHex(col, 0.45)); fill_r(xx + 7, yy + 6, 15, 15, col);
	var gl = isRole ? string_copy(txt_clean(df.name), 1, 1) : string_copy(sget(df, "tag", "?"), 1, 1);
	ui_text(gl, xx + 14.5, yy + 14, "#0a0611", 8, "center", "ps2p", "middle");
	var nmax = w - 30 - (showKeys && !isRole ? 52 : 32);
	var nm = string_upper(isRole ? txt_clean(df.name) : global.SD_LABEL[$ df.id]);
	cv_font("silk", 9);
	if (cv_measure_text(nm) > nmax) { while (string_length(nm) > 1 && cv_measure_text(nm + "...") > nmax) nm = string_copy(nm, 1, string_length(nm) - 1); nm += "..."; }
	ui_text(nm, xx + 28, yy + 4, "#eaf4f8", 9, "left", "silk");
	var pw = nmax / mx;
	for (var k = 0; k < mx; k++) { fill_r(xx + 28 + k * pw, yy + 17, pw - 2, 6, "#0a0611"); fill_r(xx + 29 + k * pw, yy + 18, pw - 4, 4, k < lv ? col : "#171f33"); }
	var endTxt = lv >= mx ? "MÁX" : (locked ? "x" : "+");
	if (showKeys && !isRole) { fill_r(xx + w - 46, yy + 7, 16, 13, "#0e1626"); ui_text(string(idx + 1), xx + w - 38, yy + 14, "#8f84ad", 8, "center", "ps2p", "middle"); }
	if (lv >= mx) ui_text(endTxt, xx + w - 14, yy + 14, col, 8, "center", "silk", "middle");
	else {
		var pulse = can ? (1 + 0.07 * (floor(current_time / 300) mod 3 == 1)) : 1;
		fill_r(xx + w - 25, yy + 4, 20, 20, can ? col : "#221638");
		ui_text(endTxt, xx + w - 15, yy + 13, can ? "#0a0611" : "#4a3472", 14 * pulse, "center", "silk", "middle");
	}
	cv_alpha(1);
}
function sd_info_text(p) {
	var run = ST.run, S = global.sd, sid = S.hover ?? S.sel, pts = run.skillPoints;
	var roleDefs = global.RUN_ABILITIES[$ p.role] ?? [];
	var df = sid != undefined ? run_def(sid) : undefined;
	if (df == undefined) {
		if (pts > 0) return { t: global.IS_TOUCH ? "Toca una mejora para subirla." : "Clic en una mejora" + (p.role == "engineer" ? " (o teclado numérico 1-9)." : " o pulsa 1-9."), c: "#cdbbf0" };
		return { t: "Sin puntos. Sube de nivel " + (global.RUN_TUNING.roleXpLabel[$ p.role] ?? "cumpliendo tu rol") + ".", c: "#cdbbf0" };
	}
	var isRole = false, owned = 0;
	for (var i = 0; i < array_length(roleDefs); i++) { if (roleDefs[i].id == df.id) isRole = true; if ((run.cards[$ roleDefs[i].id] ?? 0) > 0) owned++; }
	var lv = run.cards[$ df.id] ?? 0;
	var t = df.name + " · rango " + string(lv) + "/" + string(df.max) + ". ";
	t += lv >= df.max ? "Rango máximo: " + skill_desc(df, lv) : (lv > 0 ? "Siguiente: " : "Al mejorar: ") + skill_desc(df, lv + 1);
	if (isRole && lv == 0) t += owned >= global.RUN_TUNING.slots ? " Ranuras llenas: solo puedes elegir " + string(global.RUN_TUNING.slots) + " de " + string(array_length(roleDefs)) + "." : " Ocupa una de tus " + string(global.RUN_TUNING.slots) + " ranuras de habilidad.";
	return { t: t, c: "#cdbbf0" };
}
function drawStatDock(p, xx, ybottom) {
	var S = global.sd;
	sd_sync();
	if (!S.open || ST.run == undefined) return;
	var run = ST.run, pts = run.skillPoints;
	if (pts == 0 && !S.pinned) { S.timer += delta_time / 1000000; if (S.timer > 1.7) { S.open = false; return; } } else S.timer = 0;
	S.hover = undefined;
	var roleDefs = global.RUN_ABILITIES[$ p.role] ?? [], rc = (global.ROLES[$ p.role] ?? global.ROLES.hunter).color;
	var owned = 0;
	for (var i = 0; i < array_length(roleDefs); i++) if ((run.cards[$ roleDefs[i].id] ?? 0) > 0) owned++;
	var colW = 186, gap = 6, rowsN = max(array_length(global.RUN_STATS), array_length(roleDefs));
	var W = colW * 2 + gap, H = 24 + 3 + 18 + 3 + rowsN * 30 + 44;
	var yy = ybottom - H;
	// cabecera
	fill_r(xx, yy, W, 24, pts > 0 ? "#f0cb63" : "#0a0611"); fill_r(xx + 2, yy + 2, W - 4, 20, "rgba(8,15,27,.9)");
	ui_text("MEJORAS", xx + 10, yy + 12, "#c4b8fd", 11, "left", "silk", "middle");
	fill_r(xx + 86, yy + 2, 22, 20, pts > 0 ? "#f0cb63" : "#2c1a46"); ui_text(string(pts), xx + 97, yy + 12, pts > 0 ? "#1a0e2d" : "#6d45a9", 9, "center", "ps2p", "middle");
	var hx = ui_btn(xx + W - 28, yy + 1, 24, 22, "sd:close");
	fill_r(xx + W - 28, yy + 1, 24, 22, "#0a0611"); fill_r(xx + W - 26, yy + 3, 20, 18, hx ? "#321b55" : "#1b1230"); ui_text("–", xx + W - 16, yy + 12, "#c4b8fd", 13, "center", "silk", "middle");
	var cy = yy + 27;
	fill_r(xx, cy, colW, 18, "#0a0611"); fill_r(xx + 2, cy + 2, colW - 4, 14, "rgba(8,15,27,.8)"); ui_text("ATRIBUTOS", xx + 8, cy + 9, "#68d9aa", 10, "left", "silk", "middle");
	var x2 = xx + colW + gap;
	fill_r(x2, cy, colW, 18, "#0a0611"); fill_r(x2 + 2, cy + 2, colW - 4, 14, "rgba(8,15,27,.8)"); ui_text("HABILIDADES", x2 + 8, cy + 9, rc, 10, "left", "silk", "middle");
	ui_text(string(owned) + "/" + string(global.RUN_TUNING.slots), x2 + colW - 8, cy + 9, rc, 10, "right", "silk", "middle");
	cy += 21;
	var showKeys = !global.IS_TOUCH && p.role != "engineer";
	for (var r = 0; r < array_length(global.RUN_STATS); r++) sd_row(xx, cy + r * 30, colW, global.RUN_STATS[r], false, r, rc, owned, showKeys);
	for (var a = 0; a < array_length(roleDefs); a++) sd_row(x2, cy + a * 30, colW, roleDefs[a], true, a, rc, owned, showKeys);
	var iy = cy + rowsN * 30;
	fill_r(xx, iy, W, 42, "#0a0611"); fill_r(xx + 2, iy + 2, W - 4, 38, "rgba(8,15,27,.92)");
	var info = sd_info_text(p), lines = ui_wrap(info.t, "silk", 11, W - 18);
	for (var l = 0; l < min(3, array_length(lines)); l++) ui_text(lines[l], xx + 8, iy + 5 + l * 12, info.c, 11, "left", "silk");
}

// ---------- HUD ----------
function hud_draw() {
	var vw = view_w(), vh = view_h(), p = runPlayer(), am = ST.allyMother, em = ST.enemyMother;
	if (am == undefined) return;
	// barra superior: Madres
	var tw = min(vw * 0.96, 760), tx = round(vw / 2 - tw / 2), ty = 10, th = 60;
	px_box(tx, ty, tw, th, "rgba(11,19,33,0.9)");
	var colW = (tw - 28 - 90) / 2;
	var aNext = am.stage < 5 ? global.MOTHER_STAGES[am.stage].reqBio : global.MOTHER_STAGES[4].reqBio;
	var eNext = em.stage < 5 ? global.MOTHER_STAGES[em.stage].reqBio : global.MOTHER_STAGES[4].reqBio;
	var lx = tx + 14, rx = tx + 14 + colW + 90;
	ui_text("MADRE ALIADA", lx, ty + 9, "#8cd9f8", 8); ui_text("ETAPA " + string(am.stage) + "/5", lx + colW, ty + 9, "#ffd45e", 8, "right");
	ui_bar(lx, ty + 20, colW, 14, am.hp / am.maxHp, "#4fc1ee");
	ui_text("BIOMASA", lx, ty + 37, "#b5a2dd", 7); ui_text(string(floor(am.biomass)) + "/" + string(aNext), lx + colW, ty + 37, "#7dffc4", 7, "right");
	ui_bar(lx, ty + 46, colW, 9, am.biomass / aNext, "#7dffc4");
	ui_text("TIEMPO", tx + tw / 2, ty + 14, "#b5a2dd", 7, "center"); ui_text(fmt_time(ST.timeElapsed), tx + tw / 2, ty + 28, "#ffffff", 11, "center");
	ui_text("ETAPA " + string(em.stage) + "/5", rx, ty + 9, "#ffd45e", 8); ui_text("MADRE RIVAL", rx + colW, ty + 9, "#ff576d", 8, "right");
	ui_bar(rx, ty + 20, colW, 14, em.hp / em.maxHp, "#ff576d");
	ui_text(string(floor(em.biomass)) + "/" + string(eNext), rx, ty + 37, "#ff7ab8", 7); ui_text("BIOMASA", rx + colW, ty + 37, "#b5a2dd", 7, "right");
	ui_bar(rx, ty + 46, colW, 9, em.biomass / eNext, "#ff576d");
	if (p == undefined) return;
	// píldora de objetivo
	var pill, pc;
	if (p.respawnTimer > 0) { pill = "REAPARECIENDO EN " + fmt1(p.respawnTimer) + "S..."; pc = "#ff576d"; }
	else if (am.stage == 5) { pill = "¡MITOSIS FINAL EN " + string(ceil(ST.evoCountdown)) + "S! DEFIENDE LA BASE"; pc = "#7dffc4"; }
	else if (getCargoRatio(p) > 0.65) { pill = "¡CARGA ALTA! REGRESA A TU CÉLULA MADRE"; pc = "#ffd45e"; }
	else if (am.stage == 1) { pill = "EXPLORA LA NIEBLA Y CAZA MOBS"; pc = "#7dffc4"; }
	else { pill = "ETAPA " + string(am.stage) + ": CAZA MACRÓFAGOS ÉLITE O ATACA"; pc = "#8cd9f8"; }
	cv_font("ps2p", 7); var pw = cv_measure_text(pill) + 28;
	var imp = p.respawnTimer > 0 || am.stage == 5 || getCargoRatio(p) > 0.9;
	fill_r(round(vw / 2 - pw / 2), 76, pw, 22, imp ? pc : "#34195d"); fill_r(round(vw / 2 - pw / 2) + 2, 78, pw - 4, 18, "rgba(8,15,27,.8)");
	ui_text_sh(pill, vw / 2, 83, pc, 7, "center");
	// botones arriba a la derecha
	var bx = vw - 12;
	bx -= 52; px_button(bx, 10, 52, 30, "LAB", "#46217e", "#f9f7fd", "hud:lab", true, 7);
	bx -= 6 + 128;
	var pulse = ST.run != undefined && ST.run.skillPoints > 0 && !global.sd.open && (floor(current_time / 275) mod 4) < 2;
	if (pulse) fill_r(bx - 4, 6, 136, 38, "rgba(255,212,94,.55)");
	px_button(bx, 10, 128, 30, "✦ MEJORAS [V]", "#ffd45e", "#281b04", "hud:tree", true, 7);
	if (global.IS_TOUCH) { bx -= 6 + 80; px_button(bx, 10, 80, 30, ST.autoAim ? "AUTO ON" : "AUTO OFF", ST.autoAim ? "#7dffc4" : "#46217e", ST.autoAim ? "#062113" : "#f9f7fd", "hud:aim", true, 7); }
	// dock inferior
	hud_bottom_dock(p, vw, vh);
	// radar
	var rr = hud_radar(vw, vh);
	// panel de escuadrón (compañeros) a la izquierda
	hud_squad_panel(p);
	// elección al reclutar
	if (ST.squadPending != undefined) hud_recruit_choice(vw, vh);
	// avisos
	hud_toasts(vw);
	// banner del mapa
	hud_map_banner(vw);
}
function slot_box(xx, yy, w, h, key, glyph, name, sub, col, cdFrac, act, enabled, selected = false) {
	var hov = ui_btn(xx, yy, w, h, act, enabled);
	cv_alpha(enabled ? 1 : 0.55);
	fill_r(xx, yy, w, h, selected ? "#ffd45e" : "#0a0611");
	fill_r(xx + 2, yy + 2, w - 4, h - 4, hov ? "#2d1a4f" : "#1b1030");
	fill_r(xx + 2, yy + 2, w - 4, 3, col);
	if (cdFrac > 0) { cv_alpha(0.62); fill_r(xx + 2, yy + 2 + (h - 4) * (1 - cdFrac), w - 4, (h - 4) * cdFrac, "#05030a"); cv_alpha(enabled ? 1 : 0.55); }
	if (key != "" && !global.IS_TOUCH) ui_text(key, xx + 5, yy + 7, "#8f84ad", 6);
	ui_text(glyph, xx + w / 2, yy + h / 2 - 4, col, 13, "center", "silkb", "middle");
	ui_text(name, xx + w / 2, yy + h - 18, "#f9f7fd", 6, "center");
	ui_text(sub, xx + w / 2, yy + h - 9, enabled ? "#7dffc4" : "#b5a2dd", 6, "center");
	cv_alpha(1);
}
global.slot_max = {};
function slot_cd(id, left) {
	var m = global.slot_max;
	m[$ id] = left > 0 ? max(m[$ id] ?? 0, left) : 0;
	return left > 0 ? left / m[$ id] : 0;
}
function hud_bottom_dock(p, vw, vh) {
	var isEng = p.role == "engineer", rdef = global.ROLES[$ p.role] ?? global.ROLES.hunter, RT = global.ROLE_TUNING;
	var dw = min(vw * 0.96, 820), dh = 132, dx = round(vw / 2 - dw / 2), dy = vh - 12 - dh;
	if (isEng) dh += 0;
	px_box(dx, dy, dw, dh, "rgba(11,19,33,0.92)");
	// barras
	var sx = dx + 14, sw = 230, sy = dy + 12;
	fill_r(sx, sy + 1, 12, 12, "#68d9aa"); ui_bar(sx + 18, sy, sw - 18, 15, p.hp / p.maxHp, "#7dffc4");
	ui_text_sh(string(max(0, ceil(p.hp))) + "/" + string(p.maxHp), sx + 18 + (sw - 18) / 2, sy + 4, "#ffffff", 6, "center");
	sy += 20;
	fill_r(sx, sy + 1, 12, 12, "#ffd45e"); ui_bar(sx + 18, sy, sw - 18, 15, getCargoRatio(p), "#ffd45e");
	ui_text_sh(string(floor(p.cargo)) + "/" + string(p.maxCargo), sx + 18 + (sw - 18) / 2, sy + 4, "#ffffff", 6, "center");
	sy += 20;
	var run = ST.run;
	if (run != undefined) {
		var maxed = run.level >= global.RUN_TUNING.maxLevel;
		fill_r(sx - 1, sy - 1, 16, 16, "#b092f7"); ui_text(string(run.level), sx + 7, sy + 7, "#0a0611", 6, "center", "ps2p", "middle");
		ui_bar(sx + 18, sy, sw - 18, 15, maxed ? 1 : run.xp / run.need, "#b092f7");
		ui_text_sh(maxed ? "NIVEL MÁX." : string(floor(run.xp)) + "/" + string(run.need) + " XP", sx + 18 + (sw - 18) / 2, sy + 4, "#ffffff", 6, "center");
		if (run.skillPoints > 0) ui_text_sh("+" + string(run.skillPoints) + " PUNTO" + (run.skillPoints > 1 ? "S" : "") + " [V]", sx, sy + 20, "#ffd45e", 6);
	}
	// pista de rol
	var nBc = 0, nCo = 0;
	for (var i = 0; i < array_length(ST.beacons); i++) if (ST.beacons[i].ownerId == p.id) nBc++;
	for (var j = 0; j < array_length(ST.collectors); j++) if (ST.collectors[j].ownerId == p.id) nCo++;
	var K = global.IS_TOUCH ? "" : " [R]";
	var hint;
	switch (p.role) {
		case "scout": hint = "EXPLORADOR · Pulsa BALIZA" + K + " y elige en el mapa dónde colocarla: revela el mapa y avisa de enemigos (" + string(nBc) + "/" + string(RT.scout.beaconMax) + "). Subes de nivel explorando."; break;
		case "harvester": hint = "RECOLECTOR · Pulsa NODO" + K + " y elige en el mapa dónde sembrarlo (cada uno cuesta " + string(RT.harvester.nodeCost) + " de carga, " + string(nCo) + "/" + string(RT.harvester.nodeMax) + "). Subes de nivel recolectando."; break;
		case "hunter": hint = "CAZADOR · Pulsa GRITO" + K + " para lanzar tu GRITO DE GUERRA: marca a los rivales cercanos y potencia a tus aliados. Subes de nivel abatiendo enemigos."; break;
		default: hint = "INGENIERO · Solo tú construyes ([1]-[6]), curas y reparas (Madre en Etapa 2+). Subes de nivel construyendo y curando.";
	}
	if (isEng) { var wh = getEngineerWarehouse(p); if (wh != undefined) hint += " · ALMACÉN " + string(floor(wh.storedBiomass)) + "/" + string(wh.capacity != 0 ? wh.capacity : global.SPECIAL_BUILDS.warehouse.capacity); }
	var hx = sx + sw + 16, hw = dw - (hx - dx) - 14;
	var lines = ui_wrap(hint, "silk", 10, hw);
	for (var l = 0; l < min(2, array_length(lines)); l++) ui_text(lines[l], hx, dy + 10 + l * 11, rdef.color, 10, "left", "silk");
	// casillas de acción
	var slx = hx, sly = dy + 38, s = 58, g = 6;
	var r = global.RACES[$ p.race];
	slot_box(slx, sly, s, 62, "ESP", "✦", string_copy(r.skillName, 1, 8), p.skillCooldown > 0 ? fmt1(p.skillCooldown) + "s" : "LISTO", "#ff7ab8", slot_cd("skill", p.skillCooldown), "act:skill", p.skillCooldown <= 0);
	slx += s + g;
	slot_box(slx, sly, s, 62, "SHIFT", "»", "IMPULSO", p.dashCooldown > 0 ? fmt1(p.dashCooldown) + "s" : "LISTO", "#4fc1ee", slot_cd("dash", p.dashCooldown), "act:dash", p.dashCooldown <= 0);
	slx += s + g;
	var ui = global.ROLE_TOOL_UI[$ p.role];
	if (ui != undefined) {
		var st = roleToolStatus(p);
		var sub = st.ready ? (st.max > 0 ? string(st.count) + "/" + string(st.max) : "LISTO") : st.reason;
		slot_box(slx, sly, s, 62, "R", ui.label == "GRITO" ? "!" : (ui.label == "NODO" ? "+" : "o"), ui.label, sub, ui.color, st.cdMax > 0 ? st.cd / st.cdMax : 0, "act:role", st.ready, ST.placingRoleTool != undefined);
		slx += s + g;
	}
	slot_box(slx, sly, s, 62, "E", "◎", "AUTO", ST.autoFire ? "ON" : "OFF", "#7dffc4", 0, "act:autofire", true, ST.autoFire);
	slx += s + g;
	var inf = PF.inventory.infectors;
	slot_box(slx, sly, s, 62, "Q", "✚", "INYECTOR", "×" + string(inf), "#b092f7", 0, "act:infector", inf > 0);
	slx += s + g;
	var mp = massPassStatus(p);
	if (mp.show) { slot_box(slx, sly, s, 62, "F", "⇄", "PASAR", mp.ready ? "+" + string(mp.amount) : mp.reason, "#ffd45e", 0, "act:pass", mp.ready); slx += s + g; }
	if (ST.squadNearby != undefined && ST.squadPending == undefined) { slot_box(slx, sly, s, 62, "", "+", "RECLUTAR", "UNIDAD", "#8cd9f8", 0, "act:recruit", true); slx += s + g; }
	// construcción del Ingeniero
	if (isEng) {
		var canBuild = ST.allyMother.stage >= 2;
		var B = [["turret", "1", "TORRETA", 60], ["heal", "2", "CURA", 70], ["nest", "3", "NIDO", 85], ["colony", "4", "COLONIA", global.SPECIAL_BUILDS.colony.cost],
			["heavy", "5", "PESADA", global.SPECIAL_BUILDS.heavy.cost], ["wall", "6", "MURO", global.SPECIAL_BUILDS.wall.cost], ["warehouse", "7", "ALMACÉN", global.SPECIAL_BUILDS.warehouse.cost]];
		var costMult = rdef.organCostMult * (1 - RT.engineer.shopPerLv * runLv(p, "en_shop"));
		var bw = 64, bxx = dx + dw - 14 - array_length(B) * (bw + 4) + 4, byy = dy - 50;
		px_box(bxx - 8, byy - 8, array_length(B) * (bw + 4) + 12, 54, "rgba(11,19,33,0.92)");
		for (var b = 0; b < array_length(B); b++) {
			var e = B[b], sel = ST.placingOrganType == e[0], xx = bxx + b * (bw + 4);
			var hov = ui_btn(xx, byy, bw, 38, "build:" + e[0], canBuild);
			cv_alpha(canBuild ? 1 : 0.45);
			fill_r(xx, byy, bw, 38, sel ? "#ffd45e" : "#0a0611"); fill_r(xx + 2, byy + 2, bw - 4, 34, hov ? "#2d1a4f" : "#1b1030");
			if (!global.IS_TOUCH) ui_text(e[1], xx + 5, byy + 5, "#8f84ad", 6);
			ui_text(e[2], xx + bw / 2, byy + 16, "#f9f7fd", 6, "center");
			ui_text(string(round(e[3] * costMult)), xx + bw / 2, byy + 27, "#7dffc4", 6, "center");
			cv_alpha(1);
		}
		if (!canBuild) ui_text_sh("REQUIERE MADRE EN ETAPA 2", bxx, byy - 22, "#ff576d", 6);
	}
	drawStatDock(p, dx, dy - (isEng ? 64 : 8));
}
function hud_radar(vw, vh) {
	var s = 168, bw = s + 12, bh = s + 12 + 52, bx = vw - 12 - bw, by = vh - 12 - bh;
	px_box(bx, by, bw, bh, "rgba(11,19,33,0.92)");
	renderPixelRadar(bx + 6, by + 6, s);
	ui_btn(bx + 6, by + 6, s, s, "radar");
	var th = mapTheme();
	if (sget(ST, "mapBanner", undefined) != undefined && ST.mapBanner.tag > 0) {
		cv_alpha(clamp(ST.mapBanner.tag, 0, 1));
		ui_text_sh(th.short, bx + 10, by + 10, th.accent, 6);
		cv_alpha(1);
	}
	var keys = ["support", "collect", "danger", "rally", "defend"];
	var tw = (s - 4 * 2) / 3, tx = bx + 6, ty = by + s + 10;
	for (var i = 0; i < 6; i++) {
		var cx = tx + (i mod 3) * (tw + 4), cy = ty + floor(i / 3) * 20;
		var isClear = i == 5, k = isClear ? "" : keys[i], act = isClear ? "tm:clear" : "tm:" + k;
		var on = !isClear && ST.tacticalMarkerMode == k;
		var hov = ui_btn(cx, cy, tw, 17, act);
		var col = isClear ? "#94adb8" : global.MARKER_STYLE[$ k][1];
		fill_r(cx, cy, tw, 17, on ? col : "#0a0611"); fill_r(cx + 1, cy + 1, tw - 2, 15, on ? shadeHex(col, 0.5) : (hov ? "#2d1a4f" : "#160c28"));
		ui_text(isClear ? "x BORRAR" : global.MARKER_NAMES[$ k], cx + tw / 2, cy + 9, on ? "#ffffff" : col, 5, "center", "ps2p", "middle");
	}
	if (sget(ST, "tacticalHint", "") != "") ui_text_sh(ST.tacticalHint, bx + bw / 2, by - 12, "#c5b4ec", 6, "center");
	return { x: bx + 6, y: by + 6, s: s };
}
function hud_squad_panel(p) {
	var allies = [];
	for (var i = 0; i < array_length(ST.agents); i++) if (ST.agents[i].team == "ally" && !ST.agents[i].isPlayer) array_push(allies, ST.agents[i]);
	var mine = squadMinionsFor(p);
	var rows = array_length(allies) + array_length(mine) + array_length(ST.battlePets);
	if (rows == 0) return;
	var xx = 12, yy = 106, w = 200, h = 26 + rows * 22;
	px_box(xx, yy, w, h, "rgba(11,19,33,0.88)");
	ui_text("ESCUADRÓN", xx + 10, yy + 9, "#8cd9f8", 7);
	var ry = yy + 24;
	for (var a = 0; a < array_length(allies); a++) { var ag = allies[a], rl = global.ROLES[$ ag.role] ?? global.ROLES.hunter;
		ui_text("[" + rl.tag + "]", xx + 10, ry + 2, rl.color, 6);
		ui_text(ag.name, xx + 48, ry + 2, ag.respawnTimer > 0 ? "#8f84ad" : "#f9f7fd", 6);
		ui_bar(xx + 48, ry + 11, 140, 7, ag.respawnTimer > 0 ? 0 : ag.hp / ag.maxHp, "#7dffc4");
		ry += 22; }
	for (var m = 0; m < array_length(mine); m++) { var mn = mine[m], hv = mn.squadRole == "harvester";
		ui_text(hv ? "[REC]" : "[CAZ]", xx + 10, ry + 2, hv ? "#4ddb8f" : "#f3c349", 6);
		ui_text(mn.name, xx + 48, ry + 2, "#f9f7fd", 6);
		ui_bar(xx + 48, ry + 11, 110, 7, mn.hp / mn.maxHp, hv ? "#4ddb8f" : "#f3c349");
		px_button(xx + 164, ry + 1, 26, 18, "x", "#46217e", "#f9f7fd", "sq:release:" + string(m), true, 6);
		ry += 22; }
	for (var b = 0; b < array_length(ST.battlePets); b++) { var pet = ST.battlePets[b];
		ui_text("[PET]", xx + 10, ry + 2, pet.color, 6);
		ui_text(string(sget(pet, "name", pet.type)), xx + 48, ry + 2, "#f9f7fd", 6);
		ui_bar(xx + 48, ry + 11, 140, 7, pet.hp / pet.maxHp, "#4ddb8f");
		ry += 22; }
}
function hud_recruit_choice(vw, vh) {
	var w = 300, h = 120, xx = round(vw / 2 - w / 2), yy = round(vh * 0.32);
	px_box(xx, yy, w, h, "rgba(31,18,56,0.96)");
	ui_text("ASIGNAR UNIDAD", xx + w / 2, yy + 14, "#ffd45e", 9, "center");
	ui_text("¿Qué función tendrá?", xx + w / 2, yy + 32, "#c5b4ec", 11, "center", "silk");
	px_button(xx + 16, yy + 52, 128, 30, "CAZADOR", "#ff7ab8", "#280414", "rc:hunter", true, 7);
	px_button(xx + w - 144, yy + 52, 128, 30, "RECOLECTOR", "#7dffc4", "#062113", "rc:harvester", true, 7);
	px_button(xx + w / 2 - 60, yy + 88, 120, 24, "CANCELAR", "#46217e", "#f9f7fd", "rc:cancel", true, 6);
}
function hud_toasts(vw) {
	var T = ST.toasts, yy = global.IS_TOUCH ? 52 : 108;
	for (var i = 0; i < array_length(T); i++) { var t = T[i];
		var msg = txt_clean(t.msg);
		cv_font("ps2p", 7);
		var lines = ui_wrap(msg, "ps2p", 7, 380), w = 0;
		for (var l = 0; l < array_length(lines); l++) w = max(w, cv_measure_text(lines[l]));
		w += 24; var h = 14 + array_length(lines) * 11;
		var xx = global.IS_TOUCH ? round(vw / 2 - w / 2) : vw - 16 - w;
		cv_alpha(clamp(t.life / 0.35, 0, 1));
		px_box(xx, yy, w, h, "rgba(31,18,56,0.95)", "#0a0611");
		fill_r(xx + 3, yy + 3, 3, h - 6, "#7dffc4");
		for (var l2 = 0; l2 < array_length(lines); l2++) ui_text(lines[l2], xx + 12, yy + 8 + l2 * 11, "#f9f7fd", 7);
		cv_alpha(1);
		yy += h + 6; }
}
function hud_map_banner(vw) {
	var B = sget(ST, "mapBanner", undefined);
	if (B == undefined || B.t <= 0) return;
	var a = B.t > 4.4 ? (5 - B.t) / 0.6 : (B.t < 0.8 ? B.t / 0.8 : 1);
	cv_alpha(clamp(a, 0, 1));
	var w = min(vw * 0.92, 560), lines = ui_wrap(B.blurb, "ps2p", 7, w - 32), h = 58 + array_length(lines) * 13;
	var xx = round(vw / 2 - w / 2), yy = 128;
	fill_r(xx, yy, w, h, B.accent); fill_r(xx + 3, yy + 3, w - 6, h - 6, "rgba(8,15,27,.93)");
	ui_text("MAPA ALEATORIO", vw / 2, yy + 12, "#a586d3", 7, "center");
	ui_text_sh(B.name, vw / 2, yy + 26, B.accent, 12, "center");
	for (var l = 0; l < array_length(lines); l++) ui_text(lines[l], vw / 2, yy + 48 + l * 13, "#e7ddf5", 7, "center");
	cv_alpha(1);
}
function hud_tick(dt) {
	for (var i = array_length(ST.toasts) - 1; i >= 0; i--) { ST.toasts[i].life -= dt; if (ST.toasts[i].life <= 0) array_delete(ST.toasts, i, 1); }
	var B = sget(ST, "mapBanner", undefined);
	if (B != undefined) { B.t -= dt; B.tag -= dt; }
}

// ---------- fin de partida ----------
function end_modal_draw() {
	var E = ST.endInfo;
	if (E == undefined) return;
	var vw = view_w(), vh = view_h();
	E.t += delta_time / 1000000;
	fill_r(0, 0, vw, vh, "rgba(8,4,14,0.82)");
	var w = min(vw * 0.94, 540), xx = round(vw / 2 - w / 2);
	var sub = ui_wrap(E.subtitle, "ps2p", 8, w - 40), st = ui_wrap(E.stats, "ps2p", 8, w - 60);
	var chest = E.chest != "" ? ui_wrap(E.chest, "ps2p", 7, w - 40) : [];
	var h = 40 + 24 + array_length(sub) * 14 + 16 + array_length(st) * 14 + 24 + array_length(chest) * 12 + 60;
	var yy = round(vh / 2 - h / 2);
	px_box(xx, yy, w, h, "#1f1238");
	var cy = yy + 22;
	ui_text_sh(E.title, vw / 2, cy, E.color, 14, "center"); cy += 30;
	for (var i = 0; i < array_length(sub); i++) { ui_text(sub[i], vw / 2, cy, "#b5a2dd", 8, "center"); cy += 14; }
	cy += 8;
	var sh = array_length(st) * 14 + 16;
	fill_r(xx + 20, cy, w - 40, sh, "#0a0611"); fill_r(xx + 22, cy + 2, w - 44, sh - 4, "#0d0618");
	for (var k = 0; k < array_length(st); k++) ui_text(st[k], vw / 2, cy + 9 + k * 14, "#7dffc4", 8, "center");
	cy += sh + 10;
	for (var c = 0; c < array_length(chest); c++) { ui_text(chest[c], vw / 2, cy, "#ffd45e", 7, "center"); cy += 12; }
	cy += 8;
	px_button(vw / 2 - 180, cy, 172, 36, "JUGAR DE NUEVO", "#7dffc4", "#062113", "end:again", true, 8);
	px_button(vw / 2 + 8, cy, 172, 36, "VOLVER AL LAB", "#46217e", "#f9f7fd", "end:lab", true, 8);
}
function returnToLab() {
	cancelPendingSquadRecruit();
	var away = ST.timeElapsed;
	ST.mode = "lobby";
	ST.runPick = undefined;
	ST.endInfo = undefined;
	global.sd.open = false;
	simulateAwayHabitatRaid(away);
	saveProfile();
}

// ---------- acciones de botones ----------
function ui_action(act) {
	var p = runPlayer();
	var parts = string_split(act, ":");
	switch (parts[0]) {
		case "hud":
			if (parts[1] == "lab") returnToLab();
			else if (parts[1] == "tree") statDockToggle();
			else if (parts[1] == "aim") toggleAutoAim();
			break;
		case "sd":
			if (parts[1] == "close") { global.sd.open = false; global.sd.pinned = false; }
			else {
				var sid = parts[1], isRole = parts[2] == "1", lv = ST.run.cards[$ sid] ?? 0;
				if (global.IS_TOUCH && isRole && lv == 0 && global.sd.sel != sid) { global.sd.sel = sid; break; }
				statDockBuy(sid);
			}
			break;
		case "act":
			if (p == undefined) break;
			switch (parts[1]) {
				case "skill": activateRacialSkill(p); break;
				case "dash": triggerDash(p); break;
				case "role": pressRoleToolButton(p); break;
				case "autofire": toggleAutoFire(); break;
				case "infector": fireInfectorDart(p); break;
				case "pass": passMassToAlly(p); break;
				case "recruit": if (ST.squadNearby != undefined) showSquadRecruitChoice(ST.squadNearby); break;
			}
			break;
		case "build": selectOrganToPlace(parts[1]); break;
		case "rc":
			var mn = ST.squadPending;
			if (parts[1] == "cancel") cancelPendingSquadRecruit();
			else if (mn != undefined) { ST.squadPending = undefined; mn.squadRecruitPending = false; recruitMinion(mn, p, parts[1]); }
			break;
		case "sq":
			if (parts[1] == "release") { var mine = squadMinionsFor(p), ix = real(parts[2]); if (ix < array_length(mine)) { releaseSquadMinion(mine[ix]); pushToast("Unidad liberada del escuadrón."); } }
			break;
		case "tm":
			if (parts[1] == "clear") { ST.tacticalMarkers = []; ST.tacticalMarkerMode = undefined; ST.tacticalHint = "Órdenes borradas"; }
			else { ST.tacticalMarkerMode = ST.tacticalMarkerMode == parts[1] ? undefined : parts[1]; ST.tacticalHint = ST.tacticalMarkerMode != undefined ? "Toca el minimapa para " + global.MARKER_NAMES[$ parts[1]] : ""; }
			break;
		case "radar": radar_click(); break;
		case "end":
			if (parts[1] == "again") { ST.endInfo = undefined; startMatch(); }
			else returnToLab();
			break;
		default: lobby_action(parts);
	}
}
function radar_click() {
	if (ST.tacticalMarkerMode == undefined || ST.mode != "playing") return;
	var s = 168, vw = view_w(), vh = view_h(), bw = s + 12, bh = s + 12 + 52;
	var rx = vw - 12 - bw + 6, ry = vh - 12 - bh + 6;
	var wx = clamp((ST.mouse.x - rx) / s * global.WORLD_SIZE, 0, global.WORLD_SIZE), wy = clamp((ST.mouse.y - ry) / s * global.WORLD_SIZE, 0, global.WORLD_SIZE);
	if (!isPointVisibleToAlly(wx, wy)) { ST.tacticalHint = "Solo puedes marcar zonas descubiertas"; return; }
	array_push(ST.tacticalMarkers, { id: "tm_" + string(current_time) + "_" + string(irandom(9999)), kind: ST.tacticalMarkerMode, x: wx, y: wy, life: 32, maxLife: 32, team: "ally" });
	if (array_length(ST.tacticalMarkers) > 5) array_delete(ST.tacticalMarkers, 0, 1);
	var k = ST.tacticalMarkerMode;
	ST.tacticalMarkerMode = undefined;
	ST.tacticalHint = "Orden enviada · dura 32 s";
	pushToast("Orden táctica: " + global.MARKER_NAMES[$ k]);
}
