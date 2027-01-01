/// scr_hud — HUD de partida dibujado con el lienzo: barra de Madres, píldora de objetivo, barras del jugador,
/// habilidades, construcción, panel de MEJORAS, radar con órdenes tácticas, avisos, banner del mapa y fin de partida.
/// Los botones se registran al dibujar y se pulsan en el paso siguiente (ui_click).

global.ui_btns = [];
global.ui_prev = [];
global.ui_hover = undefined;
global.ui_k = 1;      // zoom de la interfaz mientras se dibuja un panel ampliado

// ---------- utilidades ----------
/// Quita los caracteres que las fuentes pixel no tienen (emojis y selectores de variante)
function txt_clean(s) {
	s = string(s);
	if (string_byte_length(s) == string_length(s)) return string_trim(s);   // solo ASCII: nada que quitar
	var ya = global.txt_limpio[? s];
	if (ya != undefined) return ya;
	var ent = s, out = "", n = string_length(s);
	for (var i = 1; i <= n; i++) { var ch = string_char_at(s, i), o = ord(ch);
		if (o > 0xFFFF || (o >= 0xFE00 && o <= 0xFE0F) || (o >= 0xD800 && o <= 0xDFFF) || o == 0x200D) continue;
		out += ch; }
	out = string_trim(out);
	if (ds_map_size(global.txt_limpio) > 3000) ds_map_clear(global.txt_limpio);
	global.txt_limpio[? ent] = out;
	return out;
}
global.txt_limpio = ds_map_create();
global.txt_lineas = ds_map_create();   // párrafos ya partidos; se vacía al cambiar de idioma o de tamaño de pantalla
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
	var clave = font + string(px) + "|" + string(maxw) + (global.tr_off > 0 ? "|x|" : "|t|") + (global.fb_lista ? "l" : "") + string(str), ya = global.txt_lineas[? clave];
	if (ya != undefined) return array_concat(ya, []);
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
	if (ds_map_size(global.txt_lineas) > 1500) ds_map_clear(global.txt_lineas);
	global.txt_lineas[? clave] = array_concat(lines, []);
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
function skl_toggle() { mob_abre(); }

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
/// Escala de la interfaz de partida. En teléfonos bajos la interfaz general se encoge para tener 480 de alto; los mandos no, para que se toquen bien
function hud_k() { return global.IS_TOUCH ? min(hud_prefs().scale * global.tac.hudk, view_w() / 640, view_h() / 340) : hud_prefs().scale; }
/// Altura desde la que caben los textos de arriba al centro
function hud_techo() { return global.IS_TOUCH ? round(50 * hud_k()) : (hud_chico() ? 48 : 58); }
/// Borde derecho de lo que hay arriba a la izquierda: minimapa y caras del equipo
function hud_izq() {
	var H = hud_prefs(), x0 = H.radar && tut_ok("radar") ? (global.IS_TOUCH ? 168 : 138) : 8, n = 0;
	if (H.squad && tut_ok("squad")) for (var i = 0; i < array_length(ST.agents); i++) if (ST.agents[i].team == "ally" && !ST.agents[i].isPlayer) n++;
	return x0 + (n > 0 ? n * 42 : 32) + 4;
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
function hud_cfg_draw(vw, vh) {
	var H = hud_prefs(), W = 560, HH = 308, X = round(vw / 2 - W / 2), Y = round(vh / 2 - HH / 2), i, hv;
	ui_btn(0, 0, vw, vh, "hud:cerrar"); fill_r(0, 0, vw, vh, "rgba(4,6,14,.65)");
	ui_btn(X, Y, W, HH, "hud:none", false);
	cr_rrect(X, Y, W, HH, 10, "#8a6a2c"); cr_rrect(X + 2, Y + 2, W - 4, HH - 4, 8, "#150f26");
	ui_text("AJUSTES", X + 16, Y + 27, "#f3c349", 9, "left", "ps2p", "middle");
	hv = ui_btn(X + 510, Y + 10, 34, 34, "hud:cfg");
	cr_rrect(X + 510, Y + 10, 34, 34, 8, "#4b3a8a"); cr_rrect(X + 512, Y + 12, 30, 30, 6, hv ? "#321b55" : "#23103f");
	ui_text("×", X + 527, Y + 27, "#f3c349", 16, "center", "cifras", "middle");
	fill_r(X + 16, Y + 52, 528, 1, "#5a4720");
	var L = [["versus", "Barra de Madres"], ["radar", "MINIMAPA"], ["tools", "Órdenes del minimapa"], ["pill", "Texto de objetivo"], ["squad", "Panel de escuadrón"], ["strip", "Estado de compañeros"]];
	for (i = 0; i < 6; i++) { var x1 = X + (i < 4 ? 16 : 288), y1 = Y + (i < 4 ? 57 + i * 36 : 203 + (i - 4) * 36), on = H[$ L[i][0]]; hv = ui_btn(x1, y1, 256, 32, "hcfg:" + L[i][0]);
		cr_rrect(x1, y1 + 7, 18, 18, 3, on ? "#4ddb8f" : (hv ? "#e8e4f0" : "#ffffff"));
		if (on) cr_glyph("✓", x1 + 3, y1 + 10, 12, "#0a2415");
		ui_text(L[i][1], x1 + 26, y1 + 16, hv ? "#ffffff" : "#e8e0f7", 9, "left", "ps2p", "middle"); }
	ui_text("TAMAÑO", X + 16, Y + 202, "#e8e0f7", 9);
	var SZ = [["S", 0.85], ["M", 1], ["L", 1.2]];
	for (i = 0; i < 3; i++) hud_cfg_btn(X + 16 + i * 86.5, Y + 218, 83, SZ[i][0], "hcfg:" + SZ[i][0], H.scale == SZ[i][1]);
	hud_cfg_btn(X + 16, Y + 254, 126, "COMPACTO", "hcfg:compacto", false);
	hud_cfg_btn(X + 146, Y + 254, 126, "RESTABLECER", "hcfg:restablecer", false);
	hud_cfg_ancho(X + 288, Y + 57, tr("SONIDO") + ": " + (global.audio_cfg.muted ? "NO" : tr("SÍ")), "hud:mute", "#4b3a8a", "#ffffff");
	hud_cfg_ancho(X + 288, Y + 101, tr("APUNTADO AUTOMÁTICO") + ": " + (ST.autoAim ? tr("SÍ") : "NO"), "hud:aim", "#4b3a8a", "#ffffff");
	hud_cfg_ancho(X + 288, Y + 151, tr("SALIR AL LABORATORIO"), "hud:lab", "#ff576d", "#ffb3bd");
}
function hud_cfg_ancho(X, Y, t, act, borde, col) {
	var hv = ui_btn(X, Y, 256, 38, act);
	cr_rrect(X, Y, 256, 38, 6, borde); cr_rrect(X + 2, Y + 2, 252, 34, 4, hv ? "#321b55" : "#23103f");
	cr_crudo(t, X + 128, Y + 19, col, 8, "center", "middle", "ps2p", 244);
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
	ping_bordes(w, h);
	perf("hud:resto"); cv_draw_canvas(D[0], 0, 0, D[0].w / global.GUI_K, D[0].h / global.GUI_K); cv_draw_canvas(D[1], 0, 0, D[1].w / global.GUI_K, D[1].h / global.GUI_K); perf("hud:estampa");
	ping_draw(w, h);
	hud_fuego(w, h);
	if (global.IS_TOUCH) tac_draw();
	global.hud_fase = (global.hud_fase + 1) mod (global.IS_TOUCH ? 3 : 2);
}
/// El objetivo solo sale si importa: reaparición, final o carga alta
function hud_pill_visible(p) { return hud_prefs().pill && !global.tut.active && (p.respawnTimer > 0 || ST.allyMother.stage == 5 || getCargoRatio(p) > 0.65); }
function hud_objetivo(p) {
	var am = ST.allyMother;
	if (p.respawnTimer > 0) return ["REAPARECIENDO EN " + fmt1(p.respawnTimer) + "S...", "#ff576d", true];
	if (am.stage == 5) return ["¡MITOSIS FINAL EN " + string(ceil(ST.evoCountdown)) + "S! DEFIENDE LA BASE", "#7dffc4", true];
	if (getCargoRatio(p) > 0.65) return ["¡CARGA ALTA! REGRESA A TU CÉLULA MADRE", "#ffd45e", getCargoRatio(p) > 0.9];
	if (am.stage == 1) return ["GANA: MADRE RIVAL O ETAPA 5 · FALTAN " + string(max(0, ceil(650 - am.biomass))) + " BIO", "#7dffc4", false];
	return [(am.stage == 2 ? "DEFIENDE O EXPLORA" : "NÚCLEO O ATAQUE") + " · FALTAN " + string(max(0, ceil(global.MOTHER_STAGES[am.stage].reqBio - am.biomass))), "#8cd9f8", false];
}
// ---------- piezas del HUD (1.9.184) ----------
/// Pantallas bajas: barra de Madres y avisos en pequeño
function hud_chico() { return view_h() <= 500 || view_w() <= 600; }
/// Número con contorno fino, como en la barra de Madres
function hud_num(t, xx, yy, px) {
	cv_font("cifras", px); cv_text_align("center"); cv_text_baseline("middle");
	cv_fill_style("#000000"); cv_fill_text(t, xx + 1, yy + 1); cv_fill_text(t, xx - 1, yy); cv_fill_text(t, xx, yy - 1);
	cv_fill_style("#ffffff"); cv_fill_text(t, xx, yy);
}
/// Borra lo que queda fuera de un círculo dentro de su lienzo (caras recortadas en redondo)
function cv_borra_fuera(cx, cy, r, R) {
	gpu_set_blendmode_ext(bm_zero, bm_zero);
	draw_primitive_begin(pr_trianglestrip);
	for (var i = 0; i <= 40; i++) { var a = TAU * i / 40, c = cos(a), s = sin(a); draw_vertex_color(cx + c * r, cy + s * r, c_black, 0); draw_vertex_color(cx + c * R, cy + s * R, c_black, 0); }
	draw_primitive_end();
	cv_target_blend();
}
/// Borra la esquina de un lienzo fuera del arco de radio r con centro (cx, cy). ex, ey: el vértice de la esquina
function cv_borra_esquina(ex, ey, cx, cy, r, a0) {
	gpu_set_blendmode_ext(bm_zero, bm_zero);
	draw_primitive_begin(pr_trianglefan);
	draw_vertex_color(ex, ey, c_black, 0);
	for (var i = 0; i <= 10; i++) { var a = a0 + pi / 2 * i / 10; draw_vertex_color(cx + cos(a) * r, cy + sin(a) * r, c_black, 0); }
	draw_primitive_end();
	cv_target_blend();
}
/// Deja translúcido lo ya pintado en un rectángulo del lienzo
function cv_atenua(X, Y, W, H, a) {
	gpu_set_blendmode_ext(bm_zero, bm_src_alpha);
	draw_primitive_begin(pr_trianglestrip);
	draw_vertex_color(X, Y, c_black, a); draw_vertex_color(X + W, Y, c_black, a); draw_vertex_color(X, Y + H, c_black, a); draw_vertex_color(X + W, Y + H, c_black, a);
	draw_primitive_end();
	cv_target_blend();
}
global.hud_caritas = {};
/// Cara de una célula recortada en redondo (radio rc), repintada unas 8 veces por segundo. r y esc: tamaño del dibujo
function hud_carita(key, a, cx, cy, S, rc, r, esc, gris = false) {
	var Q = global.hud_caritas, c = Q[$ key];
	var kk = global.GUI_K * global.ui_k;
	if (c != undefined && c.k != kk) { if (surface_exists(c.cv.surf)) surface_free(c.cv.surf); c = undefined; }
	if (c == undefined) { c = { cv: cv_canvas_k(S, S, kk), t: -999, k: kk }; Q[$ key] = c; }
	if (!surface_exists(c.cv.surf) || current_time - c.t > 120) {
		c.t = current_time;
		cv_target_push(c.cv, true);
		cv_fill_style(a.team == "enemy" ? "#2a0a10" : "#101a30"); cv_circle(S / 2, S / 2, rc + 1);
		cv_translate(S / 2, S / 2 + (rc > 12 ? 1.5 : 0)); cv_scale(esc, esc);
		if (a.team == "enemy") drawUnitLook(a[$ "_look"] ?? global.VIRUS_LOOK_IDS[unitNumber(a.id) mod array_length(global.VIRUS_LOOK_IDS)], 0, 0, r, ST.timeElapsed, a.anim);
		else if (gris) drawPolishedPixelCell(0, 0, r, a.custom, 0, ST.timeElapsed, { anim: a.anim, isEnemy: false, paletteOverride: { main: "#565656", shade: "#2c2c2c", highlight: "#707070", halo: "#565656", cheek: "#444444" } });
		else drawPolishedPixelCell(0, 0, r, a.custom, 0, ST.timeElapsed, { anim: a.anim, isEnemy: false });
		cv_reset_transform();
		cv_borra_fuera(S / 2, S / 2, rc, S);
		cv_target_pop();
	}
	cv_draw_canvas(c.cv, cx - S / 2, cy - S / 2, S, S);
}
global.hud_grises = {};
/// El mismo icono en blanco y negro (bloqueado). Se hace una vez por icono
function ico_gris(spr) {
	var key = string(spr), g = global.hud_grises[$ key];
	if (g != undefined) return g;
	var w = sprite_get_width(spr), h = sprite_get_height(spr), s = surface_create(w, h), b = buffer_create(w * h * 4, buffer_fixed, 1);
	surface_set_target(s); draw_clear_alpha(c_black, 0); gpu_set_blendenable(false); draw_sprite_ext(spr, 0, sprite_get_xoffset(spr), sprite_get_yoffset(spr), 1, 1, 0, c_white, 1); gpu_set_blendenable(true); lienzo_soltar();
	buffer_get_surface(b, s, 0);
	for (var i = 0; i < w * h * 4; i += 4) { var v = round(buffer_peek(b, i, buffer_u8) * 0.3 + buffer_peek(b, i + 1, buffer_u8) * 0.59 + buffer_peek(b, i + 2, buffer_u8) * 0.11); for (var j = 0; j < 3; j++) buffer_poke(b, i + j, buffer_u8, v); }
	buffer_set_surface(b, s, 0); buffer_delete(b);
	g = sprite_create_from_surface(s, 0, 0, w, h, false, false, 0, 0);
	surface_free(s);
	global.hud_grises[$ key] = g;
	return g;
}

// ---------- barra de Madres ----------
global.hud_caras = {};
/// Retrato vivo de una Madre: respira, flota, parpadea y reacciona al recibir masa o daño
function hud_cara_madre(m, cx, cy, S) {
	var ally = m.team == "ally", t = current_time / 1000, ph = ally ? 0 : 1.9, F = global.hud_caras[$ m.team], r = S / 2, i;
	if (F == undefined || F.hp < 0) { F = { bio: m.biomass, hp: m.hp, eat: -9, hit: -9 }; global.hud_caras[$ m.team] = F; }
	if (m.biomass > F.bio + 0.5) F.eat = t;
	if (m.hp < F.hp - 0.5) F.hit = t;
	F.bio = m.biomass; F.hp = m.hp;
	cv_fill_style("#0a0706"); cv_circle(cx, cy, r + 2); cv_fill_style("#c29a4b"); cv_circle(cx, cy, r);
	cv_fill_style(cv_radial(cx, cy, 0, cx, cy, r - 2).add(0, ally ? "#2f9fe0" : "#c8302a").add(1, ally ? "#0b3a57" : "#4a0f12")); cv_circle(cx, cy, r - 2);
	ring_stroke(cx, cy, r - 3, "#0a0706", 2);
	var eat = max(0, 1 - (t - F.eat) / 0.5), hit = max(0, 1 - (t - F.hit) / 0.35), k = (S - 4) / 96, x0 = cx - (S - 4) / 2, y0 = cy - (S - 4) / 2, br = sin(t * 2.6 + ph), gulp = sin(eat * pi) * 0.14;
	var pal = ally ? { main: "#4fc1ee", shade: "#0b7899", highlight: "#bce7fb", halo: "#4fc1ee", cheek: "#0c94bd" } : { main: "#ff576d", shade: "#9f122e", highlight: "#faa7af", halo: "#ff576d", cheek: "#e11d38" };
	cv_save();
	cv_translate(x0 + (48 + sin(t * 60) * 4 * hit) * k, y0 + (80 + sin(t * 1.7 + ph) * 2.5) * k);
	cv_scale(k * (1 + br * 0.05 + gulp), k * (1 - br * 0.05 + gulp * 0.6)); cv_rotate(sin(t * 1.1 + ph) * 0.07);
	drawPolishedPixelCell(0, -30, 32, { race: "amoeba", skin: m.stage >= 4 ? "crown" : "classic", colorId: "race" }, sin(t * 0.7 + ph) * 1.4, t, { isEnemy: !ally, paletteOverride: pal, anim: { bobPhase: t * 2 + ph, hitFlash: hit * 0.2, isBlinking: frac((t + ph) / 3.4) < 0.04 } });
	cv_restore();
	for (i = 0; i < 4; i++) { var q = frac(t * 0.45 + i * 0.27 + ph), sz = (i mod 2 == 1 ? 4 : 3) * k; cv_alpha(sin(q * pi) * 0.8); fill_r(x0 + (16 + i * 21 + sin(t * 3 + i) * 3) * k, y0 + (84 - q * 70) * k, sz, sz, eat > 0 ? "#7ff0b0" : pal.highlight); }
	cv_alpha(1);
	var py = cy + r - 13;
	cr_rrect(cx - 7.5, py, 15, 16, 7.5, "#c29a4b"); cr_rrect(cx - 6.5, py + 1, 13, 14, 6.5, "#120d0a");
	cv_font("cifras", 10); cv_text_align("center"); cv_text_baseline("middle"); cv_fill_style("#ffffff"); cv_fill_text(string(m.stage), cx, py + 8);
}
function hud_bio_madre(m, X, Y, W, H, px) {
	var tope = m.stage < 5 ? global.MOTHER_STAGES[m.stage].reqBio : 0, f = tope > 0 ? clamp(m.biomass / tope, 0, 1) : 1, w = W - 4, h = H - 4, ally = m.team == "ally", fw = w * f, x0 = X + 2 + (ally ? 0 : w - fw);
	fill_r(X - 2, Y - 2, W + 4, H + 4, "#0a0706"); fill_r(X, Y, W, H, "#c29a4b"); fill_r(X + 2, Y + 2, w, h, "#160d0b");
	if (fw > 0) { fill_r(x0, Y + 2, fw, h, ally ? "#2f9fe0" : "#c8302a"); fill_r(x0, Y + 2, fw, h * 0.35, "rgba(255,255,255,.3)"); fill_r(x0, Y + 2 + h * 0.8, fw, h * 0.2, "rgba(0,0,0,.3)"); }
	for (var i = 12; i < w; i += 13) fill_r(X + 2 + i, Y + 2, 1, h, "rgba(10,7,6,.7)");
	hud_num(string(floor(m.biomass)) + (tope > 0 ? "/" + string(tope) : ""), X + W / 2, Y + H / 2 + 0.5, px);
}
function hud_hex(X, Y, W, H, col) {
	cv_fill_style(col); cv_begin(); cv_move(X + 10, Y); cv_line(X + W - 10, Y); cv_line(X + W, Y + H / 2); cv_line(X + W - 10, Y + H); cv_line(X + 10, Y + H); cv_line(X, Y + H / 2); cv_close(); cv_fill();
}
function hud_versus(vw, k) {
	var ch = hud_chico(), S = ch ? 36 : 44, bw = ch ? 76 : 104, bh = ch ? 15 : 18, cw = ch ? 58 : 74, ck = ch ? 24 : 30, mg = ch ? 6 : 8, px = ch ? 10 : 12;
	var tw = 2 * (S + bw - 12 + mg) + cw, RB = rival_barra(vw / k, tw, vw / k - 58, hud_izq()), tx = RB[0] / RB[1], cy = 4 + S / 2, xc = tx + S + bw - 12 + mg;   // en combate deja el centro a la tarjeta del rival
	hud_zoom_on(k * RB[1]);
	hud_bio_madre(ST.allyMother, tx + S - 6, cy - bh / 2, bw, bh, px);
	hud_bio_madre(ST.enemyMother, xc + cw + mg - 6, cy - bh / 2, bw, bh, px);
	hud_hex(xc, cy - ck / 2, cw, ck, "#c29a4b"); hud_hex(xc + 2, cy - ck / 2 + 2, cw - 4, ck - 4, "#120d0a");
	cv_font("cifras", ch ? 12 : 15); cv_text_align("center"); cv_text_baseline("middle"); cv_fill_style("#ffffff");
	var seg = floor(ST.timeElapsed); cv_fill_text((seg < 600 ? "0" : "") + string(seg div 60) + ":" + (seg mod 60 < 10 ? "0" : "") + string(seg mod 60), xc + cw / 2, cy + 1);
	hud_cara_madre(ST.allyMother, tx + S / 2, cy, S);
	hud_cara_madre(ST.enemyMother, tx + tw - S / 2, cy, S);
	hud_zoom_off();
}
function hud_pintar() {
	var vw = view_w(), vh = view_h(), p = runPlayer(), H = hud_prefs(), k = hud_k();
	if (ST.allyMother == undefined) return;
	if (H.versus) hud_versus(vw, k);
	hud_zoom_on(k); rival_draw(vw / k); hud_zoom_off();
	perf("hud:madres"); org_panel_draw();
	if (p == undefined) return;
	if (hud_pill_visible(p)) {   // texto de objetivo: solo cuando importa
		var O = hud_objetivo(p);
		cv_font("ps2p", 7.4); var pw = round(cv_measure_text(txt_clean(O[0]))) + 24, px = round(vw / 2 - pw / 2);
		var oy = max(hud_techo(), rival_hueco());
		fill_r(px, oy, pw, 21, O[2] ? O[1] : "#34195d"); fill_r(px + 2, oy + 2, pw - 4, 17, "#080f1b");
		ui_text(O[0], vw / 2, oy + 7, O[1], 7.4, "center");
	}
	perf("hud:botones");
	hud_zoom_on(k);
	var R = [0, 0, 0];
	if (H.radar && tut_ok("radar")) R = hud_radar();
	else global.radar_px = [0, 0, 0];
	if (H.tools && tut_ok("radar")) ping_barra(vw / k);
	perf("hud:radar");
	hud_equipo(R[0] > 0 ? R[0] + 6 : 8, R[0] > 0 ? R[1] : 8, H.squad && tut_ok("squad"));
	hud_zoom_off();
	if (H.squad && tut_ok("squad")) hud_squad_panel(p, R, k);
	if (H.strip) hud_strip(p, vw, k);
	perf("hud:escuadron");
}
/// Compañeros junto al minimapa (cara, vida y segundos para volver) y el botón de ajustes. Tocar una cara abre el escuadrón
function hud_equipo(X, Y, ver) {
	var n = 0;
	if (ver) for (var i = 0; i < array_length(ST.agents); i++) { var a = ST.agents[i];
		if (a.team != "ally" || a.isPlayer) continue;
		var x0 = X + n * 42, cx = x0 + 19, cy = Y + 18, mal = a.respawnTimer > 0;
		ui_btn(x0, Y, 38, 44, "sq:toggle");
		hud_carita("eq" + string(n) + (mal ? "g" : ""), a, cx, cy, 36, 16, 17, 0.75, mal);
		ring_stroke(cx, cy, 17, mal ? "#525252" : "#4fc1ee", 2);
		fill_r(x0, Y + 38, 38, 5, "#000000"); fill_r(x0 + 1, Y + 39, 36, 3, "#23080d"); if (!mal) fill_r(x0 + 1, Y + 39, 36 * clamp(a.hp / a.maxHp, 0, 1), 3, "#4ddb8f");
		if (mal) hud_num(string(ceil(a.respawnTimer)) + "s", cx, Y + 49, 9);
		n++; }
	var gx = X + 16, gy = Y + (n > 0 ? 72 : 16), h = ui_btn(gx - 16, gy - 16, 32, 32, "hud:cfg");
	cv_fill_style(h ? "rgba(40,30,70,.85)" : "rgba(8,15,27,.75)"); cv_circle(gx, gy, 15); ring_stroke(gx, gy, 15, "#8a6a2c", 2);
	ring_stroke(gx, gy, 4.5, "#f3d27a", 1.8);   // engranaje
	cv_stroke_style("#f3d27a"); cv_line_width(2);
	for (var d = 0; d < 8; d++) { var an = d * pi / 4; cv_begin(); cv_move(gx + cos(an) * 4.8, gy + sin(an) * 4.8); cv_line(gx + cos(an) * 7.2, gy + sin(an) * 7.2); cv_stroke(); }
	cv_fill_style("#f3d27a"); cv_circle(gx, gy, 1.3);
}
/// Segunda mitad: mandos, avisos, panel de build y ajustes
function hud_pintar_abajo() {
	var vw = view_w(), vh = view_h(), p = runPlayer(), k = hud_k();
	if (ST.allyMother == undefined || p == undefined) return;
	if (ST.run == undefined || !tut_ok("lvl")) global.mob.open = false;
	global.hud_tip = undefined;
	hud_zoom_on(k); hud_mandos(p, vw / k, vh / k); hud_zoom_off(); perf("hud:barra");
	if (ST.squadPending != undefined) hud_recruit_choice(vw, vh);
	hud_toasts(vw, hud_avisos_y(p));
	if (!global.tut.active) hud_map_banner(vw);
	zona_draw(vw, vh);
	if (global.hud_tip != undefined) hud_consejo(vw);
	if (global.hud_cfg_open || global.mob.open) hud_fuego_pinta(vw, vh);   // bajo el velo
	var kt = global.IS_TOUCH ? global.tac.hudk : 1;
	hud_zoom_on(kt);
	if (global.hud_cfg_open) hud_cfg_draw(vw / kt, vh / kt);
	mob_panel(vw / kt, vh / kt);
	hud_zoom_off();
}
/// Con la tarjeta del rival a la vista, todo lo de arriba al centro baja: objetivo, compañeros y avisos, en ese orden
function hud_franja_y(k) { var h = rival_hueco(); return h > 0 ? max(104, (h + 25) / k) : 104; }
function hud_avisos_y(p) {
	var h = rival_hueco(), H = hud_prefs();
	if (h <= 0) return hud_techo() + (hud_pill_visible(p) ? 27 : 0);
	if (H.strip && array_length(squadMinionsFor(p)) > 0) return (hud_franja_y(hud_k()) + 21) * hud_k();
	return max(hud_techo(), h + (hud_pill_visible(p) ? 25 : 0));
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
	for (var j = 0; j < n; j++) { var o = P[j], y0 = hud_franja_y(k);
		fill_r(xx, y0, o[5], 17, "#0a0611"); fill_r(xx + 2, y0 + 2, o[5] - 4, 13, "rgba(11,19,33,.88)");
		var cx = xx + 9;
		ui_text(o[0], cx, y0 + 5, o[6], 6.7); cx += o[3] + 5;
		fill_r(cx, y0 + 5, 36, 7, "#2b4a52"); fill_r(cx + 1, y0 + 6, 34, 5, "#050b0d"); fill_r(cx + 1, y0 + 6, 34 * o[7], 5, o[7] < 0.3 ? "#ff576d" : "#4ddb8f"); cx += 41;
		if (o[1] != "") { ui_text(o[1], cx, y0 + 5, "#f9f7fd", 6.7); cx += o[4]; }
		ui_text(o[2], cx, y0 + 5, "#a586d3", 6.7);
		xx += o[5] + 6; }
	hud_zoom_off();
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
/// Icono de cada obra: un fotograma de su propio arte
function obra_ico(type) {
	switch (type) {
		case "turret": return function(X, Y, S) { cv_draw_sprite_part(spr_ing_t3a, 0, 72, 72, 72, X, Y, S, S); };
		case "heal": return function(X, Y, S) { cv_draw_sprite_part(spr_ing_h3, 0, 0, 96, 96, X, Y, S, S); };
		case "colony": return function(X, Y, S) { cv_draw_sprite_part(spr_ing_cra, 0, 48, 64, 48, X, Y + S / 8, S, S * 0.75); };
	}
	return function(X, Y, S) { cv_draw_sprite_part(spr_ing_wla, 0, 512, 64, 64, X, Y, S, S); };
}
/// Ayuda de una obra al pasar el ratón: las cifras salen de las constantes de la partida
function obra_info(type, p) {
	var E = global.ROLE_TUNING.engineer, SB = global.SPECIAL_BUILDS, sh = runLv(p, "en_shop"), k = runLv(p, "en_sharp"), cap = floor(sh / 2);
	var vida = string(round(360 * (1 + E.hullPerLv * runLv(p, "en_hull"))));
	switch (type) {
		case "turret": return { c: "#4fc1ee", t: "TORRE", f: "Dispara sola al enemigo más cercano. Al máximo (Madre en etapa 4), acércate para liberar su ojo o levantar la Cúpula.", r: [["Daño", string(round(22 * (1 + E.sharpDmgPerLv * k))) + " cada 0,85 s"], ["Alcance", string(round(340 * (1 + 0.04 * k)))], ["Vida", vida], ["Límite", string(E.turretTeamMax + cap)]] };
		case "heal": return { c: "#4ddb8f", t: "CURA", f: "Restaura vida a tus aliados cercanos.", r: [["Cura", "16 vida/s"], ["Radio", "190"], ["Solapadas", "cada extra suma x" + fmt1(E.healStack)], ["Vida", vida], ["Límite", string(E.healTeamMax + cap)]] };
		case "colony": return { c: "#f3c349", t: "COLONIA", f: "Amplía tu territorio y sirve de punto de depósito. Acércate para ampliarla: cría tropas sin parar.", r: [["Territorio", "radio " + string(E.territoryColony)], ["Depósito", string(round(100 * colonyDepositEff("ally"))) + "% de eficiencia"], ["Vida", string(SB.colony.hp)], ["Límite", string(E.colonyTeamMax) + " (a " + string(E.colonyMinFromMother) + "+ de la Madre)"]] };
	}
	return { c: "#4ddb8f", t: "ALMACÉN", f: "Estructura física que guarda la biomasa exclusiva del Ingeniero. Sus Recolectores entregan aquí.", r: [["Capacidad", string(SB.warehouse.capacity)], ["Vida", string(SB.warehouse.hp)], ["Reserva", string(floor(getEngineerStoredBiomass(p)))]] };
}
function obra_tip(type, p, cx, gy, vw, tecla, coste) {
	var I = obra_info(type, p); I.t = tr(I.t) + " " + tecla; array_insert(I.r, 0, ["Cuesta", string(coste)]);
	var W = 232, F = ui_wrap(I.f, "silk", 10, W - 22), n = array_length(I.r);
	var H = 26 + array_length(F) * 14.5 + n * 14.5 + 6, X = round(clamp(cx - W / 2, 4, vw - W - 4)), Y = round(gy - H - 12);
	fill_r(X - 2, Y - 2, W + 4, H + 4, "#0a0611"); fill_r(X, Y, W, H, I.c); fill_r(X + 2, Y + 2, W - 4, H - 4, "#120b20");
	for (var i = 0; i < 5; i++) { fill_r(cx - 6 + i, Y + H - 2 + i, 12 - i * 2, 1, I.c); if (i < 4) fill_r(cx - 4 + i, Y + H - 2 + i, 8 - i * 2, 1, "#120b20"); }
	cr_crudo(I.t, X + 11, Y + 9, I.c, 8, "left", "top", "ps2p");
	var yy = Y + 22;
	for (var f = 0; f < array_length(F); f++) { ui_text(F[f], X + 11, yy, "#f4eaff", 10, "left", "silk"); yy += 14.5; }
	yy += 3;
	for (var r = 0; r < n; r++) { ui_text(I.r[r][0], X + 11, yy, "#b5a2dd", 10, "left", "silk"); ui_text(I.r[r][1], X + W - 11, yy, "#ffd45e", 10, "right", "silk"); yy += 14.5; }
}
global.build_open = false;
// ---------- mandos redondos alrededor de FUEGO ----------
/// [distancia al borde derecho, al de abajo, diámetro] del centro de cada botón; los cuatro primeros valen también para las mejoras
function hud_sitios() {
	if (global.IS_TOUCH) return { skill: [230, 80, 68], dash: [210, 155, 68], role: [155, 210, 68], inf: [80, 230, 68], obras: [155, 210, 68], auto: [95, 167, 46], paso: [147, 137, 46], flip: [158, 38, 44], build: [284, 32, 36], fuego: [80, 80, 112], recluta: [276, 136, 50], mej: [[230, 80], [210, 155], [155, 210], [80, 230]] };
	return { skill: [236, 55, 58], dash: [219, 147, 58], role: [152, 215, 58], inf: [63, 237, 58], obras: [159, 214, 68], auto: [52, 154, 42], paso: [117, 154, 46], flip: [162, 42, 44], build: [288, 36, 36], fuego: [72, 72, 104], recluta: [290, 112, 50], mej: [[234, 84], [214, 159], [159, 214], [84, 234]] };
}
/// Sector del botón que aún se está recargando (f de 0 a 1), desde arriba
function hud_sector(cx, cy, r, f, al) {
	var n = max(2, ceil(28 * f)), c = make_color_rgb(8, 4, 14);
	draw_primitive_begin(pr_trianglefan);
	draw_vertex_colour(cx, cy, c, al);
	for (var i = 0; i <= n; i++) { var a = -pi / 2 + TAU * f * i / n; draw_vertex_colour(cx + cos(a) * r, cy + sin(a) * r, c, al); }
	draw_primitive_end();
}
/// Adornos que no cambian: se pintan una vez en un lienzo pequeño y después solo se estampan. fn(cx, cy, A) los dibuja; R es el radio que ocupan
global.hud_sellos = {};
global.hud_sellos_n = 0;
function hud_sello(key, cx, cy, R, fn, A) {
	var kk = global.GUI_K * global.ui_k, id_s = key + "|" + string_format(kk, 1, 4), c = global.hud_sellos[$ id_s];
	if (c == undefined) {
		if (global.hud_sellos_n > 80) {   // cambió el tamaño muchas veces: se empieza de cero
			var N = struct_get_names(global.hud_sellos);
			for (var i = 0; i < array_length(N); i++) { var v = global.hud_sellos[$ N[i]]; if (surface_exists(v.surf)) surface_free(v.surf); }
			global.hud_sellos = {}; global.hud_sellos_n = 0;
		}
		c = cv_canvas_k(R * 2, R * 2, kk); c.hecho = false; global.hud_sellos[$ id_s] = c; global.hud_sellos_n++;
	}
	if (!c.hecho || !surface_exists(c.surf)) { cv_target_push(c, true); fn(R, R, A); cv_target_pop(); c.hecho = true; }
	cv_draw_canvas(c, round((cx - R) * kk) / kk, round((cy - R) * kk) / kk, c.w / kk, c.h / kk);
}
function hud_sombra(cx, cy, r) { cv_fill_style(cv_radial(cx, cy + 4, 0, cx, cy + 4, r + 9).add(0, "rgba(0,0,0,.5)").add((r - 4) / (r + 9), "rgba(0,0,0,.5)").add(1, "rgba(0,0,0,0)")); cv_circle(cx, cy + 4, r + 9); }
function hud_brillo(cx, cy, r, col, a) { hud_sello("b" + string(r) + col + string(a), cx, cy, ceil(r) + 16, hud_brillo_p, [r, col, a]); }
function hud_brillo_p(cx, cy, A) { var r = A[0], col = A[1], a = A[2]; var c = css_col(col); cv_fill_style(cv_radial(cx, cy, 0, cx, cy, r + 14).add(0, cv_rgba(color_get_red(c[0]), color_get_green(c[0]), color_get_blue(c[0]), a)).add((r - 1) / (r + 14), cv_rgba(color_get_red(c[0]), color_get_green(c[0]), color_get_blue(c[0]), a)).add(1, cv_rgba(color_get_red(c[0]), color_get_green(c[0]), color_get_blue(c[0]), 0))); cv_circle(cx, cy, r + 14); }
/// Disco pequeño: borde dorado de 2 px entre dos filos oscuros
function hud_disco(cx, cy, r, borde, luz = "#2b2a4a", fondo = "#0c1020", lw = 2) { hud_sello("d" + string(r) + borde + luz + fondo + string(lw), cx, cy, ceil(r) + 15, hud_disco_p, [r, borde, luz, fondo, lw]); }
function hud_disco_p(cx, cy, A) {
	var r = A[0], borde = A[1], luz = A[2], fondo = A[3], lw = A[4];
	hud_sombra(cx, cy, r);
	cv_fill_style("#05070e"); cv_circle(cx, cy, r + 2.5);
	cv_fill_style(borde); cv_circle(cx, cy, r);
	cv_fill_style("#05070e"); cv_circle(cx, cy, r - lw);
	cv_fill_style(cv_radial(cx, cy - r * 0.3, 0, cx, cy - r * 0.3, r * 1.1).add(0, luz).add(1, fondo)); cv_circle(cx, cy, r - lw - 2.5);
}
/// Disco grande con aro de n tramos; l encendidos. mej: aro de una mejora (empieza arriba y va por fuera)
function hud_disco_aro(cx, cy, r, n, l, gris = false, mej = false, off = "#4a3c22") { hud_sello("a" + string(r) + "," + string(n) + "," + string(l) + string(gris) + string(mej) + off, cx, cy, ceil(r) + 15, hud_disco_aro_p, [r, n, l, gris, mej, off]); }
function hud_disco_aro_p(cx, cy, A) {
	var r = A[0], n = A[1], l = A[2], gris = A[3], mej = A[4], off = A[5];
	hud_sombra(cx, cy, r);
	cv_fill_style("#05070e"); cv_circle(cx, cy, r + (mej ? 3 : 2));
	cv_fill_style(cv_radial(cx, cy - r * 0.3, 0, cx, cy - r * 0.3, r * 1.1).add(0, gris ? "#2e2e2e" : "#2b2a4a").add(1, gris ? "#111111" : "#0c1020")); cv_circle(cx, cy, r - (mej ? 3 : 6.5));
	var paso = TAU / n, on = paso - (mej ? 0.314 : 0.21), a0 = -pi / 2 + (mej ? 0 : 0.105), ra = r + (mej ? 0.5 : -2);
	cv_line_width(4);
	for (var i = 0; i < n; i++) { cv_stroke_style(i < l ? "#ffd45e" : (gris ? "#3c3c3c" : off)); cv_begin(); cv_arc(cx, cy, ra, a0 + i * paso, a0 + i * paso + on); cv_stroke(); }
}
function hud_icono(ico, cx, cy, s, gris = false) {
	var spr = is_string(ico) ? ico_sprite(ico) : ico;
	if (spr < 0) return;
	if (gris) spr = ico_gris(spr);
	cv_draw_sprite(spr, 0, round(cx - s / 2), round(cy - s / 2), s, s);
}
// Iconos táctiles de la referencia: [lado, colores, colores en gris, tramos x y largo color]
global.HUD_REJ = {
	fire: [13, ["#7dffc4", "#c5ffe4", "#ffffff"], ["#dfdfdf", "#f1f1f1", "#ffffff"], [6, 0, 1, 1, 6, 1, 1, 1, 4, 2, 5, 0, 3, 3, 1, 0, 9, 3, 1, 0, 2, 4, 1, 0, 10, 4, 1, 0, 2, 5, 1, 0, 10, 5, 1, 0, 0, 6, 2, 1, 2, 6, 1, 0, 6, 6, 1, 2, 10, 6, 1, 0, 11, 6, 2, 1, 2, 7, 1, 0, 10, 7, 1, 0, 2, 8, 1, 0, 10, 8, 1, 0, 3, 9, 1, 0, 9, 9, 1, 0, 4, 10, 5, 0, 6, 11, 1, 1, 6, 12, 1, 1]],
	dash: [12, ["#c9b6ff", "#e7deff", "#ffffff"], ["#bfbfbf", "#e2e2e2", "#ffffff"], [0, 1, 2, 0, 6, 1, 2, 0, 1, 2, 2, 0, 7, 2, 2, 0, 2, 3, 2, 0, 8, 3, 2, 0, 3, 4, 2, 0, 9, 4, 2, 0, 4, 5, 2, 0, 10, 5, 2, 0, 4, 6, 2, 0, 10, 6, 2, 0, 3, 7, 2, 0, 9, 7, 2, 0, 2, 8, 2, 0, 8, 8, 2, 0, 1, 9, 2, 0, 7, 9, 2, 0, 0, 10, 2, 0, 6, 10, 2, 0]],
	skill: [13, ["#ff8bc8", "#ffcbe6", "#ffffff"], ["#a8a8a8", "#d8d8d8", "#ffffff"], [6, 0, 1, 0, 6, 1, 1, 0, 6, 2, 1, 0, 6, 3, 1, 0, 5, 4, 1, 0, 6, 4, 1, 1, 7, 4, 1, 0, 4, 5, 1, 0, 5, 5, 1, 1, 6, 5, 1, 2, 7, 5, 1, 1, 8, 5, 1, 0, 0, 6, 4, 0, 4, 6, 1, 1, 5, 6, 3, 2, 8, 6, 1, 1, 9, 6, 4, 0, 4, 7, 1, 0, 5, 7, 1, 1, 6, 7, 1, 2, 7, 7, 1, 1, 8, 7, 1, 0, 5, 8, 1, 0, 6, 8, 1, 1, 7, 8, 1, 0, 6, 9, 1, 0, 6, 10, 1, 0, 6, 11, 1, 0, 6, 12, 1, 0]],
	inject: [12, ["#c4a8ff", "#e4d8ff", "#ffffff"], ["#b4b4b4", "#dddddd", "#ffffff"], [9, 0, 1, 0, 10, 1, 1, 2, 7, 2, 2, 0, 9, 2, 1, 2, 11, 2, 1, 0, 7, 3, 1, 0, 8, 3, 1, 1, 6, 4, 1, 0, 7, 4, 1, 1, 8, 4, 2, 0, 5, 5, 1, 0, 6, 5, 1, 1, 7, 5, 1, 0, 4, 6, 1, 0, 5, 6, 1, 1, 6, 6, 1, 0, 3, 7, 1, 0, 4, 7, 1, 1, 5, 7, 1, 0, 3, 8, 1, 1, 4, 8, 1, 0, 2, 9, 1, 2, 3, 9, 1, 0, 1, 10, 1, 2, 0, 11, 1, 2]]
};
function hud_rejilla(k, cx, cy, s, gris = false) { hud_sello("j" + k + string(s) + string(gris), cx, cy, ceil(s / 2) + 3, hud_rejilla_p, [k, s, gris]); }
function hud_rejilla_p(cx, cy, A) {
	var k = A[0], s = A[1], gris = A[2], G = global.HUD_REJ[$ k], u = s / G[0], C = G[gris ? 2 : 1], T = G[3], x0 = cx - s / 2, y0 = cy - s / 2, i;
	cv_fill_style("#05030a"); for (i = 0; i < array_length(T); i += 4) cv_fill_rect(x0 + T[i] * u, y0 + T[i + 1] * u + 2, T[i + 2] * u, u);
	for (i = 0; i < array_length(T); i += 4) { cv_fill_style(C[T[i + 3]]); cv_fill_rect(x0 + T[i] * u, y0 + T[i + 1] * u, T[i + 2] * u, u); }
}
/// Apunta dónde quedó cada control, para que el tutorial lo señale
function hud_marca(act, cx, cy, r) { var K = global.ui_k; global.hud_rects[$ act] = [(cx - r) * K, (cy - r) * K, r * 2 * K, r * 2 * K, current_time]; }
/// Nombre, tecla y estado al pasar el ratón por un mando
global.hud_tip = undefined;
function hud_consejo(vw) {
	var T = global.hud_tip, L = [T[0]], i, w = 0;
	if (T[3] != "") { var M = ui_wrap(T[3], "silk", 10, 230); for (i = 0; i < array_length(M); i++) array_push(L, M[i]); }
	for (i = 0; i < array_length(L); i++) { cv_font(i == 0 ? "ps2p" : "silk", i == 0 ? 8 : 10); w = max(w, cv_measure_text(L[i])); }
	w = ceil(w) + 20; var h = 14 + array_length(L) * 14, X = round(clamp(T[1] - w / 2, 4, vw - w - 6)), Y = round(T[2] - h - 10);
	fill_r(X - 2, Y - 2, w + 4, h + 4, "#0a0611"); fill_r(X, Y, w, h, "#8a6a2c"); fill_r(X + 2, Y + 2, w - 4, h - 4, "#150f26");
	for (i = 0; i < array_length(L); i++) cr_crudo(L[i], X + 10, Y + 14 + i * 14, i == 0 ? "#f3d27a" : "#e8e0f7", i == 0 ? 8 : 10, "left", "middle", i == 0 ? "ps2p" : "silk");
}
function hud_pon_tip(t, cx, cy, r, sub) { if (!global.IS_TOUCH) { var K = global.ui_k; global.hud_tip = [t, cx * K, (cy - r) * K, sub]; } }
/// Un mando de la partida. q = sitio; o = slot_def
function hud_redondo(vw, vh, q, o) {
	if (global.tut.active) {   // en el tutorial cada control aparece cuando toca
		var G = { "act:dash": "dash", "act:skill": "skill", "act:infector": "inf", "act:role": "role", "hud:build": "build" }, gt = G[$ o.act];
		if ((gt != undefined && !tut_ok(gt)) || o.act == "act:pass") return;
	}
	var cx = vw - q[0], cy = vh - q[1], d = q[2], r = d / 2, grande = d >= 56, bloq = o.st == "bloq", al = 1;
	hud_marca(o.act, cx, cy, r);
	if (ui_btn(cx - r, cy - r, d, d, o.act)) hud_pon_tip(tr(o.name) + (o.key != "" ? " [" + o.key + "]" : ""), cx, cy, r, tr(o.sub));
	if (o.act == "act:pass" && !o.en) al = 0.45;
	if (global.IS_TOUCH && o.act == "act:infector" && !o.en) al = 0.5;
	cv_alpha(al);
	if (grande) {
		if (o.st == "rol" && o.en && (global.IS_TOUCH || o.sel)) hud_brillo(cx, cy, r, o.sel ? "#7dffc4" : "#ffd45e", 0.8);
		hud_disco_aro(cx, cy, r, 5, 0, bloq, false, o.sel ? "#7dffc4" : "#4a3c22");
	} else if (al < 1 && global.IS_TOUCH) { al = 1; cv_alpha(1); hud_disco(cx, cy, r, "#949494", "#2e2e2e", "#111111"); }
	else if (al < 1) { cv_fill_style("rgba(8,10,20,.55)"); cv_circle(cx, cy, r); ring_stroke(cx, cy, r - 1, "#9a9a9a", 2); }
	else if (o.sel) hud_disco(cx, cy, r, "#7dffc4", "#1f6b50", "#0b2a22"); else hud_disco(cx, cy, r, "#b8944f");
	var nada = o.act == "act:infector" && !o.en, s = grande ? (o.st == "rol" ? 40 : (global.IS_TOUCH ? 44 : 30)) : (o.act == "act:pass" ? 34 : (global.IS_TOUCH ? 28 : 22));
	cv_alpha(o.cd > 0 ? 0.35 : (nada ? 0.5 : al));   // recargando: el icono se apaga para que se lean los segundos
	var rej = !global.IS_TOUCH ? "" : (o.act == "act:skill" ? "skill" : (o.act == "act:dash" ? "dash" : (o.act == "act:infector" ? "inject" : "")));
	if (rej != "") hud_rejilla(rej, cx, cy, 44, bloq); else hud_icono(o.ico, cx, cy, s, bloq || nada || (o.act == "act:pass" && !o.en));
	cv_alpha(1);
	if (o.cd > 0) { hud_sector(cx, cy, r, min(1, o.cd), 0.7); hud_num(o.sub, cx, cy + 1, d >= 56 ? 15 : 12); }
	else if (!o.en && o.st == "rol") ui_text_sh(o.sub, cx, cy - 3, "#ffffff", tr_cabe(o.sub, "ps2p", 7, d - 6), "center");
	if (bloq) { cr_rrect(cx - 18, cy + r - 16, 36, 15, 5, "#d8d8d8"); ui_text("NV 2", cx, cy + r - 8, "#1b1b1b", 7, "center", "ps2p", "middle"); }
	if (o.act == "act:infector") { if (global.IS_TOUCH) hud_cuenta(cx + r - 6, cy - r + 6, string(PF.inventory.infectors), nada ? "#6e6a80" : "#b092f7"); else ui_text_sh("x" + string(PF.inventory.infectors), cx, cy - 4, "#ffffff", 9, "center"); }
	else if (o.badge != "") hud_cuenta(cx + r - 5, cy - r + 5, o.badge, o.en ? o.col : "#6e6a80");
}
function hud_cuenta(cx, cy, t, col) { cv_font("ps2p", 6); var w = max(16, cv_measure_text(t) + 8); cr_rrect(cx - w / 2, cy - 7, w, 14, 6, "#05070e"); cr_rrect(cx - w / 2 + 2, cy - 5, w - 4, 10, 4, col); ui_text(t, cx + 0.5, cy + 0.5, "#05030a", 6, "center", "ps2p", "middle"); }
function hud_sube(cx, cy) { cr_rrect(cx - 10, cy - 8, 20, 16, 6, "#ffd45e"); cv_fill_style("#2a1a02"); cv_begin(); cv_move(cx, cy - 3.5); cv_line(cx + 4, cy + 3); cv_line(cx - 4, cy + 3); cv_close(); cv_fill(); }
/// Mejora de la build en el arco: aro con un tramo por nivel y flecha si se puede subir
function hud_redondo_mejora(cx, cy, i, sid, l, tope, puede, best) {
	var r = 34, h = ui_btn(cx - r, cy - r, 68, 68, "mob:buy:" + sid), M = global.mob, nuevo = M.got == sid && current_time - M.gotT < 500, F = [[-42, 0], [-36, -21], [-21, -36], [0, -42]];
	if (h) hud_pon_tip(tr(org_nombre(sid)) + " " + string(l) + "/" + string(tope) + (i < 3 ? " [" + string_char_at("ZXC", i + 1) + "]" : ""), cx, cy, r + 8, tr(org_efecto(sid, min(5, l + (l < tope ? 1 : 0)))));
	if (best || nuevo) hud_brillo(cx, cy, r, nuevo ? "#ffffff" : "#ffd45e", 0.8);
	hud_disco_aro(cx, cy, r, max(1, tope), l, false, true);
	cv_alpha(l > 0 ? 1 : 0.7); hud_icono(sid, cx, cy, 44); cv_alpha(1);
	if (puede) hud_sube(cx + F[i][0], cy + F[i][1]);
}
/// Botón FUEGO. Al ritmo de la partida: en PC también apunta solo mientras se mantiene
function hud_fuego(vw, vh) {
	if (ST.mode != "playing" || ST.endInfo != undefined || global.hud_cfg_open || global.mob.open) return;
	hud_fuego_pinta(vw, vh);
}
function hud_fuego_pinta(vw, vh) {
	var k = hud_k(), q = hud_sitios().fuego, cx = vw - q[0] * k, cy = vh - q[1] * k, r = q[2] / 2 * k, on = global.tac.fuego >= 0 || global.tac.clic, c = on ? "#ffffff" : "#7dffc4";
	ui_btn(cx - r, cy - r, r * 2, r * 2, "tac:fuego");
	hud_sello("f" + string(k) + string(on), cx, cy, ceil(r) + 15, hud_fuego_p, [r, k, on, c]);
}
function hud_fuego_p(cx, cy, A) {
	var r = A[0], k = A[1], on = A[2], c = A[3];
	hud_sombra(cx, cy, r);
	cv_fill_style("#05070e"); cv_circle(cx, cy, r + 2.5); cv_fill_style("#5fd9a6"); cv_circle(cx, cy, r); cv_fill_style("#05070e"); cv_circle(cx, cy, r - 3);
	cv_fill_style(cv_radial(cx, cy, 0, cx, cy, r - 6).add(0, on ? "#2a7a60" : "#1c4a3c").add(1, on ? "#103a30" : "#08151a")); cv_circle(cx, cy, r - 6);
	if (global.IS_TOUCH) { hud_rejilla_p(cx, cy, ["fire", 44 * k, false]); return; }
	ring_stroke(cx, cy, 16 * k, c, 4.5 * k);   // mira
	fill_r(cx - 2.2 * k, cy - 25 * k, 4.4 * k, 14 * k, c); fill_r(cx - 2.2 * k, cy + 11 * k, 4.4 * k, 14 * k, c); fill_r(cx - 25 * k, cy - 2.2 * k, 14 * k, 4.4 * k, c); fill_r(cx + 11 * k, cy - 2.2 * k, 14 * k, 4.4 * k, c);
}
/// Mejoras de la build en orden: habilidades primero
function hud_mejoras() {
	var S = plan_lv(), L = [], i;
	for (i = 0; i < array_length(S); i++) if (build_es_hab(S[i][0])) array_push(L, S[i]);
	for (i = 0; i < array_length(S); i++) if (!build_es_hab(S[i][0])) array_push(L, S[i]);
	return L;
}
/// Todos los mandos. ⇄ cambia entre los de combate y las mejoras de la build, de cuatro en cuatro
function hud_mandos(p, vw, vh) {
	var A = hud_sitios(), M = global.mob, run = ST.run, rdef = global.ROLES[$ p.role] ?? global.ROLES.hunter, r = global.RACES[$ p.race], nv = p.raceLvl >= 2, i, o;
	var hab = tut_ok("lvl") && run != undefined, L = hab ? hud_mejoras() : [], pts = hab ? run.skillPoints : 0, hecho = hab && plan_hecho(), np = hab ? 1 + ceil(array_length(L) / 4) : 1;
	if (global.tut.active && pts <= 0) M.pag = 0;   // en el tutorial, tras mejorar vuelven solos los botones
	M.pag = M.pag mod np;
	hud_redondo(vw, vh, A.auto, slot_def("E", "auto", "Auto", ST.autoFire ? "ON" : "OFF", "act:autofire", true, 0, ST.autoFire));
	var mp = massPassStatus(p);
	if (!global.tut.active) { o = slot_def("F", roleIconSprite("pass"), "PASAR", mp.ready ? "+" + string(mp.amount) : (mp.show ? mp.reason : ""), "act:pass", mp.ready); o.col = "#4ddb8f"; o.badge = mp.ready ? "+" + string(mp.amount) : ""; hud_redondo(vw, vh, A.paso, o); }
	if (ST.squadNearby != undefined && ST.squadPending == undefined) hud_redondo(vw, vh, A.recluta, slot_def("", "squad", "RECLUTAR", "MINION", "act:recruit"));
	if (M.pag == 0) {
		var skMap = { amoeba: "skill_amoeba", virus: "skill_virus", fungus: "skill_fungus", parasite: "skill_parasite", leukocyte: "skill_leuko" };
		hud_redondo(vw, vh, A.skill, slot_def("ESPACIO", skMap[$ kitOf(p.race)] ?? "skill_amoeba", r.skillName, !nv ? "NIV 2" : (p.skillCooldown > 0 ? fmt1(p.skillCooldown) + "s" : "LISTO"), "act:skill", nv && p.skillCooldown <= 0, nv ? slot_cd("skill", p.skillCooldown) : 0, false, nv ? "" : "bloq"));
		hud_redondo(vw, vh, A.dash, slot_def("SHIFT", "dash", "IMPULSO", p.dashCooldown > 0 ? fmt1(p.dashCooldown) + "s" : "LISTO", "act:dash", p.dashCooldown <= 0, slot_cd("dash", p.dashCooldown)));
		hud_redondo(vw, vh, A.inf, slot_def("Q", "inject", "Inyectar", "x" + string(PF.inventory.infectors), "act:infector", PF.inventory.infectors > 0));   // a cero se ve apagado y avisa dónde comprar
		var ui = global.ROLE_TOOL_UI[$ p.role];
		if (p.role == "engineer") { o = slot_def("", roleIconSprite("build"), "OBRAS", global.build_open ? "CERRAR" : "ABRIR", "hud:build", true, 0, global.build_open, "rol"); o.col = rdef.color; hud_redondo(vw, vh, A.obras, o); }
		else if (ui != undefined) {
			var st = roleToolStatus(p), pl = ST.placingRoleTool != undefined;
			o = slot_def("R", roleIconSprite(ui.ico), pl ? "CANCELAR" : st.label, pl ? "ELIGE" : (st.ready ? "LISTO" : (st.cd > 0 ? fmt1(st.cd) + "s" : (st.reason == "FALTA CARGA" ? "CARGA " + string(st.cost) : st.reason))), "act:role", st.ready || pl, (st.cdMax > 0 && !pl) ? st.cd / st.cdMax : 0, pl, "rol");
			o.col = rdef.color; o.badge = st.max > 0 ? string(st.count) + "/" + string(st.max) : "";
			hud_redondo(vw, vh, A.role, o);
		}
	} else {
		var mejor = pts > 0 ? plan_mejor() : "", k0 = (M.pag - 1) * 4;
		for (i = k0; i < min(k0 + 4, array_length(L)); i++) { var sid = L[i][0], q = A.mej[i - k0]; hud_redondo_mejora(vw - q[0], vh - q[1], i - k0, sid, run.cards[$ sid] ?? 0, hecho ? 5 : L[i][1], pts > 0 && plan_puede(sid), sid == mejor); }
	}
	if (hab) {   // ⇄ y ☰
		var fx = vw - A.flip[0], fy = vh - A.flip[1], bx = vw - A.build[0], by = vh - A.build[1];
		if (ui_btn(fx - 22, fy - 22, 44, 44, "mob:pag")) hud_pon_tip(tr(M.pag + 1 < np ? "MEJORAS" : "HABILIDADES"), fx, fy, 40, pts > 0 && !hecho ? tr("PUNTOS") + " " + string(pts) + " [B]" : "");
		hud_disco(fx, fy, 22, M.pag > 0 ? "#ffd45e" : "#b8944f");
		cv_fill_style("#ffffff");
		cv_begin(); cv_move(fx + 6, fy - 3); cv_line(fx + 2, fy - 6); cv_line(fx + 2, fy); cv_close(); cv_fill(); fill_r(fx - 5, fy - 3.75, 8, 1.5, "#ffffff");
		cv_begin(); cv_move(fx - 6, fy + 3); cv_line(fx - 2, fy); cv_line(fx - 2, fy + 6); cv_close(); cv_fill(); fill_r(fx - 3, fy + 2.25, 8, 1.5, "#ffffff");
		if (pts > 0 && !hecho) hud_sube(fx, fy - 34);
		if (!global.tut.active) {
			if (ui_btn(bx - 18, by - 18, 36, 36, "mob:mas")) hud_pon_tip(tr(run.build.n) + " [V]", bx, by, 18, "");
			hud_disco(bx, by, 18, "#b8944f");
			for (i = 0; i < 3; i++) fill_r(bx - 6, by - 5 + i * 4.3, 12, 1.6, "#ffffff");
		}
		if (M.pag == 0) hud_marca("skl", fx, fy, 22); else { var K = global.ui_k; global.hud_rects.skl = [(vw - 272) * K, (vh - 272) * K, 226 * K, 226 * K, current_time]; }
	}
	if (p.role == "engineer" && global.build_open && tut_ok("build")) hud_obras(p, vw, vh);
}
/// Obras del Ingeniero, desplegadas junto a su botón
function hud_obras(p, vw, vh) {
	var SB = global.SPECIAL_BUILDS, B = [["turret", "1", "TORRE", 60], ["heal", "2", "CURA", 70], ["colony", "4", "COLONIA", SB.colony.cost], ["warehouse", "7", "ALMACÉN", SB.warehouse.cost]], T = global.IS_TOUCH;
	var puede = ST.allyMother.stage >= 2, mult = getBuildMult(p), sw = T ? 64 : 40, sh = T ? 66 : 80, gap = T ? 6 : 4, W = 16 + 4 * sw + 3 * gap, X = T ? vw - 312 - W : vw - 147 - W, Y = T ? vh - 94 : vh - 282, tip = -1;
	fill_r(X, Y, W, sh + 16, "#0a0611"); cv_clear_rect(X + 2, Y + 2, W - 4, sh + 12); fill_r(X + 2, Y + 2, W - 4, sh + 12, "rgba(8,15,27,.92)");
	ui_btn(X, Y, W, sh + 16, "hud:none", false);
	for (var b = 0; b < 4; b++) { var e = B[b], x0 = X + 8 + b * (sw + gap), y0 = Y + 8, sel = ST.placingOrganType == e[0], K = global.ui_k, h = ui_btn(x0, y0, sw, sh, "build:" + e[0], true);
		global.hud_rects[$ "build:" + e[0]] = [x0 * K, y0 * K, sw * K, sh * K, current_time];
		if (h) tip = b;
		cr_rrect(x0, y0 + 4, sw, sh, 10, "#07030d"); cr_rrect(x0, y0, sw, sh, 10, "#0c0616");
		cr_rrect(x0 + 3, y0 + 3, sw - 6, sh - 6, 7, sel ? "#7dffc4" : (puede ? "#532991" : "#291745")); cr_rrect(x0 + 6, y0 + 6, sw - 12, sh - 12, 5, sel ? "#17503d" : (h && puede ? "#2c1650" : "#1f0e38"));
		cv_alpha(puede ? 1 : 0.5); var fi = obra_ico(e[0]); fi(x0 + sw / 2 - 15, y0 + (T ? 11 : 19), 30); cv_alpha(1);
		if (T) { ui_text(e[2], x0 + sw / 2, y0 + 44, "#f9f7fd", tr_cabe(e[2], "ps2p", 7.4, sw - 8), "center"); ui_text(string(round(e[3] * mult)), x0 + sw / 2, y0 + 53, "#ffd45e", 6.7, "center"); } }
	if (tip >= 0 && !T) obra_tip(B[tip][0], p, X + 8 + tip * (sw + gap) + sw / 2, Y, vw, "[" + B[tip][1] + "]", round(B[tip][3] * mult));
}
function getBuildMult(p) { return (global.ROLES[$ p.role] ?? global.ROLES.hunter).organCostMult * (1 - global.ROLE_TUNING.engineer.shopPerLv * runLv(p, "en_shop")); }
global.radar_px = [0, 0, 118];
/// Minimapa arriba a la izquierda, con dos esquinas muy redondas. Devuelve [borde derecho, arriba, borde de abajo]
function hud_radar() {
	var s = global.IS_TOUCH ? 150 : 118, X = global.IS_TOUCH ? 4 : 6, Y = X, W = s + 8, K = global.ui_k, x2 = X + W, y2 = Y + W;
	fill_r(X, Y, W, W, "rgba(8,15,27,.55)");
	renderPixelRadar(X + 4, Y + 4, s);
	cv_atenua(X + 4, Y + 4, s, s, 0.88);
	cv_borra_esquina(X - 1, Y - 1, X + 28, Y + 28, 28, pi); cv_borra_esquina(x2 + 1, y2 + 1, x2 - 28, y2 - 28, 28, 0);
	cv_borra_esquina(x2 + 1, Y - 1, x2 - 6, Y + 6, 6, -pi / 2); cv_borra_esquina(X - 1, y2 + 1, X + 6, y2 - 6, 6, pi / 2);
	cv_stroke_style("#8a6a2c"); cv_line_width(2);
	cv_begin(); cv_arc(X + 28, Y + 28, 27, pi, pi * 1.5); cv_arc(x2 - 6, Y + 6, 5, -pi / 2, 0); cv_arc(x2 - 28, y2 - 28, 27, 0, pi / 2); cv_arc(X + 6, y2 - 6, 5, pi / 2, pi); cv_close(); cv_stroke();
	global.radar_px = [(X + 4) * K, (Y + 4) * K, s * K];
	ui_btn(X + 4, Y + 4, s, s, "radar");
	var B = sget(ST, "mapBanner", undefined);   // nombre del escenario, solo al principio
	if (B != undefined && sget(B, "tag", 0) > 0) { var nm = string_upper(mapTheme().short); cv_font("ps2p", 6); var nw = cv_measure_text(nm) + 10; cv_alpha(clamp(B.tag / 0.6, 0, 1));
		fill_r(X + W / 2 - nw / 2, y2 + 3, nw, 10, "#0a0611"); ui_text(nm, X + W / 2, y2 + 5, mapTheme().accent, 6, "center"); cv_alpha(1); }
	return [x2, Y, y2];
}
global.sq_open = false;   // se abre al tocar la cara de un compañero
function hud_retrato(pt, X, Y, S, r) {
	cr_rrect(X, Y, S, S, 8, "#363c4c"); cr_rrect(X + 2, Y + 2, S - 4, S - 4, 6, "#0f1b2f");
	drawHabitatFauna({ type: pt.type, x: X + S / 2, y: Y + S / 2, size: r, color: pt.color, accent: sget(pt, "accent", pt.color), angle: 0, level: pt.level, maxLevel: sget(pt, "maxLevel", 10), domesticVariant: sget(pt, "domesticVariant", false) }, ST.timeElapsed);
}
function hud_squad_panel(p, R, k) {
	var allies = [], mine = squadMinionsFor(p), pets = [];
	for (var i = 0, _q1 = ST.agents; i < array_length(_q1); i++) if (_q1[i].team == "ally") array_push(allies, _q1[i]);
	for (var j = 0, _q2 = ST.battlePets; j < array_length(_q2); j++) if (_q2[j].hp > 0) array_push(pets, _q2[j]);
	var np = array_length(pets), lado = global.IS_TOUCH && R[0] > 0, X = lado ? R[0] + 44 : 6, Y = lado ? 52 : (R[2] > 0 ? R[2] : 88) + 16;   // bajo el minimapa; en táctil, a su lado
	var titulo = np > 0 ? "MASCOTAS (" + string(np) + ")" : "ESCUADRÓN (" + string(array_length(allies)) + ")";
	hud_zoom_on(k);
	if (!global.sq_open) {
		if (np == 0) {
			if (array_length(mine) > 0 && array_length(allies) < 2) {   // sin caras que tocar: solo la etiqueta
				cv_font("ps2p", 6.4); var lw = cv_measure_text(titulo) + 32, hv0 = ui_btn(X, Y, lw, 30, "sq:toggle");
				cr_rrect(X, Y, lw, 30, 8, "#8a6a2c"); cr_rrect(X + 2, Y + 2, lw - 4, 26, 6, hv0 ? "#241d33" : "#0a1220");
				ui_text(titulo, X + 9, Y + 15, "#f3c349", 6.4, "left", "ps2p", "middle"); cr_glyph("▾", X + lw - 17, Y + 11, 8, "#c5b4ec");
			}
		} else {   // fichas mini: retrato y vida
			if (lado) { X = 4; Y = R[2] + 6; }
			var ww = 28 + np * 46;
			cr_rrect(X, Y, ww, 60, 12, "#8a6a2c"); cr_rrect(X + 2, Y + 2, ww - 4, 56, 10, "#0a1220");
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
	cr_rrect(X, Y, W, HH, 12, "#8a6a2c"); cr_rrect(X + 2, Y + 2, W - 4, HH - 4, 10, "#080f1c");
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
	var w = min(vw * 0.92, 560), cx = vw / 2;
	if (global.IS_TOUCH && cx - w / 2 < 176 * hud_k()) { var k = hud_k(), x1 = 176 * k, x2 = vw - 202 * k; w = min(w, x2 - x1); cx = (x1 + x2) / 2; }   // entre el minimapa y los mandos
	var lines = ui_wrap(B.blurb, "ps2p", 7, w - 32), h = 58 + array_length(lines) * 13;
	var xx = round(cx - w / 2), yy = global.IS_TOUCH ? max(128, round(98 * hud_k())) : 128;
	if (global.org_sel != undefined) yy = global.IS_TOUCH ? org_panel_y() + 82 : max(yy, round(view_h() * 0.18) + 64);   // debajo del panel de la obra
	fill_r(xx, yy, w, h, B.accent); fill_r(xx + 3, yy + 3, w - 6, h - 6, "rgba(8,15,27,.93)");
	ui_text("MAPA ALEATORIO", cx, yy + 12, "#a586d3", 7, "center");
	ui_text_sh(B.name, cx, yy + 26, B.accent, 12, "center");
	for (var l = 0; l < array_length(lines); l++) ui_text(lines[l], cx, yy + 48 + l * 13, "#e7ddf5", 7, "center");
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
	tex_soltar("Partida");
	pul_limpia(); membrana("#8cd9f8", 600);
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
			else if (parts[1] == "cfg") { global.hud_cfg_open = !global.hud_cfg_open; global.sq_open = false; }
			else if (parts[1] == "cerrar") global.hud_cfg_open = false;
			else if (parts[1] == "aim") toggleAutoAim();
			else if (parts[1] == "mute") audio_toggle_mute();
			else if (parts[1] == "build") global.build_open = !global.build_open;
			break;
		case "tac": break;   // FUEGO se mantiene pulsado: lo lleva scr_input
		case "skl":
			runBuySkill(parts[1]);
			break;
		case "mob": mob_action(parts); break;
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
		case "ping": ping_action(parts[1]); break;
		case "radar": global.sen.mapa = true; break;
		case "mapa": break;
		case "end":
			if (parts[1] == "again") { ST.endInfo = undefined; startMatch(); }
			else returnToLab();
			break;
		default: lobby_action(parts);
	}
}
