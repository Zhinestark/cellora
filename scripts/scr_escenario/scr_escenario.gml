/// scr_escenario — Escenario de la partida (scenery.js 1.9.68): forma del terreno, colocación de piezas,
/// relieve y consultas. El dibujo está en scr_escenario_dibujo y los choques en scr_choques.
#macro ESC_S 3
#macro ESC_CH 128
#macro ESC_SPAN 384
#macro ESC_FINO 128
#macro ESC_M32 4294967295

global.esc = undefined;      // mapa preparado de la partida
global.esc_s = int64(1);     // semilla del generador
global.esc_ms = 0;

function esc_seed(s) { global.esc_s = int64(floor(s)) & ESC_M32; if (global.esc_s == 0) global.esc_s = int64(1); }
function esc_rand() {
	var s = global.esc_s;
	s = (s ^ (s << 13)) & ESC_M32;
	var t = s >= 2147483648 ? s - int64(4294967296) : s;
	s = (s ^ (t >> 17)) & ESC_M32;
	s = (s ^ (s << 5)) & ESC_M32;
	global.esc_s = s;
	return real(s) / 4294967296;
}
function esc_h2(xx, yy, s) {
	var h = (int64(xx) * 374761393 & ESC_M32) ^ (int64(yy) * 668265263 & ESC_M32) ^ (int64(s) * 1442695041 & ESC_M32);
	h = (h ^ (h >> 13)) * int64(1274126177) & ESC_M32;
	return real(h ^ (h >> 16)) / 4294967296;
}
function esc_gauss() { var a = max(0, -2 * ln(esc_rand() + 0.000000001)), b = esc_rand(); return sqrt(a) * cos(6.283 * b); }
/// Ruido suave sobre una celosía guardada (n columnas)
function esc_noise(L, n, c, xx, yy) {
	var fx = max(0, xx) / c, fy = max(0, yy) / c, gx = min(floor(fx), n - 2), gy = min(floor(fy), n - 2);
	fx -= gx; fy -= gy; fx *= fx * (3 - 2 * fx); fy *= fy * (3 - 2 * fy);
	var q = gx * n + gy, a = L[q], b = L[q + n], d = L[q + 1];
	return a + (b - a) * fx + (d - a) * fy + (a - b - d + L[q + n + 1]) * fx * fy;
}

/// 0 = fuera; 1 = centro de la zanja (coordenadas en píxeles de escenario)
function esc_trench_at(m, xx, yy) {
	var N = m.N, C = m.can, close = min(xx, N - xx, yy, N - yy) < 49;
	for (var i = 0; i < 4 && !close; i++) { var c = C[i];
		var t = clamp(((xx - c[0]) * c[5] + (yy - c[1]) * c[6]) / c[7], 0, 1);
		if (point_distance(xx, yy, c[0] + t * c[5], c[1] + t * c[6]) < c[4] * 1.25 + 28) close = true; }
	if (!close) return 0;
	var wx = xx + (esc_noise(m.n4, m.nn, 56, xx, yy) - .5) * 44, wy = yy + (esc_noise(m.n5, m.nn, 56, xx, yy) - .5) * 34;
	var w = max(0, (26 - min(wx, N - wx, wy, N - wy)) / 26);
	for (var k = 0; k < 4; k++) { var c2 = C[k];
		var t2 = clamp(((wx - c2[0]) * c2[5] + (wy - c2[1]) * c2[6]) / c2[7], 0, 1);
		w = max(w, 1 - point_distance(wx, wy, c2[0] + t2 * c2[5], c2[1] + t2 * c2[6]) / (c2[4] * 1.25)); }
	if (w <= 0) return 0;
	var H = m.haz;
	for (var h = 0; h < array_length(H); h++) if (point_distance(xx, yy, H[h][0], H[h][1]) < H[h][2] + 34) return 0;
	var B = m.bs;
	if (point_distance(xx, yy, B[0], B[1]) < 170 || point_distance(xx, yy, B[2], B[3]) < 170) return 0;
	return w;
}
function esc_water_at(m, xx, yy) { return esc_trench_at(m, xx, yy) > .12; }
/// Distancia (mundo) a la grieta o zanja más cercana
function esc_crack_near(m, xx, yy) {
	var d = 1000000, L = esc_cell(m.crackGrid, m.cgw, floor(xx / 256), floor(yy / 256));
	if (L != undefined) for (var i = 0; i < array_length(L); i++) { var q = L[i];
		var dx = q[2] - q[0], dy = q[3] - q[1], dd = dx * dx + dy * dy, t = clamp(((xx - q[0]) * dx + (yy - q[1]) * dy) / (dd == 0 ? 1 : dd), 0, 1);
		d = min(d, point_distance(xx, yy, q[0] + t * dx, q[1] + t * dy)); }
	var w = esc_trench_at(m, xx / ESC_S, yy / ESC_S);
	return w > .12 ? min(d, (1 - w) * 40) : d;
}
/// Rejillas: arreglo plano de listas (undefined = celda vacía)
function esc_cell(G, gw, i, j) { return (i < 0 || j < 0 || i >= gw || j >= gw) ? undefined : G[i * gw + j]; }
function esc_cell_add(G, gw, i, j, v) {
	if (i < 0 || j < 0 || i >= gw || j >= gw) return;
	var k = i * gw + j;
	if (G[k] == undefined) G[@ k] = [v]; else array_push(G[k], v);
}
function esc_box_add(G, gw, c, x0, y0, x1, y1, v) {
	for (var i = floor(x0 / c); i <= floor(x1 / c); i++) for (var j = floor(y0 / c); j <= floor(y1 / c); j++) esc_cell_add(G, gw, i, j, v);
}

