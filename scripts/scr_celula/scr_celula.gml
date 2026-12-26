/// scr_celula — Célula del jugador/bots en pixel art (drawPolishedPixelCell del original):
/// halo, espículas, flagelo, cuerpo por raza (sprite pixel cacheado), ojos, boca, placas, esporas y sombreros.

function getEffectivePaletteFull(custom) {
	var pal = getEffectivePalette(custom);
	var pat = sget(custom, "pattern", sget(custom, "skin", "solid"));
	if (pat == "golden") pal = { main: "#f3c349", shade: "#a87718", highlight: "#fdf1c4", halo: "#f3c349", cheek: "#d9991e" };
	else if (pat == "galaxy") pal = { main: "#4f28d9", shade: "#2a0a61", highlight: "#c2b7fb", halo: "#8b65ec", cheek: "#6f33ea" };
	else if (pat == "eightball") pal = { main: "#1e2d3b", shade: "#090e16", highlight: "#647f8b", halo: "#94adb8", cheek: "#334b55" };
	return pal;
}

function _pc_plot(gx, gy, color, a = 1) {
	var P = global._pc;
	cv_alpha(a); cv_fill_style(color);
	cv_fill_rect(P.cx + gx * P.px, P.cy + gy * P.px, P.px, P.px);
}
/// sprite por mapa de caracteres con contorno automático
function _pc_sprite(rows, ox, oy, cols) {
	var n = array_length(rows);
	for (var pass = 0; pass < 2; pass++) {
		for (var j = 0; j < n; j++) {
			var row = rows[j], L = string_length(row);
			for (var i = 0; i < L; i++) {
				var ch = string_char_at(row, i + 1);
				if (ch == ".") continue;
				var gx = ox + i, gy = oy + j;
				if (pass == 0) { _pc_plot(gx + 1, gy, "#080e10"); _pc_plot(gx - 1, gy, "#080e10"); _pc_plot(gx, gy + 1, "#080e10"); _pc_plot(gx, gy - 1, "#080e10"); }
				else _pc_plot(gx, gy, cols[$ ch]);
			}
		}
	}
}
#macro PC_FACE 48
global._pc = { cx: 0, cy: 0, px: 1 };
global.pc_faces = undefined;
global.pc_canvas = undefined;
/// Pinta fn(args) en la rejilla de la célula a través de un sprite guardado por clave
function _pc_stamp(key, px, cx, cy, fn, args) {
	if (global.pc_faces == undefined) { global.pc_faces = ds_map_create(); global.pc_canvas = cv_canvas(PC_FACE, PC_FACE); }
	var spr = global.pc_faces[? key];
	if (spr == undefined) {
		if (ds_map_size(global.pc_faces) > 700) { var old = ds_map_values_to_array(global.pc_faces); for (var i = 0; i < array_length(old); i++) { old[i].v = 0; array_push(old[i].pg.free, old[i].k); } ds_map_clear(global.pc_faces); }
		var P = global._pc;
		cv_target_push(global.pc_canvas, true);
		global._pc = { cx: PC_FACE / 2, cy: PC_FACE / 2, px: 1 };
		fn(args);
		cv_alpha(1);
		cv_target_pop();
		global._pc = P;
		spr = atlas_hueco(PC_FACE); atlas_copiar(spr, global.pc_canvas, false);
		global.pc_faces[? key] = spr;
	}
	cv_alpha(1);
	atlas_pintar(spr, cx - PC_FACE / 2 * px, cy - PC_FACE / 2 * px, px);
	return spr;
}
/// Rasgos del aspecto ya resueltos. Quien dibuja la misma célula en cada fotograma guarda opts y no se recalculan (opts.fijo).
function _pc_rasgos(custom, opts) {
	var pal = opts[$ "paletteOverride"] ?? getEffectivePaletteFull(custom), morph = sget(custom, "morph", {}), race = sget(custom, "race", "amoeba"), skin = sget(custom, "skin", "");
	var pattern = sget(custom, "pattern", (skin == "golden" || skin == "galaxy" || skin == "eightball") ? skin : "solid"), en = sget(opts, "isEnemy", false);
	var kb = "cell|" + race + "|" + pal.main + "|" + pal.shade + "|" + pattern + "|";
	return { pal: pal, race: race, pattern: pattern, isEnemy: en,
		eye: sget(custom, "eyeStyle", (skin == "cyborg" || skin == "pirate" || skin == "cyclops") ? skin : "classic"),
		mouth: sget(custom, "mouthStyle", "smile"), hat: sget(custom, "hatStyle", skin == "crown" ? "crown" : "none"),
		halo: sget(morph, "halo", true) != false, spines: sget(morph, "spines", false) && race != "virus", flag: sget(morph, "flagella", false) && race != "parasite",
		armor: sget(morph, "armor", false) && race != "leukocyte", orbs: sget(morph, "auraOrbs", false) && race != "fungus",
		k0: kb + "0|" + (en ? "1" : "0"), k1: kb + "1|" + (en ? "1" : "0"), faces: array_create(18, undefined), hatE: undefined, d: undefined };
}
function _pc_hat(A) {
	var hatStyle = A[0];
	switch (hatStyle) {
		case "crown": _pc_sprite(["Y...Y...Y", "YY.YYY.YY", "YYYYYYYYY", "YRYYBYYRY", "OOOOOOOOO"], -5, -13, { Y: "#f8c626", O: "#b7781f", R: "#ef444f", B: "#4fc1ee" }); break;
		case "leaf": _pc_sprite([".GG...GG.", "GLLG.GLLG", ".GGGSGGG.", "....S....", "....S...."], -5, -13, { G: "#22c57a", L: "#bbf7db", S: "#9ce635" }); break;
		case "antenna": _pc_sprite(["BB.......BB", "BW.......BW", "..M.....M..", "...M...M...", "...M...M..."], -6, -14, { B: "#28cde8", W: "#fff", M: "#e2eaf0" }); break;
		case "horns": _pc_sprite(["W...........W", "R...........R", "RR.........RR", ".RRR.....RRR.", "..DD.....DD.."], -7, -13, { W: "#fff1f3", R: "#ff576d", D: "#9f122e" }); break;
		case "mohawk": _pc_sprite(["...Y.Y...", ".Y.YRY.Y.", ".RYRRRYR.", "RRRRRRRRR", ".DDDDDDD."], -5, -14, { Y: "#fad652", R: "#f93369", D: "#9d1742" }); break;
		case "halo_ring": _pc_sprite([".YYYYYYY.", "YW.....WY", ".YYYYYYY."], -5, -15, { Y: "#fad652", W: "#fff" }); break;
	}
}
function _pc_face(A) {
	var eyeStyle = A[0], mouthStyle = A[1], armor = A[2], pal = A[3], lookX = A[4], lookY = A[5], blinking = A[6], K = "#080e10";
	if (eyeStyle == "cyborg") {
		var lens = blinking ? "#7f1d24" : "#f9334c";
		_pc_sprite([".MMMMMMMMMMMM.", "MLLLLLLLLLLLLM", "MLLWWLLLLLLLLM", "MLLLLLLLLLLLLM", ".MMMMM..MMMMM."], -7 + lookX, -4 + lookY, { M: "#cbdae1", L: lens, W: "#fee5e7" });
		_pc_sprite(["A", "M", "M"], 7 + lookX, -7 + lookY, { A: "#28cde8", M: "#cbdae1" });
	} else if (eyeStyle == "star") {
		var oxs = [-5, 1];
		for (var s = 0; s < 2; s++) _pc_sprite(blinking ? [".....", "YYYYY"] : ["..Y..", ".YWY.", "YYYYY", ".YYY.", ".Y.Y."], oxs[s] + lookX, -4 + lookY, { Y: "#f8c626", W: "#fff" });
	} else if (eyeStyle == "cyclops") {
		for (var ey = -4; ey <= 0; ey++) for (var ex = -3; ex <= 2; ex++) _pc_plot(ex + lookX, ey + lookY, blinking ? pal.shade : "#ffffff", 1);
		if (!blinking) { _pc_sprite(["PPPP", "PKKP", "PKKP", "PPPP"], -2 + lookX, -4 + lookY, { P: "#8b65ec", K: K }); _pc_plot(-1 + lookX, -3 + lookY, "#fff"); }
	} else if (eyeStyle == "classic") {
		var oxc = [-4, 2];
		for (var s2 = 0; s2 < 2; s2++) {
			var ex2 = oxc[s2] + lookX, ey2 = -3 + lookY;
			if (blinking) { _pc_plot(ex2, ey2 + 1, "#11262d"); _pc_plot(ex2 + 1, ey2 + 1, "#11262d"); continue; }
			for (var dy = 0; dy < 3; dy++) { _pc_plot(ex2, ey2 + dy, "#11262d"); _pc_plot(ex2 + 1, ey2 + dy, "#11262d"); }
			_pc_plot(ex2 + 1, ey2, "#ffffff");
		}
	} else {
		var oxe = [-5, 1];
		for (var idx = 0; idx < 2; idx++) {
			var ox = oxe[idx];
			if (eyeStyle == "pirate" && idx == 1) {
				for (var ii = -9; ii <= 8; ii++) _pc_plot(ii, round(-2.5 - ii * 0.35), K);
				_pc_sprite(["KKKKK", "KKWKK", "KWWWK", "KKWKK", ".KKK."], ox + lookX, -4 + lookY, { K: "#1f2d37", W: "#fff" });
				continue;
			}
			for (var ey3 = -4; ey3 <= 0; ey3++) for (var ex3 = 0; ex3 < 4; ex3++) {
				var corner = (ey3 == -4 || ey3 == 0) && (ex3 == 0 || ex3 == 3);
				if (!corner) {
					var isLid = eyeStyle == "sleepy" && ey3 <= -2;
					_pc_plot(ox + ex3 + lookX, ey3 + lookY, (blinking || isLid) ? pal.shade : "#ffffff", 1);
				}
			}
			if (eyeStyle == "sleepy") for (var q = 0; q < 4; q++) _pc_plot(ox + q + lookX, -2 + lookY, K);
			if (!blinking) {
				var pxOff = lookX > 0 ? 2 : (lookX < 0 ? 0 : 1);
				var pyOff = lookY > 0 ? -1 : (lookY < 0 ? -3 : -2);
				var pc = "#080e10";
				_pc_plot(ox + pxOff + lookX, pyOff + lookY, pc); _pc_plot(ox + pxOff + 1 + lookX, pyOff + lookY, pc);
				_pc_plot(ox + pxOff + lookX, pyOff + 1 + lookY, pc); _pc_plot(ox + pxOff + 1 + lookX, pyOff + 1 + lookY, pc);
				if (eyeStyle == "cute") _pc_plot(ox + pxOff + lookX, pyOff + lookY, "#ffffff");
			}
			if (eyeStyle == "angry") {
				_pc_plot(ox + (idx == 0 ? 2 : 0) + lookX, -5 + lookY, "#080e10");
				_pc_plot(ox + (idx == 0 ? 3 : 1) + lookX, -4 + lookY, "#080e10");
			}
		}
	}
	// 5. Boca
	var lx = lookX, ly = lookY, B = "#080e10";
	if (mouthStyle == "smile" && eyeStyle != "classic") { _pc_plot(-2 + lx, 2 + ly, B); _pc_plot(-1 + lx, 3 + ly, B); _pc_plot(lx, 3 + ly, B); _pc_plot(1 + lx, 2 + ly, B); }
	else if (mouthStyle == "flat") { for (var mx = -2; mx <= 1; mx++) _pc_plot(mx + lx, 3 + ly, B); }
	else if (mouthStyle == "open") {
		_pc_plot(-1 + lx, 2 + ly, B); _pc_plot(lx, 2 + ly, B);
		_pc_plot(-1 + lx, 3 + ly, "#9f122e"); _pc_plot(lx, 3 + ly, "#9f122e");
		_pc_plot(-1 + lx, 4 + ly, B); _pc_plot(lx, 4 + ly, B);
	} else if (mouthStyle == "cat") { _pc_plot(-2 + lx, 3 + ly, B); _pc_plot(-1 + lx, 2 + ly, B); _pc_plot(lx, 2 + ly, B); _pc_plot(1 + lx, 3 + ly, B); }
	else if (mouthStyle == "fangs") { for (var mx2 = -2; mx2 <= 1; mx2++) _pc_plot(mx2 + lx, 2 + ly, B); _pc_plot(-2 + lx, 3 + ly, "#ffffff"); _pc_plot(1 + lx, 3 + ly, "#ffffff"); }
	else if (mouthStyle == "zigzag") {
		_pc_plot(-3 + lx, 3 + ly, "#4ddb8f"); _pc_plot(-2 + lx, 2 + ly, B); _pc_plot(-1 + lx, 3 + ly, "#4ddb8f");
		_pc_plot(lx, 2 + ly, B); _pc_plot(1 + lx, 3 + ly, "#4ddb8f"); _pc_plot(2 + lx, 2 + ly, B);
	}
	// 6. Placas, esporas y sombreros
	if (armor) {
		var ap = [[-10, -6], [6, -6], [-10, 4], [6, 4]];
		for (var k = 0; k < 4; k++) _pc_sprite([".WW.", "WSSG", "SSGG", ".GG."], ap[k][0], ap[k][1], { W: "#f8fafc", S: "#94adb8", G: "#475f69" });
	}
}

