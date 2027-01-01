/// scr_habitat_dibujo — Dibujo del hábitat (renderLobbyPetri, habitat-art.js y la parte del hábitat de collisions.js).
/// El suelo, la tierra del Árbol, los cultivos, las decoraciones y el Árbol son sprites (Sprites/Habitat); el pasto vive en un
/// lienzo que solo se toca cuando crece. Todo lo que está sobre el suelo se pinta de atrás hacia delante.

global.habg = { stamp: -1, layer: undefined, heap: [], at: [], n: 0, block: [], cells: [], young: 0, grown: 0, t: 0 };
global.hab_tufts = undefined;
global.hab_puffs = [];
global.hab_rz = {};   // raíces ya trazadas, por posición del árbol

function hab_hash(xx, yy) {
	var m = int64(4294967295), h = (int64(xx * 374761393) ^ int64(yy * 668265263)) & m;
	h = ((h ^ (h >> 13)) * int64(1274126177)) & m;
	return real(h ^ (h >> 16)) / 4294967296;
}
function hab_oval(col, xx, yy, rx, ry) { cv_fill_style(col); cv_begin(); cv_ellipse(xx, yy, rx, ry, 0, 0, TAU); cv_fill(); }
function hab_seen(xx, yy, pad) { return abs(xx - ST.habitatCam.x) < view_w() / 2 + pad && abs(yy - ST.habitatCam.y) < view_h() / 2 + pad; }
function hab_theme_idx() { var T = global.HABITAT_THEMES; for (var i = 0; i < array_length(T); i++) if (T[i].id == PF.habitat.theme) return i; return 0; }
function hab_hover(i) { return round(sin(ST.timeElapsed * 2.6 + i * 1.9) * 5) - 4; }

// ---------- piezas ----------
/// Las decoraciones están apoyadas en el suelo: flotar es solo de las células y criaturas
function hab_decor_big(type) { return type == "adn" || type == "molino" || type == "farol" || type == "golgi" || type == "nido" || type == "sauce"; }
function hab_decor_draw(type, xx, yy) {
	var s = asset_get_index("spr_hab_" + type), big = hab_decor_big(type);
	if (s < 0) return;
	hab_oval("rgba(0,6,16,.3)", xx, yy + 14, 38, 9);
	var f = floor((ST.timeElapsed / 1.32 + abs(xx * 7 + yy * 13) * 0.0013) * 12) mod 12;
	if (big) cv_draw_sprite(s, f, round(xx - 64), round(yy - 114), 128, 128); else cv_draw_sprite(s, f, round(xx - 48), round(yy - 90), 96, 112);
}
function decor_icon_draw(item, cx, cy, S) {
	var s = asset_get_index("spr_hab_" + item.id);
	if (s >= 0) { if (hab_decor_big(item.id)) cv_draw_sprite(s, 0, round(cx - S / 2), round(cy - S / 2), S, S); else cv_draw_sprite(s, 0, round(cx - S * 24 / 56), round(cy - S / 2), S * 48 / 56, S); }
	else cv_draw_sprite(pixIconSprite("decor_" + item.id, item.color, item.accent), 0, cx - S / 2, cy - S / 2, S, S);
}
function hab_tree_draw(t) { var px = hab_tree_px(t); cv_draw_sprite(spr_hab_tree, floor(ST.timeElapsed / 0.22) mod 12, round(t.x - 167 * px), round(t.y - 194 * px), 333 * px, 307 * px); }