/// Coloca una pieza (xx, yy en mundo). Devuelve si cupo.
function esc_place(m, xx, yy, si, water = false) {
	var W = m.W, N = m.N;
	if (xx < 40 || xx > W - 40 || yy < 60 || yy > W - 20) return false;
	var sp = m.A[si], small = sp.t == "s", K = m.keep;
	for (var k = 0; k < array_length(K); k++) if (point_distance(xx, yy, K[k][0], K[k][1]) < (small ? min(K[k][2], 230) : K[k][2])) return false;
	var w = sp.w, h = sp.h, px = xx / ESC_S, py = yy / ESC_S, x0 = px - w / 2, y0 = py - h, x1 = px + w / 2;
	if (x0 < 28 || y0 < 4 || x1 > N - 28) return false;
	var H = m.haz;
	for (var z = 0; z < array_length(H); z++) if (point_distance(H[z][0], H[z][1], clamp(H[z][0], x0, x1), clamp(H[z][1], y0, py)) < H[z][2] + 14) return false;
	// solape con lo ya puesto
	var big = !small, cx0 = floor((x0 - 60) / 96) + 1, cx1 = floor((x1 + 60) / 96) + 1, cy0 = floor((y0 - 60) / 96) + 1, cy1 = floor((py + 60) / 96) + 1, area = w * h;
	for (var i = cx0; i <= cx1; i++) for (var j = cy0; j <= cy1; j++) {
		var L = esc_cell(m.occ, m.ogw, i, j);
		if (L == undefined) continue;
		for (var q = 0; q < array_length(L); q++) { var o = L[q];
			var ix = min(x1, o[2]) - max(x0, o[0]); if (ix <= 0) continue;
			var iy = min(py, o[3]) - max(y0, o[1]); if (iy <= 0) continue;
			if (ix * iy > ((big && o[4]) ? .14 : 0) * min(area, o[5])) return false; } }
	// terreno: nenúfares solo donde el agua se ve; lo demás, solo en seco
	static US = [.08, .3, .5, .7, .92];
	for (var u = 0; u < 5; u++) { var qx = x0 + w * US[u];
		if (water) { if (!(esc_trench_at(m, qx, y0 + h * .1) > .46 && esc_trench_at(m, qx, y0 + h * .5) > .46 && esc_trench_at(m, qx, py) > .46)) return false; }
		else if (esc_water_at(m, qx, py - 4)) return false; }
	esc_box_add(m.occ, m.ogw, 96, x0 + 96, y0 + 96, x1 + 96, py + 96, [x0, y0, x1, py, big, area]);
	var gl = -1, flip = esc_rand() < .5, ph = esc_rand() * TAU;
	if (sp.t == "h") gl = 0; else if (w > 40 && esc_rand() < .2) gl = 1 + (esc_rand() < .5 ? 1 : 0);
	array_push(m.items, { sp: sp, t: sp.t, kind: sp.kind, x: xx, y: yy, w: w * ESC_S, h: h * ESC_S, flip: flip, ph: ph, push: 0, glow: gl, a: 0,
		foot: undefined, hop: undefined, i: 0, tall: sp.t != "s" && sp.t != "w", huge: sp.t == "h" || h > 88, by: yy - 8 });
	return true;
}
function esc_pick(a) { return a[floor(esc_rand() * array_length(a))]; }
function esc_cluster(m, G, xx, yy, n, spread) {
	var a = esc_pick(G.b), b = esc_pick(G.b);
	for (var i = 0; i < n; i++) for (var t = 0; t < 9; t++) { var f = 1 + t * .3, gx = esc_gauss(), gy = esc_gauss();
		if (esc_place(m, xx + gx * spread * f, yy + gy * spread * .55 * f, i < n * .55 ? a : b)) break; }
	for (var k = 0; k < n * 3; k++) { var hx = esc_gauss(), hy = esc_gauss(); esc_place(m, xx + hx * spread * 1.7, yy + hy * spread * 1.1, esc_pick(G.s)); }
}
/// Huella sólida: bloques de la base medidos sobre el dibujo (precalculados en SCENERY[].seg)
function esc_foot_of(m, o) {
	if (o.t != "h" && o.t != "b" && !(o.t == "v" && m.theme == "fumarolas")) return undefined;   // hierba y anémonas: blandas
	var P = [], sg = o.sp.seg, my = -1000000, low = o.t != "h" && o.sp.h <= 88, tp = clamp(o.h * .7, 44, 116);
	for (var i = 0; i < array_length(sg); i++) { var s = sg[i];
		var rx = s[1] * ESC_S * .94, ry = max(4, min(rx * .55, s[3] * ESC_S * .5));
		var f = { x: o.x + (o.flip ? -s[0] : s[0]) * ESC_S, y: o.y - s[2] * ESC_S - ry, rx: rx, ry: ry, low: low, top: low ? tp : 0 };
		my = max(my, f.y); array_push(P, f); }
	// árboles y piezas muy altas: choca también el cuerpo (tronco con sus raíces, cristal, chimenea), para no quedar metido en el dibujo.
	// Una sola elipse: con dos quedaba un hueco entre ellas donde se atascaban los bots
	if (o.huge && array_length(P) > 0) {
		var C = o.kind == "tree" ? [.01, .24, .4, .215] : (o.kind == "crystal" ? [0, .2, .46, .19] : [0, .27, .46, .17]);   // centro x, altura, medio ancho y medio alto
		P = [{ x: o.x + (o.flip ? -C[0] : C[0]) * o.w, y: o.y - C[1] * o.h, rx: C[2] * o.w, ry: C[3] * o.h, low: false, top: 0 }];
	}
	return array_length(P) == 0 ? undefined : { x: o.x, y: my, parts: P };
}

