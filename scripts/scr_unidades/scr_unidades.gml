/// scr_unidades — 1.5.22 / 1.9.66: aspecto propio de los súbditos (defensas aliadas y virus enemigos),
/// el arte de las 12 razas nuevas (6 jugables + 6 virus) y los efectos de los virus al recibir daño y al lisarse.

global.CELL_UNITS = ["anti", "neutro", "tcell", "bcell", "nk", "plaq"];
global.VIRUS_LOOK_IDS = ["corona", "phage", "adeno", "flu", "retro", "ebola"];
global.UNIT_LOOK_PAL = {
	neutro: ["#cfe0ff", "#8b65ec", "#ffffff"], plaq: ["#f8c96a", "#b7781f", "#ffedbd"],
	anti: ["#4fc1ee", "#1c6f9e", "#bfeaff"], tcell: ["#4a86e8", "#23458f", "#a9c8ff"], bcell: ["#4ddb8f", "#1d8a5c", "#bbf7db"], nk: ["#28cde8", "#10657a", "#c5f6ff"],
	phage: ["#c968ef", "#6f2a96", "#efc4ff"], corona: ["#ef4459", "#9f122e", "#ffa3ad"], adeno: ["#e0533d", "#8c2416", "#ffb09f"], ebola: ["#d63b7f", "#831546", "#ffa6cb"], retro: ["#9a4fc4", "#52206f", "#dcaaf2"], flu: ["#f9924d", "#a94b12", "#ffd0ad"]
};

function unitNumber(uid) {
	var s = string(uid), out = "";
	for (var i = 1; i <= string_length(s); i++) { var ch = string_char_at(s, i); if (ord(ch) >= 48 && ord(ch) <= 57) out += ch; }
	if (out == "") return 0;
	return real(string_copy(out, 1, 15));
}
function pickTwo(list) {
	var l = array_create(array_length(list));
	array_copy(l, 0, list, 0, array_length(list));
	var out = [];
	for (var k = 0; k < 2; k++) { var i = irandom(array_length(l) - 1); array_push(out, l[i]); array_delete(l, i, 1); }
	return out;
}
function rollMinionLooks() { ST.minionLooks = { ally: pickTwo(global.CELL_UNITS), enemy: pickTwo(global.VIRUS_LOOK_IDS) }; }
function minionLook(mn) {
	if (sget(ST, "minionLooks", undefined) == undefined) rollMinionLooks();
	return ST.minionLooks[$ mn.team == "enemy" ? "enemy" : "ally"][unitNumber(mn.id) mod 2];
}
/// Estadísticas propias del súbdito según su aspecto (raza o virus).
function initMinionStats(mn) {
	var ex = mn[$ "stats"];
	if (ex != undefined) return ex;
	var look = minionLook(mn), r = global.RACES[$ look] ?? global.VIRUS_STATS[$ look];
	var st = { look: look, speed: r.baseSpeed / 240, dmg: r.bulletDmg / 17, cadence: r.fireRate / 0.33, cap: round(40 * r.baseCap / 110),
		standoff: r.baseHp >= 150 ? 80 : (r.baseHp >= 122 ? 120 : 160) };
	mn.stats = st;
	var ratio = mn.maxHp > 0 ? mn.hp / mn.maxHp : 1;
	mn.maxHp = round(55 * r.baseHp / 130); mn.hp = mn.maxHp * ratio; mn.maxCargo = st.cap;
	return st;
}
global.unit_looks = {};
function drawUnitLook(look, xx, yy, radius, time, anim = undefined) {
	var U = global.unit_looks[$ look];
	if (U == undefined) {
		var P = global.UNIT_LOOK_PAL[$ look], virus = arr_includes(global.VIRUS_LOOK_IDS, look);
		U = { c: { race: look, skin: "classic", colorId: "race", eyeStyle: "classic", mouthStyle: virus ? "fangs" : "smile", brows: virus },
			o: { anim: undefined, fijo: true, paletteOverride: { main: P[0], shade: P[1], highlight: P[2], halo: P[0] } } };
		global.unit_looks[$ look] = U;
	}
	U.o.anim = anim;
	drawPolishedPixelCell(xx, yy, radius, U.c, 0, time, U.o);
}
/// Se dibujan con el doble de detalle y se reducen a la mitad: nítidas y algo menores que un jugador.
function drawMinionUnit(mn, time) {
	var st = mn[$ "stats"];
	cv_save(); cv_pose(mn.x, mn.y, 0, 0, 0, 0.5, 0.5);
	drawUnitLook(st != undefined ? st.look : minionLook(mn), 0, 0, 34, time);
	cv_restore();
}

