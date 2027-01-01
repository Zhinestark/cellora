/// scr_ui_cr — Piezas de interfaz con el estilo "cr-theme" del laboratorio original:
/// botones con degradado, brillo superior, borde #1a0b2e y sombra inferior; tarjetas violetas; texto con contorno (Lilita One);
/// recorte y desplazamiento de paneles (equivalente a los overflow:auto del HTML).

#macro CR_OL "#1a0b2e"

global.CR_STYLES = {
	mint:   { top: "#a8ffd9", mid: "#7dffc4", bot: "#2fd196", sh: "#12684a", fg: "#ffffff" },
	gold:   { top: "#ffe48a", mid: "#ffd45e", bot: "#f2a21e", sh: "#8a5208", fg: "#ffffff" },
	pink:   { top: "#ffa3cd", mid: "#ff7ab8", bot: "#d63a8c", sh: "#7a1c4f", fg: "#ffffff" },
	violet: { top: "#c896ff", mid: "#b46cff", bot: "#6a2fd6", sh: "#3a1a6b", fg: "#ffffff" },
	dark:   { top: "#5a2c9e", mid: "#4c2389", bot: "#2a1250", sh: "#1a0b2e", fg: "#ffffff" },
	light:  { top: "#ffffff", mid: "#f4ecff", bot: "#e2d4f7", sh: "#8d76b8", fg: "#2a1250" },
	cyan:   { top: "#c3efff", mid: "#8cd9f8", bot: "#3f9fd0", sh: "#1d5375", fg: "#ffffff" },
	red:    { top: "#ff9aa8", mid: "#ff576d", bot: "#c8263f", sh: "#6e1020", fg: "#ffffff" }
};

/// Fuente "crs": texto pequeño del tema (CRFont = Lilita One), 2 px mayor que el tamaño pedido para igualar el .5rem del original.
function cr_font(font, px) { if (font == "crs") return ["lilita", px + 2]; return [font, px]; }
function cr_wrap(str, font, px, maxw) { var f = cr_font(font, px); return ui_wrap(str, f[0], f[1], maxw); }