/// Prepara el mapa de la partida (se llama una vez por partida).
function esc_build() {
	var W = global.WORLD_SIZE, N = ceil(W / ESC_S), theme = ST.mapTheme, k2 = sqr(W / 6400), i, j, t, n, a, d, xx, yy;
	if (global.SCENERY[$ theme] == undefined) theme = "abismo";
	esc_seed(ST.mapSeed + 7);
	var A = global.SCENERY[$ theme], AB = global.ALLY_BASE, EB = global.ENEMY_BASE, HZ = ST.hazards, SEC = global.MAP_SECTORS;
	var gw = ceil(W / ESC_SPAN) + 1, cgw = ceil(W / 256) + 1, ogw = ceil(N / 96) + 4, fgw = ceil(W / ESC_FINO) + 1;
	var m = { theme: theme, spr: asset_get_index("spr_esc_" + theme), row: theme == "abismo" ? 0 : (theme == "cienaga" ? 8 : 16), W: W, N: N, A: A, items: [],
		gw: gw, grid: array_create(gw * gw, undefined), cgw: cgw, crackGrid: array_create(cgw * cgw, undefined), crackCh: array_create(gw * gw, undefined),
		terr: array_create(gw * gw, undefined), relGrid: array_create(cgw * cgw, undefined), ogw: ogw, occ: array_create(ogw * ogw, undefined),
		hzc: [], fgw: fgw, feet: array_create(fgw * fgw, undefined), hops: array_create(fgw * fgw, undefined), solid: array_create(gw * gw, undefined),
		chunks: array_create(gw * gw, -1), chTick: array_create(gw * gw, 0), chN: 0, tick: 0, fx: [], relief: [], zones: [], haz: [], keep: [], lastT: 0 };
	m.bs = [AB.x / ESC_S, AB.y / ESC_S, EB.x / ESC_S, EB.y / ESC_S];
	m.nn = ceil(N / 56) + 3; m.n4 = array_create(m.nn * m.nn); m.n5 = array_create(m.nn * m.nn);
	for (i = 0; i < m.nn; i++) for (j = 0; j < m.nn; j++) { m.n4[i * m.nn + j] = esc_h2(i, j, 4); m.n5[i * m.nn + j] = esc_h2(i, j, 5); }
	m.can = [[0, .30, .34, 0, 18], [1, .70, .66, 1, 18], [0, .66, .40, 1, 26], [.62, 0, 1, .36, 26]];
	for (i = 0; i < 4; i++) { var c = m.can[i]; for (j = 0; j < 4; j++) c[j] *= N; c[5] = c[2] - c[0]; c[6] = c[3] - c[1]; c[7] = c[5] * c[5] + c[6] * c[6]; m.can[i] = c; }
	for (i = 0; i < array_length(HZ); i++) array_push(m.haz, [HZ[i].x / ESC_S, HZ[i].y / ESC_S, HZ[i].r / ESC_S]);
	m.keep = [[AB.x, AB.y, 560], [EB.x, EB.y, 560]];
	var AV = mapAvoidSpots(theme);
	for (i = 0; i < array_length(AV); i++) array_push(m.keep, [AV[i][0], AV[i][1], 230]);
	var G = { h: [], b: [], v: [], s: [], w: [] };
	for (i = 0; i < array_length(A); i++) array_push(G[$ A[i].t], i);
	G.b = array_concat(G.b, G.v);
	for (i = 0; i < array_length(SEC); i++) array_push(m.zones, { x: SEC[i].x / ESC_S, y: SEC[i].y / ESC_S, r: SEC[i].r / ESC_S, kind: min(i, 3) });
	for (i = 0; i < array_length(AV); i++) { var inside = false;
		for (j = 0; j < array_length(m.zones); j++) { var z = m.zones[j]; if (point_distance(z.x, z.y, AV[i][0] / ESC_S, AV[i][1] / ESC_S) < z.r) { inside = true; break; } }
		if (!inside) array_push(m.zones, { x: AV[i][0] / ESC_S, y: AV[i][1] / ESC_S, r: 105, kind: 0 }); }
	// grietas
	n = round(95 * k2);
	for (i = 0; i < n; i++) {
		xx = 200 + esc_rand() * (W - 400); yy = 200 + esc_rand() * (W - 400); a = esc_rand() * TAU;
		var skip = false;
		for (j = 0; j < array_length(HZ); j++) if (point_distance(xx, yy, HZ[j].x, HZ[j].y) < HZ[j].r + 220) { skip = true; break; }
		if (skip) continue;
		var len = 4 + floor(esc_rand() * 7);
		for (j = 0; j < len; j++) {
			a += (esc_rand() - .5) * 1.3;
			var L = 28 + esc_rand() * 34, q = [xx, yy, xx + cos(a) * L, yy + sin(a) * L, i, esc_water_at(m, xx / ESC_S, yy / ESC_S)];
			xx = q[2]; yy = q[3];
			var qx0 = min(q[0], q[2]), qx1 = max(q[0], q[2]), qy0 = min(q[1], q[3]), qy1 = max(q[1], q[3]);
			esc_box_add(m.crackGrid, cgw, 256, qx0 - 160, qy0 - 160, qx1 + 160, qy1 + 160, q);
			if (!q[5]) esc_box_add(m.crackCh, gw, ESC_SPAN, qx0 - 20, qy0 - 20, qx1 + 20, qy1 + 20, q);
		}
	}
	// piezas
	for (i = 0; i < array_length(SEC); i++) for (t = 0; t < 60; t++) { a = esc_rand() * TAU; if (esc_place(m, SEC[i].x + cos(a) * SEC[i].r * .7, SEC[i].y + sin(a) * SEC[i].r * .7, esc_pick(G.h))) break; }
	n = 0; var mx = round(16 * k2);
	for (t = 0; t < 600 && n < mx; t++) { xx = 300 + esc_rand() * (W - 600); yy = 500 + esc_rand() * (W - 700); if (esc_place(m, xx, yy, esc_pick(G.h))) n++; }
	for (i = 0; i < W; i += 230) { var E = [[i, 150], [i, W - 70], [120, i], [W - 120, i]];
		for (j = 0; j < 4; j++) { xx = E[j][0] + (esc_rand() - .5) * 120; yy = E[j][1] + (esc_rand() - .5) * 80; esc_cluster(m, G, xx, yy, 3 + floor(esc_rand() * 4), 70); } }
	for (i = 0; i < array_length(SEC); i++) { var a0 = esc_rand() * TAU, AN = [a0, a0 + 2.2, a0 + 4.3];
		for (t = 0; t < 3; t++) for (j = 0; j < 4; j++) esc_cluster(m, G, SEC[i].x + cos(AN[t] + j * .19) * SEC[i].r * .98, SEC[i].y + sin(AN[t] + j * .19) * SEC[i].r * .98, 4, 60); }
	for (i = 0; i < array_length(HZ); i++) { n = 0; for (t = 0; t < 40 && n < 4; t++) { a = esc_rand() * TAU; d = HZ[i].r + 110 + esc_rand() * 80; if (esc_place(m, HZ[i].x + cos(a) * d, HZ[i].y + sin(a) * d * .8, esc_pick(G.b))) n++; } }
	n = round(130 * k2);
	for (i = 0; i < n; i++) {
		xx = 200 + esc_rand() * (W - 400); yy = 200 + esc_rand() * (W - 400);
		if (i mod 4 == 0) esc_cluster(m, G, xx, yy, 2 + floor(esc_rand() * 2), 45);
		else for (j = 0; j < 7; j++) { var ga = esc_gauss(), gb = esc_gauss(); esc_place(m, xx + ga * 55, yy + gb * 35, esc_pick(G.s)); }
	}
	var BB = [AB, EB];
	for (t = 0; t < 2; t++) for (i = 0; i < 26; i++) { a = esc_rand() * TAU; d = 260 + esc_rand() * 300; xx = BB[t].x + cos(a) * d; yy = BB[t].y + sin(a) * d;
		for (j = 0; j < 5; j++) { var gc = esc_gauss(), gd = esc_gauss(); esc_place(m, xx + gc * 40, yy + gd * 26, esc_pick(G.s)); } }
	if (array_length(G.w) > 0) { n = 0; for (t = 0; t < 2500 && n < 60; t++) { xx = 100 + esc_rand() * (W - 200); yy = 100 + esc_rand() * (W - 200); if (esc_place(m, xx, yy, G.w[0], true)) n++; } }
	array_sort(m.items, function(p, q) { return p.y - q.y; });
	for (i = 0; i < array_length(m.items); i++) { var o = m.items[i];
		o.i = i; o.foot = esc_foot_of(m, o);
		if (o.foot != undefined) { o.by = o.foot.y;
			for (j = 0; j < array_length(o.foot.parts); j++) { var f = o.foot.parts[j];
				esc_box_add(m.feet, fgw, ESC_FINO, f.x - f.rx - 48, f.y - f.ry - 48, f.x + f.rx + 48, f.y + f.ry + 48, f);
				if (!f.low) esc_box_add(m.solid, gw, ESC_SPAN, f.x - f.rx - 200, f.y - f.ry - 200, f.x + f.rx + 200, f.y + f.ry + 200, f); } }
		// cuerpo saltable de las piezas bajas: cubre casi todo el dibujo, no solo la base
		var ph = o.sp.h;
		if ((o.t == "b" && ph <= 88) || (o.t == "v" && ph <= (o.foot != undefined ? 88 : 70))) {
			var ry = clamp(o.h * .12, 10, 22);
			o.hop = { x: o.x, y: o.by - ry, rx: o.w * .4, ry: ry, top: clamp(o.h * .7, 44, 116) };
			esc_box_add(m.hops, fgw, ESC_FINO, o.x - o.hop.rx - 100, o.hop.y - ry - 70, o.x + o.hop.rx + 100, o.hop.y + ry + 70, o.hop);
		}
		esc_cell_add(m.grid, gw, floor(o.x / ESC_SPAN), floor(o.y / ESC_SPAN), o);
	}
	m.occ = undefined;
	esc_make_relief(m);
	esc_make_territory(m);
	return m;
}
/// Relieve: lomas, crestas y hoyas. Solo visual: la posición real y las colisiones no cambian.
function esc_make_relief(m) {
	esc_seed(ST.mapSeed + 4211);
	var W = m.W, out = m.relief, AB = global.ALLY_BASE, EB = global.ENEMY_BASE, HZ = ST.hazards, n = round(W * W / 130000);
	for (var i = 0; i < n; i++) {
		var t = esc_rand(), q1 = esc_rand(), q2 = esc_rand(), q3 = esc_rand(), H, rx, ry;
		if (t < .55) { H = 46 + q1 * 16; rx = 180 + q2 * 80; ry = rx * .72; }
		else if (t < .8) { H = 30 + q1 * 6; rx = 220 + q2 * 110; ry = 72 + q3 * 18; }
		else { H = -(24 + q1 * 8); rx = 140 + q2 * 50; ry = rx * .7; }
		var fx = rx + esc_rand() * (W - rx * 2), fy = ry + 60 + esc_rand() * (W - ry * 2 - 80), bad = false;
		if (point_distance(fx, fy, AB.x, AB.y) < 560 + rx || point_distance(fx, fy, EB.x, EB.y) < 560 + rx) continue;
		for (var h = 0; h < array_length(HZ) && !bad; h++) if (point_distance(fx, fy, HZ[h].x, HZ[h].y) < HZ[h].r + rx) bad = true;
		for (var k = 0; k < array_length(out) && !bad; k++) { var o = out[k]; if (point_distance(0, 0, (fx - o.x) / (rx + o.rx), (fy - o.y) / (ry + o.ry)) < .85) bad = true; }
		if (bad) continue;
		for (var a = -1; a <= 1 && !bad; a += .5) for (var b = -1; b <= 1; b += .5) if (a * a + b * b <= 1.1 && esc_trench_at(m, (fx + a * rx) / ESC_S, (fy + b * ry) / ESC_S) > 0) { bad = true; break; }
		if (bad) continue;
		// las piezas altas no se desplazan
		var i0 = floor((fx - rx - 200) / ESC_SPAN), i1 = floor((fx + rx + 200) / ESC_SPAN), j0 = floor((fy - ry - 40) / ESC_SPAN), j1 = floor((fy + ry + 40) / ESC_SPAN);
		for (var ci = i0; ci <= i1 && !bad; ci++) for (var cj = j0; cj <= j1 && !bad; cj++) { var L = esc_cell(m.grid, m.gw, ci, cj);
			if (L != undefined) for (var u = 0; u < array_length(L); u++) { var p = L[u]; if (p.tall && abs(p.x - fx) < rx * .7 + p.w * .35 && abs(p.y - fy) < ry * .8 + 30) { bad = true; break; } } }
		if (bad) continue;
		var f = { x: fx, y: fy, rx: rx, ry: ry, H: H };
		array_push(out, f);
		esc_box_add(m.relGrid, m.cgw, 256, fx - rx, fy - ry, fx + rx, fy + ry, f);
	}
}
function esc_height(m, xx, yy) {
	var L = esc_cell(m.relGrid, m.cgw, floor(xx / 256), floor(yy / 256)), h = 0;
	if (L == undefined) return 0;
	for (var i = 0; i < array_length(L); i++) { var f = L[i];
		var dx = (xx - f.x) / f.rx; if (dx <= -1 || dx >= 1) continue;
		var dy = (yy - f.y) / f.ry, q = 1 - dx * dx - dy * dy; if (q > 0) h += f.H * q * q; }
	return h;
}
/// Huellas de cada territorio (nidos, huevos, rastros y restos), repartidas por trozos de suelo
global.ESC_INK = {
	abismo: [["#c9b06a", "#5a4c2c"], ["#9d8cc4", "#3c3458"], ["#79b4a0", "#244a46"], ["#7aa6bc", "#213f52"]],
	cienaga: [["#b4bc72", "#4a4a20"], ["#7ea886", "#27442e"], ["#a89460", "#4a3a1e"], ["#b09c50", "#46381a"]],
	fumarolas: [["#c98a5c", "#54281a"], ["#a89a9c", "#3a3034"], ["#c4ac62", "#54441a"], ["#b87a68", "#4a2420"]]
};
function esc_terr_dot(m, xx, yy, r, col, al) {
	var w = max(1, round(2 * r / ESC_S)), h = max(1, round(1.4 * r / ESC_S)), px = round((xx - r) / ESC_S), py = round((yy - r * .7) / ESC_S);
	esc_box_add(m.terr, m.gw, ESC_CH, px, py, px + w - 1, py + h - 1, [px, py, w, h, col, al]);
}
function esc_make_territory(m) {
	var INK = global.ESC_INK[$ m.theme];
	for (var n = 0; n < array_length(m.zones); n++) {
		var z = m.zones[n], X = z.x * ESC_S, Y = z.y * ESC_S, R = z.r * ESC_S, c0 = css_col(INK[z.kind][0])[0], c1 = css_col(INK[z.kind][1])[0];
		esc_seed(n * 991 + 5);
		for (var t = 0; t < 7; t++) {                    // rastros que salen del nido
			var a = t * .9 + esc_rand() * .7, d = 40 + esc_rand() * 40, xx = X + cos(a) * d, yy = Y + sin(a) * d;
			for (var i = 0; i < 46 && d < R; i++) { a += (esc_rand() - .5) * .35; xx += cos(a) * 13; yy += sin(a) * 13; esc_terr_dot(m, xx, yy, 6 - 4 * d / R, c1, .55); if (i mod 9 == 4) esc_terr_dot(m, xx + 8, yy + 6, 3, c0, .55); d += 13; }
		}
		for (var c = 0; c < 11; c++) {                   // puestas de huevos y restos
			var a2 = esc_rand() * TAU, d2 = (.12 + esc_rand() * .72) * R, x2 = X + cos(a2) * d2, y2 = Y + sin(a2) * d2;
			if (esc_water_at(m, x2 / ESC_S, y2 / ESC_S)) continue;
			if (c mod 3 != 0) for (var k = 0; k < 9; k++) { var ex = x2 + (esc_rand() - .5) * 46, ey = y2 + (esc_rand() - .5) * 26;
				esc_terr_dot(m, ex + 3, ey + 4, 7, c_black, .25); esc_terr_dot(m, ex, ey, 6, c1, .55); esc_terr_dot(m, ex, ey - 1, 4, c0, .55); }
			else for (var g = 0; g < 14; g++) { var q = g / 14 * 4.2 + a2; esc_terr_dot(m, x2 + cos(q) * 26, y2 + sin(q) * 15, 4, (g mod 4 != 0) ? c1 : c0, .55); }
		}
	}
}

