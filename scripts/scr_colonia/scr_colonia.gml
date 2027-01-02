/// scr_colonia — Colonia ampliada: nido grande con bocas y el suelo de piedras que cubre la base (combate.html).
/// El suelo se hornea en un lienzo y solo se rehace cuando se mueve o cambia alguna obra.
global.suelo = { ally: undefined, enemy: undefined };
global.SC_NIDOS = [[3, 26, 44, 27], [104, 51, 55, 34], [106, 12, 35, 22], [18, 70, 30, 18]];   // nidos dentro del cuadro: x, y, ancho, alto
global.SC_SALIDAS = [[-6, 6], [-118, 10], [92, -32], [104, 48], [-70, 58]];

function suelo_reset() { suelo_soltar("ally"); suelo_soltar("enemy"); }
function suelo_soltar(team) { var S = global.suelo[$ team]; if (S != undefined && surface_exists(S.sf)) surface_free(S.sf); global.suelo[$ team] = undefined; }
/// Boca por la que sale la siguiente tropa: las de una Colonia sencilla son las que se le abren en el suelo ampliado
function colonia_salida(o) {
	var n = o[$ "_boca"] ?? 0, S = global.suelo[$ o.team], B = [];
	o._boca = n + 1;
	if (o[$ "expanded"] ?? false) { var p = global.SC_SALIDAS[n mod 5]; return [o.x + p[0], o.y + p[1]]; }
	if (S != undefined) for (var i = 0; i < array_length(S.bocas); i++) if (S.bocas[i].col == o) array_push(B, S.bocas[i]);
	if (array_length(B) == 0) return [o.x, o.y];
	var b = B[n mod array_length(B)];
	return [b.x, b.y];
}
function suelo_borde(S, xx, yy) { return point_distance(0, 0, (xx - S.x) / S.rx, (yy - S.y) / (yy < S.y ? S.up : S.down)); }
function suelo_hay(team, xx, yy) { var S = global.suelo[$ team]; return S != undefined && suelo_borde(S, xx, yy) < 1; }
/// Hueco que ocupa cada obra en el suelo
function suelo_apoyo(o) {
	if (o[$ "expanded"] ?? false) return { x: o.x - 10, y: o.y + 30, r: 84 };
	return { x: o.x, y: o.y + (o.type == "warehouse" ? 26 : (o.type == "colony" ? 20 : 6)), r: o.type == "warehouse" ? 44 : (o.type == "turret" ? 30 : 50) };
}
/// Área: la elipse de las torres (la misma que la cúpula) más las Colonias ampliadas
function suelo_estado(team) {
	var m = org_mother(team), al = org_alive(team), P = [], G = [], i, o, clave = "";
	if (m == undefined || sget(m, "burst", false)) { suelo_soltar(team); return; }
	for (i = 0; i < array_length(al); i++) { o = al[i];
		if (o[$ "expanded"] ?? false) { if (point_distance(m.x, m.y, o.x, o.y) < 760) array_push(G, o); }
		else if (org_tower(o) && point_distance(m.x, m.y, o.x, o.y) < 660) array_push(P, [o.x, o.y]);
		clave += string(round(o.x)) + "," + string(round(o.y)) + ","; }
	if (array_length(G) == 0) { suelo_soltar(team); return; }
	clave += string(m.radius) + "," + string(array_length(G));
	var S = global.suelo[$ team];
	if (S != undefined && S.clave == clave && surface_exists(S.sf)) return;
	var F = cup_forma(P, m) ?? { rx: 230, up: 170, down: 190 }, rx = F.rx, up = F.up, dn = F.down, k = 1;
	for (i = 0; i < array_length(G); i++) { o = G[i]; rx = max(rx, abs(o.x - m.x) + 180); up = max(up, m.y - o.y + 110); dn = max(dn, o.y - m.y + 125); }
	for (i = 0; i < array_length(G); i++) { o = G[i]; k = max(k, point_distance(0, 0, (o.x - m.x) / rx, (o.y - m.y) / (o.y < m.y ? up : dn)) + .3); }
	if (S == undefined) { S = { sf: -1 }; global.suelo[$ team] = S; }
	S.x = m.x; S.y = m.y; S.rx = rx * k; S.up = up * k; S.down = dn * k; S.clave = clave; S.team = team;
	var A = [{ x: m.x, y: m.y + m.radius * .55, r: m.radius * .75 }], extra = [], fijos = [];
	for (i = 0; i < array_length(al); i++) { o = al[i];
		if (suelo_borde(S, o.x, o.y) >= 1) continue;
		array_push(A, suelo_apoyo(o));
		if (o[$ "expanded"] ?? false) for (var j = 0; j < 4; j++) { var N = global.SC_NIDOS[j]; array_push(fijos, { x: o.x - 160 + N[0] * 2 + N[2], y: o.y - 96 + N[1] * 2 + N[3] * 1.35, r: N[2] }); }
		else if (o.type == "colony") array_push(extra, o); }
	A = array_concat(A, fijos);
	S.bocas = suelo_bocas(S, extra, A);
	for (i = 0; i < array_length(S.bocas); i++) { var b = S.bocas[i]; array_push(A, { x: b.x, y: b.y + b.nido[3] * .35, r: b.r }); }
	suelo_hornear(S, A);
}
/// Tres bocas por cada Colonia adicional, sin pisar obras ni pisarse entre sí
function suelo_bocas(S, C, A) {
	var B = [];
	for (var k = 0; k < array_length(C); k++) { var n = 0;
		for (var i = 0; i < 160 && n < 3; i++) {
			var N = global.SC_NIDOS[(k + n) mod 4], r = N[2], a = i * 2.39996 + k, d = i * 2.4, xx = round((C[k].x + cos(a) * d) / 2) * 2, yy = round((C[k].y + sin(a) * d * .7) / 2) * 2;
			var ok = sqr((xx - S.x) / (S.rx - r)) + sqr((yy - S.y) / ((yy < S.y ? S.up : S.down) - r * .6)) < 1, j;
			for (j = 0; j < array_length(A) && ok; j++) if (point_distance(xx, yy * 1.5, A[j].x, A[j].y * 1.5) <= A[j].r + r - 6) ok = false;
			for (j = 0; j < array_length(B) && ok; j++) if (point_distance(xx, yy * 1.5, B[j].x, B[j].y * 1.5) <= B[j].r + r - 4) ok = false;
			if (ok) { array_push(B, { x: xx, y: yy, r: r, col: C[k], nido: N, fase: (k * 3 + n * 5) mod 8 }); n++; }
		} }
	return B;
}
function suelo_u(n) { return shader_get_uniform(sh_colonia, n); }
function suelo_hornear(S, A) {
	var r = S.team == "enemy", losa = r ? spr_ing_losa_r : spr_ing_losa_a, dato = r ? spr_ing_losa_dato_r : spr_ing_losa_dato_a, pz = r ? spr_ing_piedras_r : spr_ing_piedras_a, np = sprite_get_width(pz) div 16;
	var su = S[$ "sueltas"] ?? false, ox = floor((S.x - S.rx - (su ? 90 : 60)) / 2), oy = floor((S.y - S.up - (su ? 80 : 50)) / 2), w = ceil(S.rx + (su ? 90 : 60)), h = ceil((S.up + S.down + (su ? 160 : 100)) / 2), wm = matrix_get(matrix_world), i, k;
	if (surface_exists(S.sf) && (surface_get_width(S.sf) != w || surface_get_height(S.sf) != h)) surface_free(S.sf);
	if (!surface_exists(S.sf)) S.sf = surface_create(w, h);
	S.ox = ox; S.oy = oy;
	surface_set_target(S.sf);
	matrix_set(matrix_world, matrix_build_identity());
	draw_clear_alpha(c_black, 0);
	gpu_set_blendenable(false);
	shader_set(sh_colonia);
	var u = sprite_get_uvs(losa, 0), v = sprite_get_uvs(dato, 0);
	shader_set_uniform_f(suelo_u("u_org"), ox, oy, S.up, S.down);
	shader_set_uniform_f(suelo_u("u_area"), S.x, S.y, S.rx);
	shader_set_uniform_f(suelo_u("u_uv"), u[0], u[1], u[2] - u[0], u[3] - u[1]);
	shader_set_uniform_f(suelo_u("u_uvd"), v[0], v[1], v[2] - v[0], v[3] - v[1]);
	texture_set_stage(shader_get_sampler_index(sh_colonia, "u_dato"), sprite_get_texture(dato, 0));
	draw_sprite_stretched(losa, 0, 0, 0, w, h);
	shader_reset();
	gpu_set_blendenable(true);
	gpu_set_blendmode_ext_sepalpha(bm_src_alpha, bm_inv_src_alpha, bm_one, bm_inv_src_alpha);
	if (su) for (k = 0; k * 8 < h; k++) for (i = 0; i * 10 < w; i++) {   // piedras sueltas alrededor
		var sx = i * 10 + (k mod 2) * 5 + esc_h2(i, k, 1) * 4 - 2, sy = k * 8 + esc_h2(i, k, 2) * 3 - 1.5, se = suelo_borde(S, (ox + sx) * 2, (oy + sy) * 2) / 1.05;
		if (se > .95 && se < 1.22 && esc_h2(i, k, 3) < (1.22 - se)) draw_sprite_part_ext(pz, 0, floor(esc_h2(i, k, 4) * np) * 16, 0, 16, 16, round(sx) - 8, round(sy) - 8, 1, 1, make_color_rgb(98, 62, 76), 1); }
	for (k = 0; k < array_length(A); k++) { var o = A[k], cx = o.x / 2 - ox, cy = o.y / 2 - oy, rx = o.r / 2, ry = rx * .55, n = round(rx * .55), cs = make_color_rgb(19, 8, 17);   // sombra y piedras amontonadas
		draw_set_alpha(.55); draw_ellipse_color(cx - rx, cy - ry, cx + rx, cy + ry, cs, cs, false); draw_set_alpha(1);
		for (i = 0; i < n; i++) { var a = (i + esc_h2(k, i, 5) * .6) / n * TAU, q = .95 + esc_h2(k, i, 6) * .3;
			draw_sprite_part(pz, 0, floor(esc_h2(k, i, 7) * np) * 16, 16, 16, 16, round(cx + cos(a) * rx * q) - 8, round(cy + sin(a) * ry * q) - 8); } }
	gpu_set_blendmode(bm_normal);
	lienzo_soltar();
	matrix_set(matrix_world, wm);
}
/// Piedras que tapan el borde de abajo: justo después de cada obra o nido, para que quede hundido en el suelo
function suelo_frente(team, o) {
	var pz = team == "enemy" ? spr_ing_piedras_r : spr_ing_piedras_a, np = sprite_get_width(pz) div 16, rx = o.r * .82, n = max(4, round(rx / 12)), s = round(o.r);
	for (var i = 0; i <= n; i++) {
		if (esc_h2(s, i, 11) < .45) continue;
		var a = .25 + i / n * 2.64;
		ingBlit(pz, floor(esc_h2(s, i, 12) * np) * 16, 0, 16, 16, round((o.x + cos(a) * rx) / 2) * 2 - 16, round((o.y + sin(a) * rx * .48) / 2) * 2 - 16, false);
	}
}
/// Debajo de las piezas del escenario y de todo lo demás
function suelo_dibujar() {
	static TM = ["ally", "enemy"];
	for (var i = 0; i < 2; i++) {
		suelo_estado(TM[i]);
		var S = global.suelo[$ TM[i]];
		if (S == undefined || !inViewPad(S.x, S.y, max(S.rx, S.down) + 60)) continue;
		if (i == 1 && !isPointVisibleToAlly(S.x, S.y)) { var se = false; for (var k = 0; k < 12 && !se; k++) se = isPointVisibleToAlly(S.x + cos(k * TAU / 12) * S.rx * .8, S.y + sin(k * TAU / 12) * S.up * .8); if (!se) continue; }
		var lf = liftAt(S.x, S.y), hoja = i ? spr_ing_ca_r : spr_ing_ca_a, f = floor(ST.timeElapsed / .15);
		draw_surface_ext(S.sf, S.ox * 2, S.oy * 2 - lf, 2, 2, 0, c_white, 1);
		cv_save(); cv_translate(0, -lf);
		for (var j = 0; j < array_length(S.bocas); j++) { var b = S.bocas[j], N = b.nido;
			ingBlit(hoja, ((f + b.fase) mod 8) * 160 + N[0], N[1], N[2], N[3], b.x - N[2], b.y - N[3], false);
			suelo_frente(TM[i], { x: b.x, y: b.y + N[3] * .35, r: b.r }); }
		cv_restore();
	}
}