/// Símbolos que las fuentes no traen (★ ♥ ◆ ✓ ▲ ▼ ▾ ▶ ⚑): se dibujan como píxeles 7x7.
global.CR_GLYPHS = {
	"★": ["...X...", "...X...", "XXXXXXX", ".XXXXX.", "..XXX..", ".XX.XX.", ".X...X."],
	"♥": [".XX.XX.", "XXXXXXX", "XXXXXXX", ".XXXXX.", "..XXX..", "...X...", "......."],
	"◆": ["...X...", "..XXX..", ".XXXXX.", "XXXXXXX", ".XXXXX.", "..XXX..", "...X..."],
	"✓": ["......X", ".....XX", "X...XX.", "XX.XX..", ".XXX...", "..X....", "......."],
	"▲": [".......", "...X...", "..XXX..", ".XXXXX.", "XXXXXXX", ".......", "......."],
	"▼": [".......", "XXXXXXX", ".XXXXX.", "..XXX..", "...X...", ".......", "......."],
	"▾": [".......", ".......", ".XXXXX.", "..XXX..", "...X...", ".......", "......."],
	"▶": ["X......", "XXX....", "XXXXX..", "XXXXXXX", "XXXXX..", "XXX....", "X......"],
	"◀": ["......X", "....XXX", "..XXXXX", "XXXXXXX", "..XXXXX", "....XXX", "......X"],
	"↻": ["..XXX.X", ".X...XX", "X...XXX", "X......", "X.....X", ".X...X.", "..XXX.."],
	"→": [".......", "....X..", "....XX.", "XXXXXXX", "....XX.", "....X..", "......."],
	"⚙": ["..X.X..", ".XXXXX.", "XX...XX", ".X...X.", "XX...XX", ".XXXXX.", "..X.X.."],
	"⚑": ["XXXXXX.", "XXXXXXX", "XXXXXX.", "X......", "X......", "X......", "X......"]
};
function cr_has_glyph(s) {
	var G = global.CR_GLYPHS, k = struct_get_names(G);
	for (var i = 0; i < array_length(k); i++) if (string_pos(k[i], s) > 0) return true;
	return false;
}
function cr_glyph(ch, xx, yy, size, col) {
	var rows = global.CR_GLYPHS[$ ch];
	if (rows == undefined) return;
	var u = size / 7;
	cv_fill_style(col);
	for (var j = 0; j < 7; j++) { var row = rows[j];
		for (var i = 0; i < 7; i++) if (string_char_at(row, i + 1) == "X") { var gx = round(xx + i * u), gy = round(yy + j * u); cv_fill_rect(gx, gy, max(1, round(xx + (i + 1) * u) - gx), max(1, round(yy + (j + 1) * u) - gy)); } }
}
/// Texto con símbolos: lo parte en trozos y dibuja cada símbolo como píxeles.
function cr_rich(s, xx, yy, col, px, align, base, font, outline) {
	var segs = [], cur = "", n = string_length(s);
	for (var i = 1; i <= n; i++) { var ch = string_char_at(s, i);
		if (global.CR_GLYPHS[$ ch] != undefined) { if (cur != "") array_push(segs, cur); array_push(segs, [ch]); cur = ""; } else cur += ch; }
	if (cur != "") array_push(segs, cur);
	cv_font(font, px);
	var gs = round(px * (font == "silk" || font == "silkb" ? 0.64 : 0.8)), gw = gs + round(px * 0.2), tw = 0;
	for (var k = 0; k < array_length(segs); k++) tw += is_array(segs[k]) ? gw : cv_measure_text(segs[k]);
	var x0 = align == "center" ? xx - tw / 2 : (align == "right" ? xx - tw : xx);
	var gy = base == "middle" ? yy - gs / 2 : (base == "top" ? yy + round(px * 0.12) : yy - gs);
	for (var q = 0; q < array_length(segs); q++) {
		var sg = segs[q];
		if (is_array(sg)) {
			if (outline) { var o = max(1, round(px / 11)); cr_glyph(sg[0], x0 - o, gy + o * 2, gs, CR_OL); cr_glyph(sg[0], x0 + o, gy, gs, CR_OL); cr_glyph(sg[0], x0 - o, gy, gs, CR_OL); cr_glyph(sg[0], x0, gy - o, gs, CR_OL); cr_glyph(sg[0], x0, gy + o, gs, CR_OL); }
			cr_glyph(sg[0], x0 + round(px * 0.05), gy, gs, col);
			x0 += gw;
		} else {
			if (outline) cr_text_raw(sg, x0, yy, col, px, "left", base, font); else { cv_font(font, px); cv_text_align("left"); cv_text_baseline(base); cv_fill_style(col); cv_fill_text(sg, x0, yy); }
			cv_font(font, px); x0 += cv_measure_text(sg);
		}
	}
}
/// Texto con contorno oscuro y sombra (como text-shadow del tema CR).
function cr_text(str, xx, yy, col, px, align = "left", base = "top", font = "lilita") {
	var s = tr(txt_clean(str));
	if (s == "") return;
	var f = cr_font(font, px); font = f[0]; px = f[1];
	global.tr_off++;
	if (cr_has_glyph(s)) cr_rich(s, xx, yy, col, px, align, base, font, true);
	else cr_text_raw(s, xx, yy, col, px, align, base, font);
	global.tr_off--;
}
function cr_text_raw(s, xx, yy, col, px, align, base, font) {
	cv_font(font, px); cv_text_align(align); cv_text_baseline(base);
	var o = max(1, round(px / 11));
	cv_fill_style(CR_OL);
	cv_fill_text(s, xx, yy + o * 2);
	cv_fill_text(s, xx - o, yy); cv_fill_text(s, xx + o, yy); cv_fill_text(s, xx, yy - o); cv_fill_text(s, xx, yy + o);
	cv_fill_text(s, xx - o, yy - o); cv_fill_text(s, xx + o, yy - o); cv_fill_text(s, xx - o, yy + o); cv_fill_text(s, xx + o, yy + o);
	cv_fill_style(col); cv_fill_text(s, xx, yy);
}
/// Igual que cr_plain, para textos ya traducidos por trozos (los argumentos se calculan antes de apagar el traductor)
function cr_crudo(str, xx, yy, col, px, align = "left", base = "top", font = "crs", maxw = 0) {
	global.tr_off++; cr_plain(str, xx, yy, col, px, align, base, font, maxw); global.tr_off--;
}
/// Texto plano (sin contorno); corta con "..." si pasa de maxw.
function cr_plain(str, xx, yy, col, px, align = "left", base = "top", font = "crs", maxw = 0) {
	var s = tr(txt_clean(str));
	var f = cr_font(font, px); font = f[0]; px = f[1];
	global.tr_off++;
	if (maxw > 0) px = tr_cabe(s, font, px, maxw);
	cv_font(font, px); cv_text_align(align); cv_text_baseline(base);
	if (maxw > 0 && cv_measure_text(s) > maxw) {
		while (string_length(s) > 1 && cv_measure_text(s + "...") > maxw) s = string_copy(s, 1, string_length(s) - 1);
		s += "...";
	}
	if (cr_has_glyph(s)) cr_rich(s, xx, yy, col, px, align, base, font, false);
	else { cv_fill_style(col); cv_fill_text(s, xx, yy); }
	global.tr_off--;
}
/// Párrafo ajustado a un ancho; devuelve la altura usada.
function cr_para(str, xx, yy, col, px, maxw, font = "crs", lh = 0, align = "left") {
	var f = cr_font(font, px);
	if (lh <= 0) lh = round(f[1] * 1.35);
	var L = ui_wrap(str, f[0], f[1], maxw);
	for (var i = 0; i < array_length(L); i++) cr_plain(L[i], align == "center" ? xx + maxw / 2 : xx, yy + i * lh, col, f[1], align, "top", f[0]);
	return array_length(L) * lh;
}

