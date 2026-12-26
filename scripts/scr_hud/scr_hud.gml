/// scr_hud — HUD de partida dibujado con el lienzo: barra de Madres, píldora de objetivo, barras del jugador,
/// habilidades, construcción, panel de MEJORAS, radar con órdenes tácticas, avisos, banner del mapa y fin de partida.
/// Los botones se registran al dibujar y se pulsan en el paso siguiente (ui_click).

global.ui_btns = [];
global.ui_prev = [];
global.ui_hover = undefined;
global.ui_k = 1;      // zoom de la interfaz mientras se dibuja un panel ampliado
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
	var K = global.ui_k;
	if (K != 1) { xx *= K; yy *= K; w *= K; h *= K; }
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
	str = tr(txt_clean(str)); global.tr_off++;
	var words = tr_trozos(str), lines = [], cur = "", sep = "";
	if (words == undefined) { words = string_split(str, " "); sep = " "; }
	for (var i = 0; i < array_length(words); i++) {
		var test = cur == "" ? words[i] : cur + sep + words[i];
		if (cv_measure_text(test) > maxw && cur != "") { array_push(lines, cur); cur = words[i]; } else cur = test;
	}
	if (cur != "") array_push(lines, cur);
	global.tr_off--;
	for (var k = 0; k < array_length(lines); k++) tr_hecho(lines[k]);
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
	ui_text(label, xx + w / 2, yy + h / 2 - 1, fg, tr_cabe(label, "ps2p", px, w - 10), "center", "ps2p", "middle");
	cv_alpha(1);
	return hov;
}
function fmt_time(t) { var m = floor(t / 60), s = floor(t mod 60); return (m < 10 ? "0" : "") + string(m) + ":" + (s < 10 ? "0" : "") + string(s); }

// ---------- pestaña de mejora (sklTab): no pausa la partida; se compra con clic ----------
global.skl = { hidden: false, last: 0, run: undefined, boxes: [] };
function skl_pc(v) { return string(round(v * 100)); }
/// Lo que da el nivel l (no el total), con los mismos valores que usa la partida.
function skl_gain(sid, l) {
	var B = global.BAL;
	switch (sid) {
		case "st_speed": return "+6% velocidad";
		case "st_hp": return "+22 vida";
		case "st_dmg": return "+" + skl_pc(B.dmgBonus[l] - B.dmgBonus[l - 1]) + "% daño";
		case "st_rate": return "+" + skl_pc(B.rateBonus[l] - B.rateBonus[l - 1]) + "% cadencia";
		case "st_cargo": return "+15% carga de masa";
		case "st_cd": return "-7% recarga de habilidades";
		case "st_regen": return "+0,8 vida/s";
		case "st_magnet": return "+20% alcance de recogida";
		case "st_vision": return "+8% visión";
		case "sc_beacon": return "Balizas +12% radio y duración";
		case "sc_net": return "+1 baliza, -0,7 s recarga";
		case "sc_radar": return "Radar: marca cada " + fmt1(max(3.5, 10 - 1.2 * l)) + " s, radio " + string(360 + 50 * l);
		case "sc_dash": return l < 5 ? "Impulso: -0,45 s, +12% empuje" : "Impulso: +12% empuje";
		case "sc_mark": return l == 1 ? "Balas marcan 1,5 s, +5% daño" : "+0,5 s marca, +5% daño";
		case "hv_fertile": return "Nodos +35% producción, +15 capacidad";
		case "hv_swarm": return "+1 nodo, -4 coste, -0,7 s";
		case "hv_roots": return "Nodos +20% vida, +15% enlace, +40% envío";
		case "hv_rich": return "+8% masa por orbe";
		case "hv_pack": return "+6% al depositar";
		case "hn_cry": return "Grito +14% radio, +0,8 s, -2,5 s recarga";
		case "hn_thirst": return "+5% vida por abatido";
		case "hn_loot": return l == 3 || l == 5 ? "+8% botín, +1 orbe" : "+8% botín";
		case "hn_burst": return (l mod 2 == 1 ? "+2 balas laterales, " : "") + "+" + skl_pc(B.burstBudget[l] - B.burstBudget[l - 1]) + "% daño lateral";
		case "hn_prey": return "+5% daño a marcados, +0,6 s marca";
		case "en_hull": return "+12% vida de edificios";
		case "en_sharp": return "Torres +10% daño, +4% alcance";
		case "en_shop": return l mod 2 == 1 ? "-6% coste de construir" : "-6% coste, +1 límite";
		case "en_aura": return "Aura +25% cura, +12% radio, +15% reparación";
		case "en_colony": return l < 5 ? "Colonia +5% depósito, +8% territorio" : "Colonia +8% territorio";
	}
	return "";
}
/// Mejoras que se pueden comprar ahora: primero las del rol (sin nuevas si no quedan ranuras) y luego los atributos.
function skl_list(p) {
	var run = ST.run, L = [], ab = global.RUN_ABILITIES[$ p.role] ?? [], RS = global.RUN_STATS, owned = 0;
	for (var i = 0; i < array_length(ab); i++) if ((run.cards[$ ab[i].id] ?? 0) > 0) owned++;
	for (var j = 0; j < array_length(ab); j++) { var l = run.cards[$ ab[j].id] ?? 0;
		if (l < ab[j].max && (l > 0 || owned < global.RUN_TUNING.slots)) array_push(L, { sid: ab[j].id, lv: l, mx: ab[j].max, rol: true }); }
	for (var k = 0; k < array_length(RS); k++) { var l2 = run.cards[$ RS[k].id] ?? 0;
		if (l2 < RS[k].max) array_push(L, { sid: RS[k].id, lv: l2, mx: RS[k].max, rol: false }); }
	return L;
}
function skl_toggle() { global.skl.hidden = !global.skl.hidden; if (!global.skl.hidden) sfx_play("treeOpen"); }
function skl_draw(p, vw, vh) {
	var K = global.skl, run = ST.run;
	if (run != K.run) { K.run = run; K.last = 0; K.hidden = false; }
	var pts = run != undefined ? run.skillPoints : 0;
	if (pts > K.last) K.hidden = false;
	K.last = pts;
	if (pts <= 0) return;
	var L = skl_list(p), n = array_length(L);
	if (n == 0) return;
	var X = 8, Y = 132;
	if (K.hidden) {
		var lbl = "Mejorar (" + string(pts) + ")";
		cv_font("silkb", 10); var bw = cv_measure_text(lbl) + 40;
		var hv = ui_btn(X, Y, bw, 34, "skl:open");
		fill_r(X, Y, bw, 34, "#12081f"); fill_r(X + 2, Y + 2, bw - 4, 30, hv ? "#b5ffdc" : "#7dffc4");
		cr_glyph("▲", X + 11, Y + 13, 9, "#12081f");
		ui_text(lbl, X + 27, Y + 17, "#12081f", 10, "left", "silkb", "middle");
		return;
	}
	var W = min(360, floor(vw * 0.46)), cw = floor((W - 17) / 2), tw = cw - 58;
	var rc = (global.ROLES[$ p.role] ?? global.ROLES.hunter).color, rows = [], H = 34;
	for (var i = 0; i < n; i += 2) {
		var row = { h: 30, c: [] };
		for (var c = 0; c < 2 && i + c < n; c++) { var o = L[i + c], g = skl_gain(o.sid, o.lv + 1), nx = "Último nivel";
			if (o.lv + 2 <= o.mx) { var g2 = skl_gain(o.sid, o.lv + 2); nx = g2 == g ? "Luego: lo mismo" : "Luego: " + g2; }
			var A = ui_wrap(g, "silkb", 10.5, tw), E = ui_wrap(nx, "silk", 8.2, tw);
			array_push(row.c, { o: o, a: A, e: E, h: array_length(A) * 11.5 + array_length(E) * 9 });
			row.h = max(row.h, ceil(6 + array_length(A) * 11.5 + array_length(E) * 9)); }
		array_push(rows, row); H += row.h + 3;
	}
	var maxH = vh - 270, over = H > maxH, HH = over ? maxH : H, sc = 0;
	fill_r(X, Y, W, HH, "#7dffc4"); cv_clear_rect(X + 2, Y + 2, W - 4, HH - 4); fill_r(X + 2, Y + 2, W - 4, HH - 4, "rgba(21,10,40,.9)");
	global.hud_rects.skl = [X, Y, W, HH, current_time];
	ui_btn(X, Y, W, HH, "hud:none", false);
	ui_text("Mejora: " + string(pts) + (pts == 1 ? " punto" : " puntos"), X + 7, Y + 16, "#f1e9ff", 10, "left", "silkb", "middle");
	var hx = ui_btn(X + W - 32, Y + 3, 28, 26, "skl:x");
	cv_stroke_style(hx ? "#ffffff" : "#d9c8f7"); cv_line_width(1.6); var xc = X + W - 19, yc = Y + 16;
	cv_begin(); cv_move(xc - 4, yc - 4); cv_line(xc + 4, yc + 4); cv_move(xc + 4, yc - 4); cv_line(xc - 4, yc + 4); cv_stroke();
	if (over) { ui_scroll_update("skl", X, Y + 29, W, HH - 31, H - 34); sc = ui_scroll_get("skl"); ui_clip_begin(X, Y + 29, W, HH - 31); }
	var yy = Y + 29 - sc;
	for (var r = 0; r < array_length(rows); r++) { var R = rows[r];
		for (var q = 0; q < array_length(R.c); q++) {
			var D = R.c[q], xx = X + 7 + q * (cw + 3), hov = ui_btn(xx, yy, cw, R.h, "skl:" + D.o.sid);
			fill_r(xx, yy, cw, R.h, hov ? "#43247d" : "#2a1650"); fill_r(xx, yy, 4, R.h, D.o.rol ? rc : "#68d9aa");
			draw_ico(D.o.sid, xx + 8, yy + round(R.h / 2 - 10), 20);
			var ty = yy + (R.h - D.h) / 2;
			for (var a = 0; a < array_length(D.a); a++) { ui_text(D.a[a], xx + 32, ty + 1, "#f1e9ff", 10.5, "left", "silkb"); ty += 11.5; }
			for (var e = 0; e < array_length(D.e); e++) { ui_text(D.e[e], xx + 32, ty + 1, "#b9a5e6", 8.2, "left", "silk"); ty += 9; }
			ui_text(string(D.o.lv) + "/" + string(D.o.mx), xx + cw - 4, yy + R.h / 2, "#f1e9ff", 8.5, "right", "silk", "middle");
		}
		yy += R.h + 3;
	}
	if (over) ui_clip_end();
}