/// Muro = bloque de tejido celular (células empaquetadas con núcleo)
function wall_cell(xx, yy, rx, ry, a, b, dead) {
	artOval(cv_radial(xx - rx * 0.35, yy - ry * 0.4, 1, xx, yy, max(rx, ry) * 1.1).add(0, dead ? "#b9ccd0" : a).add(1, dead ? "#4b6570" : b), "rgba(7,37,46,.9)", xx, yy, rx, ry, 1.5);
}
function wall_nuc(xx, yy, rad, col, dead) {
	artOval(dead ? "#352a4a" : col, "rgba(22,8,50,.8)", xx, yy, rad, rad * 0.92, 1);
	if (!dead) artOval("rgba(255,255,255,.85)", "transparent", xx - rad * 0.3, yy - rad * 0.35, rad * 0.3, rad * 0.25, 0.1);
}
function hab_wall_art(tt, d) {
	var P = global.WALL_PAL[d.v mod 3], dmg = d.dmg, i, q, dead;
	cv_begin(); cv_round_rect(-19, -26, 38, 15, 7); art_end(cv_linear(0, -26, 0, -11).add(0, P.tA).add(1, P.tB), "rgba(7,37,46,.9)", 1.6);
	var Tp = [[-11.5, -18.5, 5.4, 4.4], [0, -18, 5.6, 4.6], [11.5, -18.5, 5.4, 4.4]];
	for (i = 0; i < 3; i++) { q = Tp[i]; artOval("rgba(255,255,255,.28)", "rgba(8,55,69,.55)", q[0], q[1], q[2], q[3], 1); wall_nuc(q[0] + 0.6, q[1] + 0.6, 2, P.n, dmg == 2 && i == 2); }
	cv_begin(); cv_round_rect(-19, -13, 38, 31, 5); art_end(cv_linear(0, -13, 0, 18).add(0, P.fA).add(1, P.fB), "rgba(7,37,46,.9)", 1.6);
	for (i = 0; i < 3; i++) { dead = dmg >= 1 && i == 2; q = -12 + i * 12; wall_cell(q, -3.5, 6.2, 5.6, P.cA, P.cB, dead); wall_nuc(q + 0.8, -2.7, 2.4, P.n, dead); }
	for (i = 0; i < 4; i++) { dead = dmg >= 2 && i == 1; var bx = clamp(-18 + i * 12, -15.6, 15.6), rw = (i == 0 || i == 3) ? 3.8 : 6.2; wall_cell(bx, 8.5, rw, 5.6, P.cA, P.cB, dead); if (rw > 5) wall_nuc(bx + 0.8, 9.3, 2.4, P.n, dead); }
	if (dmg >= 1) for (i = 0; i < 2; i++) {   // desgarro de la membrana con brillo anaranjado
		cv_line_cap("round"); cv_line_join("round");
		cv_begin(); cv_move(-3, -14); cv_line(2, -7); cv_line(-2, -1); cv_line(4, 6); cv_line(0, 12); cv_line(3, 17);
		cv_stroke_style(i == 0 ? "#080e10" : "#f9924d"); cv_line_width(i == 0 ? 3.6 : 1.2); cv_stroke();
	}
	if (dmg >= 2) { artOval("#120609", "#f9924d", -9, 9, 5.5, 4.6, 1.6); artOval("#7c2612", "#7c2612", -9, 10, 3, 2, 0.5); }
}
function hab_wall_draw(w) {
	var hh = (int64(w.x * 73856093) ^ int64(w.y * 19349663)) & int64(4294967295), v = real(hh >> 3) mod 3, f = w.hp / WALL_HP, dmg = f < 0.3 ? 2 : (f < 0.6 ? 1 : 0);
	if (habAt(PF.habitat.walls, w.x, w.y + 40) == undefined) { fill_r(w.x - 17, w.y + 20, 36, 5, "rgba(0,0,0,.28)"); fill_r(w.x - 14, w.y + 25, 30, 3, "rgba(0,0,0,.14)"); }
	cv_save(); cv_translate(w.x, w.y);
	stampPixel("hwall" + string(v) + string(dmg), 24, 0, 0, hab_wall_art, { v: v, dmg: dmg }, true);
	var gx = ((current_time / 1000 * 14 + (real(hh) mod 97)) mod 44) - 22, ga = max(0, sin((gx + 22) / 44 * pi)) * 0.55;
	if (ga > 0.05) fill_r(round(clamp(gx, -15, 14)), -22, 3, 2, cv_rgba(255, 255, 255, ga));
	cv_restore();
}
/// Cerca de membrana en píxeles (rejilla de 4)
function hab_enclosure_draw(E) {
	var xx = round(E.x), yy = round(E.y), r = E.radius, i, a, px, py, n = max(24, round(TAU * r / 14)), flow = floor(ST.timeElapsed * 6);
	cv_fill_style("rgba(79,193,238,.07)");
	for (var dy = -r; dy < r; dy += 4) { var w = round(sqrt(max(0, r * r - sqr(dy + 2))) / 4) * 4; cv_fill_rect(xx - w, yy + dy, w * 2, 4); }
	for (i = 0; i < n; i++) {
		a = i / n * TAU; px = xx + round(cos(a) * r / 4) * 4; py = yy + round(sin(a) * r / 4) * 4;
		var lit = (((i - flow) mod 8) + 8) mod 8 < 2;
		fill_r(px - 6, py - 6, 12, 12, "#09181d"); fill_r(px - 4, py - 4, 8, 8, lit ? "#bfeeff" : "#2f93cf"); fill_r(px - 4, py - 4, 4, 4, lit ? "#ffffff" : "#8cd9f8");
	}
	for (i = 0; i < 6; i++) {
		a = i * pi / 3; px = xx + round(cos(a) * r / 4) * 4; py = yy + round(sin(a) * r / 4) * 4;
		fill_r(px - 12, py + 8, 24, 4, "rgba(0,6,16,.35)");
		fill_r(px - 8, py - 20, 16, 28, "#09181d"); fill_r(px - 12, py - 16, 24, 20, "#09181d");
		fill_r(px - 8, py - 16, 16, 20, "#2f93cf"); fill_r(px - 4, py - 16, 8, 24, "#2f93cf");
		fill_r(px - 8, py - 16, 8, 12, "#8cd9f8"); fill_r(px - 8, py - 16, 4, 4, "#e1f8ff");
	}
	px_text("CORRAL " + string(hab_wild_in(E)) + "/" + string(CORRAL_MAX), xx, yy - r - 28, "#bfeeff", 8, 2);
}

