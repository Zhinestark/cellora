/// scr_portada — portada animada de inicio: la escena sube desde el negro con música suave, cae el nombre letra a letra,
/// estalla la luz con la fanfarria y se entra al laboratorio. No se puede saltar, como en el original.
/// La escena es horizontal (alto 1024, ancho según la pantalla), a 15 imágenes por segundo, en un lienzo del tamaño de la ventana:
/// los parásitos entran por la izquierda, los virus por la derecha y los héroes esperan en el centro.

#macro PO_W global.portada.W
#macro PO_TE 1.8      // golpe de luz (segundos desde que empieza a salir el nombre)
#macro PO_LIT 2.85    // la luz ya cubre toda la pantalla: se entra al juego
#macro PO_MINS 2.4    // escena mínima antes de sacar el nombre
#macro PO_BS 1.6      // duración del golpe de luz

global.portada = { on: false, t0: -1, tt0: -1, fin: -99999, cv: undefined, amb: -1, W: 1824 };
global.PO_BIOS = [
	{ n: "abismo", bruma: [6, 24, 34], mota: ["rgba(95,255,220,.75)", "rgba(255,140,200,.7)"] },
	{ n: "cienaga", bruma: [14, 24, 8], mota: ["rgba(190,255,60,.75)", "rgba(255,220,80,.7)"] },
	{ n: "fumarolas", bruma: [30, 12, 14], mota: ["rgba(255,170,50,.8)", "rgba(255,90,40,.75)"] }
];
global.PO_VIR = ["virus", "corona", "phage", "virus", "adeno", "flu", "corona", "ebola", "retro", "virus", "ebola", "adeno", "corona", "flu", "phage", "retro"];
global.PO_LUZ = { virus: "77,219,143", corona: "255,87,109", phage: "139,101,236", adeno: "249,146,77", flu: "243,195,73", retro: "139,101,236", ebola: "255,143,169" };
// [pieza, x, y] = base de la pieza en fracciones de pantalla; y > 1 queda en primer plano
global.PO_PIEZAS = [[3, .06, .10], [6, .15, .16], [4, .27, .09], [2, .40, .07], [5, .52, .11], [3, .63, .08], [4, .79, .10], [2, .93, .14], [7, .72, .19], [7, .23, .22],
	[1, .31, .36], [0, .66, .43], [2, .03, .36], [4, .91, .42], [3, .45, .27], [6, .55, .33], [6, .39, .45], [7, .60, .53], [5, .80, .33],
	[5, .30, .70], [6, .46, .84], [7, .57, .91], [3, .35, .90], [6, .12, .72], [2, .01, 1.20], [6, .08, 1.08], [3, .33, 1.22], [5, .61, 1.14], [4, .99, 1.20]];

