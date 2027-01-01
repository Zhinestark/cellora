/// scr_canvas — Emulación del contexto 2D de <canvas> sobre GameMaker.
/// El juego original dibuja todo con la API de canvas (rutas, arcos, degradados, transformaciones).
/// Estas funciones reproducen ese modelo para poder portar el arte sin cambiar su aspecto.
/// Convención: el contexto es global (el destino actual: pantalla o un lienzo/superficie).

#macro TAU 6.283185307179586
#macro CV_MAXV 960

function cv_init() {
	global.cv_col_cache = ds_map_create();
	global.cv = cv_state_new();
	global.cv_stack = [];
	global.cv_targets = [];
	global.cv_path = [];        // subrutas: arrays planos [x0,y0,x1,y1,...]
	global.cv_closed = [];      // si cada subruta está cerrada
	global.cv_cur = -1;         // índice de la subruta actual
	global.cv_fonts = ds_map_create();
	global.cv_font_files = {
		ps2p: "fonts/pressstart2p.ttf",
		silk: "fonts/silkscreen.ttf",
		silkb: "fonts/silkscreen_bold.ttf",
		cifras: "fonts/cifras.ttf",   // números del HUD (Arial negrita en el original)
		lilita: "fonts/lilitaone.ttf",
		lob: "fonts/lilitaone.ttf"   // la misma letra, medida en píxeles exactos como en el original
	};
	global.cv_measure_font = -1;
	draw_set_circle_precision(64);
}

function cv_state_new() {
	return {
		m: [1, 0, 0, 1, 0, 0],      // matriz afín a,b,c,d,e,f
		fill_c: c_black, fill_a: 1, fill_g: undefined,
		stroke_c: c_black, stroke_a: 1, stroke_g: undefined,
		lw: 1, alpha: 1,
		cap: "butt", join: "miter",
		dash: [],
		font_key: "ps2p", font_px: 10, font_bold: false, font: -1,
		align: "start", baseline: "alphabetic",
		add: false
	};
}

/// Copia el estado reutilizando estructuras ya soltadas (cv_save se llama cientos de veces por fotograma)
global.cv_pool = [];
function cv_state_copy(s) {
	if (array_length(global.cv_pool) == 0) array_push(global.cv_pool, cv_state_new());
	var o = array_pop(global.cv_pool);
	array_copy(o.m, 0, s.m, 0, 6);
	o.fill_c = s.fill_c; o.fill_a = s.fill_a; o.fill_g = s.fill_g;
	o.stroke_c = s.stroke_c; o.stroke_a = s.stroke_a; o.stroke_g = s.stroke_g;
	o.lw = s.lw; o.alpha = s.alpha; o.cap = s.cap; o.join = s.join; o.dash = s.dash;
	o.font_key = s.font_key; o.font_px = s.font_px; o.font = s.font;
	o.align = s.align; o.baseline = s.baseline; o.add = s.add;
	return o;
}

// ---------- Colores CSS ----------
/// Devuelve [color_gm, alpha] para una cadena CSS (#rgb, #rrggbb, #rrggbbaa, rgb(), rgba(), hsl(), hsla(), nombres)
/// Color con alfa variable sin pasar por texto (para lo que cambia en cada fotograma)
function cv_rgba(r, g, b, a) { return [make_color_rgb(r, g, b), clamp(a, 0, 1)]; }
function css_col(str) {
	if (!is_string(str)) return is_array(str) ? str : [c_white, 1];
	var hit = global.cv_col_cache[? str];
	if (hit != undefined) return hit;
	var s = string_lower(string_trim(str));
	var r = 0, g = 0, b = 0, a = 1;
	if (string_char_at(s, 1) == "#") {
		var h = string_delete(s, 1, 1);
		var L = string_length(h);
		if (L == 3 || L == 4) {
			r = hex_val(string_char_at(h, 1)) * 17; g = hex_val(string_char_at(h, 2)) * 17; b = hex_val(string_char_at(h, 3)) * 17;
			if (L == 4) a = hex_val(string_char_at(h, 4)) * 17 / 255;
		} else {
			r = hex_val(string_copy(h, 1, 2)); g = hex_val(string_copy(h, 3, 2)); b = hex_val(string_copy(h, 5, 2));
			if (L >= 8) a = hex_val(string_copy(h, 7, 2)) / 255;
		}
	} else if (string_pos("rgb", s) == 1) {
		var inside = string_copy(s, string_pos("(", s) + 1, string_pos(")", s) - string_pos("(", s) - 1);
		inside = string_replace_all(inside, "/", ",");
		inside = string_replace_all(inside, " ", ",");
		var parts = css_split_nums(inside);
		r = parts[0]; g = parts[1]; b = parts[2]; if (array_length(parts) > 3) a = parts[3];
	} else if (string_pos("hsl", s) == 1) {
		var inside2 = string_copy(s, string_pos("(", s) + 1, string_pos(")", s) - string_pos("(", s) - 1);
		inside2 = string_replace_all(inside2, "%", "");
		inside2 = string_replace_all(inside2, "deg", "");
		inside2 = string_replace_all(inside2, "/", ",");
		inside2 = string_replace_all(inside2, " ", ",");
		var p2 = css_split_nums(inside2);
		var rgb = hsl_to_rgb(p2[0], p2[1] / 100, p2[2] / 100);
		r = rgb[0]; g = rgb[1]; b = rgb[2]; if (array_length(p2) > 3) a = p2[3];
	} else {
		switch (s) {
			case "white": r = 255; g = 255; b = 255; break;
			case "black": break;
			case "transparent": a = 0; break;
			case "red": r = 255; break;
			case "gold": r = 255; g = 215; break;
			case "yellow": r = 255; g = 255; break;
			case "orange": r = 255; g = 165; break;
			case "cyan": g = 255; b = 255; break;
			case "lime": g = 255; break;
			default: r = 255; g = 255; b = 255; break;
		}
	}
	var out = [make_color_rgb(clamp(round(r), 0, 255), clamp(round(g), 0, 255), clamp(round(b), 0, 255)), clamp(a, 0, 1)];
	if (ds_map_size(global.cv_col_cache) > 6000) ds_map_clear(global.cv_col_cache);
	global.cv_col_cache[? str] = out;
	return out;
}

function css_split_nums(s) {
	var arr = string_split(s, ",", true);
	var out = [];
	for (var i = 0; i < array_length(arr); i++) {
		var t = string_trim(arr[i]);
		if (t == "") continue;
		var pct = string_pos("%", t) > 0;
		t = string_replace_all(t, "%", "");
		var v = real(t);
		if (pct && array_length(out) == 3) v = v / 100;
		array_push(out, v);
	}
	while (array_length(out) < 3) array_push(out, 0);
	return out;
}

function hex_val(h) {
	var v = 0;
	for (var i = 1; i <= string_length(h); i++) {
		var ch = ord(string_char_at(h, i));
		var d = 0;
		if (ch >= 48 && ch <= 57) d = ch - 48;
		else if (ch >= 97 && ch <= 102) d = ch - 87;
		else if (ch >= 65 && ch <= 70) d = ch - 55;
		v = v * 16 + d;
	}
	return v;
}

