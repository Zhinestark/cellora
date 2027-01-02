/// scr_escenario_dibujo — Dibujo del escenario: suelo por trozos (sh_suelo), piezas que se mecen,
/// transparencia al pasar detrás, estelas y partículas del líquido.
#macro ESC_MAX_CH 90
#macro ESC_SURF 256

global.esc_tmp = -1;
global.esc_view = undefined;
global.esc_liq = undefined;
global.ESC_BEND = { plant: [5, 1.9], tree: [4, 1.05], shroom: [2.2, 1.4], tube: [1.6, 1.6] };
global.ESC_COL = {
	abismo: { crack: ["#06161e", "#2f7f74"], bed: ["#165c5c", "#46b496"], glow: [[30, 90, 110], [100, 40, 110]], snow: [190, 240, 255], spark: [[95, 255, 220], [255, 140, 200]], bub: [170, 235, 255], react: [90, 235, 205] },
	cienaga: { crack: ["#141808", "#55702a"], bed: ["#344a16", "#96c43c"], glow: [[60, 100, 10], [110, 90, 0]], snow: [220, 250, 150], spark: [[190, 255, 60], [255, 220, 80]], bub: [205, 255, 120], react: [170, 215, 80] },
	fumarolas: { crack: ["#170807", "#a8451c"], bed: ["#3e2426", "#be6032"], glow: [[120, 40, 0], [80, 30, 130]], snow: [200, 170, 165], spark: [[255, 170, 50], [255, 90, 40]], bub: [255, 215, 170], react: [255, 128, 48] }
};
function esc_rgb(a) { return make_color_rgb(a[0], a[1], a[2]); }
/// Rectángulo liso por lotes (píxel blanco de la textura de ruido)
function esc_dot(xx, yy, w, h, col, a) { if (a > 0) draw_sprite_part_ext(spr_esc_ruido, 0, 1002, 1002, 1, 1, xx, yy, w, h, col, a); }

