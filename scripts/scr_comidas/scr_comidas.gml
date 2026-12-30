/// scr_comidas — Las 32 comidas del hábitat: despensa, iconos, plantas con sus tres etapas, semillas que corren a enterrarse y huevos.
/// Cada lámina (Sprites/Habitat/Comidas) tiene un fotograma por comida, en el orden de HABITAT_CROPS_CATALOG.

global.hab_brotes = [];      // semillas que van de camino a su casilla (solo animación: el cultivo ya está sembrado)
global.hab_brote = { t: -9, lado: 1 };

function comida_idx(k) {
	static M = undefined;
	if (M == undefined) { M = {}; for (var i = 0; i < array_length(global.HABITAT_CROPS_CATALOG); i++) M[$ global.HABITAT_CROPS_CATALOG[i].id] = i; }
	return M[$ k] ?? 0;
}
function com_parte(spr, fr, sx, sy, w, h, dx, dy, k = 1) { draw_sprite_part_ext(spr, fr, sx, sy, w, h, dx, dy, k, k, c_white, global.cv.alpha); }
function comida_icono(k, cx, cy, S) { cv_draw_sprite(spr_com_icono, comida_idx(k), round(cx - S / 2), round(cy - S / 2), S, S); }
function comida_nombre(k) { return global.FOOD_SHORT[$ k] ?? "COMIDA"; }
function comida_de(p) { return global.FOOD_OF[$ p.type] ?? "glucose"; }      // comida favorita de la especie
function comida_racion(p) { return global.FOOD_UNITS[$ p.type] ?? 1; }

// ---------- despensa ----------
function despensa() { var h = PF.habitat; if (!is_struct(h[$ "despensa"])) h.despensa = { glucose: 1, protein: 1, solar: 1 }; return h.despensa; }
function despensa_hay(k) { return despensa()[$ k] ?? 0; }
function despensa_guarda(k, n = 1) { var d = despensa(); d[$ k] = min(99, (d[$ k] ?? 0) + n); }
function despensa_paga(k, n) {
	var d = despensa();
	if ((d[$ k] ?? 0) >= n) { d[$ k] -= n; saveProfile(); return true; }
	pushToast("Te falta comida: " + string(n) + " de " + comida_nombre(k) + ". Cosecha ese cultivo."); sfx_play("lose");
	return false;
}

// ---------- plantas ----------
function hab_crop_draw(c) {
	if (array_length(global.hab_brotes) > 0 && brote_de(c) != undefined) return;   // se pinta encima mientras corre a su sitio
	var i = comida_idx(c.type), pct = c.growth / 100, t = floor(ST.timeElapsed / .22 + abs(c.x) * .05), xx = round(c.x), yy = round(c.y);
	var fr = t mod 17 == 0 ? 3 : ((t mod 6 == 3 || t mod 6 == 4) ? 2 : 0), espera = (c[$ "brotada"] ?? false) && pct < 1;   // respira, parpadea, y tras dar fruto espera agachada
	hab_oval("rgba(0,6,16,.3)", xx, yy + 10, pct >= 1 ? 17 : 14, 3);
	if (espera || pct >= .5) com_parte(spr_com_evo, i, fr * 40, espera ? (pct < .5 ? 96 : 144) : (pct >= 1 ? 48 : 0), 40, 48, xx - 20, yy - 37);
	else com_parte(spr_com_planta, i, (t mod 12) * 40, 0, 40, 40, xx - 20, yy - 29);
}