function portada_iniciar() {
	var P = global.portada, last = sget(ayudas(), "portada", -1), i;
	P.on = true; P.t0 = -1; P.tt0 = -1; P.logo = false; P.amb = -1; P.amb_off = false; P.last = -1;
	P.bio = (last >= 0 && last < 3) ? (last + 1 + irandom(1)) mod 3 : irandom(2);   // nunca el mismo fondo dos veces seguidas
	ayuda_guardar("portada", P.bio);
	P.h = []; for (i = 0; i < 1600; i++) P.h[i] = random(1);   // azar fijo de la escena
	P.motas = []; for (i = 0; i < 90; i++) P.motas[i] = [random(1), random(1), 30 + random(90), 2 * (1 + irandom(2)), random(1)];
	portada_medir();
}
function po_h(i, j) { return global.portada.h[(i * 25 + j) mod 1600]; }
/// Alto fijo de 1024 y ancho según la pantalla; en pantallas casi cuadradas crece el alto
function portada_medir() {
	var P = global.portada, vw = view_w(), vh = view_h(), H = 1024, asp = vw / max(1, vh), corto = min(vw, vh), W, RS, i;
	P.vw = vw; P.vh = vh;
	W = clamp(8 * round(H * max(asp, 1 / asp) / 8), 1536, 2304); RS = clamp(corto / H, .4, 1.40625);
	if (asp >= 1 && asp < 1.5) { H = min(1536, 8 * round(W / asp / 8)); RS = clamp(corto / H, .4, 1.40625); }
	P.W = W; P.H = H; P.RS = RS; P.TY = round(H * .17); P.last = -1;
	P.cv = cv_canvas(W * RS, H * RS); P.esc = cv_canvas(W / 4, H / 4); P.aro = cv_canvas(W / 4, H / 4); P.suelo = cv_canvas(W / 4, H / 4);
	P.inv = [["giant", W * .17, H * .53, 9], ["spiky", W * .07, H * .15, 5], ["larva", W * .20, H * .13, 4], ["worm", W * .10, H * .86, 5], ["tick", W * .23, H * .86, 4]];
	var k = max(1, round(1.9 * RS));
	P.cell = { x: W / 2 - 120, y: H * .62, s: 3, k: k };
	P.leu = { x: W / 2 + 130, y: H * .68, s: 3.6, k: k, R: 130 };
	P.vir = [];
	var F = [[.69, [.32, .52, .72, .91], .9], [.775, [.21, .42, .62, .82], 1], [.865, [.31, .52, .72, .92], 1.05], [.955, [.19, .41, .62, .83], 1.15]];
	for (var n = 0; n < 4; n++) for (var q = 0; q < 4; q++) array_push(P.vir, [W * F[n][0] + (q mod 2) * 24, H * F[n][1][q], F[n][2], n * 4 + q]);
	// suelo en perspectiva: horizonte, altura de referencia y distancia (en píxeles del lienzo pequeño)
	var LH = H / 4; P.YH = -.55 * LH; P.YR = .65 * LH; P.KZ = 1.8 * LH;
	P.piezas = [];
	for (i = 0; i < array_length(global.PO_PIEZAS); i++) { var a = global.PO_PIEZAS[i], es = (a[2] * LH - P.YH) / (P.YR - P.YH); array_push(P.piezas, { n: a[0], u: (a[1] - .5) * W / 4 / es, z: P.KZ / es, frente: a[2] > 1, i: i }); }
	array_sort(P.piezas, function(a, b) { return sign(b.z - a.z); });
}
function portada_paso() {
	var P = global.portada, now = current_time, cfg = global.audio_cfg;
	if (!P.on) return;
	if (P.t0 < 0) { P.t0 = now; if (!cfg.muted) { P.amb = audio_play_sound(mus_portada, 1, true, 0); audio_sound_gain(P.amb, cfg.master, 1400); } }
	if (P.tt0 < 0 && now - P.t0 >= PO_MINS * 1000) P.tt0 = now;
	var tt = P.tt0 < 0 ? -1 : (now - P.tt0) / 1000;
	if (tt >= PO_TE - 0.1 && !P.logo) { P.logo = true; if (!cfg.muted) audio_play_sound(snd_logo, 1, false, cfg.master); }   // el golpe suena a 0,1 s del principio
	if (tt >= PO_TE - 0.25 && !P.amb_off) { P.amb_off = true; if (P.amb >= 0) audio_sound_gain(P.amb, 0, 900); }
	if (tt >= PO_LIT) {
		P.on = false; P.fin = now;
		foreach_canvas_free([P.cv, P.esc, P.aro, P.suelo]);
		if (global.IS_TOUCH) draw_texture_flush();   // las tiras de la portada ya no hacen falta en la memoria del móvil
	}
}
function foreach_canvas_free(L) { for (var i = 0; i < array_length(L); i++) if (L[i] != undefined && surface_exists(L[i].surf)) { surface_free(L[i].surf); L[i].surf = -1; } }
/// ¿Todavía no se aceptan toques ni teclas? (durante la portada y un instante después)
function portada_bloquea() { return global.portada.on || current_time - global.portada.fin < 600; }
/// Al terminar, el blanco se desvanece sobre el laboratorio
function portada_velo(vw, vh) {
	var P = global.portada;
	if (P.amb >= 0 && current_time - P.fin > 1000) { audio_stop_sound(P.amb); P.amb = -1; }
	var k = (current_time - P.fin) / 400;
	if (k < 1) { cv_alpha(sqr(1 - k)); fill_r(0, 0, vw, vh, "#ffffff"); cv_alpha(1); }
}
function portada_draw(vw, vh) {
	var P = global.portada, tc = max(0, (current_time - P.t0) / 1000), tt = P.tt0 < 0 ? -1 : (current_time - P.tt0) / 1000;
	if (P.t0 < 0) tc = 0;
	if (vw != P.vw || vh != P.vh) portada_medir();
	var fr = floor(tc * 15);
	if (fr != P.last || !surface_exists(P.cv.surf)) { P.last = fr; portada_escena(tc, tt); }
	fill_r(0, 0, vw, vh, "#070b14");
	var k = min(vw / PO_W, vh / P.H), w = round(PO_W * k), h = round(P.H * k), X = round((vw - w) / 2), Y = round((vh - h) / 2), u = min(1, tc / 1.8);
	gpu_set_blendenable(false); draw_surface_stretched(P.cv.surf, X, Y, w, h); gpu_set_blendenable(true);
	cv_alpha(1 - u * u * (3 - 2 * u)); fill_r(X, Y, w, h, "#070b14"); cv_alpha(1);
	if (tt > PO_TE) { var e = clamp((tt - PO_TE - 0.03) / 0.8, 0, 1); cv_alpha(e * e * (3 - 2 * e)); fill_r(0, 0, vw, vh, "#ffffff"); cv_alpha(1); }
}