/* Nado: la célula se estira y se inclina al avanzar y respira al estar quieta. Solo visual. */
function swimPose(e, time, fn, data) {
	var p = e[$ "_swim"];
	if (p == undefined) { p = { x: e.x, y: e.y, t: time, v: 0, lean: 0, ph: (e.x + e.y) mod 6.283 }; e._swim = p; }
	var dt = time - p.t;
	if (dt > 0) {
		var vx = (e.x - p.x) / dt, sp = point_distance(0, 0, vx, (e.y - p.y) / dt), k = min(1, dt * 10);
		p.v += (min(1, sp / 160) - p.v) * k;
		p.lean += (clamp(vx / 220, -1, 1) - p.lean) * k;
		p.ph += dt * (3 + p.v * 9);
		p.x = e.x; p.y = e.y; p.t = time;
	}
	var w = sin(p.ph) * (0.025 + 0.07 * p.v), foot = e.y + sget(e, "radius", 20);
	cv_save(); cv_pose(e.x, foot, e.x, foot, p.lean * 0.13, 1 - w, 1 + w);
	fn(data);
	cv_restore();
}

/* 1.9.66: los minions virus reaccionan como virus: la cápside se deforma y se agrieta, saltan espículas,
   los anticuerpos se les pegan y al morir se lisan soltando su ARN. Solo efectos: no cambia el daño. */