// ---------- semillas vivas: caen, miran, corren hasta su casilla, saltan y se entierran ----------
#macro BR_CAE .32
#macro BR_APLASTA .14
#macro BR_MIRA .42
#macro BR_SALTA .28
#macro BR_ENTIERRA .42
#macro BR_VEL 170
function brote_de(c) { var B = global.hab_brotes; for (var i = 0; i < array_length(B); i++) if (B[i].c == c) return B[i]; return undefined; }
function brote_sembrar(c) {
	var G = global.hab_brote, ahora = ST.timeElapsed, h = PF.habitat, i, j;
	G.lado = -G.lado;
	var t0 = max(ahora, G.t + .09); G.t = t0 > ahora + 1.2 ? ahora : t0;   // al arrastrar salen en fila, no todas a la vez
	if (array_length(global.hab_brotes) > 40) return;
	var sx = c.x + G.lado * (84 + random(40)), sy = c.y + 36 + random(34), mx = sx + (c.x - sx) * .78, my = sy + (c.y + 16 - sy) * .78, largo = point_distance(sx, sy, mx, my), N = 24, T = [], Q = [];
	for (i = 0; i <= N; i++) { var xx = sx + (mx - sx) * i / N, yy = sy + (my - sy) * i / N, k = parc_tipo(xx, yy - 9) > 1 ? 1 : 0;
		for (j = 0; j < array_length(h.walls) && k < 2; j++) if (point_distance(h.walls[j].x, h.walls[j].y + 7, xx, yy) < 24) k = 2;
		for (j = 0; j < array_length(h.decors) && k < 2; j++) if (point_distance(h.decors[j].x, h.decors[j].y + 7, xx, yy) < 34) k = 2;
		T[i] = k; }
	for (i = 0; i < N; i++) { var kk = (T[i] == 2 || T[i + 1] == 2) ? 2 : ((T[i] == 1 && T[i + 1] == 1) ? 1 : 0), n = array_length(Q);
		if (n > 0 && Q[n - 1][2] == kk) Q[n - 1][1] = (i + 1) / N; else array_push(Q, [i / N, (i + 1) / N, kk, 0]); }
	var corre = 0;
	for (i = 0; i < array_length(Q); i++) { Q[i][3] = max(Q[i][2] == 2 ? .34 : .02, (Q[i][1] - Q[i][0]) * largo / (Q[i][2] == 1 ? BR_VEL * .5 : BR_VEL)); corre += Q[i][3]; }
	array_push(global.hab_brotes, { c: c, t0: t0, sx: sx, sy: sy, corre: corre, q: Q, fin: BR_CAE + BR_APLASTA + BR_MIRA + corre + BR_SALTA + BR_ENTIERRA });
}
function brote_pose(i, f, xx, yy, espejo = false, corte = 0) {
	var alto = 38 - corte; if (alto <= 0) return;
	draw_sprite_part_ext(spr_com_bicho, i, f * 40, 0, 40, alto, round(xx) + (espejo ? 20 : -20), round(yy) - 38 + corte, espejo ? -1 : 1, 1, c_white, global.cv.alpha);
}
function brote_terrones(xx, yy, p, n) {
	for (var i = 0; i < n; i++) { var a = pi * (1.08 + .84 * i / (n - 1)), r = 8 + 20 * p, s = p < .6 ? 4 : 3;
		fill_r(round(xx + cos(a) * r), round(yy + sin(a) * r * .8 + 22 * p * p), s, s, (i mod 2) ? "#8a6444" : "#5a3c2a"); }
}
function brote_sombra(xx, yy, rx) { hab_oval("rgba(0,6,16,.3)", xx, yy, rx, rx * .28); }
function brotes_dibujar() {
	var B = global.hab_brotes, ahora = ST.timeElapsed;
	for (var i = array_length(B) - 1; i >= 0; i--) { var v = B[i];
		if (ahora - v.t0 >= v.fin || ahora < v.t0 - 2 || array_get_index(PF.habitat.crops, v.c) < 0) { array_delete(B, i, 1); continue; }
		if (hab_seen(v.c.x, v.c.y, 160)) brote_uno(v, ahora - v.t0); }
}
function brote_uno(v, t) {
	if (t < 0) return;
	var i = comida_idx(v.c.type), tx = v.c.x, ty = v.c.y + 10, izq = tx < v.sx, p, w, j;
	if (t < BR_CAE) { p = t / BR_CAE; brote_sombra(v.sx, v.sy, 5 + 8 * p); brote_pose(i, 3, v.sx, v.sy - 90 * (1 - p * p)); return; }
	t -= BR_CAE;
	if (t < BR_APLASTA) { brote_sombra(v.sx, v.sy, 15); brote_pose(i, 2, v.sx, v.sy); brote_terrones(v.sx, v.sy, t / BR_APLASTA, 6); return; }
	t -= BR_APLASTA;
	if (t < BR_MIRA) { brote_sombra(v.sx, v.sy, 13); brote_pose(i, t < BR_MIRA * .4 ? 0 : (t < BR_MIRA * .7 ? 8 : 9), v.sx, v.sy); return; }
	t -= BR_MIRA;
	var mx = v.sx + (tx - v.sx) * .78, my = v.sy + (ty - v.sy) * .78;   // corre el 78% del camino y salta el resto
	if (t < v.corre) {
		var n = 0, q = v.q[0];
		for (j = 0; j < array_length(v.q); j++) { q = v.q[j]; if (t < n + q[3] || j == array_length(v.q) - 1) break; n += q[3]; }
		var u = min(1, (t - n) / q[3]); p = q[0] + (q[1] - q[0]) * u;
		var xx = v.sx + (mx - v.sx) * p, yy = v.sy + (my - v.sy) * p, f = floor(t * 14) mod 4, atras = izq ? 1 : -1;
		if (q[2] == 2) { brote_sombra(xx, yy, 12 - 6 * sin(u * pi)); brote_pose(i, (u < .15 || u > .85) ? 9 : 5, xx, yy - 46 * sin(u * pi), izq); }
		else if (q[2] == 1) {   // nada: medio cuerpo sumergido, estela y salpicadura
			w = (t * 3) mod 1;
			cv_stroke_style(cv_rgba(200, 240, 255, .8 * (1 - w))); cv_line_width(2); cv_begin(); cv_ellipse(xx, yy, 10 + 14 * w, 3 + 4 * w, 0, 0, TAU); cv_stroke();
			brote_pose(i, (f mod 2) ? 0 : 3, xx, yy - 1 + round(sin(t * 11) * 2), izq, 0);
			fill_r(round(xx - 13), round(yy - 2), 26, 2, "#cdefff"); fill_r(round(xx + atras * (16 + 10 * w) - 2), round(yy - 2), 6, 2, "#8fd4f5");
			if (u < .18 || u > .85) for (j = -2; j <= 2; j++) fill_r(round(xx + j * 7), round(yy - 8 - (2 - abs(j)) * 4), 3, 3, "#e8faff");
		} else {
			w = (t * 6) mod 1; brote_sombra(xx, yy, (f mod 2) ? 9 : 12);
			fill_r(round(xx + atras * (12 + 12 * w)), round(yy - 3 - 6 * w), 4, 4, cv_rgba(190, 150, 110, .6 * (1 - w)));
			brote_pose(i, 4 + f, xx, yy, izq);
		}
		return;
	}
	t -= v.corre;
	if (t < BR_SALTA) { p = t / BR_SALTA; var ax = mx + (tx - mx) * p, ay = my + (ty - my) * p; brote_sombra(ax, ay, 12 - 5 * sin(p * pi)); brote_pose(i, p < .5 ? 5 : (p < .8 ? 9 : 8), ax, ay - 34 * sin(p * pi), izq); return; }
	t -= BR_SALTA; p = t / BR_ENTIERRA;
	brote_sombra(tx, ty, 14); brote_pose(i, p < .35 ? 2 : 1, tx + sin(t * 70) * 1.5, ty, false, floor(22 * p));
	fill_r(round(tx - 14), round(ty - 2), 28, 4, "#3d2a1c"); fill_r(round(tx - 10), round(ty - 4), 20, 3, "#6b4a34");
	brote_terrones(tx, ty - 2, p, 9);
}

// ---------- huevos ----------
/// Huevo de la especie (los de cría degradada tienen su propio dibujo), centrado y con altura S
function huevo_dibujar(species, dom, cx, cy, S, col = undefined, acc = undefined) {
	static M = undefined;
	if (M == undefined) { M = {}; for (var i = 0; i < array_length(global.EGG_KEYS); i++) M[$ global.EGG_KEYS[i]] = i; }
	var k = dom ? (M[$ species + "_d"] ?? M[$ species]) : M[$ species];
	if (k == undefined) { cv_draw_sprite(pixIconSprite("egg", col, acc), 0, cx - S / 2, cy - S / 2, S, S); return; }
	com_parte(spr_huevos, k, (floor(current_time / 140) mod 8) * 18, 0, 18, 20, cx - S * .45, cy - S / 2, S / 20);
}