// ---------- Suelo por trozos ----------
function esc_u(n) { return shader_get_uniform(sh_suelo, n); }
function esc_bake(m, ci, cj) {
	var ox = ci * ESC_CH, oy = cj * ESC_CH, C = global.ESC_COL[$ m.theme], i, cx = ox + 64, cy = oy + 64;
	var wm = matrix_get(matrix_world), rt = rutas_lienzo(m.P, ox, oy), sf = surface_create(ESC_CH, ESC_CH);
	surface_set_target(sf);
	matrix_set(matrix_world, matrix_build_identity());
	draw_clear_alpha(c_black, 1);
	gpu_set_blendenable(false);
	shader_set(sh_suelo);
	var uv = sprite_get_uvs(spr_esc_ruido, 0);
	shader_set_uniform_f(esc_u("u_tex"), uv[0], uv[1], (uv[2] - uv[0]) / 1024, (uv[3] - uv[1]) / 1024);
	shader_set_uniform_f(esc_u("u_org"), ox, oy, m.N, m.row);
	shader_set_uniform_f(esc_u("u_lava"), m.theme == "fumarolas" ? 1 : 0);
	var hz = array_create(24, 0), n = 0;
	for (i = 0; i < 6; i++) hz[i * 4] = -100000;
	for (i = 0; i < array_length(m.haz) && n < 6; i++) { var h = m.haz[i]; if (point_distance(h[0], h[1], cx, cy) < h[2] + 34 + 130) { hz[n * 4] = h[0]; hz[n * 4 + 1] = h[1]; hz[n * 4 + 2] = h[2] + 34; n++; } }
	shader_set_uniform_f_array(esc_u("u_haz"), hz);
	var cn = array_create(16, 0);
	for (i = 0; i < 16; i++) cn[i] = m.can[i div 4][i mod 4];
	shader_set_uniform_f_array(esc_u("u_can"), cn);
	shader_set_uniform_f(esc_u("u_canw"), m.can[0][4], m.can[1][4], m.can[2][4], m.can[3][4]);
	shader_set_uniform_f(esc_u("u_bases"), m.bs[0], m.bs[1], m.bs[2], m.bs[3]);
	var zn = array_create(32, 0); n = 0;
	for (i = 0; i < 8; i++) { zn[i * 4] = -100000; zn[i * 4 + 2] = 1; }
	for (i = 0; i < array_length(m.zones) && n < 8; i++) { var z = m.zones[i];
		if (point_distance(z.x, z.y, cx, cy) < z.r * 1.18 + 190) { zn[n * 4] = z.x; zn[n * 4 + 1] = z.y; zn[n * 4 + 2] = z.r; zn[n * 4 + 3] = z.kind == 0 ? 2 : (z.kind < 3 ? 3 : 4); n++; } }
	shader_set_uniform_f_array(esc_u("u_zone"), zn);
	var rl = array_create(40, 1), rh = array_create(10, 0); n = 0;
	for (i = 0; i < 10; i++) rl[i * 4] = -100000;
	for (i = 0; i < array_length(m.relief) && n < 10; i++) { var f = m.relief[i];
		if (f.x + f.rx + 40 > ox * ESC_S && f.x - f.rx - 40 < (ox + ESC_CH) * ESC_S && f.y + f.ry + 90 > oy * ESC_S && f.y - f.ry - 90 < (oy + ESC_CH) * ESC_S) {
			rl[n * 4] = f.x; rl[n * 4 + 1] = f.y; rl[n * 4 + 2] = f.rx; rl[n * 4 + 3] = f.ry; rh[n] = f.H; n++; } }
	shader_set_uniform_f_array(esc_u("u_rel"), rl);
	shader_set_uniform_f_array(esc_u("u_relh"), rh);
	shader_set_uniform_f(esc_u("u_reln"), n);
	gpu_set_texfilter(true);
	draw_sprite_stretched(spr_esc_ruido, 0, 0, 0, ESC_CH, ESC_CH);
	shader_reset();
	gpu_set_texfilter(false);
	gpu_set_blendenable(true);
	gpu_set_blendmode_ext_sepalpha(bm_src_alpha, bm_inv_src_alpha, bm_one, bm_inv_src_alpha);
	// rutas: el suelo despejado y más claro lleva de una base a la otra
	if (rt != -1) { var RC = global.RUTA_COL[$ m.theme], rc = css_col(RC[0])[0]; draw_surface_ext(rt, 0, 0, 1, 1, 0, rc, RC[1]); surface_free(rt); rutas_motas(m.P, ox, oy, rc); }
	// nidos, huevos y rastros
	var T = m.terr[ci * m.gw + cj];
	if (T != undefined) for (i = 0; i < array_length(T); i++) { var d = T[i]; esc_dot(d[0] - ox, d[1] - oy, d[2], d[3], d[4], d[5]); }
	// grietas
	var K = m.crackCh[ci * m.gw + cj];
	if (K != undefined) for (var p = 0; p < 2; p++) {
		var kc = css_col(C.crack[p])[0], kw = (p == 0 ? 13 : 4) / ESC_S;
		for (i = 0; i < array_length(K); i++) { var q = K[i], ax = q[0] / ESC_S - ox, ay = q[1] / ESC_S - oy, bx = q[2] / ESC_S - ox, by = q[3] / ESC_S - oy;
			draw_line_width_color(ax, ay, bx, by, kw, kc, kc);
			if (p == 0) { draw_circle_color(ax, ay, kw / 2, kc, kc, false); draw_circle_color(bx, by, kw / 2, kc, kc, false); } } }
	// resplandores, asientos y sombras de las piezas (quietos: se hornean con el suelo)
	var L = esc_near(m, ox * ESC_S - 200, oy * ESC_S - 200, (ox + ESC_CH) * ESC_S + 200, (oy + ESC_CH) * ESC_S + 200);
	gpu_set_blendmode(bm_add);
	for (i = 0; i < array_length(L); i++) { var o = L[i]; if (o.glow < 0) continue;
		var big = o.t == "h", gc = C.glow[o.glow == 2 ? 1 : 0], gcol = make_color_rgb(gc[0] * .24, gc[1] * .24, gc[2] * .24);
		draw_circle_color(o.x / ESC_S - ox, (o.y - (big ? 180 : 60)) / ESC_S - oy, (big ? 360 : 140) / ESC_S, gcol, c_black, false); }
	gpu_set_blendmode_ext_sepalpha(bm_src_alpha, bm_inv_src_alpha, bm_one, bm_inv_src_alpha);
	var b0 = css_col(C.bed[0])[0], b1 = css_col(C.bed[1])[0], sh = make_color_rgb(0, 4, 8);
	for (i = 0; i < array_length(L); i++) { var o2 = L[i]; if (o2.t == "w") continue;
		if (o2.t != "s") {
			esc_seed(o2.i * 97 + 13);
			for (var e = 0; e < 12; e++) { var a = 9 + esc_rand() * 15, ex = (o2.x + (esc_rand() - .5) * o2.w) / ESC_S - ox, ey = (o2.y - 12 + esc_rand() * 24) / ESC_S - oy;
				draw_ellipse_color(ex - a / ESC_S, ey - a * .45 / ESC_S, ex + a / ESC_S, ey + a * .45 / ESC_S, b0, b0, false); }
			for (var e2 = 0; e2 < 8; e2++) { var fx = o2.x + (esc_rand() - .5) * o2.w * 1.25; esc_dot(fx / ESC_S - ox, (o2.y - 12 + esc_rand() * 34) / ESC_S - oy, 2, 2, b1, 1); }
		}
		var sx = (o2.x + 12) / ESC_S - ox, sy = (o2.y - 4) / ESC_S - oy;
		draw_set_alpha(.5); draw_ellipse_color(sx - o2.w * .1, sy - o2.w / 30, sx + o2.w * .1, sy + o2.w / 30, sh, sh, false); draw_set_alpha(1);
	}
	gpu_set_blendmode(bm_normal);
	lienzo_soltar();
	matrix_set(matrix_world, wm);
	return sf;
}
function esc_draw_ground(m, v) {
	m.tick++;
	var i0 = floor(max(0, v.x0) / ESC_SPAN), i1 = floor(min(m.W - 1, v.x1) / ESC_SPAN), j0 = floor(max(0, v.y0) / ESC_SPAN), j1 = floor(min(m.W - 1, v.y1) / ESC_SPAN), libre = true;
	for (var j = j0; j <= j1; j++)
		for (var i = i0; i <= i1; i++) {
			var k = i * m.gw + j;
			if (m.chunks[k] == -1 || !surface_exists(m.chunks[k])) { libre = false; if (m.chunks[k] == -1) m.chN++; m.chunks[k] = esc_bake(m, i, j); }
			m.chTick[k] = m.tick;
			var w = min(ESC_SPAN, m.W - i * ESC_SPAN) / ESC_S, h = min(ESC_SPAN, m.W - j * ESC_SPAN) / ESC_S;
			gpu_set_blendenable(false);
			draw_surface_part_ext(m.chunks[k], 0, 0, w, h, i * ESC_SPAN, j * ESC_SPAN, ESC_S, ESC_S, c_white, 1);
			gpu_set_blendenable(true);
		}
	// el borde de alrededor se prepara antes de verse, un trozo por fotograma: así no sale una fila entera de golpe
	i1 = min(i1 + 1, floor((m.W - 1) / ESC_SPAN)); j1 = min(j1 + 1, floor((m.W - 1) / ESC_SPAN));
	for (var a = max(0, i0 - 1); a <= i1; a++) for (var b = max(0, j0 - 1); b <= j1; b++) {
		var kb = a * m.gw + b, hay = m.chunks[kb] != -1 && surface_exists(m.chunks[kb]);
		if (!hay) { if (!libre) continue; if (m.chunks[kb] == -1) m.chN++; m.chunks[kb] = esc_bake(m, a, b); libre = false; }
		m.chTick[kb] = m.tick;
	}
	if (m.chN > ESC_MAX_CH) {                             // suelta los trozos que hace más que no se ven
		for (var q = 0; q < array_length(m.chunks); q++) if (m.chunks[q] != -1 && m.tick - m.chTick[q] > 120) { if (surface_exists(m.chunks[q])) surface_free(m.chunks[q]); m.chunks[q] = -1; m.chN--; }
	}
}