function hsl_to_rgb(h, s, l) {
	h = ((h mod 360) + 360) mod 360;
	var c = (1 - abs(2 * l - 1)) * s;
	var xx = c * (1 - abs(((h / 60) mod 2) - 1));
	var m = l - c / 2;
	var r = 0, g = 0, b = 0;
	if (h < 60) { r = c; g = xx; }
	else if (h < 120) { r = xx; g = c; }
	else if (h < 180) { g = c; b = xx; }
	else if (h < 240) { g = xx; b = c; }
	else if (h < 300) { r = xx; b = c; }
	else { r = c; b = xx; }
	return [(r + m) * 255, (g + m) * 255, (b + m) * 255];
}

// ---------- Estilos ----------
/// fillStyle = cadena CSS o degradado
function cv_fill_style(v) {
	var s = global.cv;
	if (is_struct(v)) { s.fill_g = v; }
	else { var cc = css_col(v); s.fill_c = cc[0]; s.fill_a = cc[1]; s.fill_g = undefined; }
}
function cv_stroke_style(v) {
	var s = global.cv;
	if (is_struct(v)) { s.stroke_g = v; }
	else { var cc = css_col(v); s.stroke_c = cc[0]; s.stroke_a = cc[1]; s.stroke_g = undefined; }
}
/// fillStyle/strokeStyle directos desde componentes (evita crear cadenas rgba dinámicas)
function cv_fill_rgb(r, g, b, a = 1) { var s = global.cv; s.fill_c = make_color_rgb(r, g, b); s.fill_a = clamp(a, 0, 1); s.fill_g = undefined; }
function cv_stroke_rgb(r, g, b, a = 1) { var s = global.cv; s.stroke_c = make_color_rgb(r, g, b); s.stroke_a = clamp(a, 0, 1); s.stroke_g = undefined; }
/// "r,g,b" + alfa (patrón "rgba(" + rgb + "," + a + ")" del original)
function cv_fill_rgbs(rgb, a) { var c = css_col("rgb(" + rgb + ")"); var s = global.cv; s.fill_c = c[0]; s.fill_a = clamp(a, 0, 1); s.fill_g = undefined; }
function cv_stroke_rgbs(rgb, a) { var c = css_col("rgb(" + rgb + ")"); var s = global.cv; s.stroke_c = c[0]; s.stroke_a = clamp(a, 0, 1); s.stroke_g = undefined; }
function cv_line_width(w) { global.cv.lw = w; }
function cv_alpha(a) { global.cv.alpha = clamp(a, 0, 1); }
function cv_get_alpha() { return global.cv.alpha; }
function cv_line_cap(c) { global.cv.cap = c; }
function cv_line_join(j) { global.cv.join = j; }
function cv_line_dash(arr) { global.cv.dash = arr; }
function cv_additive(on) { global.cv.add = on; }

/// font: familia ("ps2p","silk","silkb","lilita"), tamaño en px
function cv_font(key, px) {
	var s = global.cv;
	px = max(1, round(px));
	if (s.font_px == px && s.font_key == key && s.font != -1) return;
	s.font_key = key; s.font_px = px;
	s.font = cv_get_font(key, px);
}
global.GUI_K = 1;   // píxeles de pantalla por unidad de interfaz (solo cambia en táctil)
function cv_get_font(key, px) {
	var fid = key + "_" + string(px);
	var f = global.cv_fonts[? fid];
	if (f == undefined) {
		var file = variable_struct_get(global.cv_font_files, key);
		px = max(1, round(px * global.GUI_K));   // en el móvil la letra se crea al tamaño real de la pantalla
		if (file == undefined) file = global.cv_font_files.ps2p;
		// font_add mide en puntos: 0,75 pt = 1 px. Las fuentes del laboratorio (lilita, crs) ya llevan sus medidas ajustadas.
		f = font_add(file, (key == "ps2p" || key == "silk" || key == "silkb" || key == "lob" || key == "cifras") ? px * 0.75 : px, false, false, 32, 0x24FF);
		if (f == -1) f = fnt_fallback_get();
		global.cv_fonts[? fid] = f;
	}
	return f;
}
function fnt_fallback_get() { return -1; }
function cv_text_align(a) { global.cv.align = a; }
function cv_text_baseline(b) { global.cv.baseline = b; }

// ---------- Degradados ----------
function cv_radial(x0, y0, r0, x1, y1, r1) {
	return { kind: 1, x0: x0, y0: y0, r0: r0, x1: x1, y1: y1, r1: r1, stops: [],
		add: function(t, col) { var cc = css_col(col); array_push(stops, [t, cc[0], cc[1]]); return self; },
		addc: function(t, r, g, b, a) { array_push(stops, [t, make_color_rgb(r, g, b), clamp(a, 0, 1)]); return self; } };
}
function cv_linear(x0, y0, x1, y1) {
	return { kind: 0, x0: x0, y0: y0, x1: x1, y1: y1, stops: [],
		add: function(t, col) { var cc = css_col(col); array_push(stops, [t, cc[0], cc[1]]); return self; },
		addc: function(t, r, g, b, a) { array_push(stops, [t, make_color_rgb(r, g, b), clamp(a, 0, 1)]); return self; } };
}
/// Evalúa el degradado en (px,py) → [color, alpha]
function cv_grad_eval(g, px, py) {
	var t = 0;
	if (g.kind == 0) {
		var dx = g.x1 - g.x0, dy = g.y1 - g.y0, L2 = dx * dx + dy * dy;
		t = L2 > 0 ? ((px - g.x0) * dx + (py - g.y0) * dy) / L2 : 0;
	} else {
		var cdx = g.x1 - g.x0, cdy = g.y1 - g.y0, dr = g.r1 - g.r0;
		var pdx = px - g.x0, pdy = py - g.y0;
		var A = cdx * cdx + cdy * cdy - dr * dr;
		var B = pdx * cdx + pdy * cdy + g.r0 * dr;
		var C = pdx * pdx + pdy * pdy - g.r0 * g.r0;
		if (abs(A) < 0.0001) { t = B != 0 ? C / (2 * B) : 0; }
		else {
			var disc = B * B - A * C;
			if (disc < 0) t = 1;
			else {
				var sq = sqrt(disc);
				var t1 = (B + sq) / A, t2 = (B - sq) / A;
				t = max(t1, t2);
				if (g.r0 + t * dr < 0) t = min(t1, t2);
			}
		}
	}
	t = clamp(t, 0, 1);
	var st = g.stops, n = array_length(st);
	if (n == 0) return [c_black, 0];
	if (t <= st[0][0]) return [st[0][1], st[0][2]];
	for (var i = 1; i < n; i++) {
		if (t <= st[i][0]) {
			var a = st[i - 1], b = st[i];
			var k = (b[0] - a[0]) > 0 ? (t - a[0]) / (b[0] - a[0]) : 0;
			return [merge_color(a[1], b[1], k), lerp(a[2], b[2], k)];
		}
	}
	return [st[n - 1][1], st[n - 1][2]];
}

