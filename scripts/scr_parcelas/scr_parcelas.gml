/// scr_parcelas — Tierra arada y líquidos del hábitat: bloques que se compran por paquetes, su dibujo por bloques horneados y las mascotas nadando.
#macro HAB_PACK 20
#macro PARC_N 128
global.parc = { rev: -1, own: undefined, t: [], n: 0, plano: undefined, ch: {} };

function agua_def(v) { var w = habDef(global.HAB_WATERS, v); if (w == undefined) w = global.HAB_WATERS[0]; return w; }
function agua_idx(v) { var W = global.HAB_WATERS; for (var i = 0; i < array_length(W); i++) if (W[i].id == v) return i; return 0; }
/// Bloques comprados. La primera vez: 20 de tierra
function parc_bloques() { var h = PF.habitat; if (!is_struct(h[$ "blocks"])) { h.blocks = { soil: HAB_PACK }; saveProfile(); } return h.blocks; }
function parc_hay(k) { return parc_bloques()[$ k] ?? 0; }
function parc_nombre(k) { return k == "soil" ? "tierra" : string_lower(agua_def(k).name); }
function parc_compra(k) {
	var c = global.HAB_BLOCK_PRICE[$ k];
	if (c == undefined || PF.dna < c) return false;
	var b = parc_bloques(); ecoSpend("dna", c, "habitat-blocks"); b[$ k] = (b[$ k] ?? 0) + HAB_PACK; saveProfile(); return true;
}
/// Plano de la placa: 0 nada, 1 tierra arada, 2.. líquido. Se rehace al cambiar algo
function parc_mapa() {
	var G = global.parc, h = PF.habitat, i, o, k;
	if (G.rev == global.hab.rev && G.own == h) return G;
	G.rev = global.hab.rev; G.own = h; G.t = array_create(PARC_N * PARC_N, 0); G.n = 0;
	for (i = 0; i < array_length(h.crops); i++) { o = h.crops[i]; G.t[parc_i(o.x, o.y)] = 1; G.n++; }
	for (i = 0; i < array_length(h.soil); i++) { o = h.soil[i]; G.t[parc_i(o.x, o.y)] = 1; G.n++; }
	for (i = 0; i < array_length(h.water); i++) { o = h.water[i]; G.t[parc_i(o.x, o.y)] = 2 + agua_idx(o[$ "v"] ?? "lake"); G.n++; }
	G.plano = undefined;
	return G;
}
function parc_i(xx, yy) { return clamp(floor(yy / 40 + .5) + 64, 0, PARC_N - 1) * PARC_N + clamp(floor(xx / 40 + .5) + 64, 0, PARC_N - 1); }
function parc_tipo(xx, yy) { var G = parc_mapa(); return G.t[parc_i(xx, yy)]; }
function parc_pon(kind, xx, yy) {
	var h = PF.habitat, v = ST.waterKind, free = global.tut.active, k = kind == "soil" ? "soil" : v, B = parc_bloques();
	var same = kind == "water" ? habAt(h.water, xx, yy) : undefined;
	if (same != undefined) { if ((same[$ "v"] ?? "lake") != v && (free || parc_hay(k) > 0)) { if (!free) B[$ k]--; same.v = v; } }
	else {
		if (parc_tipo(xx, yy) != 0 || habDist(xx, yy) > global.HABITAT_RADIUS - 36 || (!free && parc_hay(k) <= 0)) return;
		if (!free) B[$ k]--;
		if (kind == "soil") array_push(h.soil, { x: xx, y: yy }); else array_push(h.water, { x: xx, y: yy, v: v });
	}
	hab_save_soon(); hab_changed(); sfx_play("pickup");
}
/// Quita el bloque tocado (no se devuelve); no toca casillas con cultivo
function parc_quita(xx, yy) {
	var h = PF.habitat, o;
	if (habAt(h.crops, xx, yy) != undefined) return false;
	o = habAt(h.soil, xx, yy); if (o != undefined) array_delete(h.soil, array_get_index(h.soil, o), 1);
	else { o = habAt(h.water, xx, yy); if (o == undefined) return false; array_delete(h.water, array_get_index(h.water, o), 1); }
	saveProfile(); hab_changed(); sfx_play("bounce"); return true;
}

