/// scr_pixel — Sprites pixel art generados por código y cacheados (stampPixel del original).
/// Cada criatura se dibuja con vectores a baja resolución (1 píxel = r/16), se pasa por el shader
/// sh_pixel (cuantizado, luz superior, sombra inferior y contorno) y se guarda como sprite.

#macro PIXEL_SCRATCH 128
#macro ATLAS_PAGE 1024

function pixel_init() {
	global.PIXEL_REC = ds_map_create();     // "clave|radio" → { e: 192 huecos (8 fotogramas x 24 giros), last }
	global.PIXEL_ALL = [];                  // todas las estampas, para soltar las más antiguas
	global.PIXEL_BUDGET = 0;
	global.PIXEL_TICK = 0;
	global.ATLAS = [];                      // láminas: { surf, c (lado de celda), n (celdas por fila), free: [índices] }
	global.ATLAS_V = 1;                     // cambia si la GPU pierde las láminas (p. ej. al volver de segundo plano en el móvil)
	global.pix_a = cv_canvas(PIXEL_SCRATCH, PIXEL_SCRATCH);
	global.pix_u_texel = shader_get_uniform(sh_pixel, "u_texel");
}

// ---------- Láminas de estampas: viven en la GPU, sin pasar por la memoria principal ----------
/// Se llama una vez por fotograma: si alguna lámina se ha perdido, se vuelve a empezar
function atlas_revisar() {
	var A = global.ATLAS, ok = true;
	for (var i = 0; i < array_length(A); i++) if (!surface_exists(A[i].surf)) { ok = false; break; }
	if (ok) return;
	for (var j = 0; j < array_length(A); j++) if (surface_exists(A[j].surf)) surface_free(A[j].surf);
	global.ATLAS = []; global.ATLAS_V++;
	ds_map_clear(global.PIXEL_REC); global.PIXEL_ALL = [];
	if (global.pc_faces != undefined) ds_map_clear(global.pc_faces);
}
/// Reserva un hueco para una estampa de N x N
function atlas_hueco(N) {
	var c = ceil((N + 1) / 16) * 16, A = global.ATLAS, pg = undefined;
	for (var i = 0; i < array_length(A); i++) if (A[i].c == c && array_length(A[i].free) > 0) { pg = A[i]; break; }
	if (pg == undefined) {
		var sf = surface_create(ATLAS_PAGE, ATLAS_PAGE), n = ATLAS_PAGE div c, F = array_create(n * n);
		for (var q = 0; q < n * n; q++) F[q] = n * n - 1 - q;
		surface_set_target(sf); draw_clear_alpha(c_black, 0); lienzo_soltar();
		pg = { surf: sf, c: c, n: n, free: F };
		array_push(A, pg);
	}
	var k = array_pop(pg.free);
	return { pg: pg, k: k, sx: (k mod pg.n) * c, sy: (k div pg.n) * c, n: N, u: 0, v: global.ATLAS_V, rec: undefined, idx: 0 };
}
/// Copia la esquina N x N de un lienzo en el hueco (con sh_pixel si pix)
function atlas_copiar(e, cvs, pix) {
	surface_set_target(e.pg.surf);
	gpu_set_blendmode_ext(bm_one, bm_zero);
	var mw = matrix_get(matrix_world);
	matrix_set(matrix_world, matrix_build_identity());
	if (pix) { shader_set(sh_pixel); shader_set_uniform_f(global.pix_u_texel, 1 / PIXEL_SCRATCH, 1 / PIXEL_SCRATCH); }
	draw_surface_part(cvs.surf, 0, 0, e.n, e.n, e.sx, e.sy);
	if (pix) shader_reset();
	matrix_set(matrix_world, mw);
	lienzo_soltar();
	cv_target_blend();
}
function atlas_pintar(e, xx, yy, k) {
	draw_surface_part_ext(e.pg.surf, e.sx, e.sy, e.n, e.n, xx, yy, k, k, c_white, global.cv.alpha);
}

/// stampPixel(key, r, angle, time, fn, data): fn(tt, data) dibuja la criatura centrada en (ox,oy) con radio r
function stampPixel(key, r, angle, time, fn, data, fine = false, ox = 0, oy = 0, hd = false) {
	var px = fine ? 1 : (hd ? 2 : max(2, round(r / 16)));   // fine: píxel de 1 unidad para piezas pequeñas · hd: píxel de 2 y 12 cuadros (lobby)
	if (hd) key += "|hd";
	var nf = hd ? 12 : 8, frame = floor(time * nf / (hd ? 1.048 : 1)) mod nf;
	if (frame < 0) frame += nf;
	var stp = ((round((angle ?? 0) / TAU * 24) mod 24) + 24) mod 24, idx = frame * 24 + stp;
	var recKey = key + "|" + string(r), rec = global.PIXEL_REC[? recKey], e = undefined;
	if (rec == undefined) {
		if (ds_map_size(global.PIXEL_REC) > 800) { var V = ds_map_keys_to_array(global.PIXEL_REC); for (var q = 0; q < array_length(V); q++) if (global.PIXEL_REC[? V[q]].num == 0) ds_map_delete(global.PIXEL_REC, V[q]); }
		rec = { e: array_create(nf * 24, undefined), last: undefined, num: 0 };
		global.PIXEL_REC[? recKey] = rec;
	} else e = rec.e[idx];
	if (e == undefined) {
		var hechas = global.PIXEL_BUDGET, cupo = (global.IS_TOUCH || global.state.habitatMode) ? 2 : 3;
		if (get_timer() - global.t_ini > 9000) cupo = 1;   // fotograma ya cargado: el resto espera al siguiente
		if (hechas >= cupo) e = rec.last;   // por hoy basta: vale la última que haya
		if (e == undefined && global.state.mode == "playing" && hechas >= (global.IS_TOUCH ? 4 : 6)) return;
		if (e == undefined) {
			global.PIXEL_BUDGET++;
			var N = min(PIXEL_SCRATCH, ceil(r * 5.8 / px) + 2), A = global.pix_a;
			cv_target_push(A, true);
			cv_translate(N / 2, N / 2);
			cv_scale(1 / px, 1 / px);
			cv_rotate(stp / 24 * TAU);
			fn(frame * 1.048 / nf, data);
			cv_target_pop();
			if (array_length(global.PIXEL_ALL) >= (global.IS_TOUCH ? 1000 : 3000)) pixel_evict(global.IS_TOUCH ? 200 : 400);
			e = atlas_hueco(N);
			atlas_copiar(e, A, true);
			e.rec = rec; e.idx = idx;
			rec.e[idx] = e; rec.last = e; rec.num++;
			array_push(global.PIXEL_ALL, e);
		}
	}
	e.u = ++global.PIXEL_TICK;
	var NN = e.n;
	atlas_pintar(e, ox - NN * px / 2, oy - NN * px / 2, px);
}