function virusColors(mn) { return global.UNIT_LOOK_PAL[$ minionLook(mn)] ?? global.UNIT_LOOK_PAL.corona; }
function virusBit(type, xx, yy, a, sp, life, color, size) {
	if (!is_array(sget(ST, "virusFx", undefined))) ST.virusFx = [];
	if (array_length(ST.virusFx) >= 160) array_delete(ST.virusFx, 0, 1);
	array_push(ST.virusFx, { type: type, x: xx, y: yy, vx: cos(a) * sp, vy: sin(a) * sp, a: a, spin: (random(1) - 0.5) * 12, life: life, max: life, color: color, size: size });
}
function virusAudible(mn) { return isPointVisibleToAlly(mn.x, mn.y) && inViewPad(mn.x, mn.y, 40); }
function virusTrack(mn) {
	if (mn.team != "enemy") return;
	var lost = sget(mn, "vMax", -1) == mn.maxHp ? sget(mn, "vHp", mn.hp) - mn.hp : 0;
	mn.vHp = mn.hp; mn.vMax = mn.maxHp;
	if (lost > 0) mn.vPend = sget(mn, "vPend", 0) + lost;
	var t = ST.timeElapsed;
	if (!(sget(mn, "vPend", 0) > 0) || t - sget(mn, "vHit", -9) < 0.14) return;   // el daño continuo no dispara un efecto por fotograma
	mn.vPend = 0; mn.vHit = t;
	var dir = sget(mn, "vDir", undefined) ?? random(6.283), C = virusColors(mn);
	for (var i = 0; i < 3; i++) virusBit("spike", mn.x, mn.y, dir + pi + (random(1) - 0.5) * 2.2, 80 + random(90), 0.55, i ? C[0] : C[2], 7);
	for (var j = 0; j < 4; j++) virusBit("drop", mn.x, mn.y, dir + (random(1) - 0.5) * 1.6, 50 + random(110), 0.4, "#b6f23a", 2 + random(2.5));
	if (virusAudible(mn)) sfx_play("virusHit");
}
function virusBurst(mn) {
	if (mn.team != "enemy" || !isPointVisibleToAlly(mn.x, mn.y)) return;
	var C = virusColors(mn);
	virusBit("goo", mn.x, mn.y, 0, 0, 1.8, "#8fd12a", 20);
	virusBit("ring", mn.x, mn.y, 0, 0, 0.35, C[2], 16);
	for (var i = 0; i < 7; i++) virusBit("shard", mn.x, mn.y, i * 0.9 + random(0.5), 70 + random(90), 0.8, (i mod 2) ? C[0] : C[1], 6 + random(3));
	for (var j = 0; j < 6; j++) virusBit("spike", mn.x, mn.y, j * 1.05 + random(0.4), 110 + random(100), 0.75, C[2], 8);
	for (var k = 0; k < 4; k++) virusBit("rna", mn.x, mn.y, k * 1.57 + random(1), 25 + random(45), 1.2, (k mod 2) ? "#ffe36e" : "#b6f23a", 20 + random(8));
	if (virusAudible(mn)) sfx_play("virusPop");
}
function updateVirusFx(dt) {
	if (!is_array(sget(ST, "virusFx", undefined))) { ST.virusFx = []; return; }
	var F = ST.virusFx, drag = power(0.91, dt * 60);
	for (var i = array_length(F) - 1; i >= 0; i--) {
		var f = F[i];
		f.x += f.vx * dt; f.y += f.vy * dt; f.vx *= drag; f.vy *= drag; f.a += f.spin * dt; f.life -= dt;
		if (f.life <= 0) array_delete(F, i, 1);
	}
}
function drawVirusFx() {
	if (!is_array(sget(ST, "virusFx", undefined))) return;
	var F = ST.virusFx;
	for (var i = 0; i < array_length(F); i++) { var f = F[i];
		if (!inViewPad(f.x, f.y, 60) || !isPointVisibleToAlly(f.x, f.y)) continue;
		var k = f.life / f.max, z = f.size;
		cv_save(); cv_translate(f.x, f.y - liftAt(f.x, f.y)); cv_alpha(min(1, k * 1.8));
		cv_fill_style(f.color); cv_stroke_style(f.color); cv_line_width(2); cv_line_cap("round"); cv_begin();
		if (f.type == "goo") {
			cv_alpha(k * 0.4);
			for (var g = 0; g < 6; g++) { var d = g ? z * 0.6 : 0, rr = g ? z * 0.32 : z * 0.65; cv_move(cos(g * 1.26) * d + rr, sin(g * 1.26) * d * 0.6); cv_arc(cos(g * 1.26) * d, sin(g * 1.26) * d * 0.6, rr, 0, 6.283); }
			cv_fill();
		} else if (f.type == "ring") {
			cv_line_width(4 * k); cv_arc(0, 0, z + (1 - k) * 28, 0, 6.283); cv_stroke();
		} else if (f.type == "drop") {
			cv_arc(0, 0, z * (0.4 + k * 0.6), 0, 6.283); cv_fill();
		} else if (f.type == "rna") {   // hebra que serpentea
			cv_rotate(f.a * 0.2);
			for (var s = 0; s <= 8; s++) { var px = (s / 8 - 0.5) * z, py = sin(s * 1.5 + f.life * 18) * 4; if (s == 0) cv_move(px, py); else cv_line(px, py); }
			cv_stroke();
		} else {
			cv_rotate(f.a);
			if (f.type == "spike") { cv_move(-z / 2, 0); cv_line(z / 2, 0); cv_stroke(); cv_begin(); cv_arc(z / 2, 0, 2.6, 0, 6.283); cv_fill(); }
			else { cv_move(z, 0); cv_line(-z * 0.4, z * 0.7); cv_line(-z * 0.6, -z * 0.5); cv_close(); cv_fill(); cv_stroke_style("#080e10"); cv_line_width(1.2); cv_stroke(); }
		}
		cv_restore();
	}
}
/* Virus vivo: retrocede y vibra al recibir el golpe, se agrieta según el daño y carga anticuerpos. */
function drawVirusBody(mn, time, fn, data) {
	if (mn.team != "enemy") { fn(data); return; }
	var age = time - sget(mn, "vHit", -9), k = max(0, 1 - age / 0.22), dir = sget(mn, "vDir", 0);
	cv_save();
	if (k > 0) {
		cv_translate(mn.x + cos(dir) * 5 * k + sin(time * 90) * 2.5 * k, mn.y + sin(dir) * 5 * k);
		cv_rotate(dir); cv_scale(1 - 0.28 * k, 1 + 0.2 * k); cv_rotate(-dir); cv_translate(-mn.x, -mn.y);
	}
	fn(data);
	var hurt = 1 - mn.hp / (mn.maxHp != 0 ? mn.maxHp : 55);
	cv_line_cap("round");
	if (k > 0) { cv_alpha(k * 0.55); cv_fill_style("#eaff8a"); cv_begin(); cv_arc(mn.x, mn.y, mn.radius * 1.15, 0, 6.283); cv_fill(); cv_alpha(1); }
	var n = min(4, floor(hurt * 5)), R = mn.radius;
	for (var i = 0; i < n; i++) {
		var a = unitNumber(mn.id) + i * 2.3;
		for (var pass = 0; pass < 2; pass++) {
			cv_stroke_style(pass ? "#b6f23a" : "#080e10"); cv_line_width(pass ? 1.2 : 3);
			cv_begin(); cv_move(mn.x + cos(a) * R, mn.y + sin(a) * R); cv_line(mn.x + cos(a + 0.45) * R * 0.55, mn.y + sin(a + 0.45) * R * 0.55); cv_line(mn.x + cos(a - 0.1) * R * 0.2, mn.y + sin(a - 0.1) * R * 0.2); cv_stroke();
		}
	}
	var ab = sget(mn, "antibodies", []);
	for (var j = 0; j < array_length(ab); j++) {   // la «Y» queda con los brazos hacia la cápside
		var aa = ab[j] + sin(time * 4 + j) * 0.08, d = mn.radius + 5;
		cv_save(); cv_translate(mn.x + cos(aa) * d, mn.y + sin(aa) * d); cv_rotate(aa);
		cv_begin(); cv_move(6, 0); cv_line(0, 0); cv_line(-4, -4); cv_move(0, 0); cv_line(-4, 4);
		cv_stroke_style("#080e10"); cv_line_width(4); cv_stroke(); cv_stroke_style("#bfeaff"); cv_line_width(2); cv_stroke();
		cv_restore();
	}
	cv_restore();
}