// ---------- dibujo ----------
function parc_paleta(th) {
	var P = [], add = function(P, hex) { var c = css_col(hex)[0]; array_push(P, color_get_red(c) / 255, color_get_green(c) / 255, color_get_blue(c) / 255); }, bg = th.bg, W = global.HAB_WATERS;
	add(P, mixHex(bg, "#2f8c7e", .35)); add(P, mixHex(bg, "#000000", .4)); add(P, mixHex(bg, "#a08058", .55)); add(P, mixHex(bg, "#8a6444", .6)); add(P, mixHex(bg, "#8a6444", .45)); add(P, mixHex(bg, "#4a3020", .7));
	for (var i = 0; i < 5; i++) { var w = W[i]; add(P, mixHex(bg, w.bank, .4)); add(P, mixHex(bg, "#000000", .55)); add(P, mixHex(bg, w.foam, .6)); add(P, mixHex(bg, w.a, .5)); add(P, mixHex(bg, w.b, .44)); add(P, mixHex(bg, w.c, .42)); }
	return P;
}
/// ¿Hay alguna casilla que llegue a este bloque de 288 unidades?
function parc_toca(G, cx, cy) {
	var i0 = clamp(floor((cx * 288 - 44) / 40 + .5) + 64, 0, PARC_N - 1), i1 = clamp(floor((cx * 288 + 332) / 40 + .5) + 64, 0, PARC_N - 1), j0 = clamp(floor((cy * 288 - 44) / 40 + .5) + 64, 0, PARC_N - 1), j1 = clamp(floor((cy * 288 + 332) / 40 + .5) + 64, 0, PARC_N - 1);
	for (var j = j0; j <= j1; j++) for (var i = i0; i <= i1; i++) if (G.t[j * PARC_N + i] != 0) return true;
	return false;
}
function parcelas_dibujar(ti, th, x0, y0, w, h) {
	var G = parc_mapa(), i, C;
	if (G.n == 0) return;
	if (G.plano == undefined || !surface_exists(G.plano.surf)) {
		if (G[$ "lienzo"] == undefined) G.lienzo = cv_canvas(PARC_N, PARC_N);
		G.plano = G.lienzo; cv_target_push(G.plano, false); draw_clear_alpha(c_black, 1);
		gpu_set_blendenable(false);
		draw_primitive_begin(pr_pointlist);
		var nv = 0;
		for (i = 0; i < PARC_N * PARC_N; i++) if (G.t[i] != 0) { draw_vertex_color((i mod PARC_N) + .5, (i div PARC_N) + .5, make_color_rgb(G.t[i] * 20, 0, 0), 1); if (++nv > 900) { draw_primitive_end(); draw_primitive_begin(pr_pointlist); nv = 0; } }
		draw_primitive_end(); gpu_set_blendenable(true); cv_target_pop();
	}
	static uO = shader_get_uniform(sh_parcela, "u_org"), uP = shader_get_uniform(sh_parcela, "u_pal"), uS = shader_get_sampler_index(sh_parcela, "u_plano");
	for (var cy = floor((y0 - 8) / 288); cy <= floor((y0 + h + 8) / 288); cy++) for (var cx = floor((x0 - 8) / 288); cx <= floor((x0 + w + 8) / 288); cx++) {
		var key = string(cx) + "," + string(cy), sg = string(G.rev) + "|" + string(ti);
		C = G.ch[$ key];
		if (C == undefined) { C = { cv: cv_canvas(96, 96), sg: "", on: false }; G.ch[$ key] = C; }
		if (C.sg != sg || (C.on && !surface_exists(C.cv.surf))) {
			C.sg = sg; C.on = parc_toca(G, cx, cy);
			if (C.on) {
				cv_target_push(C.cv, true); gpu_set_blendenable(false); gpu_set_texfilter(false);
				shader_set(sh_parcela); shader_set_uniform_f(uO, cx * 96, cy * 96); shader_set_uniform_f_array(uP, parc_paleta(th)); texture_set_stage(uS, surface_get_texture(G.plano.surf));
				draw_primitive_begin(pr_trianglestrip); draw_vertex(0, 0); draw_vertex(96, 0); draw_vertex(0, 96); draw_vertex(96, 96); draw_primitive_end();
				shader_reset(); gpu_set_blendenable(true); cv_target_pop();
			}
		}
		if (C.on) cv_draw_canvas(C.cv, cx * 288, cy * 288, 288, 288);
	}
	parc_brillos();
}
/// Burbujas, destellos y ondas de los líquidos
function parc_brillos() {
	var A = PF.habitat.water, tm = ST.timeElapsed, n = array_length(A);
	for (var i = 0; i < n; i++) { var t = A[i];
		if (!hab_seen(t.x, t.y, 40)) continue;
		var w = agua_def(t[$ "v"] ?? "lake"), f = (tm * .25 + i * .37) mod 1, g = parc_glint(w), bx, by;
		if (w.id == "magma" || w.id == "bio") {
			bx = round(t.x + sin(i * 5.3) * 12); by = round(t.y + cos(i * 2.7) * 10); var r = 3 + floor(f * 3) * 3, c1 = cv_rgba(g[0], g[1], g[2], .75 * (1 - f)), c2 = cv_rgba(g[0], g[1], g[2], .5 * (1 - f));
			fill_r(bx - r, by - r, r * 2, 3, c1); fill_r(bx - r, by + r - 3, r * 2, 3, c1); fill_r(bx - r, by - r, 3, r * 2, c2); fill_r(bx + r - 3, by - r, 3, r * 2, c2);
		} else if (w.id == "abyss") {
			var k = max(0, sin(tm * 1.7 + i * 2.1)), c3 = cv_rgba(g[0], g[1], g[2], .8 * k); bx = round(t.x + sin(i * 7.1) * 13); by = round(t.y + cos(i * 3.9) * 13);
			fill_r(bx, by - 3, 3, 9, c3); fill_r(bx - 3, by, 9, 3, c3);
		} else fill_r(round(t.x - 6 - f * 6), round(t.y + sin(i * 3) * 9), 12 + round(f * 12), 3, cv_rgba(g[0], g[1], g[2], .35 * (1 - f)));
		if (w.id == "lake" && n >= 12 && i mod 9 == 4) { var xx = t.x, yy = round(t.y + sin(tm + i) * 2);   // nenúfar
			fill_r(xx - 12, yy - 6, 24, 12, "#17212f"); fill_r(xx - 9, yy - 3, 18, 9, "#1f8a62"); fill_r(xx - 9, yy - 6, 18, 6, "#45cf85"); fill_r(xx - 3, yy - 9, 6, 6, "#ffb3c4"); fill_r(xx, yy - 9, 3, 3, "#ffe58a"); }
	}
}
function parc_glint(w) { if (w[$ "_g"] == undefined) { var s = string_split(w.glint, ","); w._g = [real(s[0]), real(s[1]), real(s[2])]; } return w._g; }