// ---------- terreno ----------
function hab_ground(ti, x0, y0, w, h) {
	var S = 384;
	for (var gy = floor(y0 / S) * S; gy < y0 + h; gy += S) for (var gx = floor(x0 / S) * S; gx < x0 + w; gx += S) cv_draw_sprite(spr_hab_suelo, ti, gx, gy, S, S);
}
/// Zona del Árbol Madre: tierra fértil fundida con el suelo y matas que ondean
function hab_zone(t, ti) {
	if (!hab_seen(t.x, t.y, 620)) return;
	cv_draw_sprite(spr_hab_tierra, ti, t.x - 600, t.y - 335, 1200, 750);
	if (global.hab_tufts == undefined) {
		var L = [], row = 0;
		for (var gy = -235; gy <= 350; gy += 30) { for (var gx = -520 + (row mod 2) * 22; gx <= 520; gx += 44) {
			var px = gx + (hab_hash(gx, gy) - 0.5) * 22, py = gy + (hab_hash(gy, gx) - 0.5) * 14, u = point_distance(0, 0, px / 535, (py - 40) / 310);
			if (u > 0.93 || hab_hash(gx + 7, gy) < u * 0.45) continue;
			array_push(L, [px, py, (hab_hash(gx, gy + 3) > 0.7 ? 0 : 4) + (u < 0.6 ? 2 : 0)]); } row++; }
		global.hab_tufts = L;
	}
	var T = global.hab_tufts, tm = ST.timeElapsed * 4;
	for (var i = 0; i < array_length(T); i++) { var q = T[i];
		if (!hab_seen(t.x + q[0], t.y + q[1], 40)) continue;
		cv_draw_sprite_part(spr_hab_grass, (q[2] + (sin(tm - (q[0] + q[1]) * 0.025) > 0.55 ? 1 : 0)) * 13, 0, 13, 13, round(t.x + q[0] - 19), round(t.y + q[1] - 33), 39, 39); }
}
/// Filamentos bajo la tierra que unen el Árbol con lo que tiene cerca (máx. 6). El trazado se calcula al cambiar la placa.
function hab_roots_calc(t) {
	var h = PF.habitat, N = [], S = [h.decors, h.crops], L = [];
	for (var s = 0; s < 2; s++) for (var i = 0; i < array_length(S[s]); i++) { var d = dist(S[s][i].x, S[s][i].y, t.x, t.y); if (d > 380 && d < 1000) array_push(N, [d, S[s][i].x, S[s][i].y]); }
	array_sort(N, function(a, b) { return sign(a[0] - b[0]); });
	for (var k = 0; k < min(6, array_length(N)); k++) {
		var dd = N[k][0], ox = N[k][1], oy = N[k][2], ey = oy + 16, nx = -(ey - t.y) / dd, ny = (ox - t.x) / dd, stp = ceil(dd / 6), P = [];
		for (var q = 0; q <= stp; q++) {
			if (hab_hash(q, round(ox)) < 0.22) continue;
			var u = q / stp, w = sin(u * pi) * (sin(u * 9 + ox) * 18 + sin(u * 23 + oy) * 7);
			array_push(P, [round((t.x + (ox - t.x) * u + nx * w) / 3) * 3, round((t.y + (ey - t.y) * u + ny * w) / 3) * 3, u]);
		}
		array_push(L, { ox: ox, h: hab_hash(round(ox), round(oy)), p: P });
	}
	return L;
}
function hab_roots(t) {
	var key = string(t.x) + "," + string(t.y), C = global.hab_rz[$ key], tm = ST.timeElapsed, x0 = ST.habitatCam.x - view_w() / 2 - 12, y0 = ST.habitatCam.y - view_h() / 2 - 12, x1 = x0 + view_w() + 24, y1 = y0 + view_h() + 24;
	if (C == undefined || C.rev != global.hab.rev) { C = { rev: global.hab.rev, l: hab_roots_calc(t) }; global.hab_rz[$ key] = C; }
	var c1 = make_color_rgb(70, 200, 140), c2 = make_color_rgb(105, 240, 165);
	for (var k = 0; k < array_length(C.l); k++) {
		var R = C.l[k], P = R.p, br = 0.8 + 0.2 * sin(tm * 1.4 + R.ox), pu = (tm * 0.12 + R.h) mod 1;
		for (var q = array_length(P) - 1; q >= 0; q--) { var e = P[q], px = e[0], py = e[1];
			if (px < x0 || px > x1 || py < y0 || py > y1) continue;
			draw_sprite_part_ext(spr_esc_ruido, 0, 1002, 1002, 1, 1, px - 3, py - 3, 9, 9, c1, 0.07 * br);
			draw_sprite_part_ext(spr_esc_ruido, 0, 1002, 1002, 1, 1, px, py, 3, 3, c2, 0.24 * br + 0.4 * max(0, 1 - abs(e[2] - pu) * 14)); }
	}
}
/// ¿Detrás de la copa de algún árbol adulto? (ahí no hay sombra en el suelo)
function hab_behind_adult(u) { var T = PF.habitat.trees; for (var i = 0; i < array_length(T); i++) { var t = T[i]; if (t.growth >= 100 && u.y < t.y - 10 && u.y > t.y - 550 && abs(u.x - t.x) < 400) return true; } return false; }