/// opts: { anim, isEnemy, paletteOverride }
function drawPolishedPixelCell(xx, yy, radius, custom, aimAngle = 0, time = 0, opts = {}) {
	cv_save();
	var F = opts[$ "rasgos"];
	if (F == undefined) { F = _pc_rasgos(custom, opts); if (opts[$ "fijo"] != undefined) opts.rasgos = F; }
	var pal = F.pal, anim = opts[$ "anim"], isEnemy = F.isEnemy;
	var px = max(2, round(radius * 2 / 20));
	var bobY = (anim != undefined) ? round(sin(anim.bobPhase) * (px * 0.4)) : 0;
	var cx = round(xx), cy = round(yy) + bobY;
	var PC = global._pc;
	PC.cx = cx; PC.cy = cy; PC.px = px;
	var race = F.race, pattern = F.pattern, eyeStyle = F.eye, mouthStyle = F.mouth, hatStyle = F.hat;
	var K = "#080e10";

	// 1. Halo
	if (F.halo) {
		cv_alpha(0.18);
		cv_fill_style(isEnemy ? "#ff576d" : pal.halo);
		cv_circle(cx, cy, px * 12);
		cv_alpha(1);
	}
	// 2. Espículas y flagelo
	if (F.spines) {
		for (var i = 0; i < 8; i++) {
			var a = i * pi / 4, c = cos(a), n = sin(a);
			cv_begin();
			cv_move(cx + (c * 9 - n * 2.4) * px, cy + (n * 9 + c * 2.4) * px);
			cv_line(cx + (c * 15.5) * px, cy + (n * 15.5) * px);
			cv_line(cx + (c * 9 + n * 2.4) * px, cy + (n * 9 - c * 2.4) * px);
			cv_close();
			cv_fill_style("#fdeec4"); cv_stroke_style(K); cv_line_width(px); cv_stroke(); cv_fill();
		}
	}
	if (F.flag) {
		var ta = aimAngle + pi;
		cv_begin();
		for (var i2 = 0; i2 <= 12; i2++) {
			var d = 8 + i2 * 0.8, w = sin(time * 10 + i2 * 0.8) * 2.6 * (i2 / 12);
			cv_line(cx + (cos(ta) * d - sin(ta) * w) * px, cy + (sin(ta) * d + cos(ta) * w) * px);
		}
		cv_line_cap("round");
		cv_stroke_style(K); cv_line_width(px * 4); cv_stroke();
		cv_stroke_style(pal.highlight); cv_line_width(px * 2); cv_stroke();
	}
	// 3. Cuerpo
	var isHit = (anim != undefined) && anim.hitFlash > 0;
	var R = round(px * 9.6);
	cv_alpha(1);
	if (F.d == undefined) F.d = { race: race, pal: pal, isHit: isHit, isEnemy: isEnemy, pattern: pattern, R: R };
	F.d.isHit = isHit; F.d.R = R;
	stampPixel(isHit ? F.k1 : F.k0, R, aimAngle, time, cell_body_draw, F.d, false, cx, cy);

	// 4-6. Ojos, boca, placas y sombrero: se pintan una vez por combinación y se guardan como sprite
	var lookX = round(cos(aimAngle) * 1.1), lookY = round(sin(aimAngle) * 1.1);
	var blinking = (anim != undefined) && anim.isBlinking;
	var fi = (lookX + 1) * 3 + lookY + 1 + (blinking ? 9 : 0), fe = F.faces[fi];
	if (fe != undefined && fe.v == global.ATLAS_V) atlas_pintar(fe, cx - PC_FACE / 2 * px, cy - PC_FACE / 2 * px, px);
	else F.faces[fi] = _pc_stamp(eyeStyle + "|" + mouthStyle + "|" + string(lookX) + string(lookY) + (blinking ? "b" : "") + (F.armor ? "a" : "") + "|" + pal.shade, px, cx, cy, _pc_face, [eyeStyle, mouthStyle, F.armor, pal, lookX, lookY, blinking]);
	if (F.orbs) {
		for (var o = 0; o < 3; o++) {
			var aa = time * 2.2 + o * pi * 2 / 3 + 0.5;
			_pc_sprite([".G.", "GWG", ".G."], round(cos(aa) * 14) - 1, round(sin(aa) * 14) - 1, { G: "#4ade9a", W: "#f0fdf7" });
		}
	}
	if (hatStyle != "none") {
		if (F.hatE != undefined && F.hatE.v == global.ATLAS_V) atlas_pintar(F.hatE, cx - PC_FACE / 2 * px, cy - PC_FACE / 2 * px, px);
		else F.hatE = _pc_stamp("h|" + hatStyle, px, cx, cy, _pc_hat, [hatStyle]);
	}
	cv_alpha(1);
	cv_restore();
}