// ---------- HUD (disposición "hud-v2" del original en PC) ----------
function ico_sprite(name) { var s = asset_get_index("spr_ico_" + name); return (s >= 0 && asset_get_type("spr_ico_" + name) == asset_sprite) ? s : -1; }
function draw_ico(name, xx, yy, size, alpha = 1) {
	var s = ico_sprite(name);
	if (s < 0) return false;
	cv_alpha(alpha); cv_draw_sprite(s, 0, round(xx), round(yy), size, size); cv_alpha(1);
	return true;
}
/// Iconos 12x12 de la herramienta de cada rol (k contorno, m color, l claro, d oscuro, w blanco, y ocre)
global.ROL_GRID = {
	beacon: ["#4fc1ee", ["k..k.ww.k..k",".k.k.ww.k.k.","k..k.ll.k..k","....kllk....","....kmmk....","...kkmmkk...","....kmmk....","...kkmmkk...","...kmmmmk...","..kkmmddkk..","..kmmmmddk..","..kkkkkkkk.."]],
	node: ["#4ddb8f", ["............",".kkk....kkk.","kllmk..kmllk","kllmmkkmmllk",".kmmmmmmmmk.","..kkmmmmkk..","....kmmk....","....kmmk....","....kmmk....","..kkkmmkkk..",".kyyyyyyyyk.",".kkkkkkkkkk."]],
	cry: ["#ff576d", ["............","..........k.",".......kk..k",".....kklmk.k","..kkkklllmk.",".kwwklllmmmk",".kwwklllmmmk","..kkkklllmk.",".....kklmk.k",".......kk..k","..........k.","............"]],
	build: ["#b092f7", ["............","..kkkkkkkk..",".kllllllmmk.",".kllllllmmk.",".kmmmmmmmdk.","..kkkkkkkk..","....kyyk....","....kyyk....","....kyyk....","....kyyk....","....kyyk....","....kkkk...."]],
	"pass": ["#4ddb8f", ["............","............",".kkkk...k...","kllmmk..kk..","klmmmkkkkmk.","kmmmmmmmmmmk","kmmmmdkkkmk.",".kdddk..kk..","..kkk...k...","............","............","............"]]
};
function roleIconSprite(key) {
	if (!variable_global_exists("ROLE_ICO_SPR")) global.ROLE_ICO_SPR = {};
	var s = global.ROLE_ICO_SPR[$ key];
	if (s != undefined) return s;
	var G = global.ROL_GRID[$ key];
	if (G == undefined) return -1;
	var cvs = cv_canvas(12, 12), m = G[0];
	cv_target_push(cvs, true);
	draw_char_rows(G[1], 0, 0, 1, { k: "#0a0611", m: m, l: mixHex(m, "#ffffff", 0.55), d: mixHex(m, "#000000", 0.45), w: "#ffffff", y: "#d99a4a" });
	cv_target_pop();
	s = sprite_create_from_surface(cvs.surf, 0, 0, 12, 12, false, false, 0, 0);
	surface_free(cvs.surf);
	global.ROLE_ICO_SPR[$ key] = s;
	return s;
}
// ---------- preferencias de la interfaz (⚙ HUD) ----------
global.hud_cfg_open = false;
global.hudp = undefined;
function hud_prefs_def() { return { scale: 1, versus: true, radar: true, tools: true, pill: true, squad: true, strip: true }; }
function hud_prefs() {
	if (global.hudp == undefined) {
		global.hudp = hud_prefs_def();
		var g = sget(ayudas(), "hud", undefined);
		if (is_struct(g)) { var k = struct_get_names(global.hudp); for (var i = 0; i < array_length(k); i++) if (g[$ k[i]] != undefined) global.hudp[$ k[i]] = g[$ k[i]]; }
	}
	return global.hudp;
}
function hud_cfg_action(k) {
	var H = hud_prefs();
	switch (k) {
		case "S": H.scale = 0.85; break;
		case "M": H.scale = 1; break;
		case "L": H.scale = 1.2; break;
		case "compacto": H.scale = 0.85; H.pill = false; H.tools = true; H.strip = true; break;
		case "restablecer": global.hudp = hud_prefs_def(); break;
		default: H[$ k] = !H[$ k];
	}
	ayuda_guardar("hud", global.hudp);
}
function hud_cfg_draw(vw) {
	var H = hud_prefs(), W = 270, X = vw - 12 - W, Y = 48, HH = 386;
	hud_caja(X, Y, W, HH, "#0c0616", "#28124a", "#4c2489");
	ui_btn(X, Y, W, HH + 5, "hud:none", false);
	ui_text("INTERFAZ", X + 13, Y + 13, "#f3c349", 8.3);
	var L = [["versus", "Barra de Madres"], ["radar", "MINIMAPA"], ["tools", "Órdenes del minimapa"], ["pill", "Texto de objetivo"], ["squad", "Panel de escuadrón"], ["strip", "Estado de compañeros"]];
	for (var i = 0; i < 6; i++) { var y1 = Y + 30 + i * 37, on = H[$ L[i][0]], hv = ui_btn(X + 13, y1, W - 26, 30, "hcfg:" + L[i][0]);
		cr_rrect(X + 13, y1 + 6, 18, 18, 3, on ? "#4ddb8f" : (hv ? "#e8e4f0" : "#ffffff"));
		if (on) cr_glyph("✓", X + 16, y1 + 9, 12, "#0a2415");
		ui_text(L[i][1], X + 39, y1 + 15, hv ? "#ffffff" : "#d0c1e8", 7.4, "left", "ps2p", "middle"); }
	ui_text("TAMAÑO", X + 13, Y + 251, "#d0c1e8", 7.4);
	var SZ = [["S", 0.85], ["M", 1], ["L", 1.2]];
	for (var s = 0; s < 3; s++) hud_cfg_btn(X + 13 + s * 82.5, Y + 266, 79, SZ[s][0], "hcfg:" + SZ[s][0], H.scale == SZ[s][1]);
	hud_cfg_btn(X + 13, Y + 305, 120, "COMPACTO", "hcfg:compacto", false);
	hud_cfg_btn(X + 137, Y + 305, 120, "RESTABLECER", "hcfg:restablecer", false);
	var N = ui_wrap("Tu vida, carga y habilidades siempre quedan visibles. Esto solo cambia la interfaz, no la partida.", "ps2p", 6.4, W - 26);
	for (var n = 0; n < array_length(N); n++) ui_text(N[n], X + 13, Y + 344 + n * 9.6, "#8fa3b0", 6.4);
}
function hud_cfg_btn(X, Y, W, t, act, on) {
	var hv = ui_btn(X, Y, W, 32, act);
	fill_r(X, Y, W, 32, on ? "#7dffc4" : "#0a0611"); fill_r(X + 2, Y + 2, W - 4, 28, on ? "#17503d" : (hv ? "#321b55" : "#23103f"));
	ui_text(t, X + W / 2, Y + 16, on ? "#ffffff" : "#d0c1e8", 7, "center", "ps2p", "middle");
}
/// Caja redondeada del tema (avisos y configuración): sombra, borde, relleno y filo interior
function hud_caja(X, Y, W, H, bord, bg, filo) {
	cr_rrect(X, Y + 5, W, H, 8, "#07030d");
	cr_rrect(X, Y, W, H, 8, bord);
	cr_rrect(X + 3, Y + 3, W - 6, H - 6, 6, filo);
	cr_rrect(X + 6, Y + 6, W - 12, H - 12, 4, bg);
}
/// Un tamaño S/M/L multiplica la barra de Madres, el minimapa, el escuadrón y la franja de compañeros
function hud_zoom_on(k) { cv_save(); cv_scale(k, k); global.ui_k = k; }
function hud_zoom_off() { cv_restore(); cv_apply_matrix(); global.ui_k = 1; }