// ---------- pasto: se propaga de casilla en casilla ----------
/// La cola de casillas ordenada por hora ES el estado: cada fotograma se sacan solo las que ya tocaban, así no hay tirones.
function hab_grass_push(G, k, t, c) {
	if (t >= G.at[k]) return;
	G.at[@ k] = t;
	var H = G.heap, i = array_length(H); array_push(H, [t, k, c]);
	while (i > 0) { var p = (i - 1) div 2; if (H[p][0] <= t) break; H[@ i] = H[p]; i = p; }
	H[@ i] = [t, k, c];
}
function hab_grass_pop(G) {
	var H = G.heap, top = H[0], last = array_pop(H), n = array_length(H), i = 0;
	if (n == 0) return top;
	while (true) { var k = i * 2 + 1; if (k >= n) break; if (k + 1 < n && H[k + 1][0] < H[k][0]) k++; if (H[k][0] >= last[0]) break; H[@ i] = H[k]; i = k; }
	H[@ i] = last;
	return top;
}
function hab_grass_block(G, R, list, rx, ry, dy) {
	for (var q = 0; q < array_length(list); q++) { var o = list[q], bx = o.x, by = o.y + dy, ax = rx > 0 ? rx : o.radius, ay = ry > 0 ? ry : o.radius, n = G.n;
		for (var j = max(0, ceil((by - ay + R) / GRASS_CELL)); j <= min(n - 1, floor((by + ay + R) / GRASS_CELL)); j++) for (var i = max(0, ceil((bx - ax + R) / GRASS_CELL)); i <= min(n - 1, floor((bx + ax + R) / GRASS_CELL)); i++)
			if (sqr((-R + i * GRASS_CELL - bx) / ax) + sqr((-R + j * GRASS_CELL - by) / ay) < 1) G.block[@ j * n + i] = true; }
}
function hab_grass_draw(R) {
	var G = global.habg, h = PF.habitat, S = h.grass.seeds, i, ns = array_length(S);
	if (ns == 0) { G.stamp = -1; return; }
	// firma de lo que ocupa terreno: al sembrar, quitar, colocar algo o ampliar la zona se vuelve a calcular
	var ad = [], sg = R * 31 + global.hab.rev * 7919;
	for (i = 0; i < array_length(h.trees); i++) if (h.trees[i].growth >= 100) { array_push(ad, h.trees[i]); sg += h.trees[i].x * 3 + h.trees[i].y * 5 + 11; }
	for (i = 0; i < ns; i++) sg += (S[i].x * 17 + S[i].y * 29 + S[i].c * 101 + (S[i].t mod 100003)) * (i + 1);
	if (sg != G.stamp) {
		var n = floor(R * 2 / GRASS_CELL) + 1;
		G.stamp = sg; G.n = n; G.heap = []; G.at = array_create(n * n, 9000000000000); G.block = array_create(n * n, false); G.cells = []; G.young = 0; G.grown = 0;
		hab_grass_block(G, R, ad, 600, 370, 40); hab_grass_block(G, R, h.decors, 48, 48, 0); hab_grass_block(G, R, h.crops, 40, 40, 9); hab_grass_block(G, R, h.soil, 40, 40, 9); hab_grass_block(G, R, h.water, 40, 40, 9);
		hab_grass_block(G, R, h.walls, 30, 30, 0); hab_grass_block(G, R, h.enclosures, 0, 0, 0);
		var sz = ceil(R);
		if (G.layer != undefined && G.layer.w != sz) { if (surface_exists(G.layer.surf)) surface_free(G.layer.surf); G.layer = undefined; }
		if (G.layer == undefined) G.layer = cv_canvas(sz, sz);
		G.next = cv_canvas(sz, sz); G.lista = false;
		for (i = 0; i < ns; i++) { var gi = round((S[i].x + R) / GRASS_CELL), gj = round((S[i].y + R) / GRASS_CELL); if (hab_grass_free(G, R, gi, gj)) hab_grass_push(G, gj * n + gi, S[i].t, S[i].c); }
	}
	var now_t = hab_clock(), t0 = get_timer(), lim = G.lista ? 1500 : 5000, nn = G.n, C = G.lista ? G.layer : G.next;
	if (!cv_canvas_ok(C)) { G.young = 0; G.grown = 0; }   // se perdió el lienzo (pantalla completa, minimizar): se repinta
	while (array_length(G.heap) > 0 && G.heap[0][0] <= now_t && get_timer() - t0 < lim) {
		var e = hab_grass_pop(G), k = e[1];
		if (e[0] > G.at[k]) continue;
		var ci = k mod nn, cj = k div nn, cx = -R + ci * GRASS_CELL, cy = -R + cj * GRASS_CELL;
		array_push(G.cells, [cx + ((cx * 7 + cy * 3) mod 9) - 4, cy + ((cx + cy * 5) mod 7) - 3, e[0], e[2]]);
		if (hab_grass_free(G, R, ci + 1, cj)) hab_grass_push(G, k + 1, e[0] + GRASS_STEP * (0.3 + 1.4 * hab_hash(ci * 31 + 1, cj * 17)), e[2]);
		if (hab_grass_free(G, R, ci - 1, cj)) hab_grass_push(G, k - 1, e[0] + GRASS_STEP * (0.3 + 1.4 * hab_hash(ci * 31 - 1, cj * 17)), e[2]);
		if (hab_grass_free(G, R, ci, cj + 1)) hab_grass_push(G, k + nn, e[0] + GRASS_STEP * (0.3 + 1.4 * hab_hash(ci * 31, cj * 17 + 1)), e[2]);
		if (hab_grass_free(G, R, ci, cj - 1)) hab_grass_push(G, k - nn, e[0] + GRASS_STEP * (0.3 + 1.4 * hab_hash(ci * 31, cj * 17 - 1)), e[2]);
	}
	var L = G.cells, m = array_length(L);
	if (G.young < m || (G.grown < G.young && L[G.grown][2] + GRASS_MATURE <= now_t)) {
		cv_target_push(C, false);
		t0 = get_timer();
		while (G.young < m && get_timer() - t0 < lim) hab_grass_put(L[G.young++], R, 0);
		while (G.grown < G.young && L[G.grown][2] + GRASS_MATURE <= now_t && get_timer() - t0 < lim) hab_grass_put(L[G.grown++], R, 2);
		cv_target_pop();
	}
	if (!G.lista && !(array_length(G.heap) > 0 && G.heap[0][0] <= now_t) && G.young >= m && !(G.grown < G.young && L[G.grown][2] + GRASS_MATURE <= now_t)) {
		if (surface_exists(G.layer.surf)) surface_free(G.layer.surf);
		G.layer = G.next; G.next = undefined; G.lista = true;   // lo ya crecido aparece de golpe, sin parpadeo
	}
	cv_alpha(0.5); cv_draw_canvas(G.layer, -R, -R, R * 2, R * 2); cv_alpha(1);   // suelo: nunca compite con las células
}
function hab_grass_free(G, R, i, j) {
	if (i < 0 || j < 0 || i >= G.n || j >= G.n || G.block[j * G.n + i]) return false;
	return habDist(-R + i * GRASS_CELL, -R + j * GRASS_CELL) < R - 14;
}
function hab_grass_put(c, R, big) {
	draw_sprite_part(spr_hab_grass, 0, (c[3] * 4 + big + (abs(c[0]) mod 2)) * 13, 0, 13, 13, round((c[0] + R) / 2 - 6), round((c[1] + R) / 2 - 11));
}