// ---------- piezas ----------
function po_spr(name) { return asset_get_index("spr_po_" + name); }
/// Fotograma f de una tira, centrado, a px píxeles de pantalla por píxel del dibujo; col lo pinta como silueta
function po_pinta(spr, f, xx, yy, px, col = undefined) {
	var Z = sprite_get_height(spr), RS = global.portada.RS, d = Z * px / RS;
	if (col != undefined) gpu_set_fog(true, col, 0, 0);
	cv_draw_sprite_part(spr, f * Z, 0, Z, Z, round((xx - d / 2) * RS) / RS, round((yy - d / 2) * RS) / RS, d, d);
	if (col != undefined) gpu_set_fog(false, c_white, 0, 0);
}
/// Fotograma f de la fila (giro) r de una tira, a k unidades por píxel; tinte multiplica y col lo pinta como silueta
function po_fila(spr, f, r, xx, yy, k, tinte = c_white, col = undefined) {
	var Z = sprite_get_height(spr) / 7, RS = global.portada.RS, d = Z * k;
	if (col != undefined) gpu_set_fog(true, col, 0, 0);
	draw_sprite_part_ext(spr, 0, f * Z, r * Z, Z, Z, round((xx - d / 2) * RS) / RS, round((yy - d / 2) * RS) / RS, k, k, tinte, global.cv.alpha);
	if (col != undefined) gpu_set_fog(false, c_white, 0, 0);
}
/// Giro de una criatura hacia el centro, en pasos de 15° (-3 a 3)
function po_giro(xx, yy) { var P = global.portada; return clamp(round(arctan2(P.H * .65 - yy, P.W / 2 - xx) / (pi / 12)), -3, 3); }
function po_sombra(xx, yy, rx, ry, col) { cv_fill_style(col); cv_begin(); cv_ellipse(xx, yy, rx, ry, 0, 0, TAU); cv_fill(); }
/// La cámara se mece y avanza despacio
function po_camara(t) { return [sin(t * .22) * 34, (1 - cos(t * .17)) * 24]; }
/// Suelo de la partida inclinado: cada línea se estira según su distancia
function po_suelo(t) {
	var P = global.portada, spr = asset_get_index("spr_po_bio_" + global.PO_BIOS[P.bio].n), LW = P.W / 4, LH = P.H / 4, C = po_camara(t), FW = 1280, FH = 768;
	cv_target_push(P.suelo, true);
	for (var yy = 0; yy < LH; yy++) {
		var s = (yy - P.YH) / (P.YR - P.YH), v = floor(FH - 40 - P.KZ / s - C[1]) mod (2 * FH); if (v < 0) v += 2 * FH; if (v >= FH) v = 2 * FH - 1 - v;
		var w = LW / s, u = FW / 2 + C[0] - w / 2, a = max(0, u), b = min(FW, u + w);
		draw_sprite_part_ext(spr, 0, a, v, b - a, 1, (a - u) * s, yy, s, 1, c_white, 1);
		if (u < 0) draw_sprite_part_ext(spr, 0, 0, v, -u, 1, -u * s, yy, -s, 1, c_white, 1);   // los lados se completan en espejo
		if (u + w > FW) { var m = u + w - FW; draw_sprite_part_ext(spr, 0, FW - m, v, m, 1, LW, yy, -s, 1, c_white, 1); }
	}
	cv_target_pop();
}
/// Plantas y rocas de pie sobre el suelo, de la más lejana a la más cercana; lo lejano toma el color de la bruma
function po_paisaje(t, frente) {
	var P = global.portada, B = global.PO_BIOS[P.bio], C = po_camara(t), niebla = make_color_rgb(B.bruma[0], B.bruma[1], B.bruma[2]);
	for (var i = 0; i < array_length(P.piezas); i++) {
		var p = P.piezas[i]; if (p.frente != frente) continue;
		var spr = po_spr("p_" + B.n + "_" + string(p.n)), s = P.KZ / (p.z - C[1]), xx = (P.W / 8 + (p.u - C[0]) * s) * 4, yy = (P.YH + s * (P.YR - P.YH)) * 4, k = 4 * s * (frente ? .9 : .95), iw = sprite_get_width(spr), ih = sprite_get_height(spr), w = iw * k, h = ih * k;
		po_sombra(xx + w * .08, yy - h * .02, w * .42, w * .11, "rgba(0,4,8,.42)");
		var blanda = p.n < 5, banda = max(4, ceil(ih / 14)), vel = frente ? .42 : clamp((p.z / P.KZ - .9) * .6, 0, .6);
		for (var q = 0; q < 2; q++) {
			if (q == 1) { if (vel <= 0) break; gpu_set_fog(true, niebla, 0, 0); }
			for (var y0 = 0; y0 < ih; y0 += banda) { var bh = min(banda, ih - y0), dx = blanda ? round(power(1 - (y0 + bh / 2) / ih, 1.8) * (p.n < 2 ? 2 : 3.5) * sin(t * 1.4 + p.i)) * k : 0;
				draw_sprite_part_ext(spr, 0, 0, y0, iw, bh, xx - w / 2 + dx, yy - h + y0 * k, k, k + (q == 0 ? .6 / bh : 0), c_white, q == 1 ? vel : 1); }
			if (q == 1) gpu_set_fog(false, c_white, 0, 0);
		}
	}
}
function po_halo(xx, yy, r, A) { for (var i = 0; i < array_length(A); i++) cv_circle(xx, yy, r * A[i]); }
function po_aro(xx, yy, r, col, w) { cv_stroke_style(col); cv_line_width(w); cv_begin(); cv_arc(xx, yy, r, 0, TAU); cv_stroke(); }
function po4(v) { return round(v / 4) * 4; }