// ---------- Piezas ----------
/// Dibuja una pieza con su vaivén. (bx, by) = base en el destino; k = unidades del destino por píxel de arte.
function esc_item(m, o, t, bx, by, k, al) {
	var s = o.sp, sx = s.sx, sy = s.sy, w = s.w, h = s.h, spr = m.spr, side = o.flip ? -1 : 1, xs = k * side, lx = -w * k / 2 * side;
	if (o.t == "v" && m.theme == "fumarolas") {           // gusanos de tubo y anémonas: la base no se mueve; los tallos se encogen al rozarlos
		var bh = round(h * .22), top = h - bh, kk = 1 - .42 * o.push + sin(t * 2.3 + o.ph) * .025 * (1 - o.push);
		for (var y0 = 0; y0 < top; y0 += 3) {
			var n = min(3, top - y0), f = 1 - (y0 + n / 2) / top, dx = round(power(f, 1.4) * 5 * sin(t * 1.9 + o.ph - f * 2.4) * (1 - .7 * o.push));
			draw_sprite_part_ext(spr, 0, sx, sy + y0, w, n, bx + lx + dx * k, by - bh * k - (top - y0) * k * kk, xs, k * kk + .17 * k / n, c_white, al);
		}
		draw_sprite_part_ext(spr, 0, sx, sy + top, w, bh, bx + lx, by - bh * k, xs, k, c_white, al);
		return;
	}
	if (o.kind == "blob") {                               // bolsas que respiran
		var q = sin(t * 2.1 + o.ph) * .045;
		draw_sprite_part_ext(spr, 0, sx, sy, w, h, bx + lx * (1 - q), by - h * k * (1 + q), xs * (1 - q), k * (1 + q), c_white, al);
		return;
	}
	var bend = global.ESC_BEND[$ o.kind];
	if (bend == undefined) { draw_sprite_part_ext(spr, 0, sx, sy, w, h, bx + lx, by - h * k, xs, k, c_white, al); return; }
	// onda que sube desde la base, en pasos de 1 píxel de arte; las franjas con el mismo desplazamiento van juntas
	var amp = min(bend[0], h * .09), pw = o.kind == "tree" ? 2.2 : 1.6, band = h > 90 ? 3 : 2, shove = o.push > .01 ? sin(t * 11 + o.ph) * o.push * 3 : 0;
	var w0 = t * bend[1] + o.ph - o.x * .004, from = 0, last = undefined;
	for (var yb = 0; ; yb += band) {
		var d = undefined;
		if (yb < h) { var g = 1 - min(h, yb + band / 2) / h; d = round(power(g, pw) * (amp * sin(w0 - g * 2.4) + shove)); }
		if (last == undefined) last = d;
		else if (d != last) { var to = min(yb, h); draw_sprite_part_ext(spr, 0, sx, sy + from, w, to - from, bx + lx + last * k, by + (from - h) * k, xs, k, c_white, al); from = to; last = d; }
		if (yb >= h) break;
	}
}
function esc_q(v) { return round(v / ESC_S) * ESC_S; }
/// Vida propia de cada pieza: burbujas, esporas, humo y destellos (solo dependen del tiempo)
function esc_emit(m, o, t) {
	var kd = o.kind, i, p, a, xx, yy, n;
	if (kd == "tube" || (kd == "tree" && m.theme == "abismo")) {
		n = kd == "tree" ? 7 : 4;
		var cb = make_color_rgb(190, 245, 255);
		for (i = 0; i < n; i++) { p = frac(t * .28 + i / n + o.ph); a = min(1, p * 5) * (1 - p);
			xx = esc_q(o.x + sin(i * 2.4 + o.ph) * o.w * .3 + sin(p * 9 + i) * 8); yy = esc_q(o.y - o.h * .85 - p * 110);
			esc_dot(xx, yy - ESC_S, ESC_S, ESC_S, cb, a); esc_dot(xx - ESC_S, yy, ESC_S, ESC_S, cb, a); esc_dot(xx + ESC_S, yy, ESC_S, ESC_S, cb, a); esc_dot(xx, yy + ESC_S, ESC_S, ESC_S, cb, a); }
	} else if (kd == "shroom" || (kd == "tree" && m.theme == "cienaga")) {
		n = kd == "tree" ? 14 : 5;
		for (i = 0; i < n; i++) { p = frac(t * .2 + i / n + o.ph); a = min(1, p * 5) * (1 - p); var z = (i mod 3 != 0 ? 1 : 2) * ESC_S;
			esc_dot(esc_q(o.x + sin(i * 2.4 + o.ph) * o.w * .5 + sin(p * 7 + i) * 14), esc_q(o.y - o.h * .78 + p * o.h * .7), z, z, make_color_rgb(225, 245, 120), min(1, a * 1.8)); }
	} else if (kd == "smoke") {
		for (i = 0; i < 6; i++) { p = frac(t * .3 + i / 6 + o.ph); a = min(1, p * 5) * (1 - p); var zz = (2 + round(p * 3)) * ESC_S;
			esc_dot(esc_q(o.x - o.w * .18 + sin(p * 5 + i) * 14 + p * 22), esc_q(o.y - o.h * .92 - p * 130), zz, zz, make_color_rgb(176, 150, 150), a * .75);
			esc_dot(esc_q(o.x + o.w * .2 + sin(p * 9 + i * 3) * 6), esc_q(o.y - o.h * .5 - p * 80), ESC_S, ESC_S, make_color_rgb(255, 150 + i * 12, 60), min(1, a * 2)); }
	} else if (kd == "crystal") {
		n = o.sp.h > 120 ? 6 : 3;
		var cc = make_color_rgb(240, 225, 255);
		for (i = 0; i < n; i++) { p = frac(t * .45 + i / n + o.ph); a = power(sin(pi * p), 3);   // destellos en cruz
			xx = esc_q(o.x + sin(i * 4.7 + o.ph) * o.w * .26); yy = esc_q(o.y - o.h * (.3 + frac(i * .37 + o.ph) * .5)); var L = (a > .7 ? 3 : 1) * ESC_S;
			esc_dot(xx - L, yy, L * 2 + ESC_S, ESC_S, cc, a); esc_dot(xx, yy - L, ESC_S, L * 2 + ESC_S, cc, a); }
		esc_glow(o.x, o.y - o.h * .4, o.w * .75, 150, 110, 255, .1 + .08 * sin(t * 2 + o.ph));
	}
}
/// Resplandor radial aditivo
function esc_glow(xx, yy, r, cr, cg, cb, a) {
	gpu_set_blendmode(bm_add);
	draw_circle_color(xx, yy, r, make_color_rgb(cr * a, cg * a, cb * a), c_black, false);
	gpu_set_blendmode(bm_normal);
}
function esc_blob(h, r, col, seed) {
	cv_fill_style(col); cv_begin();
	for (var i = 0; i < 28; i++) { var a = i / 28 * TAU, q = r * (.94 + h.bl[seed][i] * .12); if (i == 0) cv_move(h.x + cos(a) * q, h.y + sin(a) * q); else cv_line(h.x + cos(a) * q, h.y + sin(a) * q); }
	cv_close(); cv_fill();
}
/// Fondo de pozas y géiseres; los avisos y burbujas del juego van encima
/// La base de cada charco o géiser no cambia: se pinta una vez en su propio lienzo
function esc_hazard_base(m) {
	for (var n = 0, _q1 = ST.hazards; n < array_length(_q1); n++) { var h = _q1[n];
		if (!inViewPad(h.x, h.y, h.r + 20)) continue;
		var sz = ceil(h.r + 20) * 2, C = h[$ "cvs"];
		if (C == undefined) { C = cv_canvas(sz, sz); h.cvs = C; array_push(m.hzc, C); }
		if (!surface_exists(C.surf)) { cv_target_push(C, true); cv_translate(sz / 2 - h.x, sz / 2 - h.y); esc_hazard_paint(h); cv_target_pop(); }
		cv_draw_canvas(C, h.x - sz / 2, h.y - sz / 2);
	}
}
function esc_hazard_paint(h) {
	if (h[$ "bl"] == undefined) { h.bl = array_create(6, undefined); for (var s = 1; s < 6; s++) { h.bl[s] = array_create(28); for (var i = 0; i < 28; i++) h.bl[s][i] = esc_h2(i, s, 3); } }
	if (h.kind == "pool") { esc_blob(h, h.r + 13, "#1e1608", 1); esc_blob(h, h.r, "#b4c484", 2); esc_blob(h, h.r - 7, "#58702c", 2); esc_blob(h, h.r * .8, "#728e38", 4); esc_blob(h, h.r * .45, "#8ea64c", 5); }
	else {
		esc_blob(h, h.r * .82, "#33262b", 1); esc_blob(h, h.r * .62, "#6f575a", 2); esc_blob(h, h.r * .46, "#1d1518", 3);
		cv_stroke_style("#b4602c"); cv_line_width(6); cv_begin();
		for (var k = 0; k < 9; k++) { var a = k * .698 + h.bl[4][k] * .4; cv_move(h.x + cos(a) * h.r * .45, h.y + sin(a) * h.r * .45); cv_line(h.x + cos(a + .1) * h.r * .72, h.y + sin(a + .1) * h.r * .72); cv_line(h.x + cos(a - .04) * h.r * .95, h.y + sin(a - .04) * h.r * .95); }
		cv_stroke();
	}
}