// ---------- Transformaciones ----------
function cv_save() { array_push(global.cv_stack, cv_state_copy(global.cv)); }
/// Cambiar la matriz obliga a la GPU a cerrar el lote de dibujo: si entre save y restore no se movió nada, no se toca
function cv_restore() {
	if (array_length(global.cv_stack) == 0) return;
	var a = global.cv.m, b;
	array_push(global.cv_pool, global.cv); global.cv = array_pop(global.cv_stack);
	b = global.cv.m;
	if (!array_equals(a, b)) cv_apply_matrix();
}
global.cv_mat = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1];   // siempre la misma: crear una por llamada daba trabajo al recolector de memoria
function cv_apply_matrix() {
	var m = global.cv.m, A = global.cv_mat;
	A[@ 0] = m[0]; A[@ 1] = m[1]; A[@ 4] = m[2]; A[@ 5] = m[3]; A[@ 12] = m[4]; A[@ 13] = m[5];
	matrix_set(matrix_world, A);
}
function cv_translate(tx, ty) {
	var m = global.cv.m;
	m[@ 4] += m[0] * tx + m[2] * ty;
	m[@ 5] += m[1] * tx + m[3] * ty;
	cv_apply_matrix();
}
function cv_scale(sx, sy) {
	if (sy == undefined) sy = sx;
	var m = global.cv.m;
	m[@ 0] *= sx; m[@ 1] *= sx; m[@ 2] *= sy; m[@ 3] *= sy;
	cv_apply_matrix();
}
function cv_rotate(t) {
	var m = global.cv.m, cs = cos(t), sn = sin(t);
	var a = m[0], b = m[1], c = m[2], d = m[3];
	m[@ 0] = a * cs + c * sn; m[@ 1] = b * cs + d * sn;
	m[@ 2] = -a * sn + c * cs; m[@ 3] = -b * sn + d * cs;
	cv_apply_matrix();
}
/// translate(tx, ty) · rotate(t) · scale(sx, sy) · translate(-px, -py) de una vez
function cv_pose(tx, ty, px, py, t, sx, sy) {
	var m = global.cv.m, a = m[0], b = m[1], c = m[2], d = m[3], cs = cos(t), sn = sin(t);
	var a1 = cs * sx, b1 = sn * sx, c1 = -sn * sy, d1 = cs * sy, e1 = tx - a1 * px - c1 * py, f1 = ty - b1 * px - d1 * py;
	m[@ 0] = a * a1 + c * b1; m[@ 1] = b * a1 + d * b1;
	m[@ 2] = a * c1 + c * d1; m[@ 3] = b * c1 + d * d1;
	m[@ 4] += a * e1 + c * f1; m[@ 5] += b * e1 + d * f1;
	cv_apply_matrix();
}
function cv_set_transform(a, b, c, d, e, f) {
	var m = global.cv.m;
	m[@ 0] = a; m[@ 1] = b; m[@ 2] = c; m[@ 3] = d; m[@ 4] = e; m[@ 5] = f;
	cv_apply_matrix();
}
function cv_reset_transform() { cv_set_transform(1, 0, 0, 1, 0, 0); }
function cv_scale_factor() { var m = global.cv.m; return sqrt(abs(m[0] * m[3] - m[1] * m[2])); }

// ---------- Rutas ----------
/// Un círculo o elipse completo y solo en la ruta se guarda como figura (cv_prim) y se pinta de una vez, sin generar sus puntos.
global.cv_prim = undefined;
function cv_begin() { if (global.cv_cur >= 0) { global.cv_path = []; global.cv_closed = []; global.cv_cur = -1; } global.cv_prim = undefined; }
function cv_prim_flush() {
	var P = global.cv_prim;
	global.cv_prim = undefined;
	cv_ellipse(P[0], P[1], P[2], P[3], 0, P[4], P[4] + (P[5] ? -TAU : TAU), P[5], true);
}
function cv_move(xx, yy) {
	if (global.cv_prim != undefined) cv_prim_flush();
	array_push(global.cv_path, [xx, yy]);
	array_push(global.cv_closed, false);
	global.cv_cur = array_length(global.cv_path) - 1;
}
function cv_line(xx, yy) {
	if (global.cv_prim != undefined) cv_prim_flush();
	if (global.cv_cur < 0) { cv_move(xx, yy); return; }
	var p = global.cv_path[global.cv_cur];
	array_push(p, xx, yy);
}
function cv_close() {
	if (global.cv_prim != undefined) return;
	if (global.cv_cur < 0) return;
	global.cv_closed[global.cv_cur] = true;
	var p = global.cv_path[global.cv_cur];
	// tras closePath, la siguiente línea empieza en el primer punto
	cv_move(p[0], p[1]);
}
function cv_arc_segs(r, sweep) {
	var px = r * cv_scale_factor();
	return clamp(ceil(abs(sweep) * px / 3), 4, 72);
}
/// arc(xx,yy,r,a0,a1,ccw) — igual que canvas
function cv_arc(xx, yy, r, a0, a1, ccw = false) {
	r = max(0, r);
	var sweep;
	if (!ccw) {
		sweep = a1 - a0;
		if (sweep >= TAU) sweep = TAU;
		else if (sweep < 0) { sweep = sweep mod TAU; if (sweep < 0) sweep += TAU; }
	} else {
		sweep = a1 - a0;
		if (sweep <= -TAU) sweep = -TAU;
		else if (sweep > 0) { sweep = sweep mod TAU; if (sweep > 0) sweep -= TAU; }
	}
	if (global.cv_prim != undefined) cv_prim_flush();
	if (abs(sweep) == TAU && global.cv_cur < 0) { global.cv_prim = [xx, yy, r, r, a0, sweep < 0]; return; }
	var n = cv_arc_segs(r, sweep);
	for (var i = 0; i <= n; i++) {
		var a = a0 + sweep * i / n;
		var px = xx + cos(a) * r, py = yy + sin(a) * r;
		if (i == 0) { if (global.cv_cur < 0) cv_move(px, py); else cv_line(px, py); }
		else cv_line(px, py);
	}
}
/// ellipse(xx,yy,rx,ry,rot,a0,a1,ccw)
function cv_ellipse(xx, yy, rx, ry, rot, a0, a1, ccw = false, raw = false) {
	rx = max(0, rx); ry = max(0, ry);
	var sweep = a1 - a0;
	if (!ccw) { if (sweep >= TAU) sweep = TAU; else if (sweep < 0) { sweep = sweep mod TAU; if (sweep < 0) sweep += TAU; } }
	else { if (sweep <= -TAU) sweep = -TAU; else if (sweep > 0) { sweep = sweep mod TAU; if (sweep > 0) sweep -= TAU; } }
	if (global.cv_prim != undefined) cv_prim_flush();
	if (!raw && rot == 0 && abs(sweep) == TAU && global.cv_cur < 0) { global.cv_prim = [xx, yy, rx, ry, a0, sweep < 0]; return; }
	var n = cv_arc_segs(max(rx, ry), sweep);
	var cr = cos(rot), sr = sin(rot);
	for (var i = 0; i <= n; i++) {
		var a = a0 + sweep * i / n;
		var ex = cos(a) * rx, ey = sin(a) * ry;
		var px = xx + ex * cr - ey * sr, py = yy + ex * sr + ey * cr;
		if (i == 0) { if (global.cv_cur < 0) cv_move(px, py); else cv_line(px, py); }
		else cv_line(px, py);
	}
}
function cv_quad(cpx, cpy, xx, yy) {
	if (global.cv_prim != undefined) cv_prim_flush();
	if (global.cv_cur < 0) cv_move(cpx, cpy);
	var p = global.cv_path[global.cv_cur], L = array_length(p);
	var x0 = p[L - 2], y0 = p[L - 1];
	var n = clamp(ceil((point_distance(x0, y0, cpx, cpy) + point_distance(cpx, cpy, xx, yy)) * cv_scale_factor() / 4), 3, 32);
	for (var i = 1; i <= n; i++) {
		var t = i / n, u = 1 - t;
		array_push(p, u * u * x0 + 2 * u * t * cpx + t * t * xx, u * u * y0 + 2 * u * t * cpy + t * t * yy);
	}
}
function cv_bezier(c1x, c1y, c2x, c2y, xx, yy) {
	if (global.cv_prim != undefined) cv_prim_flush();
	if (global.cv_cur < 0) cv_move(c1x, c1y);
	var p = global.cv_path[global.cv_cur], L = array_length(p);
	var x0 = p[L - 2], y0 = p[L - 1];
	var n = clamp(ceil((point_distance(x0, y0, c1x, c1y) + point_distance(c1x, c1y, c2x, c2y) + point_distance(c2x, c2y, xx, yy)) * cv_scale_factor() / 4), 4, 40);
	for (var i = 1; i <= n; i++) {
		var t = i / n, u = 1 - t;
		var a = u * u * u, b = 3 * u * u * t, c = 3 * u * t * t, d = t * t * t;
		array_push(p, a * x0 + b * c1x + c * c2x + d * xx, a * y0 + b * c1y + c * c2y + d * yy);
	}
}
function cv_rect(xx, yy, w, h) {
	cv_move(xx, yy); cv_line(xx + w, yy); cv_line(xx + w, yy + h); cv_line(xx, yy + h); cv_close();
}
function cv_round_rect(xx, yy, w, h, r) {
	if (is_array(r)) r = r[0];
	r = min(r, abs(w) / 2, abs(h) / 2);
	cv_move(xx + r, yy);
	cv_line(xx + w - r, yy); cv_arc(xx + w - r, yy + r, r, -pi / 2, 0);
	cv_line(xx + w, yy + h - r); cv_arc(xx + w - r, yy + h - r, r, 0, pi / 2);
	cv_line(xx + r, yy + h); cv_arc(xx + r, yy + h - r, r, pi / 2, pi);
	cv_line(xx, yy + r); cv_arc(xx + r, yy + r, r, pi, pi * 1.5);
	cv_close();
}

