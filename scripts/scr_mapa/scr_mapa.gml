/// scr_mapa — Estructura de los mapas: bases, rutas, zonas y peligros fijos de cada mapa, colocación de bosques y matas
/// sin huecos que atrapen, y el camino que siguen bots, criaturas e invasores.
/// Coordenadas de los planos: 0..1, con la base propia en (.1, .9) y la rival en (.9, .1). Todo es igual para los dos
/// equipos al girar el mapa media vuelta. Cada partida cambia la orientación, los bosques y las plantas.
#macro PLANO_C 128
#macro MAPA_C 512
#macro MAPA_GRANDE 130
#macro MAPA_CELULA 28

global.plano = undefined;
// rutas: [puntos, medio ancho]; sendas: se añade su gemela; nidos: [x, y, radio], con gemelo; can: zanjas; peligros: con gemelo
global.PLANOS = {
	abismo: {   // tres corrientes y un río que cruza el centro
		rutas: [[[[.1, .9], [.9, .1]], .030], [[[.1, .9], [.115, .5], [.13, .25], [.17, .17], [.25, .13], [.5, .115], [.9, .1]], .026], [[[.1, .9], [.5, .885], [.75, .87], [.83, .83], [.87, .75], [.885, .5], [.9, .1]], .026]],
		carriles: [0, 1, 2],
		sendas: [[[.29, .525], [.36, .64]], [[.475, .71], [.36, .64]], [[.29, .525], [.125, .5]], [[.475, .71], [.5, .875]], [[.29, .525], [.34, .34]], [[.34, .34], [.525, .29]]],
		nidos: [[.29, .525, .062], [.475, .71, .062]], can: [[.215, .215, .405, .405, 24], [.785, .785, .595, .595, 24]], peligros: []
	},
	cienaga: {   // dos orillas seguras y un pantano en medio
		rutas: [[[[.1, .9], [.15, .62], [.235, .42], [.42, .235], [.62, .15], [.9, .1]], .032], [[[.1, .9], [.38, .85], [.58, .765], [.765, .58], [.85, .38], [.9, .1]], .032]],
		carriles: [0, 1],
		sendas: [[[.1, .9], [.31, .69]], [[.31, .69], [.5, .5]], [[.31, .69], [.2, .5]], [[.31, .69], [.5, .8]], [[.33, .33], [.5, .5]], [[.33, .33], [.19, .19]]],
		nidos: [[.31, .69, .062], [.19, .19, .07]], can: [[.39, 0, .27, .10, 18], [.61, 1, .73, .90, 18]],
		peligros: [[.385, .52], [.48, .615], [.455, .365], [.34, .44], [.47, .71]]
	},
	fumarolas: {   // un anillo alrededor de la caldera
		rutas: [[[[.1, .9], [.309, .691]], .034], [[[.9, .1], [.691, .309]], .034], [[[.309, .691]], .030, [-1, 1]], [[[.309, .691]], .030, [1, 1]]],
		carriles: [2, 3],
		sendas: [[[.5, .23], [.5, .5]], [[.23, .5], [.5, .5]], [[.23, .5], [.125, .5]], [[.5, .77], [.5, .875]], [[.125, .5], [.1, .9]], [[.5, .875], [.1, .9]]],
		nidos: [[.13, .5, .06], [.5, .87, .06]], can: [[0, .27, .10, .25, 16], [1, .73, .90, .75, 16]],
		peligros: [[.19, .72], [.255, .255], [.385, .615], [.19, .35], [.20, .63]]
	}
};