/// Rectángulo redondeado relleno con un color sólido (o con degradado vertical si se da cbot).
function cr_rrect(xx, yy, w, h, r, ctop, cbot = undefined) {
	if (w <= 0 || h <= 0) return;
	r = max(0, min(r, w / 2, h / 2));
	var a = css_col(ctop), b = (cbot == undefined) ? a : css_col(cbot);
	var al = global.cv.alpha * a[1];
	if (al <= 0) return;
	var cTop = a[0], cBot = b[0];
	draw_primitive_begin(pr_trianglefan);
	draw_vertex_colour(xx + w / 2, yy + h / 2, merge_colour(cTop, cBot, 0.5), al);
	if (r < 1) {
		draw_vertex_colour(xx, yy, cTop, al); draw_vertex_colour(xx + w, yy, cTop, al);
		draw_vertex_colour(xx + w, yy + h, cBot, al); draw_vertex_colour(xx, yy + h, cBot, al); draw_vertex_colour(xx, yy, cTop, al);
	} else {
		var seg = r < 4 ? 2 : (r < 9 ? 4 : 6);
		var C = [[xx + r, yy + r, 180], [xx + w - r, yy + r, 270], [xx + w - r, yy + h - r, 0], [xx + r, yy + h - r, 90]];
		for (var k = 0; k < 4; k++) for (var i = 0; i <= seg; i++) {
			var ang = degtorad(C[k][2] + 90 * i / seg), px = C[k][0] + cos(ang) * r, py = C[k][1] + sin(ang) * r;
			draw_vertex_colour(px, py, merge_colour(cTop, cBot, clamp((py - yy) / h, 0, 1)), al);
		}
		draw_vertex_colour(xx, yy + r, merge_colour(cTop, cBot, r / h), al);
	}
	draw_primitive_end();
}
/// Borde de rectángulo redondeado (trazo).
function cr_rstroke(xx, yy, w, h, r, col, lw = 2) {
	cv_stroke_style(col); cv_line_width(lw);
	cv_begin(); cv_round_rect(xx + lw / 2, yy + lw / 2, w - lw, h - lw, max(0, r - lw / 2)); cv_stroke();
}