/// La interfaz se pinta en dos lienzos (arriba y abajo) por turnos, para que todos los fotogramas cuesten lo mismo: 30 veces por segundo, 20 en táctil
global.hud_fase = 0;
global.hud_cv = undefined;
function hud_draw() {
	var w = view_w(), h = view_h(), D = global.hud_cv, own = global.ui_btns, i;
	if (D != undefined && (D[0].w != ceil(w * global.GUI_K) || D[0].h != ceil(h * global.GUI_K))) { for (i = 0; i < 2; i++) if (surface_exists(D[i].surf)) surface_free(D[i].surf); D = undefined; }
	if (D == undefined) { D = [cv_canvas_k(w, h, global.GUI_K), cv_canvas_k(w, h, global.GUI_K)]; D[0].b = []; D[1].b = []; global.hud_cv = D; }
	perf("");
	for (i = 0; i < 2; i++) { var C = D[i];
		if (global.hud_fase == i || !surface_exists(C.surf)) {
			global.ui_btns = [];
			cv_target_push(C, true);
			if (i == 0) hud_pintar(); else hud_pintar_abajo();
			cv_target_pop();
			C.b = global.ui_btns;
		}
	}
	global.ui_btns = array_concat(own, D[0].b, D[1].b);
	perf("hud:resto"); cv_draw_canvas(D[0], 0, 0, D[0].w / global.GUI_K, D[0].h / global.GUI_K); cv_draw_canvas(D[1], 0, 0, D[1].w / global.GUI_K, D[1].h / global.GUI_K); perf("hud:estampa");
	if (global.IS_TOUCH) tac_draw(w, h);
	global.hud_fase = (global.hud_fase + 1) mod (global.IS_TOUCH ? 3 : 2);
}
function hud_objetivo(p) {
	var am = ST.allyMother;
	if (p.respawnTimer > 0) return ["REAPARECIENDO EN " + fmt1(p.respawnTimer) + "S...", "#ff576d", true];
	if (am.stage == 5) return ["¡MITOSIS FINAL EN " + string(ceil(ST.evoCountdown)) + "S! DEFIENDE LA BASE", "#7dffc4", true];
	if (getCargoRatio(p) > 0.65) return ["¡CARGA ALTA! REGRESA A TU CÉLULA MADRE", "#ffd45e", getCargoRatio(p) > 0.9];
	if (am.stage == 1) return ["GANA: MADRE RIVAL O ETAPA 5 · FALTAN " + string(max(0, ceil(650 - am.biomass))) + " BIO", "#7dffc4", false];
	return [(am.stage == 2 ? "DEFIENDE O EXPLORA" : "NÚCLEO O ATAQUE") + " · FALTAN " + string(max(0, ceil(global.MOTHER_STAGES[am.stage].reqBio - am.biomass))), "#8cd9f8", false];
}
function hud_bar_madre(X, Y, W, frac, col) {
	fill_r(X, Y, W, 7, "#08040f"); fill_r(X + 2, Y + 2, W - 4, 3, "#060b14");
	var fw = (W - 4) * clamp(frac, 0, 1);
	if (fw > 0) { fill_r(X + 2, Y + 2, fw, 3, col); fill_r(X + 2, Y + 2, fw, 1, "rgba(255,255,255,.4)"); }
}
function hud_pintar() {
	var vw = view_w(), vh = view_h(), p = runPlayer(), am = ST.allyMother, em = ST.enemyMother, H = hud_prefs(), k = H.scale;
	if (am == undefined) return;
	if (H.versus) {   // barra de Madres
		hud_zoom_on(k);
		var tw = 460, tx = round(vw / k / 2 - tw / 2) , ty = 4;
		cr_rrect(tx, ty, tw, 25, 8, "#0a1220"); cr_rrect(tx + 2, ty + 2, tw - 4, 21, 6, "#080f1b");
		ui_text_sh("MADRE ALIADA", tx + 10, ty + 5, "#8cd9f8", 6.4); ui_text_sh("ETAPA " + string(am.stage) + "/5", tx + 194, ty + 5, "#ffd45e", 6.4, "right");
		hud_bar_madre(tx + 10, ty + 13, 184, am.hp / am.maxHp, "#4fc1ee");
		ui_text(fmt_time(ST.timeElapsed), tx + tw / 2, ty + 12.5, "#ffffff", 9.6, "center", "ps2p", "middle");
		ui_text_sh("ETAPA " + string(em.stage) + "/5", tx + 266, ty + 5, "#ffd45e", 6.4); ui_text_sh("MADRE RIVAL", tx + 450, ty + 5, "#ff6b7a", 6.4, "right");
		hud_bar_madre(tx + 266, ty + 13, 184, em.hp / em.maxHp, "#ff6b7a");
		hud_zoom_off();
	}
	perf("hud:madres"); org_panel_draw();
	if (p == undefined) return;
	if (H.pill && !global.tut.active) {   // texto de objetivo
		var O = hud_objetivo(p);
		cv_font("ps2p", 7.4); var pw = round(cv_measure_text(txt_clean(O[0]))) + 24, px = round(vw / 2 - pw / 2);
		fill_r(px, 44, pw, 21, O[2] ? O[1] : "#34195d"); fill_r(px + 2, 46, pw - 4, 17, "#080f1b");
		ui_text(O[0], vw / 2, 51, O[1], 7.4, "center");
	}
	// arriba a la derecha: ajustes de la interfaz, sonido y LAB
	var bx = vw - 6 - 40;
	px_button(bx, 4, 40, 38, "LAB", "#46217e", "#f9f7fd", "hud:lab", true, 6.7);
	bx -= 10 + 29;
	px_button(bx, 4, 29, 38, "", "#46217e", "#f9f7fd", "hud:mute", true, 7);
	hud_ico_sonido(bx + 8, 17, global.audio_cfg.muted);
	bx -= 4 + 53;
	px_button(bx, 4, 53, 38, "", "#46217e", "#f9f7fd", "hud:cfg", true, 6.7);
	cr_glyph("⚙", bx + 8, 18, 8, "#f9f7fd"); ui_text("HUD", bx + 22, 22, "#f9f7fd", 6.7, "left", "ps2p", "middle");
	if (global.IS_TOUCH) { bx -= 4 + 70; px_button(bx, 4, 70, 38, ST.autoAim ? "AUTO ON" : "AUTO OFF", ST.autoAim ? "#7dffc4" : "#46217e", ST.autoAim ? "#062113" : "#f9f7fd", "hud:aim", true, 6); }
	perf("hud:botones"); if (H.radar && tut_ok("radar")) hud_radar(vw, vh, H); perf("hud:radar");
	if (H.squad && tut_ok("squad")) hud_squad_panel(p, vh, k);
	if (H.strip) hud_strip(p, vw, k);
	perf("hud:escuadron");
}
/// Segunda mitad: vida y habilidades, mejoras, avisos y ajustes
function hud_pintar_abajo() {
	var vw = view_w(), vh = view_h(), p = runPlayer();
	if (ST.allyMother == undefined || p == undefined) return;
	hud_bottom_dock(p, vw, vh); perf("hud:barra");
	skl_draw(p, vw, vh); perf("hud:mejoras");
	if (ST.squadPending != undefined) hud_recruit_choice(vw, vh);
	hud_toasts(vw);
	if (!global.tut.active) hud_map_banner(vw);
	zona_draw(vw, vh);
	if (global.hud_cfg_open) hud_cfg_draw(vw);
}
function hud_ico_sonido(X, Y, mudo) {
	var R = ["...X...", "..XX...", "XXXX.X.", "XXXX..X", "XXXX.X.", "..XX...", "...X..."], c = mudo ? "#a58cc8" : "#f9f7fd";
	for (var j = 0; j < 7; j++) for (var i = 0; i < (mudo ? 4 : 7); i++) if (string_char_at(R[j], i + 1) == "X") fill_r(X + i * 2, Y + j * 1.6, 2, 1.6, c);
	if (mudo) { fill_r(X + 9, Y + 3, 2, 2, "#ff576d"); fill_r(X + 13, Y + 3, 2, 2, "#ff576d"); fill_r(X + 11, Y + 5, 2, 2, "#ff576d"); fill_r(X + 9, Y + 7, 2, 2, "#ff576d"); fill_r(X + 13, Y + 7, 2, 2, "#ff576d"); }
}
/// Franja de compañeros: función, vida, carga y qué hacen
function hud_strip(p, vw, k) {
	var L = squadMinionsFor(p), n = array_length(L);
	if (n == 0) return;
	hud_zoom_on(k);
	var P = [], tot = -6;
	cv_font("ps2p", 6.7);
	for (var i = 0; i < n; i++) { var m = L[i], hv = m.squadRole == "harvester", t1 = hv ? "REC" : "CAZ", t2 = hv ? string(floor(sget(m, "cargo", 0))) + "/" + string(sget(m, "maxCargo", 40)) : "", t3 = sget(m, "squadState", "SIGUE") ?? "SIGUE";
		var w1 = cv_measure_text(t1), w2 = t2 == "" ? 0 : cv_measure_text(t2) + 5, w3 = cv_measure_text(t3), w = 18 + w1 + 5 + 36 + 5 + w2 + w3;
		array_push(P, [t1, t2, t3, w1, w2, w, hv ? "#4ddb8f" : "#f3c349", clamp(m.hp / max(1, m.maxHp), 0, 1)]); tot += w + 6; }
	var xx = vw / k / 2 - tot / 2;
	for (var j = 0; j < n; j++) { var o = P[j], y0 = 104;
		fill_r(xx, y0, o[5], 17, "#0a0611"); fill_r(xx + 2, y0 + 2, o[5] - 4, 13, "rgba(11,19,33,.88)");
		var cx = xx + 9;
		ui_text(o[0], cx, y0 + 5, o[6], 6.7); cx += o[3] + 5;
		fill_r(cx, y0 + 5, 36, 7, "#2b4a52"); fill_r(cx + 1, y0 + 6, 34, 5, "#050b0d"); fill_r(cx + 1, y0 + 6, 34 * o[7], 5, o[7] < 0.3 ? "#ff576d" : "#4ddb8f"); cx += 41;
		if (o[1] != "") { ui_text(o[1], cx, y0 + 5, "#f9f7fd", 6.7); cx += o[4]; }
		ui_text(o[2], cx, y0 + 5, "#a586d3", 6.7);
		xx += o[5] + 6; }
	hud_zoom_off();
}
/// Casilla redondeada de la barra (.slot). st: "" normal, "rol" con el color y la trama del rol, "pase" punteada
function hud_slot(X, Y, W, H, o) {
	if (global.tut.active) {   // en el tutorial cada control aparece cuando toca
		var G = { "act:dash": "dash", "act:skill": "skill", "act:infector": "inf", "act:role": "role", "hud:build": "build" }, gt = G[$ o.act];
		if (gt != undefined && !tut_ok(gt)) return false;
		if (o.act == "act:pass") return false;
		global.hud_rects[$ o.act] = [X, Y, W, H, current_time];
	}
	var hov = ui_btn(X, Y, W, H, o.act, true), en = o.en, col = o.col, abierto = o.sel && o.st == "rol";
	if (o.st == "") {
		cr_rrect(X, Y + 4, W, H, 10, "#07030d"); cr_rrect(X, Y, W, H, 10, "#0c0616");
		cr_rrect(X + 3, Y + 3, W - 6, H - 6, 7, o.sel ? "#7dffc4" : (en ? "#532991" : "#291745"));
		cr_rrect(X + 6, Y + 6, W - 12, H - 12, 5, o.sel ? "#17503d" : (hov && en ? "#2c1650" : "#1f0e38"));
	} else {
		cr_rrect(X - 2, Y - 2, W + 4, H + 4, 11, "#0a0611");
		cr_rrect(X, Y, W, H, 10, abierto ? "#ffffff" : (o.st == "pase" ? "#14102a" : col));
		cr_rrect(X + 3, Y + 3, W - 6, H - 6, 7, abierto ? col : (hov ? "#221b45" : "#14102a"));
		if (!abierto && o.st == "rol") hud_trama(X + 3, Y + 3, W - 6, H - 6, o.rol);
		if (o.st == "pase" || (!en && !abierto && o.block)) {   // borde discontinuo
			if (o.st != "pase") cr_rstroke(X, Y, W, H, 10, "#14102a", 3);
			cv_line_dash([7, 5]); cr_rstroke(X, Y, W, H, 10, col, 3); cv_line_dash([]);
		}
	}
	var is = o.st == "" ? 30 : 34, ix = round(X + W / 2 - is / 2), iy = Y + (H < 76 ? (global.IS_TOUCH ? 6 : 14) : 19);
	cv_alpha(en ? 1 : 0.5);
	if (is_string(o.ico)) { if (!draw_ico(o.ico, ix, iy, is)) ui_text(o.ico, X + W / 2, iy + is / 2, col, 18, "center", "silkb", "middle"); }
	else if (is_method(o.ico)) o.ico(ix, iy, is);
	else if (o.ico >= 0) { cv_draw_sprite(o.ico, 0, ix, iy, is, is); }
	cv_alpha(1);
	if (o.cd > 0) fill_r(X + 3, Y + 3 + (H - 6) * (1 - o.cd), W - 6, (H - 6) * o.cd, "rgba(8,4,14,.68)");
	var c1 = abierto ? "#0a0611" : (o.st == "" ? "#f9f7fd" : col), c2 = abierto ? "#0a0611" : (o.st == "" ? (o.oro ? "#ffd45e" : (en ? "#7dffc4" : "#ffffff")) : o.col2);
	var sl = ui_wrap(o.sub, "ps2p", 7.7, W - 8), ns = array_length(sl);
	ui_text(o.name, X + W / 2, Y + H - 26 - (ns > 1 ? 4 : 0), c1, 8.3, "center");
	for (var i = 0; i < ns; i++) ui_text(sl[i], X + W / 2, Y + H - 14 + i * 9 - (ns > 1 ? 4 : 0), c2, 7.7, "center");
	if (o.key != "" && !global.IS_TOUCH) {
		cv_font("ps2p", 8); var kw = cv_measure_text(o.key) + 10;
		fill_r(X + 3, Y + 3, kw, 14, o.st == "" ? "#ffd45e" : (abierto ? "#0a0611" : col)); ui_text(o.key, X + 8, Y + 6, abierto ? col : "#0a0611", 8);
	}
	if (o.badge != "") { cv_font("ps2p", 6); var gw = max(14, cv_measure_text(o.badge) + 10);
		fill_r(X + W + 3 - gw, Y - 6, gw, 14, "#0a0611"); fill_r(X + W + 5 - gw, Y - 4, gw - 4, 10, col); ui_text(o.badge, X + W + 3 - gw / 2, Y + 1, "#0a0611", 6, "center", "ps2p", "middle"); }
	return hov;
}
/// Trama de fondo de cada rol: rayas doradas (ING), rojas (CAZ), renglones (EXP) o puntos (REC)
function hud_trama(X, Y, W, H, rol) {
	if (rol == "scout") { for (var i = 0; i < H; i += 6) fill_r(X, Y + i, W, 2, "rgba(79,193,238,.18)"); return; }
	if (rol == "harvester") { for (var j = 3; j < H; j += 7) for (var k = 3; k < W; k += 7) fill_r(X + k - 1, Y + j - 1, 3, 3, "rgba(77,219,143,.3)"); return; }
	var hu = rol == "hunter";
	cv_stroke_style(hu ? "rgba(255,87,109,.26)" : "rgba(243,195,73,.24)"); cv_line_width(hu ? 4 : 5);
	for (var c = 6; c < W + H; c += hu ? 12.7 : 14.1) {
		var x1 = max(0, c - H), y1 = c - x1, x2 = min(W, c), y2 = c - x2;
		cv_begin();
		if (hu) { cv_move(X + W - x1, Y + y1); cv_line(X + W - x2, Y + y2); } else { cv_move(X + x1, Y + y1); cv_line(X + x2, Y + y2); }
		cv_stroke();
	}
}
global.slot_max = {};
function slot_cd(sid, left) {
	var m = global.slot_max;
	m[$ sid] = left > 0 ? max(m[$ sid] ?? 0, left) : 0;
	return left > 0 ? left / m[$ sid] : 0;
}
function slot_def(key, ico, name, sub, act, en = true, cd = 0, sel = false, st = "") {
	return { key: key, ico: ico, name: name, sub: sub, act: act, en: en, cd: cd, sel: sel, st: st, col: "#b092f7", col2: "#e6d9ff", badge: "", oro: false, rol: "", block: false };
}
/// Icono de cada obra: un fotograma de su propio arte (la torre reforzada y la barrera usan su icono pixel)
function obra_ico(type) {
	switch (type) {
		case "turret": return function(X, Y, S) { cv_draw_sprite_part(spr_ing_t3a, 0, 72, 72, 72, X, Y, S, S); };
		case "heal": return function(X, Y, S) { cv_draw_sprite_part(spr_ing_h3, 0, 0, 96, 96, X, Y, S, S); };
		case "colony": return function(X, Y, S) { cv_draw_sprite_part(spr_ing_cra, 0, 48, 64, 48, X, Y + S / 8, S, S * 0.75); };
		case "warehouse": return function(X, Y, S) { cv_draw_sprite_part(spr_ing_wla, 0, 512, 64, 64, X, Y, S, S); };
		case "heavy": return function(X, Y, S) { cv_save(); cv_translate(X + S / 2, Y + S / 2); cv_scale(0.5, 0.5); drawEngStruct("heavy", 0, 0, false, 0.6, 0); cv_restore(); cv_apply_matrix(); };
	}
	return "wall";
}
/// Ayuda de una obra al pasar el ratón: las cifras salen de las constantes de la partida
function obra_info(type, p) {
	var E = global.ROLE_TUNING.engineer, SB = global.SPECIAL_BUILDS, sh = runLv(p, "en_shop"), k = runLv(p, "en_sharp"), cap = floor(sh / 2);
	var vida = string(round(360 * (1 + E.hullPerLv * runLv(p, "en_hull"))));
	switch (type) {
		case "turret": return { c: "#4fc1ee", t: "TORRE", f: "Dispara sola al enemigo más cercano.", r: [["Daño", string(round(22 * (1 + E.sharpDmgPerLv * k))) + " cada 0,85 s"], ["Alcance", string(round(340 * (1 + 0.04 * k)))], ["Vida", vida], ["Límite", string(E.turretTeamMax + cap)]] };
		case "heal": return { c: "#4ddb8f", t: "CURA", f: "Restaura vida a tus aliados cercanos.", r: [["Cura", "16 vida/s"], ["Radio", "190"], ["Solapadas", "cada extra suma x" + fmt1(E.healStack)], ["Vida", vida], ["Límite", string(E.healTeamMax + cap)]] };
		case "colony": return { c: "#f3c349", t: "COLONIA", f: "Amplía tu territorio y sirve de punto de depósito.", r: [["Territorio", "radio " + string(E.territoryColony)], ["Depósito", string(round(100 * colonyDepositEff("ally"))) + "% de eficiencia"], ["Vida", string(SB.colony.hp)], ["Límite", string(E.colonyTeamMax) + " (a " + string(E.colonyMinFromMother) + "+ de la Madre)"]] };
		case "heavy": return { c: "#f9924d", t: "TORRE+", f: "Torre reforzada de largo alcance y daño alto.", r: [["Daño", string(round(SB.heavy.dmg * (1 + E.sharpDmgPerLv * k))) + " cada " + fmt1(SB.heavy.interval) + " s"], ["Alcance", string(round(SB.heavy.range * (1 + 0.04 * k)))], ["Vida", string(SB.heavy.hp)], ["Límite", string(E.heavyTeamMax + cap)]] };
		case "wall": return { c: "#94adb8", t: "BARRERA", f: "Muro temporal que absorbe disparos enemigos.", r: [["Vida", string(SB.wall.hp)], ["Dura", string(SB.wall.life) + " s"], ["Límite", string(E.wallTeamMax + sh)]] };
	}
	return { c: "#4ddb8f", t: "ALMACÉN", f: "Estructura física que guarda la biomasa exclusiva del Ingeniero. Sus Recolectores entregan aquí.", r: [["Capacidad", string(SB.warehouse.capacity)], ["Vida", string(SB.warehouse.hp)], ["Reserva", string(floor(getEngineerStoredBiomass(p)))]] };
}
function obra_tip(type, p, cx, gy, vw) {
	var I = obra_info(type, p), W = 232, F = ui_wrap(I.f, "silk", 10, W - 22), n = array_length(I.r);
	var H = 26 + array_length(F) * 14.5 + n * 14.5 + 6, X = round(clamp(cx - W / 2, 4, vw - W - 4)), Y = round(gy - H - 12);
	fill_r(X - 2, Y - 2, W + 4, H + 4, "#0a0611"); fill_r(X, Y, W, H, I.c); fill_r(X + 2, Y + 2, W - 4, H - 4, "#120b20");
	for (var i = 0; i < 5; i++) { fill_r(cx - 6 + i, Y + H - 2 + i, 12 - i * 2, 1, I.c); if (i < 4) fill_r(cx - 4 + i, Y + H - 2 + i, 8 - i * 2, 1, "#120b20"); }
	ui_text(I.t, X + 11, Y + 9, I.c, 8);
	var yy = Y + 22;
	for (var f = 0; f < array_length(F); f++) { ui_text(F[f], X + 11, yy, "#f4eaff", 10, "left", "silk"); yy += 14.5; }
	yy += 3;
	for (var r = 0; r < n; r++) { ui_text(I.r[r][0], X + 11, yy, "#b5a2dd", 10, "left", "silk"); ui_text(I.r[r][1], X + W - 11, yy, "#ffd45e", 10, "right", "silk"); yy += 14.5; }
}
function hud_vital(X, Y, frac, col, txt) {
	cr_rrect(X, Y, 166, 16, 4, "#05030a"); cr_rrect(X + 2, Y + 2, 162, 12, 3, "#0a0a14");
	var fw = 162 * clamp(frac, 0, 1);
	if (fw >= 2) { cr_rrect(X + 2, Y + 2, fw, 12, 3, col, shadeHex(col, 0.82)); fill_r(X + 4, Y + 3, max(0, fw - 4), 3, "rgba(255,255,255,.35)"); }
	cv_font("ps2p", 6.4); cv_text_align("center"); cv_text_baseline("top");
	var cx = X + 83, y1 = Y + 5;
	cv_fill_style("#05030a"); cv_fill_text(txt, cx - 1, y1); cv_fill_text(txt, cx + 1, y1); cv_fill_text(txt, cx, y1 - 1); cv_fill_text(txt, cx, y1 + 1);
	cv_fill_style("#ffffff"); cv_fill_text(txt, cx, y1);
}
global.build_open = false;
function hud_bottom_dock(p, vw, vh) {
	var isEng = p.role == "engineer", rdef = global.ROLES[$ p.role] ?? global.ROLES.hunter, RT = global.ROLE_TUNING;
	// vida, carga y nivel, abajo a la izquierda
	var bx = 8, by = vh - 95;
	fill_r(bx, by, 210, 78, "#0a0611"); fill_r(bx + 2, by + 2, 206, 74, "#080f1b");
	var ix = bx + 10, tx = bx + 34;
	fill_r(ix + 6, by + 9, 6, 18, "#7dffc4"); fill_r(ix, by + 15, 18, 6, "#7dffc4");
	hud_vital(tx, by + 9, p.hp / p.maxHp, "#7dffc4", string(max(0, ceil(p.hp))) + "/" + string(p.maxHp));
	cr_rrect(ix + 2, by + 34, 14, 12, 4, "#ffd45e"); fill_r(ix + 3, by + 32, 3, 3, "#ffd45e"); fill_r(ix + 12, by + 32, 3, 3, "#ffd45e"); fill_r(ix + 5, by + 37, 4, 3, "#fff3c4");
	hud_vital(tx, by + 31, getCargoRatio(p), "#ffd45e", string(floor(p.cargo)) + "/" + string(p.maxCargo));
	var run = ST.run;
	if (run != undefined) {
		var maxed = run.level >= global.RUN_TUNING.maxLevel;
		cr_rrect(ix, by + 52, 18, 18, 5, "#05030a"); cr_rrect(ix + 2, by + 54, 14, 14, 3, "#b092f7");
		ui_text(string(run.level), ix + 9.5, by + 61.5, "#1c102e", 5.5, "center", "ps2p", "middle");
		hud_vital(tx, by + 53, maxed ? 1 : run.xp / run.need, "#b092f7", maxed ? "NIVEL MÁXIMO" : string(floor(run.xp)) + "/" + string(run.need) + " XP");
	}
	// barra de habilidades, abajo al centro
	var G1 = [], G2 = [], r = global.RACES[$ p.race];
	var skMap = { amoeba: "skill_amoeba", virus: "skill_virus", fungus: "skill_fungus", parasite: "skill_parasite", leukocyte: "skill_leuko" };
	var skIco = skMap[$ kitOf(p.race)] ?? "skill_amoeba", nv = p.raceLvl >= 2;
	array_push(G1, slot_def("ESPACIO", skIco, r.skillName, !nv ? "NIV 2" : (p.skillCooldown > 0 ? fmt1(p.skillCooldown) + "s" : "LISTO"), "act:skill", nv && p.skillCooldown <= 0, nv ? slot_cd("skill", p.skillCooldown) : 0));
	array_push(G1, slot_def("SHIFT", "dash", "IMPULSO", p.dashCooldown > 0 ? fmt1(p.dashCooldown) + "s" : "LISTO", "act:dash", p.dashCooldown <= 0, slot_cd("dash", p.dashCooldown)));
	if (PF.inventory.infectors > 0) array_push(G1, slot_def("Q", "inject", "Inyectar", "x" + string(PF.inventory.infectors), "act:infector"));
	array_push(G1, slot_def("E", "auto", "Auto", ST.autoFire ? "ON" : "OFF", "act:autofire", true, 0, ST.autoFire));
	if (ST.squadNearby != undefined && ST.squadPending == undefined) array_push(G1, slot_def("", "squad", "RECLUTAR", "MINION", "act:recruit"));
	var ui = global.ROLE_TOOL_UI[$ p.role];
	if (isEng) { var so = slot_def("", roleIconSprite("build"), "OBRAS", global.build_open ? "CERRAR" : "ABRIR", "hud:build", true, 0, global.build_open, "rol"); so.rol = "engineer"; so.col = rdef.color; array_push(G2, so); }
	else if (ui != undefined) {
		var st = roleToolStatus(p), pl = ST.placingRoleTool != undefined, C2 = { scout: "#bfeaff", harvester: "#c9ffe0", hunter: "#ffc0c9" };
		var sr = slot_def("R", roleIconSprite(ui.ico), pl ? "CANCELAR" : st.label, pl ? "ELIGE" : (st.ready ? "LISTO" : (st.cd > 0 ? fmt1(st.cd) + "s" : (st.reason == "FALTA CARGA" ? "CARGA " + string(st.cost) : st.reason))), "act:role", st.ready || pl, st.cdMax > 0 ? st.cd / st.cdMax : 0, pl, "rol");
		sr.rol = p.role; sr.col = rdef.color; sr.col2 = C2[$ p.role] ?? "#e6d9ff"; sr.badge = st.max > 0 ? string(st.count) + "/" + string(st.max) : ""; sr.block = !st.ready && st.cd <= 0;
		array_push(G2, sr);
	}
	var mp = massPassStatus(p);
	if (mp.show) { var sp = slot_def("F", roleIconSprite("pass"), "PASAR", mp.ready ? "+" + string(mp.amount) : mp.reason, "act:pass", mp.ready, 0, false, mp.ready ? "rol" : "pase"); sp.col = "#4ddb8f"; sp.col2 = "#d6ffe9"; sp.badge = mp.ready ? "+" + string(mp.amount) : ""; array_push(G2, sp); }
	var sw = vh < 640 ? 64 : 78, sh = vh < 640 ? 66 : 80, n1 = array_length(G1), n2 = array_length(G2);
	var barW = 20 + n1 * sw + (n1 - 1) * 4 + n2 * (sw + 10), sx = global.IS_TOUCH ? vw - barW - 118 : round(vw / 2 - barW / 2), sy = vh - 8 - sh - 16;   // en táctil, a mano del pulgar derecho
	fill_r(sx, sy, barW, sh + 16, "#0a0611"); cv_clear_rect(sx + 2, sy + 2, barW - 4, sh + 12); fill_r(sx + 2, sy + 2, barW - 4, sh + 12, "rgba(8,15,27,.6)");
	var cx = sx + 10;
	for (var i = 0; i < n1; i++) { hud_slot(cx, sy + 8, sw, sh, G1[i]); cx += sw + 4; }
	cx += 6;
	for (var j = 0; j < n2; j++) { hud_slot(cx, sy + 8, sw, sh, G2[j]); cx += sw + 10; }
	// obras del Ingeniero: se despliegan encima
	if (!isEng || !global.build_open || !tut_ok("build")) return;
	var canBuild = ST.allyMother.stage >= 2, SB = global.SPECIAL_BUILDS;
	var B = [["turret", "1", "TORRE", 60], ["heal", "2", "CURA", 70], ["colony", "4", "COLONIA", SB.colony.cost], ["heavy", "5", "TORRE+", SB.heavy.cost], ["wall", "6", "BARRERA", SB.wall.cost], ["warehouse", "7", "Almacén", SB.warehouse.cost]];
	var mult = rdef.organCostMult * (1 - RT.engineer.shopPerLv * runLv(p, "en_shop")), gw = 20 + 6 * sw + 20, gx = global.IS_TOUCH ? vw - gw - 118 : round(vw / 2 - gw / 2), gy = sy - 8 - (sh + 16), tip = -1;
	fill_r(gx, gy, gw, sh + 16, "#0a0611"); fill_r(gx + 2, gy + 2, gw - 4, sh + 12, "#08101c");
	for (var b = 0; b < 6; b++) { var e = B[b], o = slot_def(e[1], obra_ico(e[0]), e[2], string(round(e[3] * mult)), "build:" + e[0], canBuild, 0, ST.placingOrganType == e[0]); o.oro = true;
		if (hud_slot(gx + 10 + b * (sw + 4), gy + 8, sw, sh, o)) tip = b; }
	if (tip >= 0) obra_tip(B[tip][0], p, gx + 10 + tip * (sw + 4) + sw / 2, gy, vw);
}
global.radar_px = [0, 0, 118];
function hud_radar(vw, vh, H) {
	var k = H.scale, meR = runPlayer(), s = 118;
	var tools = H.tools && !(meR != undefined && ST.allyMother.stage < 3 && array_length(squadMinionsFor(meR)) == 0);   // al principio las órdenes estorban
	var bw = tools ? 170 : 126, bh = tools ? 197 : 126, bx = vw / k - 6 - bw, by = 40;
	if (!global.sq_open && array_length(ST.battlePets) > 0) by = 64;
	hud_zoom_on(k);
	cr_rrect(bx, by, bw, bh, 8, "#0a1220"); cr_rrect(bx + 2, by + 2, bw - 4, bh - 4, 6, "#0a1322");
	var rx = bx + (bw - s) / 2, ry = by + 4;
	renderPixelRadar(rx, ry, s);
	global.radar_px = [rx * k, ry * k, s * k];
	ui_btn(rx, ry, s, s, "radar");
	if (tools) {
		var keys = ["support", "collect", "danger", "rally", "defend"], ty = by + 127;
		for (var i = 0; i < 6; i++) {
			var cx = bx + 4 + (i mod 3) * 55, cy = ty + floor(i / 3) * 27, isClear = i == 5, kk = isClear ? "" : keys[i];
			var on = !isClear && ST.tacticalMarkerMode == kk, hov = ui_btn(cx, cy, 52, 24, isClear ? "tm:clear" : "tm:" + kk);
			cr_rrect(cx, cy, 52, 24, 3, on ? "#f3c349" : "#465664"); cr_rrect(cx + 1, cy + 1, 50, 22, 2, on ? "#44331a" : (hov ? "#2a2340" : "#171321"));
			var c = on ? "#ffe39a" : "#c9d4df";
			if (isClear) { cv_stroke_style(c); cv_line_width(1.4); cv_begin(); cv_move(cx + 5, cy + 10); cv_line(cx + 9, cy + 14); cv_move(cx + 9, cy + 10); cv_line(cx + 5, cy + 14); cv_stroke(); }
			ui_text(isClear ? "BORRAR" : global.MARKER_NAMES[$ kk], cx + (isClear ? 30 : 26), cy + 12, c, 7, "center", "silkb", "middle");
		}
		var hint = ST.tacticalHint != "" ? ST.tacticalHint : "Elige una orden y toca el minimapa";
		ui_text(hint, bx + bw / 2, by + 183, "#9ba9b9", 6, "center", "silk");
	}
	var B = sget(ST, "mapBanner", undefined);   // nombre del escenario, solo al principio
	if (B != undefined && sget(B, "tag", 0) > 0) { var nm = string_upper(mapTheme().short); cv_font("ps2p", 6); var nw = cv_measure_text(nm) + 10; cv_alpha(clamp(B.tag / 0.6, 0, 1));
		fill_r(bx + bw / 2 - nw / 2, by + bh + 3, nw, 10, "#0a0611"); ui_text(nm, bx + bw / 2, by + bh + 5, mapTheme().accent, 6, "center"); cv_alpha(1); }
	hud_zoom_off();
}
global.sq_open = true;
function hud_retrato(pt, X, Y, S, r) {
	cr_rrect(X, Y, S, S, 8, "#363c4c"); cr_rrect(X + 2, Y + 2, S - 4, S - 4, 6, "#0f1b2f");
	drawHabitatFauna({ type: pt.type, x: X + S / 2, y: Y + S / 2, size: r, color: pt.color, accent: sget(pt, "accent", pt.color), angle: 0, level: pt.level, maxLevel: sget(pt, "maxLevel", 10), domesticVariant: sget(pt, "domesticVariant", false) }, ST.timeElapsed);
}
function hud_squad_panel(p, vh, k) {
	var allies = [], mine = squadMinionsFor(p), pets = [];
	for (var i = 0, _q1 = ST.agents; i < array_length(_q1); i++) if (_q1[i].team == "ally") array_push(allies, _q1[i]);
	for (var j = 0, _q2 = ST.battlePets; j < array_length(_q2); j++) if (_q2[j].hp > 0) array_push(pets, _q2[j]);
	var np = array_length(pets), X = 6, Y = 6;
	var titulo = np > 0 ? "MASCOTAS (" + string(np) + ")" : "ESCUADRÓN (" + string(array_length(allies)) + ")";
	hud_zoom_on(k);
	if (!global.sq_open) {
		if (np == 0) {   // solo la etiqueta
			cv_font("ps2p", 6.4); var lw = cv_measure_text(titulo) + 32, hv0 = ui_btn(X, Y, lw, 30, "sq:toggle");
			cr_rrect(X, Y, lw, 30, 8, "#60458b"); cr_rrect(X + 2, Y + 2, lw - 4, 26, 6, hv0 ? "#241d33" : "#171321");
			ui_text(titulo, X + 9, Y + 15, "#f3c349", 6.4, "left", "ps2p", "middle"); cr_glyph("▾", X + lw - 17, Y + 11, 8, "#c5b4ec");
		} else {   // fichas mini: retrato y vida
			var ww = 28 + np * 46;
			cr_rrect(X, Y, ww, 60, 12, "#23273a"); cr_rrect(X + 2, Y + 2, ww - 4, 56, 10, "#0a1220");
			for (var q = 0; q < np; q++) { var pt = pets[q], cx = X + 5 + q * 46;
				cr_rrect(cx, Y + 5, 42, 50, 10, "#2b2c40"); cr_rrect(cx + 2, Y + 7, 38, 46, 8, "#0a0a18");
				hud_retrato(pt, cx + 4, Y + 9, 34, 10);
				var f0 = pt.hp / max(1, pt.maxHp); fill_r(cx + 4, Y + 46, 34, 6, "#05030a"); fill_r(cx + 6, Y + 48, 30 * f0, 2, f0 < 0.25 ? "#ff576d" : (f0 < 0.55 ? "#ffd45e" : "#7dffc4")); }
			ui_btn(X, Y, ww, 60, "sq:toggle"); cr_glyph("▾", X + ww - 18, Y + 12, 8, "#c5b4ec");
		}
		hud_zoom_off();
		return;
	}
	var W = 290, na = array_length(allies), nm = array_length(mine), HH = 34 + na * 11 + 22 + nm * 24 + np * 74 + 4;
	cr_rrect(X, Y, W, HH, 12, "#2b2f42"); cr_rrect(X + 2, Y + 2, W - 4, HH - 4, 10, "#080f1c");
	ui_btn(X, Y, W, HH, "sq:none", false);
	var hov = ui_btn(X + 5, Y + 5, 280, 24, "sq:toggle");
	cr_rrect(X + 5, Y + 5, 280, 24, 8, "#31384a"); cr_rrect(X + 7, Y + 7, 276, 20, 6, hov ? "#152640" : "#0a1424");
	ui_text(titulo, X + 13, Y + 17, "#ffd45e", 8, "left", "ps2p", "middle"); cr_glyph("▾", X + W - 21, Y + 13, 8, "#c5b4ec");
	var ry = Y + 34;
	for (var a = 0; a < na; a++) { var ag = allies[a], rl = global.ROLES[$ ag.role] ?? global.ROLES.hunter, down = ag.respawnTimer > 0;
		ui_text("[" + rl.tag + "]", X + 7, ry, rl.color, 7.4); ui_text(ag.name, X + 52, ry, "#f9f7fd", tr_cabe(ag.name, "ps2p", 7.4, 78));
		ui_text(down ? "CAÍDO" : "CARGA " + string(floor(ag.cargo)), X + 194, ry, down ? "#ff576d" : "#4ddb8f", 7.4, "right"); ry += 11; }
	fill_r(X + 7, ry + 1, 187, 1, "#2a1a44");
	ry += 8;
	ui_text("ACOMPAÑANTES " + string(nm) + "/2", X + 7, ry, "#f3c349", 7.4); ry += 14;
	for (var m = 0; m < nm; m++) { var mn = mine[m], hv = mn.squadRole == "harvester", stt = mn[$ "stats"], rr = stt != undefined ? global.RACES[$ stt.look] : undefined;
		ui_text("UNIDAD " + string(m + 1) + " · " + (hv ? "RECOLECTOR" : "CAZADOR") + " · " + (rr != undefined ? rr.name : "UNIDAD"), X + 7, ry, "#e7ddf5", 6.4);
		ui_text(string(ceil(mn.hp)) + "/" + string(round(mn.maxHp)) + " HP" + (hv ? " · " + string(floor(sget(mn, "cargo", 0))) + "/" + string(sget(mn, "maxCargo", 40)) : ""), X + 7, ry + 10, "#a586d3", 6.4);
		var rh = ui_btn(X + W - 66, ry, 58, 17, "sq:release:" + string(m));
		fill_r(X + W - 66, ry, 58, 17, "#ff576d"); fill_r(X + W - 64, ry + 2, 54, 13, rh ? "#5a1a2a" : "#2a1020"); ui_text("LIBERAR", X + W - 37, ry + 9, "#ffd0d6", 6.2, "center", "ps2p", "middle");
		ry += 24; }
	for (var b = 0; b < np; b++) { var pet = pets[b], hp = pet.hp / max(1, pet.maxHp), y0 = ry;
		cr_rrect(X + 5, y0, 280, 68, 10, "#2b2c40"); cr_rrect(X + 7, y0 + 2, 276, 64, 8, "#090a16");
		hud_retrato(pet, X + 13, y0 + 10, 46, 14);
		var x1 = X + 67, x2 = X + W - 14, bw = x2 - x1;
		ui_text(string(sget(pet, "name", pet.type)), x1, y0 + 9, "#f9f7fd", 8); ui_text("NV " + string(pet.level) + " +" + string(sget(pet, "mLvl", 0)) + "/5", x2, y0 + 10, "#8cd9f8", 6.4, "right");
		ui_text("VIDA", x1, y0 + 21, "#a586d3", 6.4); ui_text(string(ceil(pet.hp)) + "/" + string(round(pet.maxHp)), x2, y0 + 21, "#7dffc4", 6.4, "right");
		fill_r(x1, y0 + 29, bw, 8, "#05030a"); fill_r(x1 + 2, y0 + 31, (bw - 4) * hp, 4, hp < 0.25 ? "#ff576d" : (hp < 0.55 ? "#ffd45e" : "#7dffc4"));
		var xp = pet.mXp, mxd = pet.mLvl >= 5; if (mxd) xp = 40;
		ui_text("EXP", x1, y0 + 41, "#a586d3", 6.4); ui_text(mxd ? "MÁX" : string(floor(xp)) + "/40", x2, y0 + 41, "#b092f7", 6.4, "right");
		fill_r(x1, y0 + 49, bw, 8, "#05030a"); fill_r(x1 + 2, y0 + 51, (bw - 4) * clamp(xp / 40, 0, 1), 4, "#b092f7");
		ry += 74; }
	hud_zoom_off();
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
	var T = ST.toasts, yy = y0 ?? 58, mw = min(vw * 0.58, 560);
	for (var i = 0; i < array_length(T); i++) { var t = T[i];
		var msg = txt_clean(t.msg), lines = ui_wrap(msg, "ps2p", 8.6, mw - 30), w = 0;
		for (var l = 0; l < array_length(lines); l++) w = max(w, cv_measure_text(lines[l]));
		w = round(w) + 30; var h = 20 + array_length(lines) * 11, xx = round(vw / 2 - w / 2);
		cv_alpha(clamp(t.life / 0.22, 0, 1));
		hud_caja(xx, yy, w, h, "#4fc1ee", "#28124a", "#4c2489");
		for (var l2 = 0; l2 < array_length(lines); l2++) ui_text(lines[l2], vw / 2, yy + 11 + l2 * 11, "#f9f7fd", 8.6, "center");
		cv_alpha(1);
		yy += h + 11; }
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
	for (var _q3 = ST.toasts, i = array_length(_q3) - 1; i >= 0; i--) { _q3[i].life -= dt; if (_q3[i].life <= 0) array_delete(_q3, i, 1); }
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
	global.hud_cfg_open = false; global.build_open = false;
	simulateAwayHabitatRaid(away);
	saveProfile();
}