// ---------- partículas y profundidad ----------
function hab_wrap(v, n) { return ((v mod n) + n) mod n; }
function hab_wake(M) {
	var tm = ST.timeElapsed, P = global.hab_puffs, i;
	for (i = 0; i < array_length(M); i++) { var u = M[i], l = u[$ "_wk"];
		if (l == undefined) { u._wk = [u.x, u.y, tm]; continue; }
		if (tm - l[2] < 0.07) continue;
		var d = dist(u.x, u.y, l[0], l[1]), r = u[$ "radius"] ?? u.size;
		if (d > 4 && d < 90 && array_length(P) < 160) array_push(P, [u.x - (u.x - l[0]) / d * r + (random(1) - 0.5) * r, u.y - (u.y - l[1]) / d * r + (random(1) - 0.5) * r, tm]);
		l[@ 0] = u.x; l[@ 1] = u.y; l[@ 2] = tm; }
	for (i = array_length(P) - 1; i >= 0; i--) { var k = (tm - P[i][2]) / 0.7;
		if (k >= 1 || k < 0) { array_delete(P, i, 1); continue; }
		var s = k < 0.5 ? 6 : 3; fill_r(round(P[i][0]), round(P[i][1] - k * 14), s, s, cv_rgba(190, 245, 255, 0.7 * (1 - k))); }
}
function hab_air(x0, y0, w, h, th) {
	var tm = ST.timeElapsed, i, s;
	var c = css_col(mixHex(th.rim, "#ffffff", 0.45)), cr = color_get_red(c[0]), cg = color_get_green(c[0]), cb = color_get_blue(c[0]);
	for (i = 0; i < 46; i++) {
		s = (i mod 4) != 0 ? 3 : 6;
		fill_r(x0 + hab_wrap(hab_hash(i, 1) * 2000 + tm * (hab_hash(i, 2) - 0.5) * 22 - x0 * 1.1, w), y0 + hab_wrap(hab_hash(i, 3) * 2000 - tm * (8 + hab_hash(i, 4) * 14) - y0 * 1.1, h), s, s, cv_rgba(cr, cg, cb, 0.2 + 0.25 * abs(sin(tm * 1.3 + i))));
	}
	for (i = 0; i < 26; i++) {   // burbujas en otro plano: se mueven más que el suelo al caminar
		var od = i mod 2, par = od ? 1.35 : 1.7, r = 4 + hab_hash(i, 5) * (od ? 7 : 12);
		var bx = x0 - 40 + hab_wrap(hab_hash(i, 6) * 3000 - x0 * par + sin(tm * 0.8 + i) * 14, w + 80), by = y0 - 40 + hab_wrap(hab_hash(i, 7) * 3000 - y0 * par - tm * (14 + hab_hash(i, 8) * 20), h + 80);
		ring_stroke(bx, by, r, od ? "rgba(170,235,255,.28)" : "rgba(170,235,255,.17)", 3);
		fill_r(bx - r * 0.5, by - r * 0.55, 3, 3, "rgba(235,252,255,.45)");
	}
}
function hab_spores(t) {
	for (var i = 0; i < 9; i++) {
		var p = (ST.timeElapsed * 0.22 + i / 9) mod 1, xx = round((t.x + sin(i * 2.4) * 320 + sin(p * 9 + i) * 10) / 3) * 3, yy = round((t.y - 390 - p * 170 + (i mod 3) * 65) / 3) * 3;
		cv_fill_style(cv_rgba(190, 245, 255, min(1, p * 5) * (1 - p)));
		cv_fill_rect(xx, yy - 3, 3, 3); cv_fill_rect(xx - 3, yy, 3, 3); cv_fill_rect(xx + 3, yy, 3, 3); cv_fill_rect(xx, yy + 3, 3, 3);
	}
}
/// Luz alrededor de tu célula; lo lejano se hunde en la penumbra
function hab_vision(u, x0, y0, w, h) {
	shader_set(sh_hab_luz);
	shader_set_uniform_f(shader_get_uniform(sh_hab_luz, "u_l"), u.x, u.y, min(w, h) * 0.24, max(w, h) * 0.68);
	draw_sprite_part_ext(spr_esc_ruido, 0, 1002, 1002, 1, 1, x0 - 4, y0 - 4, w + 8, h + 8, c_white, 1);
	shader_reset();
}
/// Exterior oscuro y orilla que se apaga
function hab_border(R, top, rim) {
	var c = make_color_rgb(7, 5, 16), D = 150;
	for (var k = 0; k < 4; k++) {
		cv_save(); cv_rotate(k * pi / 2);
		draw_primitive_begin(pr_trianglestrip);
		draw_vertex_color(-R, -R, c, 0.95); draw_vertex_color(R, -R, c, 0.95); draw_vertex_color(-R, -R + D, c, 0); draw_vertex_color(R, -R + D, c, 0);
		draw_primitive_end();
		fill_r(-R - top, -R - top, R * 2 + top * 2, top + 24, "#070510");
		cv_restore();
	}
	cv_alpha(0.35); cv_stroke_style(rim); cv_line_width(6); cv_stroke_rect(-R + 24, -R + 24, R * 2 - 48, R * 2 - 48); cv_alpha(1);
}