/// Cuerpo de la célula por raza (se dibuja dentro de stampPixel)
function cell_body_draw(tt, d) {
	var r = d.R, pal = d.pal, isHit = d.isHit, race = d.race, pattern = d.pattern;
	var tone = function(c, h) { return h ? "#fff" : c; };
	var grad = cv_radial(r * 0.2, -r * 0.35, r * 0.1, 0, 0, r * 1.15);
	grad.add(0, tone("#ffffff", isHit)); grad.add(0.3, tone(pal.highlight, isHit)); grad.add(1, tone(pal.main, isHit));
	var edge = tone(d.isEnemy ? "#ff576d" : pal.shade, isHit), wob = sin(tt * 6);
	var hl = tone(pal.highlight, isHit), mn = tone(pal.main, isHit), sh = tone(pal.shade, isHit);
	var RZ = { race: race, r: r, pal: pal, isHit: isHit, grad: grad, edge: edge, wob: wob, tt: tt };
	if (cell_race_body_new(RZ)) { }
	else if (race == "virus") {
		for (var k = 0; k < 10; k++) {
			var a = k / 10 * TAU + 0.31, xx = cos(a), yy = sin(a);
			artStroke(edge, 0.14 * r, xx * 0.8 * r, yy * 0.8 * r, xx * 1.15 * r, yy * 1.15 * r, xx * 1.45 * r, yy * 1.45 * r);
			artOval(hl, hl, xx * 1.5 * r, yy * 1.5 * r, 0.17 * r, 0.17 * r, 0.5);
		}
		artPolyShape(grad, edge, [[1.12, 0], [0.56, 0.97], [-0.56, 0.97], [-1.12, 0], [-0.56, -0.97], [0.56, -0.97]], r, r * 0.14);
		var qs = [[1.12, 0], [-0.56, 0.97], [-0.56, -0.97]];
		for (var q = 0; q < 3; q++) artStroke(edge, 0.05 * r, 0, 0, qs[q][0] / 2 * r, qs[q][1] / 2 * r, qs[q][0] * r, qs[q][1] * r);
	} else if (race == "parasite") {
		artStroke(edge, 0.24 * r, -1.2 * r, 0, -1.9 * r, wob * 0.8 * r, -2.5 * r, -wob * 0.45 * r);
		for (var s = -1; s <= 1; s += 2) artStroke(edge, 0.17 * r, 1.1 * r, s * 0.3 * r, 1.75 * r, s * 0.65 * r, 1.8 * r, s * 0.12 * r);
		cv_begin();
		for (var k2 = 0; k2 <= 64; k2++) {
			var a2 = k2 / 64 * TAU, ca = cos(a2);
			var m = 1.3 + (ca < 0 ? 0.25 * power(ca, 8) : 0), n = 0.72 * (1 + 0.2 * ca);
			cv_line(ca * m * r, sin(a2) * n * r);
		}
		cv_close(); art_end(grad, edge, r * 0.12);
		var xs = [-0.95, -0.7];
		for (var q2 = 0; q2 < 2; q2++) artStroke(edge, 0.06 * r, xs[q2] * r, -0.45 * r, (xs[q2] + 0.18) * r, 0, xs[q2] * r, 0.45 * r);
	} else if (race == "fungus") {
		for (var k3 = 0; k3 < 5; k3++) {
			var a3 = k3 / 5 * TAU + 0.6, x3 = cos(a3), y3 = sin(a3);
			artStroke(edge, 0.1 * r, x3 * r, y3 * r, (x3 * 1.45 - y3 * 0.25) * r, (y3 * 1.45 + x3 * 0.25) * r, x3 * 1.75 * r, y3 * 1.75 * r);
			artOval(hl, hl, x3 * 1.75 * r, (y3 * 1.75 + wob * 0.05) * r, 0.16 * r, 0.16 * r, 0.5);
		}
		cv_begin();
		for (var k4 = 0; k4 <= 64; k4++) { var a4 = k4 / 64 * TAU, m4 = 0.94 + abs(sin(a4 * 4)) * 0.3; cv_line(cos(a4) * m4 * r, sin(a4) * m4 * r); }
		cv_close(); art_end(grad, edge, r * 0.12);
		var fq = [[-0.6, -0.5], [0.55, 0.6], [-0.2, 0.7]];
		for (var q3 = 0; q3 < 3; q3++) artOval(hl, hl, fq[q3][0] * r, fq[q3][1] * r, 0.16 * r, 0.16 * r, 0.5);
	} else if (race == "leukocyte") {
		for (var k5 = 0; k5 < 20; k5++) { var a5 = k5 / 20 * TAU, c5 = (k5 mod 2) ? mn : hl; artOval(c5, c5, cos(a5) * 1.14 * r, sin(a5) * 1.14 * r, 0.19 * r, 0.19 * r, 0.5); }
		cv_begin();
		for (var k6 = 0; k6 <= 64; k6++) { var a6 = k6 / 64 * TAU; cv_line(cos(a6) * 1.13 * r, sin(a6) * 1.13 * r); }
		cv_close(); art_end(grad, edge, r * 0.12);
		var lq = [[-0.62, -0.38], [-0.75, 0.12], [-0.52, 0.55]];
		for (var q4 = 0; q4 < 3; q4++) artOval(sh, sh, lq[q4][0] * r, lq[q4][1] * r, 0.27 * r, 0.27 * r, 0.5);
	} else {
		var feet = [[0.35, 0.55], [2.2, 0.45], [3.5, 0.6], [5.0, 0.4]];
		cv_begin();
		for (var k7 = 0; k7 <= 64; k7++) {
			var a7 = k7 / 64 * TAU, m7 = 0.92;
			for (var f = 0; f < 4; f++) {
				var dd = arctan2(sin(a7 - feet[f][0]), cos(a7 - feet[f][0]));
				m7 += feet[f][1] * (1 + sin(tt * 5 + f * 2) * 0.3) * exp(-dd * dd * 14);
			}
			cv_line(cos(a7) * m7 * r, sin(a7) * m7 * r);
		}
		cv_close(); art_end(grad, edge, r * 0.12);
	}
	cv_stroke_style(tone("#ffffff", isHit)); cv_line_width(r * 0.07);
	cv_begin(); cv_ellipse(0, 0, r * 0.74, r * (race == "parasite" ? 0.5 : 0.74), 0, 0, TAU); cv_stroke();
	artOval(sh, sh, -0.4 * r, 0.08 * r, 0.29 * r, 0.29 * r, 0.5);
	var wt = tone("#ffffff", isHit);
	artOval(wt, wt, -0.33 * r, -0.01 * r, 0.09 * r, 0.09 * r, 0.5);
	for (var k8 = 0; k8 < 3; k8++) { var a8 = tt * 1.5 + k8 * 2.1; artOval(hl, hl, (-0.1 + cos(a8) * 0.3) * r, sin(a8) * 0.5 * r, 0.1 * r, 0.1 * r, 0.5); }
	cell_race_overlay_new(RZ);
	var ink = tone("rgba(8,14,16,.62)", isHit);
	var K = tone("#080e10", isHit);
	if (pattern == "spots") {
		var sp = [[-0.55, -0.48, .24], [0.5, 0.5, .26], [-0.25, 0.6, .17], [0.62, -0.35, .15], [-0.7, 0.2, .13]];
		for (var i = 0; i < 5; i++) artOval(ink, ink, sp[i][0] * r, sp[i][1] * r, sp[i][2] * r, sp[i][2] * r, 0.5);
	}
	if (pattern == "stripes") {
		var st = [-0.62, -0.1, 0.45];
		for (var i2 = 0; i2 < 3; i2++) artStroke(ink, r * 0.2, st[i2] * r, -r * 0.72, (st[i2] + 0.4) * r, 0, st[i2] * r, r * 0.72);
	}
	if (pattern == "neon") {
		var ne = [["rgba(8,247,228,.35)", .3], ["#08f7e4", .15], ["#fff", .05]];
		for (var i3 = 0; i3 < 3; i3++) { cv_stroke_style(tone(ne[i3][0], isHit)); cv_line_width(r * ne[i3][1]); cv_begin(); cv_arc(0, 0, r * 0.86, 0, TAU); cv_stroke(); }
	}
	if (pattern == "eightball") {
		artOval(K, K, 0, 0, 0.9 * r, 0.9 * r, 0.5);
		artOval(wt, wt, -0.45 * r, 0.4 * r, 0.36 * r, 0.36 * r, 0.5);
		cv_fill_style(K); cv_font("ps2p", r * 0.45); cv_text_align("center"); cv_text_baseline("middle"); cv_fill_text("8", -0.45 * r, 0.42 * r);
	}
	if (pattern == "galaxy") {
		var g1 = tone("rgba(34,16,110,.85)", isHit), g2 = tone("rgba(236,72,137,.7)", isHit), g3 = tone("rgba(79,193,238,.7)", isHit);
		artOval(g1, g1, 0, 0, 0.86 * r, 0.86 * r, 0.5); artOval(g2, g2, -0.3 * r, 0.3 * r, 0.42 * r, 0.28 * r, 0.5); artOval(g3, g3, 0.3 * r, -0.35 * r, 0.36 * r, 0.24 * r, 0.5);
		var gs = [[-0.6, -0.3], [0.1, -0.65], [0.55, 0.35], [-0.1, 0.6], [-0.45, 0.45]];
		for (var i4 = 0; i4 < 5; i4++) artOval(wt, wt, gs[i4][0] * r, gs[i4][1] * r, 0.07 * r, 0.07 * r, 0.5);
	}
	if (pattern == "golden") {
		var go = tone("rgba(243,191,28,.9)", isHit), gw = tone("rgba(255,255,255,.55)", isHit);
		artOval(go, go, 0, 0, 0.86 * r, 0.86 * r, 0.5); artOval(gw, gw, -0.35 * r, -0.45 * r, 0.3 * r, 0.16 * r, 0.5);
		var gq = [[0.5, -0.3], [-0.5, 0.4], [0.2, 0.6]];
		for (var i5 = 0; i5 < 3; i5++) {
			var qx = gq[i5][0], qy = gq[i5][1];
			artStroke("#fff", r * .08, (qx - .18) * r, qy * r, qx * r, qy * r, (qx + .18) * r, qy * r);
			artStroke("#fff", r * .08, qx * r, (qy - .18) * r, qx * r, qy * r, qx * r, (qy + .18) * r);
		}
	}
}