function pixel_evict(drop) {
	var L = global.PIXEL_ALL, n = array_length(L), U = array_create(n), K = [], i;
	drop = min(drop, n);
	if (drop <= 0) return;
	for (i = 0; i < n; i++) U[i] = L[i].u;
	array_sort(U, true);                    // solo números: ordenar las estampas con una función daba un tirón
	var tope = U[drop - 1];
	for (i = 0; i < n; i++) {
		var e = L[i];
		if (e.u > tope) { array_push(K, e); continue; }
		var R = e.rec;
		R.e[e.idx] = undefined; R.num--;
		if (R.last == e) R.last = undefined;
		array_push(e.pg.free, e.k);
	}
	global.PIXEL_ALL = K;
}

// ---------- ayudas de arte vectorial (artShape, artPoly, artOval, artStroke) ----------
/// Tras construir la ruta: rellena y traza
function art_end(fill, line, w = 1.6) {
	cv_fill_style(fill); cv_fill();
	cv_stroke_style(line); cv_line_width(w); cv_stroke();
}
function artPoly(pts, r) {
	for (var i = 0; i < array_length(pts); i++) {
		if (i == 0) cv_move(pts[i][0] * r, pts[i][1] * r); else cv_line(pts[i][0] * r, pts[i][1] * r);
	}
	cv_close();
}
function artPolyShape(fill, line, pts, r, w = 1.6) { cv_begin(); artPoly(pts, r); art_end(fill, line, w); }
function artOval(fill, line, xx, yy, rx, ry, w = 1.6) {
	cv_begin(); cv_ellipse(xx, yy, rx, ry, 0, 0, TAU); art_end(fill, line, w);
}
function artStroke(color, w, x1, y1, qx, qy, x2, y2) {
	cv_stroke_style(color); cv_line_width(w); cv_line_cap("round");
	cv_begin(); cv_move(x1, y1); cv_quad(qx, qy, x2, y2); cv_stroke();
}

// ---------- sprites de mapa de caracteres (PET_SPRITES / PIX_ICONS) ----------
function pixPalette(main, accent, isHit, time, wild) {
	var pulse = 0.5 + 0.5 * sin(time * 7);
	return {
		k: "#080e10", e: "#080e10", w: "#ffffff", p: "#fb6f82", y: "#fae08d", f: "#fef1d0", o: "#f9924d",
		r: mixHex("#ff576d", "#fca0ad", wild ? pulse : 0),
		z: mixHex("#ef4459", "#fed2d9", pulse),
		c: isHit ? "#ffffff" : main,
		a: isHit ? "#ffffff" : accent,
		h: isHit ? "#ffffff" : mixHex(accent, "#ffffff", 0.45),
		d: isHit ? "#dbe7ee" : shadeHex(main, 0.66),
		D: isHit ? "#b8c9d0" : shadeHex(main, 0.42)
	};
}
/// Dibuja filas de caracteres (cada carácter = color de la paleta) con tamaño de píxel px
function draw_char_rows(rows, ox, oy, px, pal) {
	for (var r = 0; r < array_length(rows); r++) {
		var row = rows[r];
		var L = string_length(row);
		for (var q = 0; q < L; q++) {
			var ch = string_char_at(row, q + 1);
			if (ch == ".") continue;
			var col = pal[$ ch];
			if (col == undefined) continue;
			cv_fill_style(col);
			cv_fill_rect(ox + q * px, oy + r * px, px, px);
		}
	}
}
/// Icono pixel (PIX_ICONS) cacheado como sprite
function pixIconSprite(icon_id, color, accent, px = 5) {
	if (!variable_global_exists("PIX_ICON_SPR")) global.PIX_ICON_SPR = ds_map_create();
	var key = icon_id + "|" + string(color) + "|" + string(accent) + "|" + string(px);
	var s = global.PIX_ICON_SPR[? key];
	if (s != undefined) return s;
	var rows = global.PIX_ICONS[$ icon_id] ?? global.PIX_ICONS.egg;
	var w = string_length(rows[0]) * px, h = array_length(rows) * px;
	var cvs = cv_canvas(w, h);
	cv_target_push(cvs, true);
	var col = color ?? "#4ddb8f";
	draw_char_rows(rows, 0, 0, px, pixPalette(col, accent ?? mixHex(col, "#ffffff", 0.55), false, 0, false));
	cv_target_pop();
	s = sprite_create_from_surface(cvs.surf, 0, 0, w, h, false, false, 0, 0);
	surface_free(cvs.surf);
	global.PIX_ICON_SPR[? key] = s;
	return s;
}