// ---------- arte de las razas nuevas (dentro de stampPixel, ver cell_body_draw) ----------
function _rz_oval(D, c, xx, yy, rx, ry) { var t = D.isHit ? "#fff" : c; artOval(t, t, xx * D.r, yy * D.r, rx * D.r, ry * D.r, 0.5); }
function _rz_line(D, w, x1, y1, qx, qy, x2, y2, col = undefined) { var r = D.r; artStroke(col ?? D.edge, w * r, x1 * r, y1 * r, qx * r, qy * r, x2 * r, y2 * r); }
function _rz_spin(D, n, steps = 1) { return D.tt / 1.048 * steps * TAU / n; }
/// Cuerpo circular deformado: kind 0 círculo (sx,sy), 1 plaqueta, 2 gripe
function _rz_body(D, sx, sy, kind = 0) {
	var r = D.r;
	cv_begin();
	for (var k = 0; k <= 64; k++) {
		var a = k / 64 * TAU, m = sx, n = sy;
		if (kind == 1) { m = 0.95 + 0.38 * power(abs(cos(a * 3 + D.wob * 0.15)), 6); n = m * 0.85; }
		else if (kind == 2) { m = 1.02 + 0.05 * sin(a * 3 + D.tt * 4); n = m; }
		cv_line(cos(a) * m * r, sin(a) * n * r);
	}
	cv_close(); art_end(D.grad, D.edge, r * 0.12);
}
function _rz_poly(D, fill, pts, w) { cv_begin(); artPoly(pts, D.r); art_end(fill, D.edge, w * D.r); }
function _rz_Y(D, xx, yy, dx, dy, s, w, c = undefined) {
	var e = D.isHit ? "#fff" : (c ?? D.edge), mx = xx + dx * s, my = yy + dy * s;
	_rz_line(D, w, xx, yy, (xx + mx) / 2, (yy + my) / 2, mx, my, e);
	var ax = mx + (dx - dy * 0.8) * s, ay = my + (dy + dx * 0.8) * s, bx = mx + (dx + dy * 0.8) * s, by = my + (dy - dx * 0.8) * s;
	_rz_line(D, w, mx, my, (mx + ax) / 2, (my + ay) / 2, ax, ay, e);
	_rz_line(D, w, mx, my, (mx + bx) / 2, (my + by) / 2, bx, by, e);
}
/// Devuelve true si dibujó el cuerpo de una raza nueva.
function cell_race_body_new(D) {
	var race = D.race, r = D.r, P = D.pal, wob = D.wob, tt = D.tt;
	var hl = D.isHit ? "#fff" : P.highlight, mnc = D.isHit ? "#fff" : P.main, shc = D.isHit ? "#fff" : P.shade;
	switch (race) {
		case "neutro": {
			var sp = _rz_spin(D, 14, 2);
			for (var k = 0; k < 14; k++) { var a = k / 14 * TAU + sp; _rz_oval(D, (k mod 2) ? P.main : P.highlight, cos(a) * 1.1, sin(a) * 1.1, 0.22, 0.22); }
			_rz_body(D, 1.1, 1.1);
			_rz_oval(D, P.shade, -0.55, -0.6, 0.3, 0.25); _rz_oval(D, P.shade, 0, -0.72, 0.3, 0.25); _rz_oval(D, P.shade, 0.55, -0.55, 0.3, 0.25);
			return true; }
		case "plaq": _rz_body(D, 1, 1, 1); return true;
		case "anti": {
			for (var s = -1; s <= 1; s += 2) {
				var xx = s * (1.55 + wob * 0.06), yy = -1.45;
				_rz_line(D, 0.62, 0, 0, xx * 0.5, yy * 0.5, xx, yy);
				artStroke(mnc, 0.38 * r, 0, 0, xx * 0.5 * r, yy * 0.5 * r, xx * r, yy * r);
				_rz_oval(D, P.highlight, xx, yy, 0.25, 0.25);
			}
			_rz_line(D, 0.66, 0, 0, 0, 0.9, 0, 1.75);
			artStroke(mnc, 0.42 * r, 0, 0, 0, 0.9 * r, 0, 1.75 * r);
			_rz_body(D, 1, 1);
			return true; }
		case "tcell": {
			var sp2 = _rz_spin(D, 8);
			for (var k2 = 0; k2 < 8; k2++) { var a2 = k2 / 8 * TAU + 0.39 + sp2, c2 = cos(a2), s2 = sin(a2); _rz_Y(D, c2 * 0.9, s2 * 0.9, c2, s2, 0.38, 0.13); }
			_rz_body(D, 1.05, 1.05);
			_rz_oval(D, P.shade, 0.05, 0.15, 0.72, 0.68); _rz_oval(D, P.main, 0.15, 0.08, 0.55, 0.52);
			return true; }
		case "bcell": {
			var sp3 = _rz_spin(D, 5);
			for (var k3 = 0; k3 < 5; k3++) { var a3 = k3 / 5 * TAU - 1.57 + wob * 0.06 + sp3, c3 = cos(a3), s3 = sin(a3); _rz_Y(D, c3 * 0.95, s3 * 0.95, c3, s3, 0.48, 0.15, P.highlight); }
			_rz_body(D, 1, 1);
			return true; }
		case "nk": {
			var sp4 = _rz_spin(D, 9);
			for (var k4 = 0; k4 < 9; k4++) { var a4 = k4 / 9 * TAU + sp4, c4 = cos(a4), s4 = sin(a4);
				_rz_poly(D, hl, [[c4 * 1.6, s4 * 1.6], [c4 * 0.9 - s4 * 0.3, s4 * 0.9 + c4 * 0.3], [c4 * 0.9 + s4 * 0.3, s4 * 0.9 - c4 * 0.3]], 0.1); }
			_rz_body(D, 1.05, 1.05);
			var sp5 = _rz_spin(D, 6);
			for (var k5 = 0; k5 < 6; k5++) { var a5 = k5 / 6 * TAU - tt + sp5; _rz_oval(D, "#ffe08a", cos(a5) * 0.62, sin(a5) * 0.62, 0.12, 0.12); }
			return true; }
		case "phage": {
			for (var s6 = -1; s6 <= 1; s6 += 2) { var os = [0.45, 1.05];
				for (var o = 0; o < 2; o++) _rz_line(D, 0.17, 0, 1.3, s6 * os[o], 1.0 + (o ? wob : -wob) * 0.1, s6 * (os[o] + 0.35), 2); }
			_rz_line(D, 0.42, 0, 0.7, 0, 1, 0, 1.45);
			_rz_poly(D, D.grad, [[0, -1.35], [1.1, -0.68], [1.1, 0.55], [0, 1.1], [-1.1, 0.55], [-1.1, -0.68]], 0.14);
			return true; }
		case "corona": {
			var sp7 = _rz_spin(D, 9);
			for (var k7 = 0; k7 < 9; k7++) { var a7 = k7 / 9 * TAU + sp7, c7 = cos(a7), s7 = sin(a7);
				_rz_line(D, 0.2, c7 * 0.8, s7 * 0.8, c7 * 1.2, s7 * 1.2, c7 * 1.45, s7 * 1.45); _rz_oval(D, P.highlight, c7 * 1.58, s7 * 1.58, 0.3, 0.3); }
			_rz_body(D, 1.08, 1.08);
			return true; }
		case "adeno": {
			var sp8 = _rz_spin(D, 6);
			for (var k8 = 0; k8 < 6; k8++) { var a8 = k8 / 6 * TAU + sp8, c8 = cos(a8), s8 = sin(a8);
				_rz_line(D, 0.09, c8, s8, c8 * 1.4, s8 * 1.4, c8 * 1.75, s8 * 1.75); _rz_oval(D, "#ffd166", c8 * 1.78, s8 * 1.78, 0.2, 0.2); }
			var hx = [];
			for (var h = 0; h < 6; h++) array_push(hx, [cos(h * TAU / 6) * 1.22, sin(h * TAU / 6) * 1.22]);
			_rz_poly(D, D.grad, hx, 0.14);
			for (var k9 = 0; k9 < 6; k9++) { var a9 = k9 / 6 * TAU + sp8, c9 = cos(a9), s9 = sin(a9); _rz_line(D, 0.05, 0, 0, c9 * 0.6, s9 * 0.6, c9 * 1.2, s9 * 1.2); }
			return true; }
		case "ebola": {
			cv_line_cap("round");
			for (var pass = 0; pass < 2; pass++) {
				cv_begin(); cv_move(-0.4 * r, 0.3 * r); cv_bezier(-1.6 * r, (1.4 + wob * 0.25) * r, -2.3 * r, -0.2 * r, -1.7 * r, -0.9 * r);
				cv_stroke_style(pass ? mnc : D.edge); cv_line_width((pass ? 0.52 : 0.8) * r); cv_stroke();
			}
			_rz_body(D, 1, 0.92);
			_rz_oval(D, P.highlight, -1.55, 0.62, 0.13, 0.13); _rz_oval(D, P.highlight, -1.85, -0.5, 0.13, 0.13);
			return true; }
		case "retro": {
			var spa = _rz_spin(D, 12);
			for (var ka = 0; ka < 12; ka++) { var aa = ka / 12 * TAU - tt * 0.4 + spa, ca = cos(aa), sa = sin(aa);
				_rz_line(D, 0.12, ca, sa, ca * 1.2, sa * 1.2, ca * 1.4, sa * 1.4); _rz_oval(D, "#f5e663", ca * 1.45, sa * 1.45, 0.17, 0.17); }
			_rz_body(D, 1.15, 1.15);
			_rz_poly(D, shc, [[-0.62, -0.55], [0.62, -0.55], [0.22, 0.85], [-0.22, 0.85]], 0.08);
			return true; }
		case "flu": {
			var spb = _rz_spin(D, 14), yel = D.isHit ? "#fff" : "#ffd166";
			for (var kb = 0; kb < 14; kb++) { var ab = kb / 14 * TAU + spb, cb = cos(ab), sb = sin(ab);
				_rz_line(D, 0.13, cb * 0.8, sb * 0.8, cb * 1.2, sb * 1.2, cb * 1.5, sb * 1.5);
				if (kb mod 2) { cv_begin(); cv_rect((cb * 1.55 - 0.17) * r, (sb * 1.55 - 0.17) * r, 0.34 * r, 0.34 * r); art_end(yel, D.edge, r * 0.08); }
				else _rz_oval(D, P.highlight, cb * 1.52, sb * 1.52, 0.13, 0.13); }
			_rz_body(D, 1, 1, 2);
			return true; }
	}
	return false;
}
/// Detalles encima del núcleo (después de la membrana interior y las vesículas).
function cell_race_overlay_new(D) {
	var race = D.race, r = D.r, P = D.pal, wob = D.wob;
	var hit = D.isHit;
	switch (race) {
		case "anti":
			for (var s = -1; s <= 1; s += 2) { artStroke(hit ? "#fff" : "#e8faff", 0.11 * r, s * 0.95 * r, -1.1 * r, s * 1.15 * r, -1.3 * r, s * 1.35 * r, -1.5 * r); _rz_oval(D, P.shade, s * 0.82, -0.78, 0.1, 0.1); }
			_rz_oval(D, "#e8faff", 0, 1.3, 0.09, 0.09); _rz_oval(D, "#e8faff", 0, 1.55, 0.09, 0.09);
			break;
		case "tcell": {
			var sp = _rz_spin(D, 8);
			for (var k = 0; k < 8; k++) { var a = k / 8 * TAU + 0.39 + sp; _rz_oval(D, "#ffd166", cos(a) * 1.45, sin(a) * 1.45, 0.1, 0.1); }
			_rz_poly(D, hit ? "#fff" : "#ffd166", [[0, -0.98], [0.2, -0.72], [0, -0.48], [-0.2, -0.72]], 0.07);
			break; }
		case "bcell": {
			var sp2 = _rz_spin(D, 5);
			for (var k2 = 0; k2 < 5; k2++) { var a2 = k2 / 5 * TAU - 1.57 + wob * 0.06 + sp2; _rz_oval(D, "#ffd166", cos(a2) * 1.43, sin(a2) * 1.43, 0.12, 0.12); }
			_rz_oval(D, "#eafff4", 0.55, 0.35, 0.09, 0.09); _rz_oval(D, "#eafff4", 0.3, 0.64, 0.09, 0.09); _rz_oval(D, "#eafff4", -0.2, 0.72, 0.09, 0.09);
			break; }
		case "nk": {
			var q = [[0.56, 0.28], [0.25, 0.62], [-0.55, 0.52], [-0.05, -0.66], [0.6, -0.3]], fc = hit ? "#fff" : "#ff7a8a";
			for (var i = 0; i < 5; i++) artOval(fc, D.edge, q[i][0] * r, q[i][1] * r, 0.13 * r, 0.13 * r, r * 0.05);
			break; }
		case "phage":
			artStroke(hit ? "#fff" : "#f6ddff", 0.08 * r, 0, -1.16 * r, -0.45 * r, -0.9 * r, -0.9 * r, -0.6 * r);
			_rz_oval(D, "#ffd166", 0, -1.02, 0.09, 0.09); _rz_oval(D, "#ffd166", 0.85, 0.42, 0.09, 0.09); _rz_oval(D, "#ffd166", -0.85, 0.42, 0.09, 0.09);
			break;
		case "corona": {
			var sp3 = _rz_spin(D, 9);
			for (var k3 = 0; k3 < 9; k3++) { var a3 = k3 / 9 * TAU + sp3, c3 = cos(a3), s3 = sin(a3); _rz_oval(D, "#fff", c3 * 1.53 - 0.07, s3 * 1.53 - 0.08, 0.08, 0.08); _rz_oval(D, P.main, c3 * 1.63, s3 * 1.63, 0.11, 0.11); }
			break; }
		case "adeno":
			artStroke(hit ? "#fff" : "#ffd8cc", 0.08 * r, -0.92 * r, 0, -0.7 * r, -0.45 * r, -0.46 * r, -0.86 * r);
			_rz_oval(D, P.shade, 0.62, 0.55, 0.11, 0.11); _rz_oval(D, P.shade, -0.62, 0.55, 0.11, 0.11); _rz_oval(D, P.shade, 0, -0.9, 0.11, 0.11);
			break;
		case "ebola":
			_rz_oval(D, "#ffd4e6", -1.2, 0.82, 0.08, 0.08); _rz_oval(D, "#ffd4e6", -1.9, 0.05, 0.08, 0.08);
			artStroke(hit ? "#fff" : "#ffa6cb", 0.09 * r, -0.65 * r, 0.68 * r, -1.3 * r, 1.05 * r, -1.72 * r, 0.35 * r);
			break;
		case "retro":
			for (var s4 = -1; s4 <= 1; s4 += 2) artStroke(hit ? "#fff" : "#f5e663", 0.08 * r, s4 * 0.95 * r, -0.45 * r, s4 * 0.55 * r, 0, s4 * 0.9 * r, 0.45 * r);
			break;
		case "flu":
			_rz_oval(D, "#ffe3b0", 0.55, 0.32, 0.11, 0.11); _rz_oval(D, "#ffe3b0", 0.3, 0.62, 0.11, 0.11); _rz_oval(D, "#ffe3b0", -0.55, 0.5, 0.11, 0.11);
			break;
		case "neutro": {
			var q2 = [[0.5, 0.3], [0.65, -0.02], [0.28, 0.62], [-0.6, 0.55], [0.05, 0.72]];
			for (var i2 = 0; i2 < 5; i2++) _rz_oval(D, "#b79cf5", q2[i2][0], q2[i2][1], 0.08, 0.08);
			artStroke(hit ? "#fff" : P.shade, 0.09 * r, -0.55 * r, -0.6 * r, 0, -0.95 * r, 0.55 * r, -0.55 * r);
			break; }
		case "plaq":
			for (var k5 = 0; k5 < 3; k5++) { var a5 = k5 / 3 * TAU + _rz_spin(D, 3); artOval(hit ? "#fff" : P.highlight, D.edge, cos(a5) * 1.65 * r, sin(a5) * 1.65 * r, 0.14 * r, 0.11 * r, r * 0.07); }
			break;
	}
}