// ---------- Plano de la partida ----------
/// Del plano al mundo, con el giro y el espejo de esta partida
function plano_mundo(P, px, py) {
	var a = px, b = py, t;
	if (P.espejo) { t = a; a = 1 - b; b = 1 - t; }
	repeat (P.giro) { t = a; a = 1 - b; b = t; }
	return [a * P.W, b * P.W];
}
/// Elige orientación y calcula bases, rutas, zonas y zanjas. Necesita global.WORLD_SIZE y global.MAP_SCALE.
function plano_arma(tid) {
	var W = global.WORLD_SIZE, D = global.PLANOS[$ tid] ?? global.PLANOS.abismo, i, j, q;
	var lk = W / global.WORLD_BASE; lk = global.WORLD_BASE * (1 + (lk - 1) * .5);   // en mapas mayores las rutas se ensanchan menos que el mapa
	var P = { W: W, giro: irandom(3), espejo: irandom(1) == 1, vias: [], nr: array_length(D.rutas), carriles: D.carriles, zonas: [], can: [], haz: [], campo: undefined, cn: 0, nodos: [], lados: [], tablas: {} };
	P.a = plano_mundo(P, .1, .9); P.e = plano_mundo(P, .9, .1);
	for (i = 0; i < P.nr; i++) { var R = D.rutas[i], L = R[0], pts = [];
		if (array_length(R) > 2) { L = []; for (j = 0; j <= 12; j++) { var a = .75 * pi + R[2][0] * j / 12 * pi * -1; array_push(L, [.5 + cos(a) * .27, .5 + sin(a) * .27]); } }   // media vuelta del anillo
		for (j = 0; j < array_length(L); j++) array_push(pts, plano_mundo(P, L[j][0], L[j][1]));
		array_push(P.vias, { p: pts, w: R[1] * lk, ruta: i }); }
	for (i = 0; i < array_length(D.sendas); i++) { var S = D.sendas[i];
		array_push(P.vias, { p: [plano_mundo(P, S[0][0], S[0][1]), plano_mundo(P, S[1][0], S[1][1])], w: .018 * lk, ruta: -1 });
		if (S[0][0] + S[1][0] != 1 || S[0][1] + S[1][1] != 1) array_push(P.vias, { p: [plano_mundo(P, 1 - S[0][0], 1 - S[0][1]), plano_mundo(P, 1 - S[1][0], 1 - S[1][1])], w: .018 * lk, ruta: -1 }); }
	q = plano_mundo(P, .5, .5); array_push(P.zonas, { x: q[0], y: q[1], r: .085 * lk });
	for (i = 0; i < 2; i++) { var Z = D.nidos[i];
		q = plano_mundo(P, Z[0], Z[1]); array_push(P.zonas, { x: q[0], y: q[1], r: Z[2] * lk });
		q = plano_mundo(P, 1 - Z[0], 1 - Z[1]); array_push(P.zonas, { x: q[0], y: q[1], r: Z[2] * lk }); }
	for (i = 0; i < 2; i++) { var C = D.can[i], c0 = plano_mundo(P, C[0], C[1]), c1 = plano_mundo(P, C[2], C[3]); array_push(P.can, [c0[0] / W, c0[1] / W, c1[0] / W, c1[1] / W, C[4]]); }
	for (i = 0; i < 2; i++) array_push(P.can, [P.can[i][0], P.can[i][1], P.can[i][2], P.can[i][3], P.can[i][4]]);   // el suelo espera cuatro
	for (i = 0; i < array_length(D.peligros); i++) { q = D.peligros[i]; array_push(P.haz, plano_mundo(P, q[0], q[1])); }
	global.plano = P;
	P.claros = rutas_claros(P);
	plano_orilla(P, .018 * lk);
	plano_campo(P); ruta_grafo(P);
	return P;
}
/// Por dónde entran los invasores: una franja libre pegada al borde y doce bocas sin árboles hasta la ruta más cercana. No se pintan
/// (ruta -2 = boca, -3 = franja); van después de rutas y sendas en P.vias
function plano_orilla(P, w) {
	var W = P.W, n = array_length(P.vias), c = 157, i, v, k, h;
	for (i = 0; i < 12; i++) { var s = i div 4, t = W * (.25 + s * .25), e = [[t, c], [t, W - c], [c, t], [W - c, t]][i mod 4], b = undefined, bd = 1000000000, ok = true;
		for (v = 0; v < n; v++) { var L = P.vias[v].p;
			for (k = 0; k + 1 < array_length(L); k++) { var dx = L[k + 1][0] - L[k][0], dy = L[k + 1][1] - L[k][1], u = clamp(((e[0] - L[k][0]) * dx + (e[1] - L[k][1]) * dy) / (dx * dx + dy * dy), 0, 1), q = [L[k][0] + u * dx, L[k][1] + u * dy], d = point_distance(e[0], e[1], q[0], q[1]);
				if (d < bd) { bd = d; b = q; } } }
		for (h = 0; h < array_length(P.haz) && ok; h++) { var z = P.haz[h], hx = b[0] - e[0], hy = b[1] - e[1];
			for (k = 0; k < 2; k++) { var zx = k == 0 ? z[0] : W - z[0], zy = k == 0 ? z[1] : W - z[1], f = clamp(((zx - e[0]) * hx + (zy - e[1]) * hy) / max(1, hx * hx + hy * hy), 0, 1);
				if (point_distance(zx, zy, e[0] + f * hx, e[1] + f * hy) < 290) ok = false; } }
		if (ok) array_push(P.vias, { p: [e, b], w: w, ruta: -2 }); }
	array_push(P.vias, { p: [[c, c], [W - c, c], [W - c, W - c], [c, W - c], [c, c]], w: 0, ruta: -3 });
}
/// Zona que corresponde a cada sector con nombre: 0 el centro, 3 la más al norte, 4 la más al sur, 1 y 2 las otras dos
function plano_sectores(P) {
	var n = 1, s = 1, out = [0, 0, 0, 0, 0], k = 1;
	for (var i = 2; i < 5; i++) { if (P.zonas[i].y < P.zonas[n].y) n = i; if (P.zonas[i].y > P.zonas[s].y) s = i; }
	out[3] = n; out[4] = s;
	for (var j = 1; j < 5; j++) if (j != n && j != s) { out[k] = j; k++; }
	return out;
}
/// Cuadrícula con la distancia de cada punto al borde de la ruta, zona o base más cercana (negativa = dentro; 800 = lejos)
function plano_campo(P) {
	var n = ceil(P.W / PLANO_C) + 2, F = array_create(n * n, 800), i, j, k, v;
	for (v = 0; v < array_length(P.vias); v++) { var V = P.vias[v], L = V.p, w = V.w; if (V.ruta == -3) continue;
		for (k = 0; k + 1 < array_length(L); k++) {
			var ax = L[k][0], ay = L[k][1], dx = L[k + 1][0] - ax, dy = L[k + 1][1] - ay, dd = dx * dx + dy * dy;
			var m0 = w + 800, i1 = min(n - 1, ceil((max(ax, ax + dx) + m0) / PLANO_C)), j1 = min(n - 1, ceil((max(ay, ay + dy) + m0) / PLANO_C)), j0 = max(0, floor((min(ay, ay + dy) - m0) / PLANO_C));
			for (i = max(0, floor((min(ax, ax + dx) - m0) / PLANO_C)); i <= i1; i++) for (j = j0; j <= j1; j++) { var xx = i * PLANO_C, yy = j * PLANO_C, t = clamp(((xx - ax) * dx + (yy - ay) * dy) / dd, 0, 1);
				F[i * n + j] = min(F[i * n + j], point_distance(xx, yy, ax + t * dx, ay + t * dy) - w); } } }
	for (i = 0; i < n; i++) for (j = 0; j < n; j++) { var x2 = i * PLANO_C, y2 = j * PLANO_C, d = min(F[i * n + j], point_distance(x2, y2, P.a[0], P.a[1]) - 620, point_distance(x2, y2, P.e[0], P.e[1]) - 620);
		for (k = 0; k < 5; k++) d = min(d, point_distance(x2, y2, P.zonas[k].x, P.zonas[k].y) - P.zonas[k].r);
		F[i * n + j] = d; }
	P.campo = F; P.cn = n;
}
function plano_dist(P, xx, yy) {
	var fx = clamp(xx / PLANO_C, 0, P.cn - 1.001), fy = clamp(yy / PLANO_C, 0, P.cn - 1.001), i = floor(fx), j = floor(fy), q = i * P.cn + j, F = P.campo;
	fx -= i; fy -= j;
	return (F[q] * (1 - fy) + F[q + 1] * fy) * (1 - fx) + (F[q + P.cn] * (1 - fy) + F[q + P.cn + 1] * fy) * fx;
}
/// Peligros del mapa: los del plano, por parejas, y alguno más en los mapas grandes
function plano_peligros(P, H) {
	var out = ST.hazards, cyc = H[$ "cycle"] ?? 1, W = P.W, total = round(H.count * global.MAP_SCALE), i, q, r;
	var add = function(out, H, cyc, xx, yy, r) { array_push(out, { kind: H.kind, x: xx, y: yy, r: r, ph: random(6.283), t: 2 + random(cyc), st: 0, tick: random(0.5) }); };
	for (i = 0; i < array_length(P.haz); i++) { q = P.haz[i]; r = H.rMin + random(H.rMax - H.rMin); add(out, H, cyc, q[0], q[1], r); add(out, H, cyc, W - q[0], W - q[1], r); }
	for (i = 0; i < 200 && array_length(out) + 1 < total; i++) {
		var xx = 400 + random(W - 800), yy = 400 + random(W - 800), ok = point_distance(xx, yy, W / 2, W / 2) > 400; r = H.rMin + random(H.rMax - H.rMin);
		if (plano_dist(P, xx, yy) < r + 60) continue;
		for (var j = 0; j < array_length(out) && ok; j++) if (point_distance(out[j].x, out[j].y, xx, yy) < out[j].r + r + 260) ok = false;
		if (ok) { add(out, H, cyc, xx, yy, r); add(out, H, cyc, W - xx, W - yy, r); }
	}
}