// ---------- criaturas ----------
/// Profundidad de una criatura: dónde toca el suelo; tras la copa de un árbol queda siempre detrás de él
function hab_depth(e, r, hab) {
	var hp = hopOf(e, hab), yy = e.y + r * 0.45, T = PF.habitat.trees;
	if (hp.z > 1) yy = max(yy, hp.baseY + 1);
	for (var i = 0; i < array_length(T); i++) { var t = T[i], k = hab_tree_px(t) / 3, ty = t.y - 6 * k;
		if (e.y < ty && e.y > t.y - 620 * k && abs(e.x - t.x) < 480 * k) yy = min(yy, ty - 0.5); }
	return yy;
}
function hab_hop_begin(e, foot, hab) { var hp = hopOf(e, hab); cv_save(); cv_translate(e.x, foot - hp.z); cv_scale(hp.sx, hp.sy); cv_translate(-e.x, -foot); }
function hab_pet_draw(f, i) {
	if (f[$ "_nido"] == true) hab_oval("rgba(0,4,12,.42)", f.x, f.y + f.size * .9, f.size * 1.1, f.size * .32);   // su sombra sobre el corral
	hab_pet_cuerpo(f, i + 1);
	if (f[$ "_nido"] == true) return;   // apareándose no lleva rótulo: se encimaban
	var rl = global.PET_ROLES[$ f.role] ?? global.PET_ROLES.defender, stg = petStage(f.level, f.maxLevel).name, lv = " Nv." + string(f.level) + "/" + string(f.maxLevel);
	px_text(f.untamed ? "SALVAJE · " + stg + lv + " · INTENTOS " + string(f.tameAttemptsLeft) + "/5" : "[" + rl.tag + "] " + stg + lv, round(f.x), round(f.y - f.size - 12), f.untamed ? "#ff576d" : rl.color, 7, 1);
	if (f.hp < f.maxHp || f.untamed) {
		var bx = round(f.x - 16), by = round(f.y - f.size - 7);
		fill_r(bx - 1, by - 1, 34, 5, "#080e10"); fill_r(bx, by, round(32 * clamp(f.hp / f.maxHp, 0, 1)), 3, f.untamed ? "#ff576d" : "#4ddb8f");
	}
}
function hab_food_draw(f) {
	var bob = sin(ST.timeElapsed * 5 + f.phase) * 2, m = sget(f, "meat", false);
	fill_r(round(f.x - 6), round(f.y - 6 + bob), 12, 12, "#080e10"); fill_r(round(f.x - 4), round(f.y - 4 + bob), 8, 8, m ? "#ff576d" : "#4ddb8f"); fill_r(round(f.x - 2), round(f.y - 2 + bob), 3, 3, m ? "#fdced3" : "#bbf7db");
}
function hab_item(q) {
	var o = q.o;
	switch (q.k) {
		case 0: hab_decor_draw(o.type, o.x, o.y); break;
		case 1: hab_enclosure_draw(o); break;
		case 2: hab_crop_draw(o); break;
		case 3: hab_wall_draw(o); break;
		case 4: hab_food_draw(o); break;
		case 5: hab_pet_draw(o, q.i); break;
		case 6: hab_hop_begin(o, o.y + o.size, 2); hab_parasite_draw(o); cv_restore(); break;
		case 7: hab_bolt_draw(o); break;
		case 10: nido_dibujar(o); break;
		case 8: hab_hop_begin(o, o.y + o.radius, 1); drawPolishedPixelCell(o.x, o.y + hab_hover(0), o.radius, ST.custom, o.angle, ST.timeElapsed, { anim: o.anim }); cv_restore(); break;
		case 9: hab_tree_front(o, q.i); break;
	}
}
/// La copa y el tronco se vuelven a pintar por delante de lo que tienen detrás; sobre las criaturas, translúcidos
function hab_tree_front(t, items) {
	var px = hab_tree_px(t), k = px / 3, ty = t.y - 6 * k, any = false, U = [], i;
	for (i = 0; i < array_length(items); i++) { var q = items[i];
		if (q.k == 9 || q.y >= ty) continue;
		var alive = q.k == 5 || q.k == 6 || q.k == 8, yy = alive ? q.o.y : q.y;
		if (yy >= ty || yy <= t.y - 620 * k || abs(q.o.x - t.x) >= 480 * k) continue;
		any = true;
		if (alive && array_length(U) < 36) array_push(U, q.o.x, q.o.y, (q.o[$ "radius"] ?? q.o.size) * 1.35);
	}
	if (!any) return;
	while (array_length(U) < 36) array_push(U, 0, 0, 0);
	shader_set(sh_hab_copa);
	shader_set_uniform_f_array(shader_get_uniform(sh_hab_copa, "u_c"), U);
	var f = floor(ST.timeElapsed / 0.22) mod 12, bx = round(t.x - 167 * px), by = round(t.y - 194 * px), al = global.cv.alpha;
	draw_sprite_part_ext(spr_hab_tree, f, 0, 0, 333, 159, bx, by, px, px, c_white, al);
	draw_sprite_part_ext(spr_hab_tree, f, 134, 159, 66, 43, bx + 134 * px, by + 159 * px, px, px, c_white, al);
	shader_reset();
}