// ---------- nadar ----------
/// Sobre una casilla de agua la mascota nada (medio sumergida) en vez de flotar. Solo visual
function hab_pet_cuerpo(f, i) {
	var tp = parc_tipo(f.x, f.y + f.size * .35), tm = ST.timeElapsed, m = f[$ "_sw"];
	if (m == undefined) { m = { x: f.x, y: f.y, t: tm, w: tp > 1 ? 1 : 0, v: 0, g: parc_glint(global.HAB_WATERS[0]) }; f._sw = m; }
	var dt = tm - m.t;
	if (dt > 0) { var k = min(1, dt * 8), sp = min(1, point_distance(f.x, f.y, m.x, m.y) / dt / 80); m.v += (sp - m.v) * k; m.w += ((tp > 1 ? 1 : 0) - m.w) * k; m.x = f.x; m.y = f.y; m.t = tm; }
	if (tp > 1) m.g = parc_glint(global.HAB_WATERS[tp - 2]);
	var air = (hab_hover(i) - hopOf(f, 1).z) * (1 - m.w);
	if (m.w < .05) { cv_save(); cv_translate(0, air); drawHabitatFauna(f, tm, true); cv_restore(); return; }
	var r = max(8, f.size), agy = f.y + r * .25, snk = (r * .35 + sin(tm * 3.2 + i * 1.7) * 1.5) * m.w, tilt = sin(tm * (5 + 7 * m.v) + i) * (.04 + .14 * m.v) * m.w, p = (tm * (.8 + m.v) + i * .31) mod 1, g = m.g, q;
	cv_stroke_style(cv_rgba(g[0], g[1], g[2], .55 * (1 - p) * m.w)); cv_line_width(2); cv_begin(); cv_ellipse(f.x, agy, r * (1.2 + p * 1.1), r * (1.2 + p * 1.1) * .32, 0, 0, TAU); cv_stroke();
	var sx = f.x - ST.habitatCam.x + view_w() / 2, sy = agy - ST.habitatCam.y + view_h() / 2, a0 = global.cv.alpha;
	for (var h = 0; h < 2; h++) {   // lo sumergido se trasluce; lo que asoma, entero
		ui_scissor(sx - r * 5, h == 0 ? sy : sy - r * 6, r * 10, h == 0 ? r * 5 : r * 6);
		cv_save(); cv_alpha(a0 * (h == 0 ? 1 - .72 * m.w : 1)); cv_translate(f.x, f.y + snk + air); cv_rotate(tilt); cv_translate(-f.x, -f.y); drawHabitatFauna(f, tm, true); cv_restore();
	}
	gpu_set_scissor(0, 0, surface_get_width(application_surface), surface_get_height(application_surface));
	cv_fill_style(cv_rgba(g[0], g[1], g[2], .85 * m.w));
	for (q = -3; q <= 3; q++) cv_fill_rect(round(f.x + q * r * .36 - 2), round(agy + sin(tm * 7 + q * 1.9) * 1.5 - 1), max(3, round(r * .26)), 3);
	if (m.v > .15) for (var s = -1; s <= 1; s += 2) for (q = 0; q < 2; q++) { var u = (tm * 2.6 + q * .5 + (s > 0 ? .25 : 0)) mod 1;
		fill_r(round(f.x + s * r * (1 + u * .8)), round(agy - sin(u * pi) * r * .7), 3, 3, cv_rgba(g[0], g[1], g[2], .8 * (1 - u) * m.w * m.v)); }
}
/// Icono (12x12) de arar o de un líquido
function parc_icono(k, col, cx, cy, px = 2) {
	var A = k == "soil" ? [["#c58b52", 8, 1, 2, 2], ["#c58b52", 7, 3, 2, 2], ["#c58b52", 6, 5, 2, 2], ["#c58b52", 5, 7, 2, 2], ["#cfd8e3", 2, 6, 5, 2], ["#cfd8e3", 2, 8, 2, 2], [col, 1, 10, 10, 2]]
		: [[col, 5, 1, 2, 2], [col, 4, 3, 4, 2], [col, 3, 5, 6, 2], [col, 2, 7, 8, 3], [col, 3, 10, 6, 1], [k == "magma" ? "#ffd166" : (k == "abyss" ? "#1f1250" : "#ffffff"), 4, 7, k == "abyss" ? 4 : 1, 2]];
	for (var i = 0; i < array_length(A); i++) fill_r(round(cx) + (A[i][1] - 6) * px, round(cy) + (A[i][2] - 6) * px, A[i][3] * px, A[i][4] * px, A[i][0]);
}
