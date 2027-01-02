/// scr_pulido — Pulido visual (1.9.184): membrana al cambiar de pantalla, chispas de golpe, estallidos y manchas de gel.
/// Solo dibuja: no cambia daño, economía ni guardados.

#macro PUL_GOLPES 24
#macro PUL_MANCHAS 14
global.pul = { golpes: [], manchas: [], t0: 0, dur: 0, col: "#7dffc4", calienta: 0, lienzo: undefined };

// ---------- transición: la pantalla nueva aparece por un poro de gel que se abre (no bloquea toques) ----------
function membrana(col, ms) { var P = global.pul; P.col = col; P.dur = ms; P.t0 = current_time; P.calienta = 2; }
function pul_limpia() { global.pul.golpes = []; global.pul.manchas = []; }
function _pul_radio(r, a, t) { return r * (1 + 0.07 * sin(a * 5 + t * 9) + 0.04 * sin(a * 9 - t * 7)); }
/// Franja del poro entre dos radios; fuera = undefined llega más allá de la pantalla
function _pul_franja(cx, cy, r0, r1, t, col) {
	var c = css_col(col)[0];
	draw_primitive_begin(pr_trianglestrip);
	for (var i = 0; i <= 40; i++) {
		var a = i / 40 * TAU, ca = cos(a), sa = sin(a), a0 = max(0, _pul_radio(r0, a, t)), a1 = r1 == undefined ? (cx + cy) * 2 + 20 : max(0, _pul_radio(r1, a, t));
		draw_vertex_colour(cx + ca * a0, cy + sa * a0, c, 1); draw_vertex_colour(cx + ca * a1, cy + sa * a1, c, 1);
	}
	draw_primitive_end();
}
function membrana_draw(vw, vh) {
	var P = global.pul;
	if (P.dur <= 0) return;
	if (P.calienta > 0) { P.calienta--; P.t0 = current_time; }   // el primer fotograma de la partida tarda: la apertura empieza después
	var k = (current_time - P.t0) / P.dur;
	if (k >= 1) { P.dur = 0; if (P.lienzo != undefined && surface_exists(P.lienzo.surf)) surface_free(P.lienzo.surf); P.lienzo = undefined; return; }
	var w = ceil(vw / 3), h = ceil(vh / 3), e = k * k * (3 - 2 * k), r = e * point_distance(0, 0, w, h) * 0.62, t = k * 2;   // píxel grueso y barato
	if (P.lienzo != undefined && (P.lienzo.w != w || P.lienzo.h != h)) { if (surface_exists(P.lienzo.surf)) surface_free(P.lienzo.surf); P.lienzo = undefined; }
	if (P.lienzo == undefined) P.lienzo = cv_canvas(w, h);
	cv_target_push(P.lienzo, true);
	_pul_franja(w / 2, h / 2, r, undefined, t, "#160c2b");
	_pul_franja(w / 2, h / 2, r, r + 6.5, t, "#34195d");
	_pul_franja(w / 2, h / 2, r - 1, r + 1, t, P.col);
	cv_target_pop();
	cv_draw_canvas(P.lienzo, 0, 0, vw, vh);
}

// ---------- golpes ----------
/// u acaba de recibir daño: chispas y, si cae, mancha de gel
function pul_golpe(u, col) {
	var P = global.pul, r = u.radius > 0 ? u.radius : 18, t = current_time;
	if (array_length(P.golpes) < PUL_GOLPES) array_push(P.golpes, { x: u.x, y: u.y, r: r, t: t });
	if (u.hp > 0) return;
	if (array_length(P.manchas) >= PUL_MANCHAS) array_delete(P.manchas, 0, 1);
	array_push(P.manchas, { x: u.x, y: u.y, r: r, col: col, t: t, s: random(6) });
}
/// Manchas en el suelo, bajo las unidades
function pul_manchas_draw() {
	var M = global.pul.manchas;
	if (array_length(M) == 0) return;
	cv_save();
	for (var i = array_length(M) - 1; i >= 0; i--) { var s = M[i], edad = (current_time - s.t) / 1000;
		if (edad > 5) { array_delete(M, i, 1); continue; }
		if (!inViewPad(s.x, s.y, s.r * 2.5)) continue;
		var g = min(1, edad * 6);
		cv_alpha(0.34 * min(1, (5 - edad) / 2)); cv_fill_style(s.col);
		for (var j = 0; j < 7; j++) { var a = s.s + j * 2.4, d = j > 0 ? s.r * (0.75 + (j mod 3) * 0.35) * g : 0, rr = (j > 0 ? s.r * (0.18 + (j mod 2) * 0.12) : s.r * 0.8) * g;
			cv_begin(); cv_ellipse(s.x + cos(a) * d, s.y + sin(a) * d * 0.6, max(0.5, rr), max(0.5, rr * 0.6), 0, 0, TAU); cv_fill(); } }
	cv_restore();
}
/// Chispas y gotas del estallido: encima de las unidades, bajo la niebla y los textos
function pul_golpes_draw() {
	var G = global.pul.golpes, M = global.pul.manchas, i, j, k, a;
	if (array_length(G) == 0 && array_length(M) == 0) return;
	cv_save();
	for (i = array_length(G) - 1; i >= 0; i--) { var h = G[i]; k = (current_time - h.t) / 180;
		if (k >= 1) { array_delete(G, i, 1); continue; }
		if (!inViewPad(h.x, h.y, 60)) continue;
		var hy = h.y - liftAt(h.x, h.y), a0 = h.r * (0.6 + k), a1 = a0 + 9 * (1 - k);
		cv_alpha(1 - k); cv_stroke_style("#fff6c8"); cv_line_width(3);
		for (j = 0; j < 4; j++) { a = j * pi / 2 + 0.6; cv_begin(); cv_move(h.x + cos(a) * a0, hy + sin(a) * a0); cv_line(h.x + cos(a) * a1, hy + sin(a) * a1); cv_stroke(); } }
	for (i = 0; i < array_length(M); i++) { var s = M[i]; k = (current_time - s.t) / 450;
		if (k >= 1 || !inViewPad(s.x, s.y, s.r * 3)) continue;
		cv_alpha(1 - k * k);
		for (j = 0; j < 9; j++) { a = s.s + j * 0.7; var d = s.r * (0.4 + k * (1.6 + (j mod 3) * 0.4)), z = round(7 * (1 - k)) + 2;
			fill_r(s.x + cos(a) * d - z / 2, s.y - liftAt(s.x, s.y) + sin(a) * d - sin(k * pi) * 22 - z / 2, z, z, s.col); } }
	cv_restore();
}