/// Botón del tema CR. style: nombre de global.CR_STYLES. Devuelve true si el ratón está encima.
function cr_btn(xx, yy, w, h, label, style, act, px = 14, enabled = true, font = "lilita", outline = true) {
	var S = global.CR_STYLES[$ style] ?? global.CR_STYLES.dark;
	var hov = ui_btn(xx, yy, w, h + 4, act, enabled);
	var prs = hov && enabled && mouse_check_button(mb_left);
	var dy = prs ? 2 : 0;
	cv_alpha(enabled ? 1 : 0.5);
	cr_rrect(xx, yy + 4, w, h, 10, CR_OL);
	cr_rrect(xx + 3, yy + 4, w - 6, h - 3, 8, S.sh);
	cr_rrect(xx, yy + dy, w, h, 10, CR_OL);
	var ct = (hov && enabled) ? mixHex(S.mid, "#ffffff", 0.12) : S.mid;
	cr_rrect(xx + 3, yy + 3 + dy, w - 6, h - 6, 8, ct, S.bot);
	var gh = round((h - 6) * 0.46);
	cv_alpha((enabled ? 1 : 0.5) * 0.38);
	cr_rrect(xx + 3, yy + 3 + dy, w - 6, gh, 8, "#ffffff");
	cv_alpha(enabled ? 1 : 0.5);
	if (label != "") {
		var fz = cr_font(font, px); px *= tr_cabe(label, fz[0], fz[1], w - 12) / fz[1];
		if (outline) cr_text(label, xx + w / 2, yy + h / 2 + dy, S.fg, px, "center", "middle", font);
		else cr_plain(label, xx + w / 2, yy + h / 2 + dy, S.fg, px, "center", "middle", font);
	}
	cv_alpha(1);
	return hov;
}
/// Tarjeta violeta (cr-card): degradado #432580→#2b1559, borde #1a0b2e y filo interior violeta.
function cr_card(xx, yy, w, h, active = false, accent = undefined, r = 10) {
	cr_rrect(xx, yy + 3, w, h, r, "rgba(10,4,22,0.55)");
	cr_rrect(xx, yy, w, h, r, CR_OL);
	cr_rrect(xx + 3, yy + 3, w - 6, h - 6, r - 2, "#432580", "#2b1559");
	cr_rstroke(xx + 3, yy + 3, w - 6, h - 6, r - 2, "rgba(180,108,255,0.40)", 2);
	if (active) cr_rstroke(xx, yy, w, h, r, accent ?? "#7dffc4", 4);
}
/// Banda de título de sección (degradado violeta con texto contorneado).
function cr_band(xx, yy, w, h, title, right = "", col = "#b46cff") {
	cr_rrect(xx, yy, w, h, 8, CR_OL);
	cr_rrect(xx + 3, yy + 3, w - 6, h - 6, 6, mixHex(col, "#ffffff", 0.25), shadeHex(col, 0.62));
	cv_alpha(0.25); cr_rrect(xx + 3, yy + 3, w - 6, round((h - 6) * 0.46), 6, "#ffffff"); cv_alpha(1);
	cr_text(title, xx + 12, yy + h / 2, "#ffffff", 13, "left", "middle");
	if (right != "") cr_plain(right, xx + w - 12, yy + h / 2, "#efe6ff", 8, "right", "middle", "silkb");
}
/// Caja oscura (paneles de información).
function cr_box(xx, yy, w, h, bg = "#1c0d38", r = 8) {
	cr_rrect(xx, yy, w, h, r, CR_OL);
	cr_rrect(xx + 3, yy + 3, w - 6, h - 6, r - 2, bg);
	cr_rstroke(xx + 3, yy + 3, w - 6, h - 6, r - 2, "rgba(180,108,255,0.30)", 2);
}
/// Barra de progreso con borde.
function cr_bar(xx, yy, w, h, frac, col, bg = "#140828") {
	cr_rrect(xx, yy, w, h, h / 2, CR_OL);
	cr_rrect(xx + 2, yy + 2, w - 4, h - 4, (h - 4) / 2, bg);
	var fw = round((w - 4) * clamp(frac, 0, 1));
	if (fw > 0) cr_rrect(xx + 2, yy + 2, fw, h - 4, (h - 4) / 2, mixHex(col, "#ffffff", 0.2), col);
}