// ---------- acciones de botones ----------
function ui_action(act) {
	var p = runPlayer();
	var parts = string_split(act, ":");
	tour_pulsado(act);
	switch (parts[0]) {
		case "orgup": org_upgrade(parts[1]); break;
		case "hud":
			if (parts[1] == "lab") returnToLab();
			else if (parts[1] == "cfg") global.hud_cfg_open = !global.hud_cfg_open;
			else if (parts[1] == "aim") toggleAutoAim();
			else if (parts[1] == "mute") audio_toggle_mute();
			else if (parts[1] == "build") global.build_open = !global.build_open;
			break;
		case "skl":
			if (parts[1] == "x") global.skl.hidden = true;
			else if (parts[1] == "open") global.skl.hidden = false;
			else runBuySkill(parts[1]);
			break;
		case "tut": tut_action(parts[1]); break;
		case "hcfg": hud_cfg_action(parts[1]); break;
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
	var rx = global.radar_px[0], ry = global.radar_px[1], s = global.radar_px[2];
	var wx = clamp((ST.mouse.x - rx) / s * global.WORLD_SIZE, 0, global.WORLD_SIZE), wy = clamp((ST.mouse.y - ry) / s * global.WORLD_SIZE, 0, global.WORLD_SIZE);
	if (!isPointVisibleToAlly(wx, wy)) { ST.tacticalHint = "Solo puedes marcar zonas descubiertas"; return; }
	array_push(ST.tacticalMarkers, { id: "tm_" + string(current_time) + "_" + string(irandom(9999)), kind: ST.tacticalMarkerMode, x: wx, y: wy, life: 32, maxLife: 32, team: "ally" });
	if (array_length(ST.tacticalMarkers) > 5) array_delete(ST.tacticalMarkers, 0, 1);
	var k = ST.tacticalMarkerMode;
	ST.tacticalMarkerMode = undefined;
	ST.tacticalHint = "Orden enviada · dura 32 s";
	pushToast("Orden táctica: " + global.MARKER_NAMES[$ k]);
}