// ---------- Relleno ----------
function cv_blend_begin() { if (global.cv.add) gpu_set_blendmode(bm_add); }
function cv_blend_end() { if (global.cv.add) gpu_set_blendmode(bm_normal); }

function cv_fill() {
	var s = global.cv;
	var ga = s.alpha;
	if (ga <= 0) return;
	if (global.cv_prim != undefined) {
		var P = global.cv_prim;
		if (s.fill_g == undefined) {
			if (P[2] <= 0 || P[3] <= 0 || s.fill_a <= 0) return;
			cv_blend_begin();
			draw_set_alpha(s.fill_a * ga);
			draw_ellipse_color(P[0] - P[2], P[1] - P[3], P[0] + P[2], P[1] + P[3], s.fill_c, s.fill_c, false);
			draw_set_alpha(1);
			cv_blend_end();
			return;
		}
		var G = s.fill_g, ns = array_length(G.stops);
		if (G.kind == 1 && P[2] == P[3] && G.x0 == P[0] && G.y0 == P[1] && G.x1 == P[0] && G.y1 == P[1] && G.r0 == 0 && G.r1 > 0 && (ns == 2 || ns == 3) && G.stops[0][0] == 0 && G.stops[ns - 1][0] == 1) {
			if (P[2] > 0) { cv_blend_begin(); cv_radial_disc(P, G, ns, ga); cv_blend_end(); }
			return;
		}
		cv_prim_flush();
	}
	cv_blend_begin();
	var nsub = array_length(global.cv_path);
	for (var k = 0; k < nsub; k++) {
		var p = global.cv_path[k];
		var n = array_length(p) div 2;
		// quitar el punto final duplicado
		if (n >= 2 && p[0] == p[(n - 1) * 2] && p[1] == p[(n - 1) * 2 + 1]) n--;
		if (n < 3) continue;
		if (s.fill_g != undefined) {
			var gg = s.fill_g, ng = array_length(gg.stops);
			if (ng == 0) continue;
			if (ng > 4) { cv_fill_grad_poly(p, n, gg, ga); continue; }
			var esc = 1 / max(1, gg.kind == 1 ? gg.r1 : point_distance(gg.x0, gg.y0, gg.x1, gg.y1));   // la GPU evalúa el degradado en cada píxel
			cv_grad_shader(gg, ga, gg.kind == 1 ? 2 : 1, gg.x0, gg.y0, esc, 1);
			cv_fill_poly(p, n, c_white, 1);
			shader_reset();
		}
		else cv_fill_poly(p, n, s.fill_c, s.fill_a * ga);
	}
	cv_blend_end();
}

function cv_poly_is_convex(p, n) {
	var sgn0 = 0;
	for (var i = 0; i < n; i++) {
		var i1 = (i + 1) mod n, i2 = (i + 2) mod n;
		var ax = p[i1 * 2] - p[i * 2], ay = p[i1 * 2 + 1] - p[i * 2 + 1];
		var bx = p[i2 * 2] - p[i1 * 2], by = p[i2 * 2 + 1] - p[i1 * 2 + 1];
		var cr = ax * by - ay * bx;
		if (abs(cr) < 0.000001) continue;
		var sg = cr > 0 ? 1 : -1;
		if (sgn0 == 0) sgn0 = sg; else if (sg != sgn0) return false;
	}
	return true;
}

/// ¿El centroide ve todos los vértices dando una sola vuelta? (deja el centro en global.cv_star)
global.cv_star = [0, 0];
function cv_poly_star(p, n) {
	var cx = 0, cy = 0, i;
	for (i = 0; i < n; i++) { cx += p[i * 2]; cy += p[i * 2 + 1]; }
	cx /= n; cy /= n;
	var qx = p[n * 2 - 2] - cx, qy = p[n * 2 - 1] - cy, sg = 0, cruces = 0;
	for (i = 0; i < n; i++) {
		var ex = p[i * 2] - cx, ey = p[i * 2 + 1] - cy, cr = qx * ey - qy * ex;
		if (abs(cr) < 0.000001) { if (qx * ex + qy * ey < 0) return false; }
		else if (sg == 0) sg = sign(cr);
		else if (sign(cr) != sg) return false;
		if ((qy < 0) != (ey < 0)) cruces++;
		qx = ex; qy = ey;
	}
	global.cv_star[0] = cx; global.cv_star[1] = cy;
	return sg != 0 && cruces == 2;
}
function cv_fill_poly(p, n, col, a) {
	if (a <= 0) return;
	if (cv_poly_is_convex(p, n)) {
		draw_primitive_begin(pr_trianglelist);
		var cnt = 0;
		for (var i = 1; i < n - 1; i++) {
			draw_vertex_color(p[0], p[1], col, a);
			draw_vertex_color(p[i * 2], p[i * 2 + 1], col, a);
			draw_vertex_color(p[i * 2 + 2], p[i * 2 + 3], col, a);
			cnt += 3;
			if (cnt >= CV_MAXV) { draw_primitive_end(); draw_primitive_begin(pr_trianglelist); cnt = 0; }
		}
		draw_primitive_end();
	} else if (cv_poly_star(p, n)) {   // todos sus puntos se ven desde el centro: abanico, sin recortar orejas
		var sx = global.cv_star[0], sy = global.cv_star[1], qx = p[n * 2 - 2], qy = p[n * 2 - 1], cs = 0;
		draw_primitive_begin(pr_trianglelist);
		for (var k = 0; k < n; k++) {
			var ex = p[k * 2], ey = p[k * 2 + 1];
			draw_vertex_color(sx, sy, col, a); draw_vertex_color(qx, qy, col, a); draw_vertex_color(ex, ey, col, a);
			qx = ex; qy = ey; cs += 3;
			if (cs >= CV_MAXV) { draw_primitive_end(); draw_primitive_begin(pr_trianglelist); cs = 0; }
		}
		draw_primitive_end();
	} else {
		var tris = cv_earclip(p, n);
		draw_primitive_begin(pr_trianglelist);
		var cnt2 = 0;
		for (var j = 0; j < array_length(tris); j++) {
			var t = tris[j];
			draw_vertex_color(p[t * 2], p[t * 2 + 1], col, a);
			cnt2++;
			if (cnt2 >= CV_MAXV && (cnt2 mod 3) == 0) { draw_primitive_end(); draw_primitive_begin(pr_trianglelist); cnt2 = 0; }
		}
		draw_primitive_end();
	}
}