// ---------- recorte y desplazamiento ----------
global.ui_scroll = {};
global.ui_clip = undefined;
global.ui_clip_stack = [];
function ui_scissor(xx, yy, w, h) { var k = global.GUI_K; gpu_set_scissor(max(0, floor(xx * k)), max(0, floor(yy * k)), max(1, ceil(w * k)), max(1, ceil(h * k))); }
function ui_clip_begin(xx, yy, w, h) {
	var C = global.ui_clip;
	if (C != undefined) {
		array_push(global.ui_clip_stack, C);
		var x2 = min(xx + w, C[0] + C[2]), y2 = min(yy + h, C[1] + C[3]);
		xx = max(xx, C[0]); yy = max(yy, C[1]); w = max(0, x2 - xx); h = max(0, y2 - yy);
	} else array_push(global.ui_clip_stack, undefined);
	global.ui_clip = [xx, yy, w, h];
	ui_scissor(xx, yy, w, h);
}
function ui_clip_end() {
	var P = array_length(global.ui_clip_stack) > 0 ? array_pop(global.ui_clip_stack) : undefined;
	global.ui_clip = P;
	if (P == undefined) ui_scissor(0, 0, display_get_gui_width(), display_get_gui_height());
	else ui_scissor(P[0], P[1], P[2], P[3]);
}
/// Panel desplazable: devuelve el desplazamiento actual (px). Aplica la rueda del ratón si el cursor está encima.
function ui_scroll_get(key) {
	if (!variable_global_exists("ui_scroll")) global.ui_scroll = {};
	return global.ui_scroll[$ key] ?? 0;
}
function ui_scroll_update(key, xx, yy, w, h, contentH, inModal = false, col = "#b46cff", an = 6) {
	if (!variable_global_exists("ui_scroll")) global.ui_scroll = {};
	var s = global.ui_scroll[$ key] ?? 0;
	var M = ST.mouse;
	if (point_in_rectangle(M.x, M.y, xx, yy, xx + w, yy + h) && (inModal || !lab_modal_open())) {
		if (mouse_wheel_down()) s += 60;
		if (mouse_wheel_up()) s -= 60;
		s -= global.tac.ddy;
	}
	s = clamp(s, 0, max(0, contentH - h));
	global.ui_scroll[$ key] = s;
	// barra de desplazamiento
	if (contentH > h + 1) {
		var th = max(30, h * h / contentH), ty = yy + (h - th) * (s / max(1, contentH - h));
		cr_rrect(xx + w - an - 1, yy, an, h, an / 2, "rgba(10,4,22,0.6)");
		cr_rrect(xx + w - an - 1, ty, an, th, an / 2, col);
	}
	return s;
}

/// Iconos de rol (1.9.x): pixel art de 16x16
global.ROLE_SPR = { scout: "spr_ico_st_vision", harvester: "spr_ico_hv_fertile", hunter: "spr_ico_sc_mark", engineer: "spr_ico_gear" };
function role_icon_draw(role, xx, yy, size) { var n = global.ROLE_SPR[$ role]; if (n != undefined) lab_spr(n, xx, yy, size); }