// ---------- escena ----------
function hab_scene(vw, vh) {
	var h = PF.habitat, R = global.HABITAT_RADIUS, cam = ST.habitatCam, P = ST.habitatPlayer, ti = hab_theme_idx(), th = global.HABITAT_THEMES[ti], i, o;
	var vx = cam.x - vw / 2, vy = cam.y - vh / 2, T = [];
	array_copy(T, 0, h.trees, 0, array_length(h.trees));
	array_sort(T, function(a, b) { return sign(a.y - b.y); });
	perf("");
	fill_r(0, 0, vw, vh, th.bg);
	var sk = global.habfx.shake;
	cv_save(); cv_translate(round(vw / 2 - cam.x + (random(1) - .5) * sk), round(vh / 2 - cam.y + (random(1) - .5) * sk));
	hab_ground(ti, vx - 4, vy - 4, vw + 8, vh + 8);
	for (i = 0; i < array_length(T); i++) if (T[i].growth >= 100) hab_zone(T[i], ti);
	parcelas_dibujar(ti, th, vx, vy, vw, vh);
	perf("h:suelo");
	hab_grass_draw(R);
	perf("h:pasto");
	for (i = 0; i < array_length(T); i++) if (T[i].growth >= 100) hab_roots(T[i]);
	// los cultivos son bajos: van en la capa del suelo y nunca tapan a la célula; los que quedan tras un árbol, debajo de él
	var S1 = [], S2 = [];
	for (i = 0; i < array_length(h.crops); i++) { o = h.crops[i]; if (hab_seen(o.x, o.y, 100)) array_push(hab_behind_adult(o) ? S1 : S2, o); }
	var porY = function(a, b) { return sign(a.y - b.y); };
	array_sort(S1, porY); array_sort(S2, porY);
	for (i = 0; i < array_length(S1); i++) hab_crop_draw(S1[i]);
	for (i = 0; i < array_length(T); i++) if (hab_seen(T[i].x, T[i].y - 60, 640)) hab_tree_draw(T[i]);
	for (i = 0; i < array_length(S2); i++) hab_crop_draw(S2[i]);
	brotes_dibujar();
	for (i = 0; i < array_length(ST.habitatBubbles); i++) { o = ST.habitatBubbles[i];
		cv_alpha(clamp(o.life / o.maxLife, 0, 1) * 0.65); cv_stroke_style("#bce7fb"); cv_line_width(2); cv_stroke_rect(round(o.x - o.size / 2), round(o.y - o.size / 2), o.size, o.size); }
	cv_alpha(1);
	perf("h:raices y árbol");
	var F = ST.habitatFauna, A = ST.habitatParasites, M = [P], Q = [];
	for (i = 0; i < array_length(F); i++) array_push(M, F[i]);
	for (i = 0; i < array_length(A); i++) array_push(M, A[i]);
	habfx_manchas();
	for (i = 0; i < array_length(M); i++) { o = M[i]; if (!hab_behind_adult(o) && !(o != P && o[$ "untamed"] != undefined && parc_tipo(o.x, o.y + o.size * .35) > 1)) { var sr = o[$ "radius"] ?? o.size; hab_oval("rgba(0,4,12,.42)", o.x, o.y + sr * 1.55, sr * 0.8, sr * 0.26); } }
	hab_wake(M);
	for (i = 0; i < array_length(h.decors); i++) { o = h.decors[i]; if (hab_seen(o.x, o.y, 140)) { var dh = global.DECOR_HEIGHT[$ o.type]; array_push(Q, { k: 0, o: o, y: o.y + 7, half: 34, tall: is_array(dh) ? dh[0] : 85 }); } }
	if (h[$ "nido"] != undefined && hab_seen(h.nido.x, h.nido.y, 300)) array_push(Q, { k: 10, o: h.nido, y: h.nido.y - 200, half: 0, tall: 0 });
	for (i = 0; i < array_length(h.enclosures); i++) { o = h.enclosures[i]; if (hab_seen(o.x, o.y, o.radius + 50)) array_push(Q, { k: 1, o: o, y: o.y - 20, half: 0, tall: 0 }); }
	for (i = 0; i < array_length(h.walls); i++) { o = h.walls[i]; if (hab_seen(o.x, o.y, 50)) array_push(Q, { k: 3, o: o, y: o.y + 7, half: 19, tall: 34 }); }
	for (i = 0; i < array_length(ST.habitatFood); i++) { o = ST.habitatFood[i]; if (hab_seen(o.x, o.y, 20)) array_push(Q, { k: 4, o: o, y: o.y + 6, half: 0, tall: 0 }); }
	for (i = 0; i < array_length(F); i++) { o = F[i]; var dz = hab_depth(o, o.size, 1); if (hab_seen(o.x, o.y, 200)) array_push(Q, { k: 5, o: o, i: i, y: dz, half: 0, tall: 0 }); }
	for (i = 0; i < array_length(A); i++) { o = A[i]; var dp = hab_depth(o, o.size, 2); if (hab_seen(o.x, o.y, 120)) array_push(Q, { k: 6, o: o, y: dp, half: 0, tall: 0 }); }
	for (i = 0; i < array_length(ST.habitatBolts); i++) { o = ST.habitatBolts[i]; array_push(Q, { k: 7, o: o, y: o.y + 12, half: 0, tall: 0 }); }
	array_push(Q, { k: 8, o: P, y: hab_depth(P, P.radius, 1), half: 0, tall: 0 });
	for (i = 0; i < array_length(T); i++) if (hab_seen(T[i].x, T[i].y - 60, 640)) array_push(Q, { k: 9, o: T[i], i: Q, y: T[i].y - 6 * hab_tree_px(T[i]) / 3, half: 0, tall: 0 });
	array_sort(Q, function(a, b) { return sign(a.y - b.y); });
	perf("h:sombras y orden");
	var py = P.y + P.radius * 0.45;
	for (i = 0; i < array_length(Q); i++) { var q = Q[i];
		// lo que tapa a tu célula queda delante, apenas translúcido para no perderla
		var cov = q.half > 0 && q.y > py && abs(P.x - q.o.x) < q.half + P.radius && P.y + P.radius > q.y - q.tall;
		if (cov) cv_alpha(0.82);
		hab_item(q);
		cv_alpha(1); perf("h:pieza " + string(q.k)); }
	for (i = 0; i < array_length(T); i++) if (T[i].growth >= 100 && hab_seen(T[i].x, T[i].y - 300, 420)) hab_spores(T[i]);
	hab_air(vx, vy, vw, vh, th);
	habfx_dibujar(); hab_life_draw(vw, vh);
	perf("h:aire");
	hab_vision(P, vx, vy, vw, vh);
	hab_border(R, MARGEN_HUD + 60, th.rim);
	for (i = 0; i < array_length(ST.habitatHearts); i++) { o = ST.habitatHearts[i]; cv_alpha(clamp(o.life / o.maxLife, 0, 1)); px_text(o.text, round(o.x), round(o.y), o.color, 9, 1); }
	cv_alpha(1);
	perf("h:borde y textos");
	// fantasma de colocación
	var tool = ST.habitatTool;
	if (tool != "interact" && tool != "grass") {
		var wx = hab_wx(ST.mouse.x), wy = hab_wy(ST.mouse.y), gr = tool == "place_nest" ? NIDO_R : (tool == "place_enclosure" ? global.HABITAT_ENCLOSURE_DEF.radius : 24);
		cv_stroke_style((tool != "erase" && habDist(wx, wy) <= R - gr - 12) ? "#4ddb8f" : "#ff576d"); cv_line_width(3); cv_line_dash([8, 6]);
		cv_begin(); if (tool == "place_enclosure" || tool == "place_nest") cv_arc(wx, wy, gr, 0, TAU); else cv_rect(habSnap(wx) - 20, habSnap(wy) - 20, 40, 40);
		cv_stroke(); cv_line_dash([]);
	}
	cv_restore();
}