/// Triangulación por recorte de orejas (polígonos cóncavos). Devuelve índices.
function cv_earclip(p, n) {
	var idx = array_create(n);
	var area = 0;
	for (var i = 0; i < n; i++) {
		idx[i] = i;
		var j = (i + 1) mod n;
		area += p[i * 2] * p[j * 2 + 1] - p[j * 2] * p[i * 2 + 1];
	}
	var ccw = area > 0;
	var out = [];
	var guard = 0;
	var m = n;
	var v = 0;
	while (m > 3 && guard < n * n) {
		guard++;
		var i0 = idx[(v + m - 1) mod m], i1 = idx[v mod m], i2 = idx[(v + 1) mod m];
		var ax = p[i0 * 2], ay = p[i0 * 2 + 1], bx = p[i1 * 2], by = p[i1 * 2 + 1], cx = p[i2 * 2], cy = p[i2 * 2 + 1];
		var cr = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax);
		var isEar = ccw ? cr > 0 : cr < 0;
		if (isEar) {
			for (var q = 0; q < m; q++) {
				var iq = idx[q];
				if (iq == i0 || iq == i1 || iq == i2) continue;
				if (cv_point_in_tri(p[iq * 2], p[iq * 2 + 1], ax, ay, bx, by, cx, cy)) { isEar = false; break; }
			}
		}
		if (isEar) {
			array_push(out, i0, i1, i2);
			array_delete(idx, v mod m, 1);
			m--;
			v = max(0, v - 1);
		} else v = (v + 1) mod m;
	}
	if (m == 3) array_push(out, idx[0], idx[1], idx[2]);
	else if (m > 3) { // no se pudo (polígono que se cruza): abanico de reserva
		for (var f = 1; f < m - 1; f++) array_push(out, idx[0], idx[f], idx[f + 1]);
	}
	return out;
}
function cv_point_in_tri(px, py, ax, ay, bx, by, cx, cy) {
	var d1 = (px - bx) * (ay - by) - (ax - bx) * (py - by);
	var d2 = (px - cx) * (by - cy) - (bx - cx) * (py - cy);
	var d3 = (px - ax) * (cy - ay) - (cx - ax) * (py - ay);
	var neg = (d1 < 0) || (d2 < 0) || (d3 < 0);
	var pos = (d1 > 0) || (d2 > 0) || (d3 > 0);
	return !(neg && pos);
}

/// Relleno con degradado: anillos concéntricos desde el centroide (aproxima el degradado por vértice)
function cv_fill_grad_poly(p, n, g, ga) {
	var cx = 0, cy = 0;
	for (var i = 0; i < n; i++) { cx += p[i * 2]; cy += p[i * 2 + 1]; }
	cx /= n; cy /= n;
	var R = 5;
	draw_primitive_begin(pr_trianglelist);
	var cnt = 0;
	var cc = cv_grad_eval(g, cx, cy);
	for (var ring = 0; ring < R; ring++) {
		var t0 = ring / R, t1 = (ring + 1) / R;
		for (var i2 = 0; i2 < n; i2++) {
			var j = (i2 + 1) mod n;
			var ax = p[i2 * 2], ay = p[i2 * 2 + 1], bx = p[j * 2], by = p[j * 2 + 1];
			var ax1 = cx + (ax - cx) * t1, ay1 = cy + (ay - cy) * t1, bx1 = cx + (bx - cx) * t1, by1 = cy + (by - cy) * t1;
			var c1a = cv_grad_eval(g, ax1, ay1), c1b = cv_grad_eval(g, bx1, by1);
			if (ring == 0) {
				draw_vertex_color(cx, cy, cc[0], cc[1] * ga);
				draw_vertex_color(ax1, ay1, c1a[0], c1a[1] * ga);
				draw_vertex_color(bx1, by1, c1b[0], c1b[1] * ga);
				cnt += 3;
			} else {
				var ax0 = cx + (ax - cx) * t0, ay0 = cy + (ay - cy) * t0, bx0 = cx + (bx - cx) * t0, by0 = cy + (by - cy) * t0;
				var c0a = cv_grad_eval(g, ax0, ay0), c0b = cv_grad_eval(g, bx0, by0);
				draw_vertex_color(ax0, ay0, c0a[0], c0a[1] * ga);
				draw_vertex_color(ax1, ay1, c1a[0], c1a[1] * ga);
				draw_vertex_color(bx1, by1, c1b[0], c1b[1] * ga);
				draw_vertex_color(ax0, ay0, c0a[0], c0a[1] * ga);
				draw_vertex_color(bx1, by1, c1b[0], c1b[1] * ga);
				draw_vertex_color(bx0, by0, c0b[0], c0b[1] * ga);
				cnt += 6;
			}
			if (cnt >= CV_MAXV) { draw_primitive_end(); draw_primitive_begin(pr_trianglelist); cnt = 0; }
		}
	}
	draw_primitive_end();
}

// ---------- Trazo ----------
function cv_stroke() {
	var s = global.cv;
	var ga = s.alpha;
	if (ga <= 0 || s.lw <= 0) return;
	var col = s.stroke_c, a = s.stroke_a * ga;
	if (s.stroke_g != undefined) { var st = s.stroke_g.stops; if (array_length(st) > 0) { col = st[0][1]; a = st[0][2] * ga; } }
	if (a <= 0) return;
	if (global.cv_prim != undefined) {
		var P = global.cv_prim;
		if (P[2] == P[3]) { if (P[2] > 0) { cv_blend_begin(); cv_ring(P[0], P[1], P[2], s.lw, s.dash, P[4], col, a); cv_blend_end(); } return; }
		cv_prim_flush();
	}
	cv_blend_begin();
	var nsub = array_length(global.cv_path);
	for (var k = 0; k < nsub; k++) {
		var p = global.cv_path[k];
		var n = array_length(p) div 2;
		if (n < 2) continue;
		var closed = global.cv_closed[k];
		var pts = p;
		if (closed) { pts = array_create(n * 2 + 2); array_copy(pts, 0, p, 0, n * 2); pts[n * 2] = p[0]; pts[n * 2 + 1] = p[1]; n++; }
		if (array_length(s.dash) > 0) cv_stroke_dashed(pts, n, col, a, s);
		else cv_stroke_poly(pts, n, col, a, s, closed);
	}
	cv_blend_end();
}