// ---------- Acceso ----------
function rebuildMapDecor() { esc_free(); }
function esc_free() {
	var m = global.esc;
	if (m != undefined) for (var i = 0; i < array_length(m.chunks); i++) if (m.chunks[i] != -1 && surface_exists(m.chunks[i])) surface_free(m.chunks[i]);
	if (m != undefined) for (var j = 0; j < array_length(m.hzc); j++) if (surface_exists(m.hzc[j].surf)) surface_free(m.hzc[j].surf);
	if (m != undefined && m[$ "vb"] != undefined) vertex_delete_buffer(m.vb);
	global.esc = undefined;
}
/// Mapa preparado (se arma la primera vez que se pide en la partida)
function esc_current() {
	if (global.esc == undefined && ST.mode == "playing") { var t0 = current_time; global.esc = esc_build(); global.esc_ms = current_time - t0; }
	return global.esc;
}
/// Cuánto sube (o baja) a la vista lo que está en ese punto del mundo
function liftAt(xx, yy) { return global.esc == undefined ? 0 : esc_height(global.esc, xx, yy); }
/// Piezas que pueden verse en un rectángulo de mundo, de atrás hacia delante
function esc_near(m, x0, y0, x1, y1) {
	var out = [];
	for (var i = max(0, floor((x0 - 260) / ESC_SPAN)); i <= min(m.gw - 1, floor((x1 + 260) / ESC_SPAN)); i++)
		for (var j = max(0, floor((y0 - 40) / ESC_SPAN)); j <= min(m.gw - 1, floor((y1 + 520) / ESC_SPAN)); j++) {
			var L = m.grid[i * m.gw + j]; if (L == undefined) continue;
			for (var k = 0; k < array_length(L); k++) { var o = L[k]; if (o.x + o.w / 2 + 12 > x0 && o.x - o.w / 2 - 12 < x1 && o.y + 30 > y0 && o.y - o.h < y1) array_push(out, o); } }
	array_sort(out, function(a, b) { return a.i - b.i; });
	return out;
}
/// ¿La pieza tapa a un cuerpo? Pies por detrás de su base y cuerpo tocando el dibujo.
function esc_hides(o, xx, yy, r, fly, air) {
	var ft = yy + r * .45;
	return o.tall && !fly && ft < o.by && abs(xx - o.x) < o.w * .5 + r * .6 && yy + r > o.y - o.h && yy - r < o.y && !(air && !o.huge && ft > o.by - 44);
}
/// Las piezas altas que pueden tapar a alguien en cada celda se buscan una vez y se guardan en m.hideC
function esc_behind(u, onlyHuge) {
	var m = global.esc;
	if (m == undefined) return false;
	var r = u[$ "radius"] ?? (u[$ "size"] ?? 22), fly = u[$ "_fly"] ?? false, air = u[$ "_air"] ?? false;
	var ci = floor(u.x / ESC_FINO), cj = floor(u.y / ESC_FINO), C = m[$ "hideC"];
	if (fly || ci < 0 || cj < 0 || ci >= m.fgw || cj >= m.fgw) return false;
	if (C == undefined) { C = array_create(m.fgw * m.fgw, undefined); m.hideC = C; }
	var L = C[cj * m.fgw + ci];
	if (L == undefined) {
		L = [];
		var x0 = ci * ESC_FINO, y0 = cj * ESC_FINO, R = 160;   // R: radio máximo previsto
		for (var i = 0; i < array_length(m.items); i++) { var o = m.items[i];
			if (o.tall && o.x + o.w * .5 + R * .6 > x0 && o.x - o.w * .5 - R * .6 < x0 + ESC_FINO && o.by > y0 && o.y - o.h - R < y0 + ESC_FINO) array_push(L, o); }
		C[@ cj * m.fgw + ci] = L;
	}
	for (var k = 0; k < array_length(L); k++) if ((!onlyHuge || L[k].huge) && esc_hides(L[k], u.x, u.y, r, fly, air)) return true;
	return false;
}
function scenery_behind(u) { return esc_behind(u, false); }
