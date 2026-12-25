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
	var C = global.ui_clip;
	if (C != undefined) {   // dentro de un panel recortado solo cuenta la parte visible
		var x2 = min(xx + w, C[0] + C[2]), y2 = min(yy + h, C[1] + C[3]);
		xx = max(xx, C[0]); yy = max(yy, C[1]); w = x2 - xx; h = y2 - yy;
		if (w <= 0 || h <= 0) return false;
	}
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
	if (!draw_ico(df.id, xx + 5, yy + 4, 18)) {
		fill_r(xx + 6, yy + 5, 17, 17, shadeHex(col, 0.45)); fill_r(xx + 7, yy + 6, 15, 15, col);
		ui_text(string_copy(txt_clean(df.name), 1, 1), xx + 14.5, yy + 14, "#0a0611", 8, "center", "ps2p", "middle");
	}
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

// ---------- HUD (disposición "hud-v2" del original en PC) ----------
function ico_sprite(name) { var s = asset_get_index("spr_ico_" + name); return (s >= 0 && asset_get_type("spr_ico_" + name) == asset_sprite) ? s : -1; }
function draw_ico(name, xx, yy, size, alpha = 1) {
	var s = ico_sprite(name);
	if (s < 0) return false;
	cv_alpha(alpha); cv_draw_sprite(s, 0, round(xx), round(yy), size, size); cv_alpha(1);
	return true;
}
/// Iconos de herramienta de rol (ROLE_ICON_PIX: baliza, nodo, grito, martillo) cacheados como sprite
function roleIconSprite(key) {
	if (!variable_global_exists("ROLE_ICO_SPR")) global.ROLE_ICO_SPR = {};
	var s = global.ROLE_ICO_SPR[$ key];
	if (s != undefined) return s;
	var df = global.ROLE_ICON_PIX[$ key];
	if (df == undefined) return -1;
	var cvs = cv_canvas(16, 16);
	cv_target_push(cvs, true);
	draw_char_rows(df.rows, 0, 0, 1, df.pal);
	cv_target_pop();
	s = sprite_create_from_surface(cvs.surf, 0, 0, 16, 16, false, false, 0, 0);
	surface_free(cvs.surf);
	global.ROLE_ICO_SPR[$ key] = s;
	return s;
}
/// La interfaz se pinta en un lienzo a la mitad de fotogramas (30 por segundo) y se estampa en todos
global.hud_cv = undefined;
function hud_draw() {
	var w = view_w(), h = view_h(), C = global.hud_cv, own = global.ui_btns;
	if (C != undefined && (C.w != w || C.h != h)) { if (surface_exists(C.surf)) surface_free(C.surf); C = undefined; }
	if (C == undefined) { C = cv_canvas(w, h); C.b = []; C.on = false; global.hud_cv = C; }
	C.on = !C.on;
	if (C.on || !surface_exists(C.surf)) {
		global.ui_btns = [];
		cv_target_push(C, true);
		hud_pintar();
		cv_target_pop();
		C.b = global.ui_btns;
	}
	global.ui_btns = array_concat(own, C.b);
	cv_draw_canvas(C, 0, 0);
}
function hud_pintar() {
	var vw = view_w(), vh = view_h(), p = runPlayer(), am = ST.allyMother, em = ST.enemyMother;
	if (am == undefined) return;
	// marcador superior compacto
	var tw = min(vw * 0.38, 460), tx = round(vw / 2 - tw / 2), ty = 6, th = 30;
	fill_r(tx, ty, tw, th, "#0a0611"); fill_r(tx + 2, ty + 2, tw - 4, th - 4, "rgba(8,15,27,0.55)");
	var midW = 76, colW = (tw - 16 - midW) / 2, lx = tx + 8, rx = tx + 8 + colW + midW;
	ui_text("MADRE ALIADA", lx, ty + 6, "#8cd9f8", 6); ui_text("ETAPA " + string(am.stage) + "/5", lx + colW, ty + 6, "#ffd45e", 6, "right");
	ui_bar(lx, ty + 16, colW, 9, am.hp / am.maxHp, "#4fc1ee");
	ui_text(fmt_time(ST.timeElapsed), tx + tw / 2, ty + th / 2, "#ffffff", 10, "center", "ps2p", "middle");
	ui_text("ETAPA " + string(em.stage) + "/5", rx, ty + 6, "#ffd45e", 6); ui_text("MADRE RIVAL", rx + colW, ty + 6, "#ff576d", 6, "right");
	ui_bar(rx, ty + 16, colW, 9, em.hp / em.maxHp, "#ff576d");
	org_panel_draw();
	if (p == undefined) return;
	// píldora de objetivo
	var pill, pc;
	if (p.respawnTimer > 0) { pill = "REAPARECIENDO EN " + fmt1(p.respawnTimer) + "S..."; pc = "#ff576d"; }
	else if (am.stage == 5) { pill = "¡MITOSIS FINAL EN " + string(ceil(ST.evoCountdown)) + "S! DEFIENDE LA BASE"; pc = "#7dffc4"; }
	else if (getCargoRatio(p) > 0.65) { pill = "¡CARGA ALTA! REGRESA A TU CÉLULA MADRE"; pc = "#ffd45e"; }
	else if (am.stage == 1) { pill = "EXPLORA LA NIEBLA Y CAZA MOBS"; pc = "#7dffc4"; }
	else { pill = "ETAPA " + string(am.stage) + ": CAZA MACRÓFAGOS ÉLITE O ATACA"; pc = "#8cd9f8"; }
	cv_font("ps2p", 7); var pw = cv_measure_text(txt_clean(pill)) + 24;
	var imp = p.respawnTimer > 0 || am.stage == 5 || getCargoRatio(p) > 0.9;
	cv_alpha(0.8);
	fill_r(round(vw / 2 - pw / 2), 44, pw, 20, imp ? pc : "#34195d"); fill_r(round(vw / 2 - pw / 2) + 2, 46, pw - 4, 16, "rgba(8,15,27,.85)");
	ui_text(pill, vw / 2, 51, pc, 7, "center");
	cv_alpha(1);
	// botones arriba a la derecha: sonido, MEJORAS, LAB
	var bx = vw - 6;
	bx -= 44; px_button(bx, 6, 44, 28, "LAB", "#46217e", "#f9f7fd", "hud:lab", true, 7);
	bx -= 4 + 132;
	if (ST.run != undefined && ST.run.skillPoints > 0 && !global.sd.open && (floor(current_time / 275) mod 4) < 2) fill_r(bx - 4, 2, 140, 36, "rgba(255,212,94,.55)");
	px_button(bx, 6, 132, 28, "✦ MEJORAS [V]", "#ffd45e", "#281b04", "hud:tree", true, 7);
	bx -= 4 + 30;
	px_button(bx, 6, 30, 28, global.audio_cfg.muted ? "x" : "<", "#46217e", "#f9f7fd", "hud:mute", true, 7);
	if (global.IS_TOUCH) { bx -= 4 + 70; px_button(bx, 6, 70, 28, ST.autoAim ? "AUTO ON" : "AUTO OFF", ST.autoAim ? "#7dffc4" : "#46217e", ST.autoAim ? "#062113" : "#f9f7fd", "hud:aim", true, 6); }
	hud_radar(vw, vh);
	hud_squad_panel(p);
	hud_bottom_dock(p, vw, vh);
	if (ST.squadPending != undefined) hud_recruit_choice(vw, vh);
	hud_toasts(vw);
	hud_map_banner(vw);
	zona_draw(vw, vh);
}
/// Casilla de habilidad (.slot): tecla arriba a la izquierda, icono, nombre y estado
function slot_box(xx, yy, w, h, key, ico, name, sub, col, cdFrac, act, enabled, selected = false, style = "") {
	var hov = ui_btn(xx, yy, w, h, act, true);
	var bord = selected ? "#ffd45e" : (style == "main" ? "#ff7ab8" : (style == "role" ? col : "#4c2a7f"));
	fill_r(xx, yy, w, h, "#0a0611");
	fill_r(xx + 2, yy + 2, w - 4, h - 4, bord);
	fill_r(xx + 4, yy + 4, w - 8, h - 8, hov && enabled ? "#1a2a48" : "#111e34");
	if (style == "role" && !enabled) {
		cv_alpha(0.35); cv_stroke_style(shadeHex(col, 0.6)); cv_line_width(3);
		for (var k = -h; k < w; k += 9) { cv_begin(); cv_move(xx + 4 + max(0, k), yy + 4 + max(0, -k)); cv_line(xx + 4 + min(w - 8, k + h - 8), yy + 4 + min(h - 8, h - 8 - k + (k + h - 8 - min(w - 8, k + h - 8)))); cv_stroke(); }
		cv_alpha(1);
	}
	if (style == "pass") { cv_stroke_style(enabled ? "#4ddb8f" : "#2b6b4d"); cv_line_width(2); cv_line_dash([5, 4]); cv_stroke_rect(xx + 3, yy + 3, w - 6, h - 6); cv_line_dash([]); }
	if (cdFrac > 0) { cv_alpha(0.62); fill_r(xx + 4, yy + 4 + (h - 8) * (1 - cdFrac), w - 8, (h - 8) * cdFrac, "#05030a"); cv_alpha(1); }
	cv_alpha(enabled ? 1 : 0.55);
	if (is_string(ico)) { if (!draw_ico(ico, xx + w / 2 - 15, yy + 18, 30)) ui_text(ico, xx + w / 2, yy + 33, col, 18, "center", "silkb", "middle"); }
	else if (ico >= 0) cv_draw_sprite(ico, 0, round(xx + w / 2 - 15), yy + 18, 30, 30);
	ui_text(name, xx + w / 2, yy + h - 26, "#f9f7fd", 7, "center");
	ui_text(sub, xx + w / 2, yy + h - 14, enabled ? "#7dffc4" : "#ff7ab8", 7, "center");
	cv_alpha(1);
	if (key != "" && !global.IS_TOUCH) {
		cv_font("ps2p", 7); var kw = cv_measure_text(key) + 8;
		fill_r(xx, yy, kw, 14, "#ffd45e"); ui_text(key, xx + 4, yy + 4, "#0a0611", 7);
	}
}
global.slot_max = {};
function slot_cd(sid, left) {
	var m = global.slot_max;
	m[$ sid] = left > 0 ? max(m[$ sid] ?? 0, left) : 0;
	return left > 0 ? left / m[$ sid] : 0;
}
global.build_open = false;
function hud_bottom_dock(p, vw, vh) {
	var isEng = p.role == "engineer", rdef = global.ROLES[$ p.role] ?? global.ROLES.hunter, RT = global.ROLE_TUNING;
	// vitales abajo a la izquierda (210 px)
	var bx = 8, bw = 210, bh = 70, by = vh - 8 - bh;
	fill_r(bx, by, bw, bh, "#0a0611"); fill_r(bx + 2, by + 2, bw - 4, bh - 4, "rgba(8,15,27,.55)");
	var ix = bx + 10, tx = bx + 28, tw = bw - 38, yy = by + 9;
	fill_r(ix + 3, yy, 4, 10, "#7dffc4"); fill_r(ix, yy + 3, 10, 4, "#7dffc4");
	ui_bar(tx, yy - 1, tw, 12, p.hp / p.maxHp, "#7dffc4");
	ui_text_sh(string(max(0, ceil(p.hp))) + "/" + string(p.maxHp), tx + tw / 2, yy + 1, "#ffffff", 6, "center");
	yy += 19;
	fill_r(ix, yy + 1, 10, 9, "#ffd45e"); fill_r(ix + 2, yy - 1, 6, 2, "#ffd45e");
	ui_bar(tx, yy - 1, tw, 12, getCargoRatio(p), "#ffd45e");
	ui_text_sh(string(floor(p.cargo)) + "/" + string(p.maxCargo), tx + tw / 2, yy + 1, "#ffffff", 6, "center");
	yy += 19;
	var run = ST.run;
	if (run != undefined) {
		var maxed = run.level >= global.RUN_TUNING.maxLevel;
		fill_r(ix - 2, yy - 2, 14, 14, "#b092f7"); ui_text(string(run.level), ix + 5, yy + 5, "#0a0611", 6, "center", "ps2p", "middle");
		ui_bar(tx, yy - 1, tw, 12, maxed ? 1 : run.xp / run.need, "#b092f7");
		ui_text_sh(maxed ? "NIVEL MÁX." : string(floor(run.xp)) + "/" + string(run.need) + " XP", tx + tw / 2, yy + 1, "#ffffff", 6, "center");
	}
	// barra de habilidades abajo al centro
	var S = [];
	var r = global.RACES[$ p.race];
	var skMap = { amoeba: "skill_amoeba", virus: "skill_virus", fungus: "skill_fungus", parasite: "skill_parasite", leukocyte: "skill_leuko" };
	var skIco = skMap[$ p.race] ?? "skill_amoeba";
	if (p.raceLvl >= 2) array_push(S, { key: "ESPACIO", ico: skIco, name: r.skillName, sub: p.skillCooldown > 0 ? fmt1(p.skillCooldown) + "s" : "LISTO", col: "#ff7ab8", cd: slot_cd("skill", p.skillCooldown), act: "act:skill", en: p.skillCooldown <= 0, sel: false, st: "main" });
	array_push(S, { key: "SHIFT", ico: "dash", name: "Impulso", sub: p.dashCooldown > 0 ? fmt1(p.dashCooldown) + "s" : "LISTO", col: "#4fc1ee", cd: slot_cd("dash", p.dashCooldown), act: "act:dash", en: p.dashCooldown <= 0, sel: false, st: "" });
	var inf = PF.inventory.infectors;
	if (inf > 0) array_push(S, { key: "Q", ico: "inject", name: "Inyectar", sub: "×" + string(inf), col: "#b092f7", cd: 0, act: "act:infector", en: inf > 0, sel: false, st: "" });
	array_push(S, { key: "E", ico: "auto", name: "Auto", sub: ST.autoFire ? "ON" : "OFF", col: "#7dffc4", cd: 0, act: "act:autofire", en: true, sel: ST.autoFire, st: "" });
	var ui = global.ROLE_TOOL_UI[$ p.role];
	if (ui != undefined) {
		var st = roleToolStatus(p);
		var sub2 = st.ready ? (st.max > 0 ? string(st.count) + "/" + string(st.max) : "LISTO") : (st.cd > 0 ? fmt1(st.cd) + "s" : st.reason);
		array_push(S, { key: "R", ico: roleIconSprite(ui.ico), name: ui.label, sub: sub2, col: ui.color, cd: st.cdMax > 0 ? st.cd / st.cdMax : 0, act: "act:role", en: st.ready, sel: ST.placingRoleTool != undefined, st: "role" });
	}
	if (ST.squadNearby != undefined && ST.squadPending == undefined)
		array_push(S, { key: "", ico: "+", name: "RECLUTAR", sub: "MINION", col: "#8cd9f8", cd: 0, act: "act:recruit", en: true, sel: false, st: "" });
	var mp = massPassStatus(p);
	array_push(S, { key: "F", ico: "⇄", name: "PASAR", sub: mp.show ? (mp.ready ? "+" + string(mp.amount) : mp.reason) : "SIN ALIADO", col: "#4ddb8f", cd: 0, act: "act:pass", en: mp.show && mp.ready, sel: false, st: "pass" });
	var sw = vh < 700 ? 66 : 78, sh = vh < 700 ? 68 : 80, gap = 10;
	var n = array_length(S), barW = n * sw + (n - 1) * gap + 16 + (isEng ? 96 : 0);
	var sx = round(vw / 2 - barW / 2), sy = vh - 8 - sh - 12;
	fill_r(sx, sy, barW, sh + 12, "#0a0611"); fill_r(sx + 2, sy + 2, barW - 4, sh + 8, "rgba(8,15,27,.6)");
	for (var i = 0; i < n; i++) { var s = S[i];
		slot_box(sx + 8 + i * (sw + gap), sy + 6, sw, sh, s.key, s.ico, s.name, s.sub, s.col, s.cd, s.act, s.en, s.sel, s.st); }
	// construcción del Ingeniero: botón OBRAS que despliega las fichas encima
	if (isEng) {
		var ox = sx + 8 + n * (sw + gap), canBuild = ST.allyMother.stage >= 2;
		px_button(ox, sy + 6 + sh / 2 - 18, 86, 36, global.build_open ? "OBRAS ▴" : "OBRAS ▾", "#46217e", "#f9f7fd", "hud:build", true, 7);
		if (global.build_open || ST.placingOrganType != undefined) {
			var B = [["turret", "1", "TORRETA", 60, "swords"], ["heal", "2", "CURA", 70, "st_regen"], ["nest", "3", "NIDO", 85, "nest"], ["colony", "4", "COLONIA", global.SPECIAL_BUILDS.colony.cost, "en_colony"],
				["heavy", "5", "PESADA", global.SPECIAL_BUILDS.heavy.cost, "heavy"], ["wall", "6", "MURO", global.SPECIAL_BUILDS.wall.cost, "wall"], ["warehouse", "7", "ALMACÉN", global.SPECIAL_BUILDS.warehouse.cost, "chest"]];
			var costMult = rdef.organCostMult * (1 - RT.engineer.shopPerLv * runLv(p, "en_shop"));
			var bw2 = 62, bh2 = 66, nb = array_length(B), gw = nb * (bw2 + 6) + 6;
			var gx = round(vw / 2 - gw / 2), gy = sy - bh2 - 20;
			fill_r(gx, gy, gw, bh2 + 12, "#0a0611"); fill_r(gx + 2, gy + 2, gw - 4, bh2 + 8, "rgba(8,15,27,.92)");
			for (var b = 0; b < nb; b++) { var e = B[b];
				slot_box(gx + 6 + b * (bw2 + 6), gy + 6, bw2, bh2, e[1], e[4], e[2], string(round(e[3] * costMult)), "#ffd45e", 0, "build:" + e[0], canBuild, ST.placingOrganType == e[0], ""); }
			if (!canBuild) ui_text_sh("REQUIERE MADRE EN ETAPA 2", vw / 2, gy - 14, "#ff576d", 6, "center");
		}
	}
	// pista de rol sobre la barra (solo los primeros segundos)
	if (ST.timeElapsed < 40) {
		var nBc = 0, nCo = 0;
		for (var q = 0; q < array_length(ST.beacons); q++) if (ST.beacons[q].ownerId == p.id) nBc++;
		for (var c = 0; c < array_length(ST.collectors); c++) if (ST.collectors[c].ownerId == p.id) nCo++;
		var hint;
		switch (p.role) {
			case "scout": hint = "EXPLORADOR · BALIZA [R]: revela el mapa y avisa de enemigos (" + string(nBc) + "/" + string(RT.scout.beaconMax) + ")."; break;
			case "harvester": hint = "RECOLECTOR · NODO [R]: cuesta " + string(RT.harvester.nodeCost) + " de carga (" + string(nCo) + "/" + string(RT.harvester.nodeMax) + ")."; break;
			case "hunter": hint = "CAZADOR · GRITO [R]: marca rivales y potencia aliados."; break;
			default: hint = "INGENIERO · Solo tú construyes ([1]-[7]), curas y reparas (Madre en Etapa 2+).";
		}
		cv_alpha(clamp((40 - ST.timeElapsed) / 3, 0, 1));
		ui_text_sh(hint, vw / 2, sy - 16, rdef.color, 6, "center");
		cv_alpha(1);
	}
	drawStatDock(p, 8, vh - 104);
}
function hud_radar(vw, vh) {
	var s = 118, bw = s + 4, bx = vw - 6 - bw, by = 40;
	cv_alpha(0.9);
	fill_r(bx, by, bw, bw, "#0a0611");
	cv_alpha(1);
	renderPixelRadar(bx + 2, by + 2, s);
	ui_btn(bx + 2, by + 2, s, s, "radar");
	var meR = runPlayer();   // al principio (Madre en etapa 1-2 y sin escolta) las órdenes estorban
	if (meR != undefined && ST.allyMother.stage < 3 && array_length(squadMinionsFor(meR)) == 0) {
		ui_text_sh(string_upper(mapTheme().short), bx + bw / 2, by + bw + 8, mapTheme().accent, 6, "center");
		return;
	}
	var keys = ["support", "collect", "danger", "rally", "defend"];
	var tw = 48, gap = 3, tx = vw - 6 - (3 * tw + 2 * gap), ty = by + bw + 6;
	for (var i = 0; i < 6; i++) {
		var cx = tx + (i mod 3) * (tw + gap), cy = ty + floor(i / 3) * 22;
		var isClear = i == 5, k = isClear ? "" : keys[i], act = isClear ? "tm:clear" : "tm:" + k;
		var on = !isClear && ST.tacticalMarkerMode == k;
		var hov = ui_btn(cx, cy, tw, 19, act);
		var col = isClear ? "#c5b4ec" : global.MARKER_STYLE[$ k][1];
		fill_r(cx, cy, tw, 19, on ? col : "#0a0611"); fill_r(cx + 2, cy + 2, tw - 4, 15, on ? shadeHex(col, 0.45) : (hov ? "#2d1a4f" : "rgba(20,12,38,.85)"));
		ui_text(isClear ? "x BORRAR" : global.MARKER_NAMES[$ k], cx + tw / 2, cy + 10, on ? "#ffffff" : "#e7ddf5", 5, "center", "ps2p", "middle");
	}
	var hint = ST.tacticalHint != "" ? ST.tacticalHint : "Elige una orden y toca el minimapa";
	var cxm = tx + (3 * tw + 2 * gap) / 2, hl = ui_wrap(string_upper(hint), "silk", 9, 3 * tw + 2 * gap);
	for (var l = 0; l < array_length(hl); l++) ui_text(hl[l], cxm, ty + 47 + l * 10, "#a586d3", 9, "center", "silk");
	ui_text_sh(string_upper(mapTheme().short), cxm, ty + 50 + array_length(hl) * 10, mapTheme().accent, 6, "center");
}
global.sq_open = true;
function hud_squad_panel(p) {
	var allies = [];
	for (var i = 0; i < array_length(ST.agents); i++) if (ST.agents[i].team == "ally") array_push(allies, ST.agents[i]);
	var mine = squadMinionsFor(p), pets = [];
	for (var k = 0; k < array_length(ST.battlePets); k++) if (ST.battlePets[k].hp > 0) array_push(pets, ST.battlePets[k]);
	var xx = 6, yy = 6, w = 270;
	if (!global.sq_open) {
		// fila de fichas mini (retrato + vida)
		var n = array_length(pets);
		var ww = 26 + n * 46;
		fill_r(xx, yy, ww, 50, "#0a0611"); fill_r(xx + 2, yy + 2, ww - 4, 46, "rgba(8,15,27,.5)");
		for (var q = 0; q < n; q++) { var pt = pets[q], px = xx + 4 + q * 46;
			fill_r(px, yy + 4, 42, 42, "#0a0611"); fill_r(px + 2, yy + 6, 38, 38, "#121a2c");
			drawHabitatFauna({ type: pt.type, x: px + 21, y: yy + 22, size: 12, color: pt.color, accent: sget(pt, "accent", pt.color), angle: 0, level: pt.level, maxLevel: sget(pt, "maxLevel", 10), domesticVariant: sget(pt, "domesticVariant", false) }, ST.timeElapsed);
			ui_bar(px + 3, yy + 38, 36, 6, pt.hp / max(1, pt.maxHp), "#4ddb8f"); }
		ui_btn(xx + ww - 22, yy + 4, 20, 20, "sq:toggle");
		ui_text("▸", xx + ww - 12, yy + 14, "#c5b4ec", 10, "center", "silkb", "middle");
		return;
	}
	var rows = array_length(allies) + 1 + array_length(mine) + array_length(pets) * 2;
	var h = 30 + array_length(allies) * 10 + 16 + array_length(mine) * 12 + array_length(pets) * 26 + 6;
	fill_r(xx, yy, w, h, "#0a0611"); fill_r(xx + 2, yy + 2, w - 4, h - 4, "rgba(8,15,27,.9)");
	var hov = ui_btn(xx + 4, yy + 4, w - 8, 20, "sq:toggle");
	fill_r(xx + 4, yy + 4, w - 8, 20, "#0a0611"); fill_r(xx + 5, yy + 5, w - 10, 18, hov ? "#22163e" : "#160f2a");
	ui_text(array_length(pets) > 0 ? "MASCOTAS (" + string(array_length(pets)) + ")" : "ESCUADRÓN (" + string(array_length(allies)) + ")", xx + 12, yy + 10, "#ffd45e", 7);
	ui_text("▾", xx + w - 14, yy + 14, "#c5b4ec", 10, "center", "silkb", "middle");
	var ry = yy + 30;
	for (var a = 0; a < array_length(allies); a++) { var ag = allies[a], rl = global.ROLES[$ ag.role] ?? global.ROLES.hunter, down = ag.respawnTimer > 0;
		ui_text("[" + rl.tag + "]", xx + 8, ry, rl.color, 6);
		ui_text(ag.name, xx + 50, ry, "#f9f7fd", 6);
		ui_text(down ? "CAÍDO" : "CARGA " + string(floor(ag.cargo)), xx + 150, ry, down ? "#ff576d" : "#4ddb8f", 6);
		ry += 10; }
	ry += 6;
	ui_text("ACOMPAÑANTES " + string(array_length(mine)) + "/2", xx + 8, ry, "#ffd45e", 6); ry += 12;
	for (var m = 0; m < array_length(mine); m++) { var mn = mine[m], hv = mn.squadRole == "harvester";
		var line = "UNIDAD " + string(m + 1) + " · " + (hv ? "RECOLECTOR" : "CAZADOR") + " · " + string(ceil(mn.hp)) + "/55 HP" + (hv ? " · " + string(floor(sget(mn, "cargo", 0))) + "/" + string(sget(mn, "maxCargo", 40)) : "");
		ui_text(line, xx + 8, ry, "#e7ddf5", 5);
		var rh = ui_btn(xx + w - 26, ry - 3, 20, 11, "sq:release:" + string(m));
		ui_text("x", xx + w - 16, ry + 2, rh ? "#ffffff" : "#ff7ab8", 7, "center", "ps2p", "middle");
		ry += 12; }
	for (var b = 0; b < array_length(pets); b++) { var pet = pets[b];
		ui_text(string(sget(pet, "name", pet.type)), xx + 8, ry, "#f9f7fd", 6);
		ui_text("NV " + string(pet.level) + " +" + string(sget(pet, "mLvl", 0)) + "/5", xx + w - 8, ry, "#ffd45e", 6, "right");
		var hp = pet.hp / max(1, pet.maxHp);
		ui_bar(xx + 8, ry + 9, w - 16, 7, hp, hp < 0.25 ? "#ff576d" : (hp < 0.55 ? "#ffd45e" : "#4ddb8f"));
		ry += 26; }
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
function hud_toasts(vw, y0 = undefined) {
	var T = ST.toasts, yy = y0 ?? (global.IS_TOUCH ? 52 : 108);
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
/// Guía de zonas (level-design.js): rótulo al entrar en cada sector
global.ROLES_ZONA = ["JEFE Y GRAN PREMIO · PELIGRO ALTO", "CRIATURAS PARA DOMESTICAR", "ZONA DE BIOMASA", "RUTA ENTRE BASES", "RUTA ENTRE BASES"];
global.zona = { i: -1, t: 0, a: 0 };
function zona_tick(dt) {
	var Z = global.zona, p = ST.mode == "playing" ? runPlayer() : undefined, k = -1;
	if (p == undefined) { Z.i = -1; Z.t = 0; Z.a = 0; return; }
	for (var i = 0; i < array_length(global.MAP_SECTORS); i++) { var s = global.MAP_SECTORS[i]; if (dist(p.x, p.y, s.x, s.y) <= s.r) { k = i; break; } }
	if (k != Z.i) { Z.i = k; Z.t = k >= 0 ? 2.5 : 0; }
	Z.t = max(0, Z.t - dt);
	Z.a = clamp(Z.a + (Z.t > 0 ? dt : -dt) / 0.4, 0, 1);
}
function zona_draw(vw, vh) {
	var Z = global.zona;
	if (Z.a <= 0 || Z.i < 0) return;
	cv_alpha(Z.a);
	ui_text_sh(global.MAP_SECTORS[Z.i].name, vw / 2, vh * 0.27, "#ffe9a8", 10, "center");
	ui_text_sh(global.ROLES_ZONA[Z.i], vw / 2, vh * 0.27 + 19, "#ffe9a8", 10, "center");
	cv_alpha(1);
}
function hud_tick(dt) {
	zona_tick(dt);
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
		case "orgup": org_upgrade(parts[1]); break;
		case "hud":
			if (parts[1] == "lab") returnToLab();
			else if (parts[1] == "tree") statDockToggle();
			else if (parts[1] == "aim") toggleAutoAim();
			else if (parts[1] == "mute") audio_toggle_mute();
			else if (parts[1] == "build") global.build_open = !global.build_open;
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
			if (parts[1] == "toggle") global.sq_open = !global.sq_open;
			else if (parts[1] == "release") { var mine = squadMinionsFor(p), ix = real(parts[2]); if (ix < array_length(mine)) { releaseSquadMinion(mine[ix]); pushToast("Unidad liberada del escuadrón."); } }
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
	var s = 118, vw = view_w();
	var rx = vw - 6 - (s + 4) + 2, ry = 42;
	var wx = clamp((ST.mouse.x - rx) / s * global.WORLD_SIZE, 0, global.WORLD_SIZE), wy = clamp((ST.mouse.y - ry) / s * global.WORLD_SIZE, 0, global.WORLD_SIZE);
	if (!isPointVisibleToAlly(wx, wy)) { ST.tacticalHint = "Solo puedes marcar zonas descubiertas"; return; }
	array_push(ST.tacticalMarkers, { id: "tm_" + string(current_time) + "_" + string(irandom(9999)), kind: ST.tacticalMarkerMode, x: wx, y: wy, life: 32, maxLife: 32, team: "ally" });
	if (array_length(ST.tacticalMarkers) > 5) array_delete(ST.tacticalMarkers, 0, 1);
	var k = ST.tacticalMarkerMode;
	ST.tacticalMarkerMode = undefined;
	ST.tacticalHint = "Orden enviada · dura 32 s";
	pushToast("Orden táctica: " + global.MARKER_NAMES[$ k]);
}