global.cv_disc = undefined;
/// Activa sh_radial con las paradas de un degradado (máximo 4)
function cv_grad_shader(G, ga, modo, ox, oy, esc, rel) {
	if (global.cv_gu == undefined) { var N = ["u_c0", "u_c1", "u_c2", "u_c3", "u_t", "u_k", "u_g", "u_o"]; global.cv_gu = array_create(8); for (var q = 0; q < 8; q++) global.cv_gu[q] = shader_get_uniform(sh_radial, N[q]); }
	var U = global.cv_gu, S = G.stops, n = array_length(S), T = [1, 1, 1, 1];
	shader_set(sh_radial);
	for (var i = 0; i < 4; i++) { var st = S[min(i, n - 1)]; T[i] = i < n ? st[0] : 2 + i; shader_set_uniform_f(U[i], color_get_red(st[1]) / 255, color_get_green(st[1]) / 255, color_get_blue(st[1]) / 255, st[2]); }
	shader_set_uniform_f(U[4], T[0], T[1], T[2], T[3]);
	var A = 0;
	if (modo == 0) shader_set_uniform_f(U[6], 0, 0, 0, 0);
	else {
		var dx = (G.x1 - G.x0) * esc, dy = (G.y1 - G.y0) * esc, r0 = modo == 2 ? G.r0 * esc : 0, dr = modo == 2 ? (G.r1 - G.r0) * esc : 0;
		A = dx * dx + dy * dy - dr * dr;
		shader_set_uniform_f(U[6], dx, dy, r0, dr);
	}
	shader_set_uniform_f(U[5], modo, ga, rel, A);
	shader_set_uniform_f(U[7], ox, oy, esc);
}
global.cv_gu = undefined;
function cv_radial_disc(P, G, ns, ga) {
	if (global.cv_disc == undefined) {
		vertex_format_begin(); vertex_format_add_position_3d(); var fm = vertex_format_end(), vb = vertex_create_buffer();
		vertex_begin(vb, fm);
		vertex_position_3d(vb, -1, -1, 0); vertex_position_3d(vb, 1, -1, 0); vertex_position_3d(vb, 1, 1, 0);
		vertex_position_3d(vb, -1, -1, 0); vertex_position_3d(vb, 1, 1, 0); vertex_position_3d(vb, -1, 1, 0);
		vertex_end(vb); vertex_freeze(vb);
		global.cv_disc = vb;
	}
	var M = global.cv.m, r = P[2];
	matrix_set(matrix_world, [M[0] * r, M[1] * r, 0, 0, M[2] * r, M[3] * r, 0, 0, 0, 0, 1, 0, M[4] + M[0] * P[0] + M[2] * P[1], M[5] + M[1] * P[0] + M[3] * P[1], 0, 1]);
	cv_grad_shader(G, ga, 0, 0, 0, 1, r / G.r1);
	vertex_submit(global.cv_disc, pr_trianglelist, -1);
	shader_reset();
	cv_apply_matrix();
}
/// Anillo (liso o a trazos) desde una malla guardada por radio, grosor y trazo
global.cv_rings = undefined;
function cv_ring(xx, yy, r, w, dash, a0, col, a) {
	if (global.cv_rings == undefined) {
		global.cv_rings = ds_map_create();
		vertex_format_begin(); vertex_format_add_position_3d(); global.cv_ring_fmt = vertex_format_end();
		global.cv_ring_u = shader_get_uniform(sh_malla, "u_col");
	}
	var sc = cv_scale_factor(), qk = r * sc > 12 ? 1 : 0.125, nd = array_length(dash);   // los grandes se redondean a medio píxel o menos
	r = max(qk / 2, round(r * 2 / qk) * qk / 2);
	var n = clamp(ceil(TAU * r * sc / 4), 12, 120);
	// clave numérica (radio en octavos, segmentos, trazos y grosor); solo los trazos con giro usan texto
	var key = ((r * 8 * 128 + n) * 4096 + (nd > 0 ? dash[0] * 64 + dash[nd - 1] : 0)) * 256 + w;
	if (nd > 0 && a0 != 0) key = string(key) + "," + string(a0);
	var vb = global.cv_rings[? key];
	if (vb == undefined) {
		if (ds_map_size(global.cv_rings) > 500) { var ks = ds_map_values_to_array(global.cv_rings); for (var q = 0; q < array_length(ks); q++) vertex_delete_buffer(ks[q]); ds_map_clear(global.cv_rings); }
		vb = vertex_create_buffer();
		vertex_begin(vb, global.cv_ring_fmt);
		var r0 = max(0, r - w / 2), r1 = r + w / 2, arcs = [];
		if (nd == 0) arcs = [0, TAU];
		else { var pos = 0, on = true, di = 0, len = TAU * r; while (pos < len) { var e = min(len, pos + max(0.5, dash[di])); if (on) array_push(arcs, a0 + pos / r, a0 + e / r); pos = e; on = !on; di = (di + 1) mod nd; } }
		for (var i = 0; i < array_length(arcs); i += 2) {
			var b0 = arcs[i], bs = arcs[i + 1] - b0, m = max(1, ceil(bs / TAU * n));
			for (var j = 0; j < m; j++) { var c0 = b0 + bs * j / m, c1 = b0 + bs * (j + 1) / m, cs0 = cos(c0), sn0 = sin(c0), cs1 = cos(c1), sn1 = sin(c1);
				vertex_position_3d(vb, cs0 * r1, sn0 * r1, 0); vertex_position_3d(vb, cs1 * r1, sn1 * r1, 0); vertex_position_3d(vb, cs1 * r0, sn1 * r0, 0);
				vertex_position_3d(vb, cs0 * r1, sn0 * r1, 0); vertex_position_3d(vb, cs1 * r0, sn1 * r0, 0); vertex_position_3d(vb, cs0 * r0, sn0 * r0, 0); }
		}
		vertex_end(vb);
		vertex_freeze(vb);
		global.cv_rings[? key] = vb;
	}
	var M = global.cv.m;
	matrix_set(matrix_world, [M[0], M[1], 0, 0, M[2], M[3], 0, 0, 0, 0, 1, 0, M[4] + M[0] * xx + M[2] * yy, M[5] + M[1] * xx + M[3] * yy, 0, 1]);
	shader_set(sh_malla);
	shader_set_uniform_f(global.cv_ring_u, color_get_red(col) / 255, color_get_green(col) / 255, color_get_blue(col) / 255, a);
	vertex_submit(vb, pr_trianglelist, -1);
	shader_reset();
	cv_apply_matrix();
}
function cv_stroke_poly(p, n, col, a, s, closed) {
	var hw = s.lw / 2;
	var sc = cv_scale_factor();
	var roundj = (s.join == "round" || s.cap == "round" || hw * sc > 1.5);
	draw_primitive_begin(pr_trianglelist);
	var cnt = 0;
	for (var i = 0; i < n - 1; i++) {
		var x0 = p[i * 2], y0 = p[i * 2 + 1], x1 = p[i * 2 + 2], y1 = p[i * 2 + 3];
		var dx = x1 - x0, dy = y1 - y0, L = sqrt(dx * dx + dy * dy);
		if (L < 0.00001) continue;
		var nx = -dy / L * hw, ny = dx / L * hw;
		if (s.cap == "square" && !closed) {
			var ex = dx / L * hw, ey = dy / L * hw;
			if (i == 0) { x0 -= ex; y0 -= ey; }
			if (i == n - 2) { x1 += ex; y1 += ey; }
		}
		draw_vertex_color(x0 + nx, y0 + ny, col, a); draw_vertex_color(x1 + nx, y1 + ny, col, a); draw_vertex_color(x1 - nx, y1 - ny, col, a);
		draw_vertex_color(x0 + nx, y0 + ny, col, a); draw_vertex_color(x1 - nx, y1 - ny, col, a); draw_vertex_color(x0 - nx, y0 - ny, col, a);
		cnt += 6;
		if (cnt >= CV_MAXV) { draw_primitive_end(); draw_primitive_begin(pr_trianglelist); cnt = 0; }
	}
	draw_primitive_end();
	if (roundj && hw * sc > 0.9) {
		var segs = clamp(ceil(hw * sc * 1.5), 6, 16);
		var from = (closed || s.cap == "round") ? 0 : 1;
		var to = (s.cap == "round" && !closed) ? n : n - 1;
		draw_primitive_begin(pr_trianglelist);
		cnt = 0;
		for (var j = from; j < to; j++) {
			var jx = p[j * 2], jy = p[j * 2 + 1];
			// giro suave (curvas en tramos cortos): basta un triángulo en el lado de fuera, el círculo entero no se notaría
			var ja = j > 0 ? j - 1 : (closed ? n - 2 : -1), jb = j < n - 1 ? j + 1 : (closed ? 1 : -1);
			if (ja >= 0 && jb >= 0) {
				var ux = jx - p[ja * 2], uy = jy - p[ja * 2 + 1], wx = p[jb * 2] - jx, wy = p[jb * 2 + 1] - jy, lu = point_distance(0, 0, ux, uy), lw = point_distance(0, 0, wx, wy);
				if (lu > 0.00001 && lw > 0.00001 && ux * wx + uy * wy > 0.86 * lu * lw) {
					var lado = (ux * wy - uy * wx) > 0 ? -hw : hw;
					draw_vertex_color(jx, jy, col, a); draw_vertex_color(jx - uy / lu * lado, jy + ux / lu * lado, col, a); draw_vertex_color(jx - wy / lw * lado, jy + wx / lw * lado, col, a);
					cnt += 3;
					if (cnt >= CV_MAXV) { draw_primitive_end(); draw_primitive_begin(pr_trianglelist); cnt = 0; }
					continue;
				}
			}
			for (var q = 0; q < segs; q++) {
				var a0 = q / segs * TAU, a1 = (q + 1) / segs * TAU;
				draw_vertex_color(jx, jy, col, a);
				draw_vertex_color(jx + cos(a0) * hw, jy + sin(a0) * hw, col, a);
				draw_vertex_color(jx + cos(a1) * hw, jy + sin(a1) * hw, col, a);
				cnt += 3;
				if (cnt >= CV_MAXV) { draw_primitive_end(); draw_primitive_begin(pr_trianglelist); cnt = 0; }
			}
		}
		draw_primitive_end();
	}
}