/// Todas las piezas del mapa en una sola malla (se arma una vez); sh_piezas las mece
global.esc_fmt = undefined;
function esc_mesh(m) {
	if (global.esc_fmt == undefined) {
		vertex_format_begin();
		vertex_format_add_position_3d();
		vertex_format_add_custom(vertex_type_float2, vertex_usage_texcoord);
		vertex_format_add_custom(vertex_type_float4, vertex_usage_texcoord);
		vertex_format_add_custom(vertex_type_float4, vertex_usage_texcoord);
		global.esc_fmt = vertex_format_end();
	}
	var vb = vertex_create_buffer(), KD = { rock: 0, crystal: 0, smoke: 0, lily: 0, plant: 1, tree: 2, shroom: 3, tube: 4, blob: 5 };
	static QX = [0, 1, 1, 0, 1, 0];
	static QY = [0, 0, 1, 0, 1, 1];
	vertex_begin(vb, global.esc_fmt);
	for (var i = 0; i < array_length(m.items); i++) { var o = m.items[i], s = o.sp, sd = o.flip ? -1 : 1, kd = (o.t == "v" && m.theme == "fumarolas") ? 6 : (KD[$ o.kind] ?? 1), bx = round(o.x), by = round(o.y);
		for (var v = 0; v < 6; v++) {
			var lx = QX[v] ? s.w + 9 : -9, ly = QY[v] ? s.h : -5;      // margen para el vaivén
			vertex_position_3d(vb, bx + (lx - s.w / 2) * ESC_S * sd, by + (ly - s.h) * ESC_S, i);
			vertex_float2(vb, lx, ly);
			vertex_float4(vb, s.sx, s.sy, s.w, s.h);
			vertex_float4(vb, o.ph, o.x, kd, sd);
		} }
	vertex_end(vb);
	vertex_freeze(vb);
	return vb;
}
function esc_draw_items(m, t) {
	if (m[$ "vb"] == undefined) m.vb = esc_mesh(m);
	var pu = array_create(32, 0), n = 0, i;
	for (i = 0; i < 8; i++) pu[i * 4] = -10;
	for (i = 0; i < array_length(m.vis) && n < 8; i++) if (m.vis[i].push > .01) { pu[n * 4] = m.vis[i].i; pu[n * 4 + 1] = m.vis[i].push; n++; }
	var tex = sprite_get_texture(m.spr, 0), uv = sprite_get_uvs(m.spr, 0), tw = texture_get_texel_width(tex), th = texture_get_texel_height(tex);
	static uP = shader_get_uniform(sh_piezas, "u_push"), uU = shader_get_uniform(sh_piezas, "u_uv"), uT = shader_get_uniform(sh_piezas, "u_t");
	shader_set(sh_piezas);
	shader_set_uniform_f_array(uP, pu);
	shader_set_uniform_f(uU, uv[0] - uv[4] * tw, uv[1] - uv[5] * th, tw, th);
	shader_set_uniform_f(uT, t);
	vertex_submit(m.vb, pr_trianglelist, tex);
	shader_reset();
}