// ---------- Colocación ----------
/// Separación entre dos elipses, medida en la línea que une sus centros (negativa = se tocan)
function elipses_hueco(ax, ay, arx, ary, bx, by, brx, bry) {
	var dx = bx - ax, dy = by - ay, d = point_distance(0, 0, dx, dy);
	if (d < .01) return -1000;
	return d - d / point_distance(0, 0, dx / arx, dy / ary) - d / point_distance(0, 0, dx / brx, dy / bry);
}
/// ¿Quedaría entre las dos un hueco a la vista en el que el cuerpo no cabe? (mx, my: lo que ocupa el cuerpo junto a cada una)
function elipses_trampa(a, b, mxa, mya, mxb, myb) {
	if (abs(a.x - b.x) > a.rx + b.rx + mxa + mxb || abs(a.y - b.y) > a.ry + b.ry + mya + myb) return false;
	return elipses_hueco(a.x, a.y, a.rx, a.ry, b.x, b.y, b.rx, b.ry) > 2 && elipses_hueco(a.x, a.y, a.rx + mxa, a.ry + mya, b.x, b.y, b.rx + mxb, b.ry + myb) < 0;
}
function mapa_lista(B, gw, xx, yy) { return esc_cell(B, gw, floor(xx / MAPA_C), floor(yy / MAPA_C)); }
/// Regla de los huecos: cada pieza queda pegada a su vecina o deja sitio de sobra. Entre troncos pasa hasta el invasor más grande.
function mapa_encaja(B, ft, hp, W) {
	var i, j, L, f, R = MAPA_GRANDE * .72 + 7, Ry = MAPA_GRANDE * .432 + 7, c = MAPA_CELULA;
	if (ft != undefined) for (i = 0; i < array_length(ft.parts); i++) { f = ft.parts[i];
		if (f.low) continue;
		if (f.x - f.rx < 265 || f.x + f.rx > W - 265 || f.y - f.ry < 295 || f.y + f.ry > W - 265) return false;   // franja del borde: cabe el invasor más grande
		L = mapa_lista(B.sol, B.gw, f.x, f.y); if (L != undefined) for (j = 0; j < array_length(L); j++) if (elipses_trampa(f, L[j], R, Ry, R, Ry)) return false;
		L = mapa_lista(B.hop, B.gw, f.x, f.y); if (L != undefined) for (j = 0; j < array_length(L); j++) if (elipses_trampa(f, L[j], c * .72 + 14, c * .432 + 14, c * .78 + 14, c * .585 + 14)) return false; }
	if (hp != undefined) {
		L = mapa_lista(B.sol, B.gw, hp.x, hp.y); if (L != undefined) for (j = 0; j < array_length(L); j++) if (elipses_trampa(hp, L[j], c * .78 + 14, c * .585 + 14, c * .72 + 14, c * .432 + 14) || mapa_cerrado(B, hp, L[j])) return false;
		L = mapa_lista(B.hop, B.gw, hp.x, hp.y); if (L != undefined) for (j = 0; j < array_length(L); j++) if (elipses_trampa(hp, L[j], c * .78 + 14, c * .585 + 14, c * .78 + 14, c * .585 + 14) || mapa_cerrado(B, hp, L[j])) return false;
	}
	return true;
}
/// ¿Queda entre una planta y su vecina un paso ancho que no lleva a ningún lado, porque otro tronco lo cierra por detrás?
function mapa_cerrado(B, hp, o) {
	static GIROS = [0, .5, -.5, .9];
	var dx = o.x - hp.x, dy = o.y - hp.y, d = point_distance(0, 0, dx, dy);
	if (d < 2) return false;
	dx /= d; dy /= d;
	var ea = 1 / point_distance(0, 0, dx / hp.rx, dy / hp.ry), g = d - ea - 1 / point_distance(0, 0, dx / o.rx, dy / o.ry);
	if (g < 30 || g > 185) return false;
	var cx = hp.x + dx * (ea + g / 2), cy = hp.y + dy * (ea + g / 2), L = mapa_lista(B.sol, B.gw, hp.x, hp.y), n = L == undefined ? 0 : array_length(L), a = arctan2(dx, -dy), mx = MAPA_CELULA * .72, my = MAPA_CELULA * .432;
	for (var i = 0; i < 4; i++) { var ux = cos(a + GIROS[i]), uy = sin(a + GIROS[i]), libre = true;
		for (var t = -140; t <= 140 && libre; t += 28) { var px = cx + ux * t, py = cy + uy * t;
			for (var j = 0; j < n; j++) { var f = L[j]; if (abs(px - f.x) < f.rx + mx && point_distance(0, 0, (px - f.x) / (f.rx + mx), (py - f.y) / (f.ry + my)) < 1) { libre = false; break; } } }
		if (libre) return false; }
	return true;
}
/// Una pieza alta no puede tapar rutas, zonas ni peligros
function mapa_tapa(m, sp, xx, yy) {
	var h = sp.h * ESC_S, w2 = sp.w * ESC_S * .35, HZ = ST.hazards;
	for (var z = 0; z < array_length(HZ); z++) if (abs(HZ[z].x - xx) < sp.w * 1.5 + HZ[z].r * .8 && HZ[z].y < yy + HZ[z].r && HZ[z].y > yy - h - HZ[z].r * .6) return true;
	for (var j = 0; j < 3; j++) { var fy = yy - h * (.15 + j * .35);
		if (plano_dist(m.P, xx, fy) < -90 || plano_dist(m.P, xx - w2, fy) < -90 || plano_dist(m.P, xx + w2, fy) < -90) return true; }
	return false;
}
/// Coloca una pieza a más de `lim` de las rutas. junto: puede tocar a la anterior (bosques y matas)
function mapa_pon(m, B, xx, yy, si, lim, junto = false) {
	var W = m.W, sp = m.A[si], small = sp.t == "s", i, HZ = ST.hazards;
	if (xx < 90 || yy < 110 || xx > W - 90 || yy > W - 60 || plano_dist(m.P, xx, yy) < lim) return false;
	for (i = 0; i < array_length(HZ); i++) if (point_distance(xx, yy * 1.2, HZ[i].x, HZ[i].y * 1.2) < HZ[i].r + sp.w * 1.5 + (small ? 10 : 60)) return false;
	if (esc_water_at(m, xx / ESC_S, yy / ESC_S - 4) || (!small && (esc_water_at(m, xx / ESC_S - sp.w * .4, yy / ESC_S - 4) || esc_water_at(m, xx / ESC_S + sp.w * .4, yy / ESC_S - 4)))) return false;
	if (sp.h > 60 && mapa_tapa(m, sp, xx, yy)) return false;
	var o = { sp: sp, t: sp.t, kind: sp.kind, x: xx, y: yy, w: sp.w * ESC_S, h: sp.h * ESC_S, flip: esc_rand() < .5, ph: esc_rand() * TAU, push: 0, glow: -1, a: 0,
		foot: undefined, hop: undefined, i: 0, tall: sp.t != "s" && sp.t != "w", huge: sp.t == "h" || sp.h > 88, by: yy - 8 };
	if (!small) {
		var L = mapa_lista(B.pz, B.gw, xx, yy);
		if (!junto && L != undefined) for (i = 0; i < array_length(L); i++) if (abs(L[i].x - xx) < (L[i].w + o.w) * .36 && abs(L[i].y - yy) < 46) return false;   // un dibujo encima de otro
		var ft = esc_foot_of(m, o), hp = esc_hop_of(o, ft);
		if (ft != undefined) for (i = 0; i < array_length(ft.parts); i++) { var q = ft.parts[i];   // los troncos no pisan el camino
			if (!q.low && min(plano_dist(m.P, q.x - q.rx, q.y), plano_dist(m.P, q.x + q.rx, q.y), plano_dist(m.P, q.x, q.y - q.ry), plano_dist(m.P, q.x, q.y + q.ry)) < 25) return false; }
		if (!mapa_encaja(B, ft, hp, W)) return false;
		if (ft != undefined) for (i = 0; i < array_length(ft.parts); i++) { var f = ft.parts[i]; if (!f.low) esc_box_add(B.sol, B.gw, MAPA_C, f.x - f.rx - 450, f.y - f.ry - 340, f.x + f.rx + 450, f.y + f.ry + 340, f); }
		if (hp != undefined) esc_box_add(B.hop, B.gw, MAPA_C, hp.x - 430, hp.y - 240, hp.x + 430, hp.y + 240, hp);
		esc_box_add(B.pz, B.gw, MAPA_C, xx - 400, yy - 60, xx + 400, yy + 60, o);
		o.foot = ft; o.hop = hp;
		if (sp.t == "h") o.glow = 0; else if (sp.w > 40 && esc_rand() < .2) o.glow = 1 + (esc_rand() < .5 ? 1 : 0);
	}
	array_push(m.items, o);
	return true;
}
/// Dos o tres troncos pegados, como un solo cuerpo
function mapa_bosque(m, B, si, xx, yy, lim, n) {
	if (!mapa_pon(m, B, xx, yy, si, lim)) return false;
	var d = (esc_rand() < .5 ? 1 : -1) * m.A[si].w * ESC_S * .74;
	for (var i = 1; i < n; i++) { xx += d; yy += (esc_rand() - .5) * 60; if (!mapa_pon(m, B, xx, yy, si, lim, true)) break; }
	return true;
}
/// El mismo bosque en el sitio gemelo del otro equipo
function mapa_bosque2(m, B, si, xx, yy, lim, n) { if (!mapa_bosque(m, B, si, xx, yy, lim, n)) return false; mapa_bosque(m, B, si, m.W - xx, m.W - yy, lim, n); return true; }
/// Fila de la misma planta, pegadas entre sí, con hierba alrededor
function mapa_mata(m, B, G, lista, xx, yy, lim, n) {
	var si = esc_pick(lista), w = m.A[si].w * ESC_S, px = xx, py = yy, c = 0;
	for (var i = 0; i < n; i++) { if (!mapa_pon(m, B, px, py, si, lim, c > 0)) break; c++; px += w * (.7 + esc_rand() * .06); py += (esc_rand() - .5) * 10; }
	if (c > 0) repeat (2) { var hx = esc_rand(), hy = esc_rand(); mapa_pon(m, B, xx + (hx - .3) * 260, yy + (hy - .5) * 110, esc_pick(G.s), 8); }
	return c > 0;
}
/// Viste el plano: hitos, bosques que bordean las rutas, selva entre ellas, matas y orillas
function mapa_viste(m, G) {
	var W = m.W, P = m.P, k = global.MAP_SCALE, gw = ceil(W / MAPA_C) + 1, i, j, t, d, a, s, xx, yy, L, V, q, HZ = ST.hazards;
	var B = { gw: gw, sol: array_create(gw * gw, undefined), hop: array_create(gw * gw, undefined), pz: array_create(gw * gw, undefined) };
	var HU = G.h[array_length(G.h) - 1], HN = G.h[0], baja = [], piedra = [], planta = [];
	for (i = 0; i < array_length(G.b); i++) { var sp = m.A[G.b[i]]; if (sp.h > 70) continue; array_push(baja, G.b[i]); array_push(sp.kind == "rock" ? piedra : planta, G.b[i]); }
	// hitos: una pieza gigante a cada lado de la entrada norte de las zonas, igual para los dos equipos
	for (i = 0; i < 5; i++) { var z = P.zonas[i];
		for (s = 0; s < 2; s++) { a = (s == 0 ? 3.9 : 5.1) + esc_rand() * .6;
			for (d = z.r + 130; d < z.r + 420; d += 50) { xx = z.x + cos(a) * d; yy = z.y + sin(a) * d; var h1 = mapa_pon(m, B, xx, yy, HU, 70), h2 = mapa_pon(m, B, W - xx, W - yy, HU, 70); if (h1 || h2) break; } } }
	// bosques al borde de las rutas, con bocas entre ellos
	for (i = 0; i < P.nr; i++) { V = P.vias[i];
		for (j = 0; j + 1 < array_length(V.p); j++) { var A = V.p[j], C = V.p[j + 1], len = point_distance(A[0], A[1], C[0], C[1]), ux = (C[0] - A[0]) / len, uy = (C[1] - A[1]) / len;
			for (d = esc_rand() * 160; d < len; d += 430) for (s = -1; s <= 1; s += 2) { var nx = -uy * s, ny = ux * s, n0 = 2 + (esc_rand() < .35 ? 1 : 0);
				for (t = V.w + 110; t < V.w + 460; t += 70) { xx = A[0] + ux * d + nx * t; yy = A[1] + uy * d + ny * t + (ny < 0 ? 40 : 0) + (ny > .3 ? 330 * ny : 0); if (mapa_bosque2(m, B, HN, xx, yy, 95, n0)) break; } } } }
	// selva
	for (t = round(260 * k * k); t > 0; t--) { xx = 250 + esc_rand() * (W - 500); yy = 450 + esc_rand() * (W - 700); if (plano_dist(P, xx, yy) > 170) mapa_bosque2(m, B, HN, xx, yy, 150, 2 + (esc_rand() < .3 ? 1 : 0)); }
	// cada zona de criaturas lleva su planta; los peligros, piedras
	for (i = 0; i < 5; i++) { var z2 = P.zonas[i], pl = [esc_pick(planta)]; for (j = 0; j < 14; j++) { a = j / 14 * TAU + .2; mapa_mata(m, B, G, pl, z2.x + cos(a) * (z2.r + 45), z2.y + sin(a) * (z2.r + 45), 18, 2); } }
	for (i = 0; i < array_length(HZ); i++) for (j = 0; j < 7; j++) { a = j / 7 * TAU + .4; mapa_mata(m, B, G, array_length(piedra) > 0 ? piedra : baja, HZ[i].x + cos(a) * (HZ[i].r + 165), HZ[i].y + sin(a) * (HZ[i].r + 130), 10, 1); }
	// orillas de las rutas
	for (i = 0; i < P.nr; i++) { V = P.vias[i];
		for (j = 0; j + 1 < array_length(V.p); j++) { var A2 = V.p[j], C2 = V.p[j + 1], l2 = point_distance(A2[0], A2[1], C2[0], C2[1]);
			for (d = 60; d < l2; d += 230 * k) for (s = -1; s <= 1; s += 2) { q = V.w + 30 + esc_rand() * 40; xx = lerp(A2[0], C2[0], d / l2) - (C2[1] - A2[1]) / l2 * s * q; yy = lerp(A2[1], C2[1], d / l2) + (C2[0] - A2[0]) / l2 * s * q;
				if (esc_rand() < .62) mapa_mata(m, B, G, planta, xx, yy, 10, 2);
				else repeat (2) { var ex = esc_rand(), ey = esc_rand(); mapa_pon(m, B, xx + (ex - .5) * 120, yy + (ey - .5) * 70, esc_pick(G.s), 0); } } } }
	// relleno de las masas
	for (t = round(330 * k); t > 0; t--) { xx = 120 + esc_rand() * (W - 240); yy = 160 + esc_rand() * (W - 260); if (plano_dist(P, xx, yy) > 60) mapa_mata(m, B, G, esc_rand() < .7 ? planta : baja, xx, yy, 40, 2 + floor(esc_rand() * 2)); }
	// hierba suelta alrededor de las bases
	for (i = 0; i < 2; i++) { L = i == 0 ? P.a : P.e;
		for (t = 0; t < 14; t++) { a = esc_rand() * TAU; d = 140 + esc_rand() * 300; for (j = 0; j < 5; j++) { var gx = esc_gauss(), gy = esc_gauss(); mapa_pon(m, B, L[0] + cos(a) * d + gx * 40, L[1] + sin(a) * d + gy * 26, esc_pick(G.s), -1000000); } } }
	// nenúfares a lo largo de las zanjas, donde el agua se ve
	if (array_length(G.w) > 0) { var wl = [], sw = m.A[G.w[0]];
		for (i = 0; i < 2; i++) { var cn = m.can[i];
			for (t = 0; t < 60; t++) { var f = esc_rand(), ox = (esc_rand() - .5) * 60, oy = (esc_rand() - .5) * 60, px = cn[0] + cn[5] * f + ox, py = cn[1] + cn[6] * f + oy, ok = px > 30 && py > 30 && px < m.N - 30 && py < m.N - 30;
				for (j = 0; j < array_length(wl) && ok; j++) if (point_distance(wl[j][0], wl[j][1], px, py) < 44) ok = false;
				if (!ok || esc_trench_at(m, px - sw.w * .4, py - 10) < .46 || esc_trench_at(m, px, py - 10) < .46 || esc_trench_at(m, px + sw.w * .4, py - 10) < .46) continue;
				array_push(wl, [px, py]);
				array_push(m.items, { sp: sw, t: "w", kind: sw.kind, x: px * ESC_S, y: py * ESC_S, w: sw.w * ESC_S, h: sw.h * ESC_S, flip: esc_rand() < .5, ph: esc_rand() * TAU, push: 0, glow: -1, a: 0,
					foot: undefined, hop: undefined, i: 0, tall: false, huge: false, by: py * ESC_S - 8 }); } } }
}