function cv_stroke_dashed(p, n, col, a, s) {
	var dash = s.dash, nd = array_length(dash);
	var di = 0, left = dash[0], on = true;
	var seg = [];
	for (var i = 0; i < n - 1; i++) {
		var x0 = p[i * 2], y0 = p[i * 2 + 1], x1 = p[i * 2 + 2], y1 = p[i * 2 + 3];
		var L = point_distance(x0, y0, x1, y1), pos = 0;
		if (L <= 0) continue;
		while (pos < L) {
			var stepv = min(left, L - pos);
			var t0 = pos / L, t1 = (pos + stepv) / L;
			if (on) {
				if (array_length(seg) == 0) array_push(seg, lerp(x0, x1, t0), lerp(y0, y1, t0));
				array_push(seg, lerp(x0, x1, t1), lerp(y0, y1, t1));
			}
			pos += stepv; left -= stepv;
			if (left <= 0.0001) {
				if (on && array_length(seg) >= 4) cv_stroke_poly(seg, array_length(seg) div 2, col, a, s, false);
				seg = [];
				on = !on; di = (di + 1) mod nd; left = max(0.5, dash[di]);
			}
		}
	}
	if (on && array_length(seg) >= 4) cv_stroke_poly(seg, array_length(seg) div 2, col, a, s, false);
}

// ---------- Atajos ----------
function cv_fill_rect(xx, yy, w, h) {
	var s = global.cv;
	if (s.fill_g != undefined) { cv_begin(); cv_rect(xx, yy, w, h); cv_fill(); return; }
	var a = s.fill_a * s.alpha;
	if (a <= 0) return;
	cv_blend_begin();
	draw_sprite_part_ext(spr_esc_ruido, 0, 1002, 1002, 1, 1, xx, yy, w, h, s.fill_c, a);   // píxel blanco: más rápido que una malla
	cv_blend_end();
}
function cv_stroke_rect(xx, yy, w, h) { cv_begin(); cv_rect(xx, yy, w, h); cv_stroke(); }
/// clearRect: borra (en lienzos) o pinta transparente
function cv_clear_rect(xx, yy, w, h) {
	gpu_set_blendmode_ext(bm_zero, bm_zero);
	draw_primitive_begin(pr_trianglestrip);
	draw_vertex_color(xx, yy, c_black, 0); draw_vertex_color(xx + w, yy, c_black, 0);
	draw_vertex_color(xx, yy + h, c_black, 0); draw_vertex_color(xx + w, yy + h, c_black, 0);
	draw_primitive_end();
	cv_target_blend();
}
/// Círculo relleno rápido
function cv_circle(xx, yy, r) { cv_begin(); cv_arc(xx, yy, r, 0, TAU); cv_fill(); }