// ---------- Pasadas ----------
function esc_view_rect(pad) { var z = ST.camera.zoom, w = view_w() / z, h = view_h() / z; return { x0: ST.camera.x - w / 2 - pad, y0: ST.camera.y - h / 2 - pad, x1: ST.camera.x + w / 2 + pad, y1: ST.camera.y + h / 2 + pad, w: w, h: h }; }
/// Suelo, peligros, grietas encendidas, pared del mundo y piezas (debajo de las criaturas)
function drawMapDecor() {
	var m = esc_current();
	if (m == undefined) { drawMembrana(); return; }
	var v = esc_view_rect(60), t = ST.timeElapsed;
	esc_draw_ground(m, v); perf("f:suelo");
	cv_save(); cv_alpha(.3); cv_stroke_style(mapTheme().border); cv_line_width(6); cv_stroke_rect(12, 12, m.W - 24, m.W - 24); cv_restore();
	cv_font("ps2p", 14); cv_text_align("center"); cv_text_baseline("alphabetic"); cv_fill_style("rgba(248,250,252,.16)");
	var S = global.MAP_SECTORS;
	for (var i = 0; i < array_length(S); i++) if (inViewPad(S[i].x, S[i].y - S[i].r + 34, 240)) cv_fill_text(S[i].name, S[i].x, S[i].y - S[i].r + 34);
	perf("f:sectores"); esc_hazard_base(m);
	cv_save(); cv_alpha(.75); drawMapHazards(v.x0, v.x1, v.y0, v.y1); cv_restore();
	perf("f:peligros"); esc_react(m); perf("f:grietas");
	drawMembrana();
	suelo_dibujar(); perf("f:suelo de colonia");
	m.vis = esc_near(m, v.x0, v.y0, v.x1, v.y1);
	perf("f:membrana y cerca"); esc_draw_items(m, t); perf("f:piezas");
}
function drawAmbientMotes() { }   // el líquido del escenario las sustituye
/// Grietas y suelo que se encienden al pasar
function esc_react(m) {
	var me = runPlayer(), t = ST.timeElapsed;
	if (me == undefined) return;
	var L = esc_cell(m.crackGrid, m.cgw, floor(me.x / 256), floor(me.y / 256)), c = global.ESC_COL[$ m.theme].react, hot = m.theme == "fumarolas";
	if (L == undefined) return;
	static WK = [[22, .22], [9, .5], [3, 1]];
	gpu_set_blendmode(bm_add);
	for (var i = 0; i < array_length(L); i++) { var q = L[i];
		var a = (hot ? .07 + .05 * sin(t * 2 + q[4]) : 0) + max(0, 1 - point_distance((q[0] + q[2]) / 2, (q[1] + q[3]) / 2, me.x, me.y) / 190) * (.5 + .12 * sin(t * 7 + q[4] + q[0]));
		if (a < .03 || q[5]) continue;
		for (var w = 0; w < 3; w++) { var k = a * WK[w][1], cc = make_color_rgb(c[0] * k, c[1] * k, c[2] * k); draw_line_width_color(q[0], q[1], q[2], q[3], WK[w][0], cc, cc); } }
	gpu_set_blendmode(bm_normal);
}
function esc_who(L, a, r, role, box) {
	var v = global.esc_view;
	if (box == undefined ? !(a.x > v.x0 && a.x < v.x1 && a.y > v.y0 && a.y < v.y1) : !(a.x > v.x0 - box[0] && a.x < v.x1 + box[0] && a.y > v.y0 - box[2] && a.y < v.y1 + box[1])) return;
	var e = { x: a.x, y: a.y, r: r, ft: box != undefined ? a.y : a.y + r * .45, role: role, box: box, fly: a[$ "_fly"] ?? false, air: a[$ "_air"] ?? false, z: a[$ "_z"] ?? 0, u: a, q: 0 };
	array_push(L, e);
}
/// Encima de las criaturas: estelas, piezas que tapan a quien está detrás y partículas del líquido
function drawSceneryFront() {
	var m = global.esc;
	if (m == undefined || m[$ "vis"] == undefined) return;
	var v = esc_view_rect(60), t = ST.timeElapsed, i, j;
	global.esc_view = v;
	var who = [], extra = [];
	for (i = 0; i < array_length(ST.agents); i++) { var a = ST.agents[i]; if (!(a.respawnTimer > 0)) esc_who(who, a, a.radius, true, undefined); }
	for (i = 0; i < array_length(ST.mobs); i++) esc_who(who, ST.mobs[i], ST.mobs[i].radius, false, undefined);
	perf("e:lista"); esc_wake(m, who, t); perf("e:estelas");
	for (i = 0; i < array_length(ST.minions); i++) esc_who(extra, ST.minions[i], ST.minions[i].radius, false, undefined);
	for (i = 0; i < array_length(ST.battlePets); i++) esc_who(extra, ST.battlePets[i], ST.battlePets[i].size, false, undefined);
	for (i = 0; i < array_length(ST.organs); i++) esc_who(extra, ST.organs[i], 24, false, undefined);
	for (i = 0; i < array_length(ST.beacons); i++) { var bc = ST.beacons[i];
		esc_who(extra, { x: bc[$ "px"] ?? bc.x, y: bc[$ "py"] ?? bc.y }, 26, false, [52, 124, 8]);
		var n = max(6, round(TAU * bc.radius / 140));
		if (inViewPad(bc.x, bc.y, bc.radius + 80)) for (j = 0; j < n; j++) esc_who(extra, { x: bc.x + cos(j / n * TAU) * bc.radius, y: bc.y + sin(j / n * TAU) * bc.radius }, 7, false, [14, 42, 6]); }
	for (i = 0; i < array_length(ST.collectors); i++) esc_who(extra, { x: ST.collectors[i].x, y: ST.collectors[i].y }, 24, false, [48, 112, 16]);
	for (i = 0; i < array_length(ST.biomassOrbs); i++) esc_who(extra, ST.biomassOrbs[i], ST.biomassOrbs[i].radius, false, undefined);
	for (i = 0; i < array_length(ST.bullets); i++) esc_who(extra, ST.bullets[i], ST.bullets[i].radius, false, undefined);
	if (is_array(ST.contaminados)) for (i = 0; i < array_length(ST.contaminados); i++) if (!ST.contaminados[i].gone) esc_who(extra, ST.contaminados[i], ST.contaminados[i].radius, false, undefined);
	// columnas de 160 para no comparar todo con todo
	var CW = 160, bx = v.x0 - 200, nc = ceil((v.x1 - v.x0 + 400) / CW) + 1, col = array_create(nc), nw = array_length(who);
	for (i = 0; i < nc; i++) col[i] = [];
	for (i = 0; i < nw; i++) { who[i].q = 1; array_push(col[clamp(floor((who[i].x - bx) / CW), 0, nc - 1)], who[i]); }
	for (i = 0; i < array_length(extra); i++) array_push(col[clamp(floor((extra[i].x - bx) / CW), 0, nc - 1)], extra[i]);
	var L = m.vis, drawn = [];
	for (i = 0; i < array_length(L); i++) { var o = L[i];
		if (!o.tall) continue;
		var hid = [], front = [], touch = false, soft = o.t == "v", reach = o.w * .5 + 100, y0 = o.y - o.h;
		var c0 = clamp(floor((o.x - reach - bx) / CW), 0, nc - 1), c1 = clamp(floor((o.x + reach - bx) / CW), 0, nc - 1);
		for (var c = c0; c <= c1; c++) { var B = col[c];
			for (j = 0; j < array_length(B); j++) { var e = B[j], dx = abs(e.x - o.x);
				if (soft && e.q == 1 && dx < o.w * .46 && e.y > o.y - min(o.h * .65, 120) && e.y < o.y - 4) touch = true;
				if (e.ft >= o.by) { if (dx <= o.w / 2 + 90 && e.y - 140 < o.y && e.y + 140 > y0) array_push(front, e); continue; }
				if (e.box != undefined) { if (dx < o.w * .5 + e.box[0] * .8 && e.y + e.box[2] > y0 && e.y - e.box[1] < o.y) array_push(hid, e); }
				else if (!e.fly && dx < o.w * .5 + e.r * .6 && e.y + e.r > y0 && e.y - e.r < o.y && !(e.air && !o.huge && e.ft > o.by - 44)) array_push(hid, e); } }
		if (soft) o.push += ((touch ? 1 : 0) - o.push) * (touch ? .3 : .04);
		var nh = array_length(hid);
		o.a += ((nh > 0 ? 1 : 0) - o.a) * .45;
		// si una pieza de más atrás se repintó, las que van delante de ella también (conserva el orden)
		var over = false;
		for (j = 0; j < array_length(drawn); j++) { var p = drawn[j]; if (abs(p.x - o.x) < (p.w + o.w) / 2 && y0 < p.y && o.y > p.y - p.h) { over = true; break; } }
		var al = over ? 1 : o.a;
		if (al < .03) continue;
		array_push(drawn, o);
		var wx = round(o.x), wy = round(o.y);
		if (nh == 0 && array_length(front) == 0) { esc_item(m, o, t, wx, wy, ESC_S, al); continue; }
		// lienzo aparte: la pieza menos los huecos de quien está delante, y translúcida sobre quien está detrás
		if (!surface_exists(global.esc_tmp)) global.esc_tmp = surface_create(ESC_SURF, ESC_SURF);
		var ax = ESC_SURF / 2, ay = ESC_SURF - 40, wm = matrix_get(matrix_world);
		surface_set_target(global.esc_tmp);
		matrix_set(matrix_world, matrix_build_identity());
		draw_clear_alpha(c_black, 0);
		gpu_set_blendenable(false);
		esc_item(m, o, t, ax, ay, 1, 1);
		gpu_set_blendenable(true);
		gpu_set_blendmode_ext(bm_zero, bm_src_alpha);
		if (!over) { draw_set_alpha(.7); for (j = 0; j < nh; j++) { var h = hid[j]; draw_circle_color(ax + (h.x - wx) / ESC_S, ay + (h.y - (h.box != undefined ? h.box[1] * .5 : h.z) - wy) / ESC_S, h.r * 1.35 / ESC_S, c_white, c_white, false); } draw_set_alpha(1); }
		for (j = 0; j < array_length(front); j++) { var fr = front[j], rx, ry, rw, rh;
			if (fr.box != undefined) { rx = fr.x - fr.box[0]; ry = fr.y - fr.box[1]; rw = fr.box[0] * 2; rh = fr.box[1] + fr.box[2]; }
			else { var hf = max(fr.r * 1.6, fr.role ? 62 : fr.r); rx = fr.x - hf; ry = fr.y - fr.r - 34; rw = hf * 2; rh = fr.r * 3 + 34; }
			gpu_set_blendmode_ext(bm_zero, bm_zero);
			draw_sprite_part_ext(spr_esc_ruido, 0, 1002, 1002, 1, 1, ax + (rx - wx) / ESC_S, ay + (ry - wy) / ESC_S, rw / ESC_S, rh / ESC_S, c_white, 1); }
		gpu_set_blendmode(bm_normal);
		lienzo_soltar();
		matrix_set(matrix_world, wm);
		draw_surface_ext(global.esc_tmp, wx - ax * ESC_S, wy - ay * ESC_S, ESC_S, ESC_S, 0, c_white, al);
	}
	perf("e:tapar");
	for (i = 0; i < array_length(L); i++) if (L[i].t != "s") esc_emit(m, L[i], t);
	perf("e:emitir"); esc_liquid_estampa(m, t); perf("e:liquido");
}
/// Estelas, ondas y calor de quien se mueve
function esc_wake(m, who, t) {
	var dt = clamp(t - m.lastT, 0, .2), F = m.fx, i, r, th = m.theme;
	m.lastT = t;
	for (i = 0; i < array_length(who); i++) { var a = who[i].u; r = who[i].r;
		var p = a[$ "_wk"];
		if (p == undefined) { p = [a.x, a.y, 0]; a._wk = p; }
		p[@ 2] += min(point_distance(a.x, a.y, p[0], p[1]), 40); p[@ 0] = a.x; p[@ 1] = a.y;
		var hot = max(0, 1 - esc_crack_near(m, a.x, a.y) / 75);
		if (p[2] > 22) { p[@ 2] = 0; array_push(F, { x: a.x + (random(1) - .5) * r, y: a.y + r * .5, t: 0, life: 1.1, k: 0 });
			if (th == "abismo") repeat (3) array_push(F, { x: a.x + (random(1) - .5) * 46, y: a.y + (random(1) - .5) * 36, t: 0, life: 1.6, k: 1 }); }
		if (hot > 0 && random(1) < hot * dt * 22) array_push(F, { x: a.x + (random(1) - .5) * r * 2.2, y: a.y + r * .7, t: 0, life: .9, k: th == "fumarolas" ? 2 : (th == "cienaga" ? 0 : 1) });
		if (th == "fumarolas" && hot > 0) esc_glow(a.x, a.y + r * .5, r * 2.6, 255, 120, 40, .38 * hot);
	}
	if (array_length(F) > 260) array_delete(F, 0, array_length(F) - 260);
	var keep = [];
	for (i = 0; i < array_length(F); i++) { var f = F[i];
		f.t += dt; if (f.t > f.life) continue;
		array_push(keep, f);
		var k = 1 - f.t / f.life, xx = esc_q(f.x + sin(f.t * 8 + f.y) * 4), yy = esc_q(f.y - f.t * (f.k == 2 ? 70 : (f.k == 0 ? 34 : 8)));
		if (f.k == 0) { var c = make_color_rgb(205, 240, 255), al = .6 * k; esc_dot(xx, yy - ESC_S, ESC_S, ESC_S, c, al); esc_dot(xx - ESC_S, yy, ESC_S, ESC_S, c, al); esc_dot(xx + ESC_S, yy, ESC_S, ESC_S, c, al); esc_dot(xx, yy + ESC_S, ESC_S, ESC_S, c, al); }
		else if (f.k == 2) esc_dot(xx, yy, ESC_S * (k > .5 ? 2 : 1), ESC_S, make_color_rgb(255, 110 + 120 * k, 60), k);
		else esc_dot(xx, yy, ESC_S, ESC_S, make_color_rgb(120, 255, 220), k); }
	m.fx = keep;
}
function esc_wrap(a, b) { var r = a mod b; return r < 0 ? r + b : r; }
function esc_bubble(xx, yy, n, col, a) {
	if (a <= 0) return;
	if (n < 2) { esc_dot(xx, yy, ESC_S, ESC_S, col, a); return; }
	var sx = n == 2 ? 980 : (n == 3 ? 988 : 998);
	draw_sprite_part_ext(spr_esc_ruido, 0, sx, 300, 2 * n + 1, 2 * n + 1, xx - n * ESC_S, yy - n * ESC_S, ESC_S, ESC_S, col, a * .7);
	esc_dot(esc_q(xx - n * ESC_S * .4), esc_q(yy - n * ESC_S * .4), ESC_S, ESC_S, c_white, a);
}
/// El líquido: sedimento, destellos, burbujas y corrientes
/// El plancton y las burbujas del primer plano se pintan 30 veces por segundo y se desplazan con la cámara entre medias
global.esc_liqC = undefined;
function esc_liquid_estampa(m, t) {
	var v = esc_view_rect(0), w = ceil(v.w) + 8, h = ceil(v.h) + 8, C = global.esc_liqC;
	if (C != undefined && (C.w != w || C.h != h)) { if (surface_exists(C.surf)) surface_free(C.surf); C = undefined; }
	if (C == undefined) { C = cv_canvas(w, h); C.x = 0; C.y = 0; global.esc_liqC = C; }
	if (global.hud_fase == (global.IS_TOUCH ? 2 : 1) || !surface_exists(C.surf)) {   // en el fotograma en que la interfaz trabaja menos
		C.x = round(v.x0) - 4; C.y = round(v.y0) - 4;
		cv_target_push(C, true); cv_translate(-C.x, -C.y);
		esc_liquid(m, t);
		cv_target_pop();
	}
	cv_draw_canvas(C, C.x, C.y);
}
function esc_liquid(m, t) {
	var C = global.ESC_COL[$ m.theme], v = esc_view_rect(0), W = v.w, H = v.h, X = v.x0, Y = v.y0, cx = ST.camera.x, cy = ST.camera.y, u = ESC_S, i, a, up = m.theme == "fumarolas";
	var low = global.IS_TOUCH ? .5 : 1, snow = esc_rgb(C.snow), bub = esc_rgb(C.bub), sp0 = esc_rgb(C.spark[0]), sp1 = esc_rgb(C.spark[1]);
	if (global.esc_liq == undefined) { esc_seed(983); global.esc_liq = array_create(700); for (i = 0; i < 700; i++) global.esc_liq[i] = esc_rand(); }
	var R = global.esc_liq, q = 0, ph, xx, yy, p;
	for (i = 0; i < 130 * low; i++) {
		var d = i mod 10 < 7 ? 1 : (i mod 10 < 9 ? 2 : 3), par = .85 + d * .1, sz = d == 3 ? 2 * u : u;
		ph = R[q + 2] * TAU;
		a = (d == 1 ? .32 : (d == 2 ? .5 : .65)) * (.6 + .4 * sin(t * 1.5 + ph));
		esc_dot(X + esc_q(esc_wrap(R[q] * W + t * (5 + d * 5) + sin(t + ph) * 5 - cx * par, W)), Y + esc_q(esc_wrap(R[q + 1] * H + (up ? -12 : 4) * d * t - cy * par, H)), sz, sz, snow, a);
		q += 3;
	}
	for (i = 0; i < 26 * low; i++) {
		ph = R[q + 2] * TAU; a = .45 + .4 * sin(t * 2 + ph);
		xx = X + esc_q(esc_wrap(R[q] * W + sin(t * .8 + ph) * 16 - cx, W)); yy = Y + esc_q(esc_wrap(R[q + 1] * H - t * (up ? 30 : 9) - cy, H));
		var sc = i mod 2 ? sp1 : sp0;
		esc_dot(xx - u, yy, 3 * u, u, sc, a * .22); esc_dot(xx, yy - u, u, 3 * u, sc, a * .22); esc_dot(xx, yy, u, u, sc, a);
		q += 3;
	}
	for (var k = 0; k < 6 * low; k++) {                    // columnas ancladas al mundo
		var bx = esc_wrap(R[q] * W - cx, W), by = esc_wrap(H * (.2 + R[q + 1] * .7) - cy, H), off = R[q + 2];
		for (i = 0; i < 6; i++) { p = frac(t * .35 + i / 6 + off); esc_bubble(X + esc_q(bx + sin(p * 12.5 + i) * 7), Y + esc_q(by - p * 150), 1 + (i mod 3), bub, min(1, p * 6) * (1 - p)); }
		q += 3;
	}
	for (i = 0; i < 10 * low; i++) { p = frac(t * .25 + R[q]);
		esc_bubble(X + esc_q(esc_wrap(R[q + 1] * W + sin(p * 6.3 + i) * 9 - cx, W)), Y + esc_q(esc_wrap(R[q + 2] * H - p * 60 - cy, H)), i mod 4 != 0 ? 2 : 4, bub, sin(pi * p) * .65); q += 3; }
	for (i = 0; i < 8 * low; i++) { p = frac(t * .2 + R[q]);
		xx = esc_wrap(R[q + 1] * W + p * 130 - cx, W); yy = esc_wrap(R[q + 2] * H - cy, H); a = sin(pi * p) * .24;
		for (var j = 0; j < 14; j++) esc_dot(X + esc_q(xx + j * u * 2), Y + esc_q(yy + sin((j + p * 16) * .45) * 5), 2 * u, u, snow, a * j / 14);
		q += 3; }
}