// ---------- Rutas en el suelo ----------
global.RUTA_COL = { abismo: ["#5fb7c0", .22], cienaga: ["#b9b37a", .22], fumarolas: ["#e6a98c", .3] };
/// Claros redondos en las bases y en los cruces, para que dos caminos no se junten en pico
function rutas_claros(P) {
	var out = [{ x: P.a[0], y: P.a[1], r: 600, ruta: 0 }, { x: P.e[0], y: P.e[1], r: 600, ruta: 0 }];
	for (var v = 0; v < array_length(P.vias); v++) { var L = P.vias[v].p;
		for (var e = 0; e < 2; e++) { var q = L[e == 0 ? 0 : array_length(L) - 1], w = 0, ru = -1;
			if (min(point_distance(q[0], q[1], P.a[0], P.a[1]), point_distance(q[0], q[1], P.e[0], P.e[1])) < 300) continue;
			for (var u = 0; u < array_length(P.vias); u++) { var M = P.vias[u].p; if (u == v) continue;
				for (var k = 0; k + 1 < array_length(M); k++) { var dx = M[k + 1][0] - M[k][0], dy = M[k + 1][1] - M[k][1], t = clamp(((q[0] - M[k][0]) * dx + (q[1] - M[k][1]) * dy) / (dx * dx + dy * dy), 0, 1);
					if (point_distance(q[0], q[1], M[k][0] + t * dx, M[k][1] + t * dy) < 60 && P.vias[u].w > w) { w = P.vias[u].w; ru = P.vias[u].ruta; } } }
			if (w > 0) array_push(out, { x: q[0], y: q[1], r: w * 1.5, ruta: ru }); } }
	return out;
}
/// Ruido suave de 0 a 1 a lo largo de un camino
function ruta_ruido(t, k, s) { var i = floor(t), f = t - i; f = f * f * (3 - 2 * f); return lerp(esc_h2(i, k, s), esc_h2(i + 1, k, s), f); }
/// Parte de un tramo que pasa cerca de un trozo de suelo: [desde, hasta], de 0 a 1, o undefined si queda lejos
function ruta_tramo(ax, ay, bx, by, mar) {
	var c = ESC_CH / 2, dx = bx - ax, dy = by - ay, len = max(1, point_distance(0, 0, dx, dy)), t = ((c - ax) * dx + (c - ay) * dy) / len, h = c * 1.42 + mar;
	if (abs((c - ax) * dy - (c - ay) * dx) / len > h || t < -h || t > len + h) return undefined;
	return [clamp((t - h) / len, 0, 1), clamp((t + h) / len, 0, 1)];
}
/// Lienzo de un trozo de suelo con la huella de las rutas: borde flojo y centro lleno (las sendas, más flojas). -1 si no pasa ninguna
function rutas_lienzo(P, ox, oy) {
	static ALFA = [.25, .45, .6, 1];   // borde de senda, borde de ruta, senda, ruta
	var sf = -1, lim = ESC_CH, D = [], i, q, r;
	for (var v = 0; v < array_length(P.vias); v++) { var V = P.vias[v], w = V.w / ESC_S; if (V.ruta < -1) continue;
		for (var k = 0; k + 1 < array_length(V.p); k++) {
			var ax = V.p[k][0] / ESC_S - ox, ay = V.p[k][1] / ESC_S - oy, bx = V.p[k + 1][0] / ESC_S - ox, by = V.p[k + 1][1] / ESC_S - oy, T = ruta_tramo(ax, ay, bx, by, w * 1.2 + 6);
			if (T == undefined) continue;
			var n = max(1, ceil(point_distance(ax, ay, bx, by) / 10));
			for (i = floor(T[0] * n); i <= ceil(T[1] * n); i++) { q = (ruta_ruido(i / 4.2, v * 31 + k, 9) - .5) * w * .3;   // se ladea un poco, como un camino pisado
				array_push(D, [lerp(ax, bx, i / n) + q, lerp(ay, by, i / n) - q, w * (.86 + .24 * ruta_ruido(i / 3, v * 31 + k, 6)), V.ruta < 0 ? 0 : 1]); } } }
	for (i = 0; i < array_length(P.claros); i++) { var c = P.claros[i], cx = c.x / ESC_S - ox, cy = c.y / ESC_S - oy; r = c.r / ESC_S;
		if (cx > -r - 6 && cy > -r - 6 && cx < lim + r + 6 && cy < lim + r + 6) array_push(D, [cx, cy, r, c.ruta < 0 ? 0 : 1]); }
	if (array_length(D) == 0) return -1;
	sf = surface_create(lim, lim); surface_set_target(sf); matrix_set(matrix_world, matrix_build_identity()); draw_clear_alpha(c_white, 0); gpu_set_blendenable(false);
	for (var pasada = 0; pasada < 4; pasada++) { draw_set_alpha(ALFA[pasada]);
		for (i = 0; i < array_length(D); i++) { q = D[i]; if (q[3] == pasada mod 2) draw_circle_color(q[0], q[1], q[2] + (pasada < 2 ? 5 : 0), c_white, c_white, false); } }
	draw_set_alpha(1); gpu_set_blendenable(true); lienzo_soltar();
	return sf;
}
/// Motas claras por el centro de las rutas, como un camino pisado
function rutas_motas(P, ox, oy, col) {
	for (var v = 0; v < P.nr; v++) { var V = P.vias[v];
		for (var k = 0; k + 1 < array_length(V.p); k++) {
			var ax = V.p[k][0] / ESC_S - ox, ay = V.p[k][1] / ESC_S - oy, bx = V.p[k + 1][0] / ESC_S - ox, by = V.p[k + 1][1] / ESC_S - oy, w = V.w / ESC_S * .9, T = ruta_tramo(ax, ay, bx, by, w * 1.5);
			if (T == undefined) continue;
			var n = ceil(point_distance(ax, ay, bx, by) / 7);
			for (var i = floor(T[0] * n); i < T[1] * n; i++) { var q = (esc_h2(i, v * 31 + k, 2) + esc_h2(i, v * 31 + k, 3) - 1) * w, xx = lerp(ax, bx, i / n) + q, yy = lerp(ay, by, i / n) + (esc_h2(i, v * 31 + k, 4) - .5) * w;
				if (xx > -4 && yy > -4 && xx < ESC_CH && yy < ESC_CH) esc_dot(round(xx), round(yy), i mod 3 == 0 ? 3 : 2, i mod 3 == 0 ? 2 : 1, col, .35); } } }
}
/// Rutas en el radar, también bajo la niebla: la forma del mapa se conoce desde el principio
function rutas_radar(sc) {
	var P = global.plano;
	if (P == undefined) return;
	for (var v = 0; v < array_length(P.vias); v++) { var V = P.vias[v]; if (V.ruta < -1) continue;
		cv_stroke_style(V.ruta < 0 ? "rgba(255,255,255,.1)" : "rgba(255,255,255,.24)"); cv_line_width(max(1.5, V.w * 2 * sc)); cv_begin(); cv_move(V.p[0][0] * sc, V.p[0][1] * sc);
		for (var k = 1; k < array_length(V.p); k++) cv_line(V.p[k][0] * sc, V.p[k][1] * sc);
		cv_stroke(); }
}