// ---------- Texto ----------
function cv_text_setup(str = "") {
	var s = global.cv, fb = fb_clase(str, s.font_key);
	if (s.font == -1) s.font = cv_get_font(s.font_key, s.font_px);
	draw_set_font(fb > 0 ? fb_font(fb, s.font_key, s.font_px) : s.font);
	var ha = fa_left;
	if (s.align == "center") ha = fa_center; else if (s.align == "right" || s.align == "end") ha = fa_right;
	var va = fa_bottom;
	if (s.baseline == "middle") va = fa_middle; else if (s.baseline == "top" || s.baseline == "hanging") va = fa_top; else if (s.baseline == "bottom") va = fa_bottom;
	draw_set_halign(ha); draw_set_valign(va);
}
/// Las letras del juego no tienen el signo menos tipográfico: se pinta con guion
function cv_menos(str) { return string_pos("−", str) > 0 ? string_replace_all(str, "−", "-") : str; }
function cv_fill_text(str, xx, yy) {
	var s = global.cv;
	var a = s.fill_a * s.alpha;
	if (a <= 0) return;
	var col = s.fill_c;
	if (s.fill_g != undefined) { var st = s.fill_g.stops; if (array_length(st) > 0) col = st[array_length(st) - 1][1]; }
	str = cv_menos(tr(string(str)));
	cv_text_setup(str);
	draw_set_color(col); draw_set_alpha(a);
	cv_txt(xx, yy + cv_text_dy(str), str);
	draw_set_alpha(1);
}
function cv_txt(xx, yy, str) { if (global.GUI_K == 1) draw_text(xx, yy, str); else draw_text_transformed(xx, yy, str, 1 / global.GUI_K, 1 / global.GUI_K, 0); }
function cv_stroke_text(str, xx, yy) {
	var s = global.cv;
	var a = s.stroke_a * s.alpha;
	if (a <= 0) return;
	str = cv_menos(tr(string(str)));
	cv_text_setup(str); yy += cv_text_dy(str);
	draw_set_color(s.stroke_c); draw_set_alpha(a);
	var w = max(1, round(s.lw / 2));
	for (var ox = -w; ox <= w; ox += w) for (var oy = -w; oy <= w; oy += w) if (ox != 0 || oy != 0) cv_txt(xx + ox, yy + oy, str);
	draw_set_alpha(1);
}
function cv_measure_text(str) {
	var s = global.cv;
	str = cv_menos(tr(string(str)));
	var fb = fb_clase(str, s.font_key);
	if (s.font == -1) s.font = cv_get_font(s.font_key, s.font_px);
	draw_set_font(fb > 0 ? fb_font(fb, s.font_key, s.font_px) : s.font);
	return string_width(str) / global.GUI_K;
}
/// Las fuentes de otros alfabetos dejan más aire arriba y abajo que las del juego
function cv_text_dy(str) {
	var s = global.cv;
	if (fb_clase(str, s.font_key) == 0) return 0;
	return (s.baseline == "top" || s.baseline == "hanging") ? -round(s.font_px * 0.25) : ((s.baseline == "middle") ? 0 : round(s.font_px * 0.25));
}

// ---------- Lienzos (superficies) ----------
/// Crea un lienzo fuera de pantalla
function cv_canvas(w, h) { return { surf: -1, w: max(1, ceil(w)), h: max(1, ceil(h)) }; }
function cv_canvas_ok(cvs) {
	if (!surface_exists(cvs.surf)) { cvs.surf = surface_create(cvs.w, cvs.h); surface_set_target(cvs.surf); draw_clear_alpha(c_black, 0); lienzo_soltar(); return false; }
	return true;
}
/// Lienzo con más (o menos) píxeles que unidades: dentro se dibuja con las medidas de siempre
function cv_canvas_k(w, h, k) { var C = cv_canvas(w * k, h * k); C.k = k; return C; }
/// Deja de dibujar en una superficie. Usar siempre esta y no surface_reset_target: en Android, al volver a un lienzo con escala (cv_canvas_k)
/// GameMaker olvida esa escala, y lo que se dibujaba después salía más pequeño y hacia la izquierda.
global.cv_vista = undefined;   // vista del lienzo con escala en el que se está dibujando
function lienzo_soltar() {
	surface_reset_target();
	if (global.cv_vista != undefined) matrix_set(matrix_view, global.cv_vista);
	if (global.ui_clip != undefined && array_length(global.cv_targets) == 0) ui_scissor_vuelve();   // cambiar de lienzo suelta el recorte
}
/// Empieza a dibujar en un lienzo: guarda el contexto y empieza con transformación identidad
function cv_target_push(cvs, clear = false) {
	cv_canvas_ok(cvs);
	array_push(global.cv_targets, { st: global.cv, stack: global.cv_stack, path: global.cv_path, closed: global.cv_closed, cur: global.cv_cur, vista: global.cv_vista });
	global.cv = cv_state_new();
	global.cv_stack = []; global.cv_path = []; global.cv_closed = []; global.cv_cur = -1;
	surface_set_target(cvs.surf);
	if (clear) draw_clear_alpha(c_black, 0);
	var k = cvs[$ "k"] ?? 1;
	global.cv_vista = undefined;
	if (k != 1) { global.cv_vista = matrix_multiply(matrix_build(0, 0, 0, 0, 0, 0, k, k, 1), matrix_get(matrix_view)); matrix_set(matrix_view, global.cv_vista); }
	cv_target_blend();
	cv_apply_matrix();
}
function cv_target_pop() {
	var t = array_pop(global.cv_targets);
	global.cv_vista = t.vista;
	lienzo_soltar();
	global.cv = t.st; global.cv_stack = t.stack; global.cv_path = t.path; global.cv_closed = t.closed; global.cv_cur = t.cur;
	cv_target_blend();
	cv_apply_matrix();
}
/// Mezcla correcta: en lienzos el alfa se acumula como en canvas (color premultiplicado)
function cv_target_blend() {
	if (array_length(global.cv_targets) > 0) gpu_set_blendmode_ext_sepalpha(bm_src_alpha, bm_inv_src_alpha, bm_one, bm_inv_src_alpha);
	else gpu_set_blendmode(bm_normal);
}
/// drawImage de un lienzo (premultiplicado) con la transformación actual
function cv_draw_canvas(cvs, xx, yy, w = undefined, h = undefined) {
	if (!surface_exists(cvs.surf)) return;
	if (w == undefined) { w = cvs.w; h = cvs.h; }
	var a = global.cv.alpha;
	gpu_set_blendmode_ext(bm_one, bm_inv_src_alpha);
	draw_surface_stretched_ext(cvs.surf, xx, yy, w, h, merge_color(c_black, c_white, a), a);
	cv_target_blend();
}
/// drawImage de un sprite (alfa normal)
function cv_draw_sprite(spr, sub, xx, yy, w = undefined, h = undefined) {
	if (w == undefined) { w = sprite_get_width(spr); h = sprite_get_height(spr); }
	draw_sprite_stretched_ext(spr, sub, xx, yy, w, h, c_white, global.cv.alpha);
}
/// drawImage(img, sx, sy, w, h, dx, dy, dw, dh) de una parte de un sprite; flash = silueta blanca (source-atop #fff)
function cv_draw_sprite_part(spr, sx, sy, w, h, dx, dy, dw, dh, flash = false) {
	if (flash) gpu_set_fog(true, c_white, 0, 0);
	draw_sprite_part_ext(spr, 0, sx, sy, w, h, dx, dy, dw / w, dh / h, c_white, global.cv.alpha);
	if (flash) gpu_set_fog(false, c_white, 0, 0);
}
/// Parte de un sprite girada alrededor de su centro (cx, cy), a escala k
function cv_draw_part_rot(spr, sx, sy, w, h, cx, cy, k, ang, flash = false) {
	var c = cos(ang), s = sin(ang), hx = w * k / 2, hy = h * k / 2;
	var ox = cx - (hx * c - hy * s), oy = cy - (hx * s + hy * c);   // esquina superior izquierda girada
	if (flash) gpu_set_fog(true, c_white, 0, 0);
	draw_sprite_general(spr, 0, sx, sy, w, h, ox, oy, k, k, -radtodeg(ang), c_white, c_white, c_white, c_white, global.cv.alpha);
	if (flash) gpu_set_fog(false, c_white, 0, 0);
}
