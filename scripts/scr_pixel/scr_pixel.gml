/// scr_pixel — Sprites pixel art generados por código y cacheados (stampPixel del original).
/// Cada criatura se dibuja con vectores a baja resolución (1 píxel = r/16), se pasa por el shader
/// sh_pixel (cuantizado, luz superior, sombra inferior y contorno) y se guarda como sprite.

#macro PIXEL_SCRATCH 128

function pixel_init() {
	global.PIXEL_CACHE = ds_map_create();
	global.PIXEL_LAST = ds_map_create();
	global.PIXEL_BUDGET = 0;
	global.PIXEL_TICK = 0;
	global.PIXEL_COUNT = 0;
	global.pix_a = cv_canvas(PIXEL_SCRATCH, PIXEL_SCRATCH);
	global.pix_b = cv_canvas(PIXEL_SCRATCH, PIXEL_SCRATCH);
	global.pix_u_texel = shader_get_uniform(sh_pixel, "u_texel");
}

/// stampPixel(key, r, angle, time, fn, data): fn(tt, data) dibuja la criatura centrada en (0,0) con radio r
function stampPixel(key, r, angle, time, fn, data, fine = false) {
	var px = fine ? 1 : max(2, round(r / 16));   // fine: píxel de 1 unidad para piezas pequeñas
	var N = min(PIXEL_SCRATCH, ceil(r * 5.8 / px) + 2);
	var frame = floor(time * 8) mod 8;
	if (frame < 0) frame += 8;
	var stp = ((round((angle ?? 0) / TAU * 24) mod 24) + 24) mod 24;
	var lastKey = key + "|" + string(r), fid = lastKey + "|" + string(frame * 24 + stp);
	var e = global.PIXEL_CACHE[? fid];
	if (e != undefined) e.u = ++global.PIXEL_TICK;
	if (e == undefined && global.PIXEL_BUDGET >= ((global.IS_TOUCH || global.state.habitatMode) ? 2 : 3)) {
		var le = global.PIXEL_LAST[? lastKey];
		if (le != undefined && sprite_exists(le.spr)) e = le;
	}
	if (e == undefined && global.state.mode == "playing" && global.PIXEL_BUDGET >= (global.IS_TOUCH ? 4 : 6)) return;
	if (e == undefined) {
		global.PIXEL_BUDGET++;
		var A = global.pix_a, B = global.pix_b;
		cv_target_push(A, true);
		cv_translate(N / 2, N / 2);
		cv_scale(1 / px, 1 / px);
		cv_rotate(stp / 24 * TAU);
		fn(frame * 0.131, data);
		cv_target_pop();
		cv_canvas_ok(B);
		surface_set_target(B.surf);
		draw_clear_alpha(c_black, 0);
		gpu_set_blendmode_ext(bm_one, bm_zero);
		shader_set(sh_pixel);
		shader_set_uniform_f(global.pix_u_texel, 1 / PIXEL_SCRATCH, 1 / PIXEL_SCRATCH);
		var mw = matrix_get(matrix_world);
		matrix_set(matrix_world, matrix_build_identity());
		draw_surface(A.surf, 0, 0);
		matrix_set(matrix_world, mw);
		shader_reset();
		surface_reset_target();
		cv_target_blend();
		var spr = sprite_create_from_surface(B.surf, 0, 0, N, N, false, false, 0, 0);
		if (global.PIXEL_COUNT >= (global.IS_TOUCH ? 600 : 3000)) pixel_evict(global.IS_TOUCH ? 150 : 400);
		e = { spr: spr, u: ++global.PIXEL_TICK, n: N };
		global.PIXEL_CACHE[? fid] = e;
		global.PIXEL_COUNT++;
		if (ds_map_size(global.PIXEL_LAST) > 800) ds_map_clear(global.PIXEL_LAST);
		global.PIXEL_LAST[? lastKey] = e;
	}
	var NN = e.n;
	cv_draw_sprite(e.spr, 0, -NN * px / 2, -NN * px / 2, NN * px, NN * px);
}

function pixel_evict(drop) {
	var keys = ds_map_keys_to_array(global.PIXEL_CACHE);
	var m = global.PIXEL_CACHE;
	array_sort(keys, function(a, b) { return global.PIXEL_CACHE[? a].u - global.PIXEL_CACHE[? b].u; });
	ds_map_clear(global.PIXEL_LAST);
	for (var i = 0; i < drop && i < array_length(keys); i++) {
		var e = m[? keys[i]];
		if (sprite_exists(e.spr)) sprite_delete(e.spr);
		ds_map_delete(m, keys[i]);
		global.PIXEL_COUNT--;
	}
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