// ---------- Camino de bots, criaturas e invasores ----------
/// Puntos de paso sobre las rutas y las sendas, unidos entre sí
function ruta_grafo(P) {
	var paso = 420 * P.W / global.WORLD_BASE, N = P.nodos, E = P.lados, v, k, i, j;
	for (v = 0; v < array_length(P.vias); v++) { var V = P.vias[v], ant = -1;
		for (k = 0; k + 1 < array_length(V.p); k++) { var A = V.p[k], C = V.p[k + 1], n = max(1, ceil(point_distance(A[0], A[1], C[0], C[1]) / paso));
			for (i = (k == 0 ? 0 : 1); i <= n; i++) { var xx = lerp(A[0], C[0], i / n), yy = lerp(A[1], C[1], i / n), id0 = -1;
				for (j = 0; j < array_length(N); j++) if (point_distance(N[j][0], N[j][1], xx, yy) < 60) { id0 = j; break; }
				if (id0 < 0) { id0 = array_length(N); array_push(N, [xx, yy]); array_push(E, []); }
				if (ant >= 0 && ant != id0) ruta_une(P, ant, id0, V.ruta);
				ant = id0; } } }
	// cruces: los extremos de cada senda se unen a la ruta que tocan
	for (v = P.nr; v < array_length(P.vias); v++) for (k = 0; k < 2; k++) { var q = P.vias[v].p[k], a = ruta_nodo(P, q[0], q[1]);
		for (j = 0; j < array_length(N); j++) if (j != a && point_distance(N[a][0], N[a][1], N[j][0], N[j][1]) < paso * .8) ruta_une(P, a, j, -1); }
}
function ruta_une(P, a, b, r) {
	var L = P.lados[a], d = point_distance(P.nodos[a][0], P.nodos[a][1], P.nodos[b][0], P.nodos[b][1]);
	for (var i = 0; i < array_length(L); i++) if (L[i][0] == b) return;
	array_push(P.lados[a], [b, d, r]); array_push(P.lados[b], [a, d, r]);
}
function ruta_nodo(P, xx, yy) { var N = P.nodos, b = 0, bd = 1000000000; for (var i = 0; i < array_length(N); i++) { var d = point_distance(N[i][0], N[i][1], xx, yy); if (d < bd) { bd = d; b = i; } } return b; }
/// Distancia desde cada punto de paso hasta `fin`, prefiriendo un carril. Se calcula la primera vez que hace falta
function ruta_tabla(P, fin, carril) {
	var key = string(fin) + "_" + string(carril), T = P.tablas[$ key];
	if (T != undefined) return T;
	T = array_create(array_length(P.nodos), 1000000000); T[fin] = 0;
	var Q = [fin];
	for (var h = 0; h < array_length(Q); h++) { var a = Q[h], L = P.lados[a], da = T[a];
		for (var i = 0; i < array_length(L); i++) { var l = L[i], nd = da + l[1] * (l[2] == carril ? .7 : (l[2] >= 0 ? 1.35 : (l[2] == -3 ? 1.8 : 1.15))); if (nd < T[l[0]] - .01) { T[l[0]] = nd; array_push(Q, l[0]); } } }
	P.tablas[$ key] = T;
	return T;
}
/// ¿Puede ir en línea recta un cuerpo de radio r, sin troncos ni charcos en medio?
function ruta_recta(m, x0, y0, x1, y1, r) {
	var d = point_distance(x0, y0, x1, y1), n = ceil(d / 44), dx = x1 - x0, dy = y1 - y0, dd = max(1, dx * dx + dy * dy), HZ = ST.hazards;
	for (var h = 0; h < array_length(HZ); h++) { var z = HZ[h], t = clamp(((z.x - x0) * dx + (z.y - y0) * dy) / dd, 0, 1); if (point_distance(z.x, z.y, x0 + t * dx, y0 + t * dy) < z.r && point_distance(z.x, z.y, x0, y0) > z.r) return false; }
	for (var i = 1; i <= n; i++) { var px = lerp(x0, x1, i / n), py = lerp(y0, y1, i / n), L = esc_cell(m.solid, m.gw, floor(px / ESC_SPAN), floor(py / ESC_SPAN));
		if (L == undefined) continue;
		py += r * FEET_DY;
		for (var k = 0; k < array_length(L); k++) { var f = L[k]; if (sqr((px - f.x) / (f.rx + r * FEET_R + 4)) + sqr((py - f.y) / (f.ry + r * FEET_R * .6 + 4)) < 1) return false; } }
	return true;
}
/// Hacia dónde debe andar `e` para llegar a (gx, gy): recto si puede; si no, por las rutas. Devuelve { x, y }
function ruta_meta(e, gx, gy, r) {
	var P = global.plano, m = global.esc, k = e[$ "_rt"], t = ST.timeElapsed;
	if (k == undefined) { k = { x: gx, y: gy, gx: gx, gy: gy, t: -1, recto: true, carril: -9, ct: 0, cerca: 35 }; e._rt = k; }
	if (P == undefined || m == undefined) { k.x = gx; k.y = gy; return k; }
	if (t < k.t && abs(gx - k.gx) + abs(gy - k.gy) < 200) { if (k.recto) { k.x = gx; k.y = gy; return k; } if (point_distance(e.x, e.y, k.x, k.y) > k.cerca) return k; }
	k.gx = gx; k.gy = gy; k.t = t + .35 + random(.2); k.cerca = 35;
	var d = point_distance(e.x, e.y, gx, gy), dg = d;
	k.recto = d < 110 || (d < 1000 && ruta_recta(m, e.x, e.y, gx, gy, r));
	if (k.recto) { k.x = gx; k.y = gy; return k; }
	// cada salida de una base elige carril, para que las partidas no vayan siempre por el mismo
	if (k.carril == -9 || (t - k.ct > 40 && min(point_distance(e.x, e.y, P.a[0], P.a[1]), point_distance(e.x, e.y, P.e[0], P.e[1])) < 500)) { k.carril = P.carriles[irandom(array_length(P.carriles) - 1)]; k.ct = t; }
	var fin = ruta_nodo(P, gx, gy), T = ruta_tabla(P, fin, k.carril), N = P.nodos, b = -1, bd = 1000000000;
	var aqui = -1;
	for (var i = 0; i < array_length(N); i++) { d = point_distance(e.x, e.y, N[i][0], N[i][1]);
		if (d < 35 && i != fin) { aqui = i; continue; }
		if (d > 1100) continue;
		var s = d * .7 + T[i];   // .7 es lo más barato del grafo: nunca compensa volver atrás
		if (s < bd && ruta_recta(m, e.x, e.y, N[i][0], N[i][1], r)) { bd = s; b = i; } }
	if (aqui >= 0 && bd > T[aqui] + 40) {   // ya está en un punto y desde aquí solo ve los de atrás: sigue el camino hasta el siguiente
		var V0 = P.lados[aqui], c0 = aqui; for (var j0 = 0; j0 < array_length(V0); j0++) if (T[V0[j0][0]] < T[c0]) c0 = V0[j0][0];
		if (c0 != aqui) { k.x = N[c0][0]; k.y = N[c0][1]; k.t = t + 6; return k; }
	}
	if (b < 0) {   // ningún punto a la vista (entra por el borde, entre árboles): busca un claro cercano desde el que sí se vea alguno
		var q = ruta_claro(P, m, e.x, e.y, gx, gy, r, T);
		if (q != undefined) { k.x = q[0]; k.y = q[1]; k.t = t + 6; k.cerca = 30; return k; }
		b = ruta_nodo(P, e.x, e.y);
		if (b != fin && point_distance(e.x, e.y, N[b][0], N[b][1]) < 130) { var V = P.lados[b], c = b; for (var j = 0; j < array_length(V); j++) if (T[V[j][0]] < T[c]) c = V[j][0]; b = c; }
	}
	if (b == fin && (point_distance(e.x, e.y, N[b][0], N[b][1]) < 130 || dg < point_distance(N[b][0], N[b][1], gx, gy))) { k.x = gx; k.y = gy; k.recto = true; }   // último tramo, fuera de las rutas
	else { k.x = N[b][0]; k.y = N[b][1]; }
	return k;
}
/// Rodeo: el mejor sitio al que se llega recto y desde el que se ve un punto de paso o la propia meta. undefined si no hay
function ruta_claro(P, m, x0, y0, gx, gy, r, T) {
	static LEJOS = [140, 280, 480, 760];
	var N = P.nodos, out = undefined, bd = 1000000000, W = P.W, mar = r + 30;
	for (var h = 0; h < 16; h++) { var ca = cos(h * TAU / 16), sa = sin(h * TAU / 16);
		for (var l = 0; l < 4; l++) { var d = LEJOS[l], px = clamp(x0 + ca * d, mar, W - mar), py = clamp(y0 + sa * d, mar, W - mar);
			d = point_distance(x0, y0, px, py);
			if (d < 110) continue;
			if (!ruta_recta(m, x0, y0, px, py, r)) break;
			var dg = point_distance(px, py, gx, gy), s = d + dg * .7;
			if (dg < 1000 && s < bd && ruta_recta(m, px, py, gx, gy, r)) { bd = s; out = [px, py]; }
			for (var i = 0; i < array_length(N); i++) { var dn = point_distance(px, py, N[i][0], N[i][1]); s = d + dn * .7 + T[i];
				if (dn < 1100 && s < bd && ruta_recta(m, px, py, N[i][0], N[i][1], r)) { bd = s; out = [px, py]; } } } }
	return out;
}
/// Ángulo para andar hacia un punto siguiendo las rutas
function ruta_ang(e, gx, gy, r) { var k = ruta_meta(e, gx, gy, r); return arctan2(k.y - e.y, k.x - e.x); }
/// Lo mismo para criaturas e invasores; si empujan un tronco sin avanzar, se apartan un momento como los bots
function ruta_anda(e, gx, gy, r, dt) {
	var a = ruta_ang(e, gx, gy, r), q = { x: cos(a), y: sin(a) };
	bot_desatasca(e, q, dt);
	return arctan2(q.y, q.x);
}