function portada_escena(tc, tt) {
	var P = global.portada, H = P.H, W = PO_W, RS = P.RS, t = tc, i, k, B = global.PO_BIOS[P.bio], e = (tt - PO_TE) / PO_BS;
	if (!surface_exists(P.esc.surf) || !surface_exists(P.aro.surf)) portada_escudo();
	po_suelo(t);
	cv_target_push(P.cv, true);
	cv_scale(RS, RS);
	if (tt >= 0 && e > 0 && e < 0.26) cv_translate(round(random_range(-13, 13)), round(random_range(-13, 13)));
	// fondo
	fill_r(-20, -20, W + 40, H + 40, "#070b14");
	gpu_set_blendenable(false); draw_surface_stretched(P.suelo.surf, 0, 0, W, H); gpu_set_blendenable(true); cv_target_blend();
	var BR = function(B, a) { return cv_rgba(B.bruma[0], B.bruma[1], B.bruma[2], a); };
	cv_fill_style(cv_linear(0, 0, 0, H * .6).add(0, BR(B, .85)).add(.5, BR(B, .3)).add(1, BR(B, 0))); cv_fill_rect(0, 0, W, H * .6);
	po_paisaje(t, false); cv_target_blend();
	var C = P.cell, L = P.leu, f = floor(t * 8) mod 8;
	var cy = C.y + sin(t * 1.3) * 14, lb = sin(t * 1.7) * 8;
	// sombra y luz de contacto de los héroes
	for (i = 0; i < 2; i++) { var qx = i == 0 ? C.x : L.x, qy = i == 0 ? C.y + 118 : L.y + 128, qr = i == 0 ? 92 : 104, fs = 1 - .08 * sin(t * (i == 0 ? 1.3 : 1.7));
		for (k = 1; k <= 4; k++) po_sombra(qx, qy, qr * .55 * k, qr * .19 * k, i == 0 ? "rgba(255,140,175,.05)" : "rgba(150,230,255,.05)");
		po_sombra(qx, qy, qr * fs, qr * .24 * fs, "rgba(0,0,0,.45)"); }
	// disparo de la célula: carga, vuela y choca contra la boca del jefe. Al empezar, cada bando entra por su lado
	var st = frac(t / 1.5), J = P.inv[0], fuera = power(1 - min(1, tc / 2.2), 3) * W * .34, bA = po_giro(J[1], J[2]) * pi / 12;
	var hx = J[1] + sin(t * 1.1) * 6 + cos(bA) * 27 * J[3] - fuera, hy = J[2] + sin(t * 1.6) * 12 + sin(bA) * 27 * J[3], hit = st >= .68 ? (st - .68) / .32 : -1, kick = (hit >= 0 && hit < .45) ? 1 - hit / .45 : 0;
	for (i = 0; i < 5; i++) {
		var V = P.inv[i], bl = V[3], bx = V[1] - fuera + sin(t * 1.1 + i * 1.9) * (i > 0 ? 8 : 6), by = V[2] + sin(t * 1.6 + i) * (i > 0 ? 9 : 10), fi = (f + i * 3) mod 8, S = po_spr("g_" + V[0]), gi = po_giro(V[1], V[2]) + 3;
		if (i == 0 && kick > 0) { bx += round(sin(t * 90) * 10 * kick); by -= 22 * kick; }
		po_sombra(bx, by + 19 * bl, 23 * bl, 7 * bl, "rgba(0,0,0,.28)");
		cv_fill_style(cv_radial(bx, by, 5 * bl, bx, by, 36 * bl).add(0, i > 0 ? "rgba(249,146,77,.22)" : "rgba(255,45,85,.38)").add(1, "rgba(255,45,85,0)")); cv_circle(bx, by, 36 * bl);
		if (i == 0) { var pu = .5 + .5 * sin(t * 5); po_aro(bx, by, (33 + 2 * pu) * bl, cv_rgba(255, 45, 85, .3 + .35 * pu), 8); }
		po_fila(S, fi, gi, bx, by, max(1, round(bl * RS)) / RS, i == 0 ? #ff8a86 : c_white);
		if (i == 0 && kick > .25) { cv_alpha(.45 * kick); po_fila(S, fi, gi, bx, by, max(1, round(bl * RS)) / RS, c_white, c_white); cv_alpha(1); }
	}
	// virus: los mismos de la partida
	for (i = 0; i < 16; i++) {
		var U = P.vir[i], tp = global.PO_VIR[i], vx = U[0] + fuera + sin(t * 1.2 + i) * 8, vy = U[1] + sin(t * 1.8 + U[3]) * 9, u2 = U[2] * 2;
		po_sombra(vx, vy + 38 * u2, 24 * u2, 7 * u2, "rgba(0,0,0,.28)");
		cv_fill_style(cv_radial(vx, vy, 10 * u2, vx, vy, 48 * u2).add(0, "rgba(" + global.PO_LUZ[$ tp] + ",.24)").add(1, "rgba(" + global.PO_LUZ[$ tp] + ",0)")); cv_circle(vx, vy, 48 * u2);
		po_fila(po_spr("z_" + tp), (floor(t * 11.45) + i * 5) mod 12, po_giro(W - U[0], U[1]) + 3, vx, vy, u2);
	}
	// leucocito con su escudo y las esporas que lo golpean
	cv_fill_style("rgba(180,240,255,.10)"); po_halo(L.x, L.y + lb, 50 * L.s * .55, [1.5, 1.15]);
	po_pinta(po_spr("leuko"), f, L.x, L.y + lb, L.k);
	cv_fill_style("rgba(120,235,255,.06)"); po_halo(L.x, L.y, L.R, [1, .8, .55]);
	cv_alpha(.95); cv_draw_canvas(P.esc, 0, 0, W, H); cv_alpha(1);
	gpu_set_blendmode_ext(bm_one, bm_inv_src_alpha); draw_surface_stretched_ext(P.aro.surf, 0, 0, W, H, sin(t * 3) > 0 ? #d9fbff : #8ff3ff, 1); cv_target_blend();
	var ph = frac(t / 2.4); po_aro(L.x, L.y, L.R * (.55 + .65 * ph), cv_rgba(200, 250, 255, (1 - ph) * .8), 8);
	for (i = 0; i < 7; i++) {
		var v = P.vir[(i * 2) mod array_length(P.vir)], p2 = frac(t / (1.6 + i * .17) + i * .37), an = arctan2(v[1] - L.y, v[0] - L.x), tx = L.x + cos(an) * L.R, ty = L.y + sin(an) * L.R, sx = v[0] + fuera - 40, sy = v[1] + sin(t + i) * 10;
		if (p2 < .78) { var e1 = p2 / .78, ex = po4(sx + (tx - sx) * e1), ey = po4(sy + (ty - sy) * e1);
			fill_r(ex - 8, ey - 8, 16, 16, "#4ddb8f"); fill_r(ex - 4, ey - 4, 8, 8, "#bbf7db"); fill_r(ex - 4 - (tx - sx) * .05, ey - 4 - (ty - sy) * .05, 8, 8, "rgba(77,219,143,.35)"); }
		else { var e2 = (p2 - .78) / .22; po_aro(tx, ty, 10 + e2 * 46, cv_rgba(210, 252, 255, 1 - e2), 6); }
	}
	// tu célula
	for (i = 0; i < 10; i++) { k = po_h(i, 5); var age = frac(t * .9 + k), zz = 4 * (1 + floor(k * 2)); cv_fill_rgb(255, 130 + k * 90, 170 + k * 60, (1 - age) * .6); cv_fill_rect(po4(C.x + (po_h(i, 2) - .5) * 130 * (.4 + age)), po4(cy + 80 + age * 190), zz, zz); }
	cv_fill_style("rgba(255,90,100,.12)"); po_halo(C.x, cy, 52 * C.s * .55, [2.6, 2, 1.5]);
	po_pinta(po_spr("cellup"), f, C.x, cy, C.k);
	var nx = C.x - 105, ny = cy - 40;
	if (st < .45) { var ec = st / .45, r = 14 + ec * 30;
		cv_fill_style("rgba(255,150,190,.25)"); cv_circle(nx, ny, r * 1.8); cv_fill_style("#ff8fa9"); cv_circle(nx, ny, r); cv_fill_style("#ffffff"); cv_circle(nx, ny, r * .5);
		for (i = 0; i < 8; i++) { var aq = i * .785 + t * 3, dd = (1 - ec) * 90 + r + 12; fill_r(po4(nx + cos(aq) * dd), po4(ny + sin(aq) * dd), 8, 8, "#ffd1e0"); } }
	else if (st < .68) { var e3 = (st - .45) / .23;   // proyectil con estela
		for (i = 7; i >= 0; i--) { var pp = e3 - i * .055; if (pp < 0) continue; var sz = 52 - i * 5;
			if (i > 0) cv_fill_rgb(255, 140 + i * 8, 180 + i * 6, 1 - i * .11); else cv_fill_style("#ff8fa9");
			cv_fill_rect(po4(nx + (hx - nx) * pp - sz / 2), po4(ny + (hy - ny) * pp - sz / 2), sz, sz); }
		fill_r(po4(nx + (hx - nx) * e3 - 12), po4(ny + (hy - ny) * e3 - 12), 24, 24, "#ffffff"); }
	else { var fade = 1 - hit;   // choque: fogonazo, onda y esquirlas
		if (hit < .35) { var f2 = 40 + hit * 260; cv_fill_rgb(255, 255, 255, 1 - hit / .35); cv_fill_rect(po4(hx - f2 / 2), po4(hy - 16), po4(f2), 32); cv_fill_rect(po4(hx - 16), po4(hy - f2 / 2), 32, po4(f2)); cv_circle(hx, hy, 30 + hit * 120); }
		po_aro(hx, hy, 30 + hit * 190, cv_rgba(255, 190, 215, fade), 12);
		cv_alpha(fade); var CE = ["#ffffff", "#ffd45e", "#ff8fa9"], s2 = po4(28 * fade) + 4;
		for (i = 0; i < 14; i++) { var am = i / 14 * TAU + po_h(i, 21), dm = (60 + po_h(i, 22) * 170) * sqrt(hit); fill_r(po4(hx + cos(am) * dm), po4(hy + sin(am) * dm + 90 * hit * hit), s2, s2, CE[i mod 3]); }
		cv_alpha(1); }
	var lg = po4(16 + (sin(t * 3) + 1) * 12), gx = C.x + 90, gy = cy - 33;   // destello
	fill_r(gx - lg, gy - 2, lg * 2, 4, "#ffffff"); fill_r(gx - 2, gy - lg, 4, lg * 2, "#ffffff"); fill_r(gx - 6, gy - 6, 12, 12, "#ffffff");
	po_paisaje(t, true); cv_target_blend();
	for (i = 0; i < 90; i++) { var M = P.motas[i]; fill_r(po4(M[0] * W), po4((((M[1] * H - M[2] * t) mod (H + 16)) + H + 16) mod (H + 16) - 8), M[3], M[3], B.mota[M[4] < .5 ? 0 : 1]); }
	if (tt >= 0) { po_golpe(e); cv_target_blend(); po_titulo(tt); }
	cv_target_pop();
}
/// Red hexagonal y borde del escudo, a baja resolución para que se vean pixelados
function portada_escudo() {
	var P = global.portada, X = P.leu.x / 4, Y = P.leu.y / 4, R = P.leu.R / 4, hz = 13, hh = hz * .866, r, c, k, s;
	cv_target_push(P.esc, true); cv_fill_style("#4cc9e8");
	for (r = -1; r < R * 2 / hh + 2; r++) for (c = -1; c < R * 2 / (hz * 1.5) + 2; c++) {
		var px = X - R + c * hz * 1.5, py = Y - R + r * hh * 2 + ((c & 1) ? hh : 0);
		for (k = 0; k < 6; k++) { var a = k * pi / 3, b = a + pi / 3; for (s = 0; s <= 13; s++) { var qx = px + hz * lerp(cos(a), cos(b), s / 13), qy = py + hz * lerp(sin(a), sin(b), s / 13); if (dist(qx, qy, X, Y) < R) cv_fill_rect(floor(qx), floor(qy), 1, 1); } }
	}
	cv_target_pop();
	cv_target_push(P.aro, true); cv_fill_style("#ffffff");
	for (k = 0; k < 360; k++) for (s = -1; s <= 1; s++) cv_fill_rect(floor(X + dcos(k) * (R + s * .7)), floor(Y + dsin(k) * (R + s * .7)), 1, 1);
	cv_target_pop();
}
/// El estallido de luz desde el nombre
function po_golpe(e) {
	if (e < 0 || e > 2.1) return;
	var P = global.portada, W = PO_W, H = P.H, X = W / 2, Y = P.TY, dg = point_distance(0, 0, W, H), i, q, s;
	cv_additive(true);
	var r = dg * 1.05 * min(1, floor(e / .6 * 10) / 10), a = e < .65 ? .92 : max(0, .92 * (1 - (e - .65) / 1.2));
	if (r > 0 && a > 0) {
		cv_fill_style(cv_radial(X, Y, 0, X, Y, r).add(0, cv_rgba(255, 255, 255, a)).add(.5, cv_rgba(170, 255, 215, a * .85)).add(.82, cv_rgba(255, 160, 210, a * .55)).add(1, "rgba(255,255,255,0)")); cv_circle(X, Y, r);
		po_aro(X, Y, r * .97, cv_rgba(255, 255, 255, a), 30);
	}
	var ra = max(0, 1 - e / 1.7), rl = dg * min(1, e / .45), CR = [[190, 255, 230], [255, 195, 225], [255, 243, 176]];
	for (i = 0; i < 28; i++) { var an = i / 28 * TAU + e * .25, w = .028 + .02 * po_h(i, 6), c = CR[i mod 3]; cv_fill_rgb(c[0], c[1], c[2], ra * .85);
		cv_begin(); cv_move(X, Y); cv_line(X + cos(an - w) * rl, Y + sin(an - w) * rl); cv_line(X + cos(an + w) * rl, Y + sin(an + w) * rl); cv_close(); cv_fill(); }
	var Q = [["#7dffc4", 0], ["#ff7ab8", .09]];
	for (i = 0; i < 2; i++) { q = (e - Q[i][1]) / .6; if (q > 0 && q < 1) { var h = 40 + floor(q * 6) / 6 * dg * .85; cv_alpha(1 - q); cv_stroke_style(Q[i][0]); cv_line_width(14); cv_stroke_rect(X - h, Y - h, h * 2, h * 2); cv_alpha(1); } }
	q = e / .95; s = floor(q * 8) / 8;
	if (q < 1) { var CP = ["#7dffc4", "#ff7ab8", "#ffd45e", "#ffffff"]; cv_alpha(1 - s);
		for (i = 0; i < 48; i++) { var ap = i / 48 * TAU + po_h(i, 1) * .4, d = (300 + po_h(i, 2) * 1000) * s, z = 16 + floor(po_h(i, 3) * 3) * 8; fill_r(po4(X + cos(ap) * d), po4(Y + sin(ap) * d), z, z, CP[i mod 4]); }
		cv_alpha(1); }
	cv_additive(false); cv_target_blend();
	if (e < .28) { cv_fill_rgb(255, 255, 255, (1 - floor(e / .28 * 4) / 4) * .9); cv_fill_rect(0, 0, W, H); }
}
/// CELLORA: cada letra cae con un rebote en cuatro posiciones y, después, una ola recorre el nombre
function po_titulo(tt) {
	var P = global.portada, U = 14, TX = (PO_W - 56 * U) / 2, i;
	if (tt > PO_TE) { var pu = .8 + .2 * sin(tt * 3); cv_additive(true);
		cv_fill_style(cv_radial(PO_W / 2, P.TY, 20, PO_W / 2, P.TY, 560).add(0, cv_rgba(125, 255, 196, .26 * pu)).add(.5, cv_rgba(255, 122, 184, .08 * pu)).add(1, "rgba(0,0,0,0)")); cv_circle(PO_W / 2, P.TY, 560); cv_additive(false); cv_target_blend(); }
	for (i = 0; i < 7; i++) {
		var ta = tt - .1 - i * .15; if (ta < 0) continue;
		var p = floor(min(1, ta / .35) * 4) / 4, dy, k, op;
		if (p <= .7) { var q = p / .7; dy = -6 * U + 7 * U * q; k = 1.5 - .5 * q; op = q; } else { dy = U * (1 - (p - .7) / .3); k = 1; op = 1; }
		var tw = tt - (PO_TE + .3) - i * .1, wv = 0; if (tw > 0) { var u = frac(tw / 2.6); wv = u < .05 ? 0 : (u < .1 ? -1 : (u < .15 ? -2 : (u < .2 ? -1 : 0))); }
		var lx = round(TX + i * 8 * U + 4 * U), ly = round(P.TY + dy + wv * U), s = U * k;
		cv_alpha(op); cv_draw_sprite_part(spr_po_letras, i * 8, 0, 8, 11, lx - 4 * s, ly - 5.5 * s, 8 * s, 11 * s); cv_alpha(1);
	}
}
/// Prueba automática (-portada): capturas de la escena, la caída del nombre, el golpe de luz y la entrada
function po_prueba_paso() {
	var P = global.portada, t = P.t0 < 0 ? 0 : (current_time - P.t0) / 1000, T = [1.2, 2.3, 3, 4, 4.35, 4.6, 5.0, 5.6, 6.6];
	global.selftest++;
	if (!variable_global_exists("po_n")) global.po_n = 0;
	if (global.po_n < 9 && t >= T[global.po_n]) { screen_save("selftest_po" + string(global.po_n) + ".png"); global.po_n++; show_debug_message("PORTADA " + string(t) + " s, " + string(fps_real) + " fps reales, " + string(fps) + " fps"); }
	if (t > 7) game_end();
}
