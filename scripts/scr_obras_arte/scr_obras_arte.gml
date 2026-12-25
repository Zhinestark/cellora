/// scr_obras_arte — Arte de las obras del Ingeniero, el centinela y el nodo (1.5.26, 1.9.x), sombras,
/// rótulos que no se pisan y el repaso de profundidad (las obras tapan a quien está detrás).

global.ENG_LN = "rgba(9,24,29,.92)";
global.labelBoxes = [];

function floorShadow(xx, yy, r) { cv_fill_style("rgba(0,8,12,.42)"); cv_begin(); cv_ellipse(xx, yy, r * 0.95, r * 0.32, 0, 0, TAU); cv_fill(); }
function hopShadow(xx, yy, r, z) { floorShadow(xx, yy, r * max(.45, 1 - z / 110)); }

// ---------- rótulos ----------
function label_push(xx, yy, w, h) { array_push(global.labelBoxes, [xx, yy, w, h]); }
/// 1.9.32: cada rótulo reserva su franja; el siguiente que caiga encima se desplaza (dir -1 sube, 1 baja).
function labelY(xx, yy, w, h, dir) {
	var L = global.labelBoxes, n = array_length(L);
	for (var i = 0; i < 6; i++) {
		var hitb = false;
		for (var j = 0; j < n; j++) { var b = L[j]; if (abs(b[0] - xx) < (b[2] + w) / 2 && abs(b[1] - yy) < (b[3] + h) / 2) { hitb = true; break; } }
		if (!hitb) break;
		yy += dir * h;
	}
	label_push(xx, yy, w, h);
	return yy;
}

// ---------- hojas ING_ART / ROL_ART ----------
function ing_spr(key) { var s = asset_get_index("spr_ing_" + key); return s; }
function ingBlit(spr, sx, sy, w, h, dx, dy, flash) { cv_draw_sprite_part(spr, sx, sy, w, h, dx, dy, w * 2, h * 2, flash); }
function rolFrame(spr, col, xx, yy, ay, flash) { ingBlit(spr, col * 64, 0, 64, 72, round(xx) - 64, round(yy) - ay * 2, flash); }
function rol_spr(key) { return asset_get_index("spr_rol_" + key); }
/// Dibuja la obra con su arte. Devuelve su altura sobre el ancla, o 0 si no tiene hoja propia.
function drawIngArt(org, ox, oy, flash) {
	var t = ST.timeElapsed, k = org.team == "enemy" ? "r" : "a";
	if (org.type == "warehouse") {
		var dep = org.depositPulse > 0;
		var real_f = clamp(org.storedBiomass / (org.capacity != 0 ? org.capacity : global.SPECIAL_BUILDS.warehouse.capacity), 0, 1);
		var dt = clamp(t - (org[$ "_t"] ?? t), 0, 0.1); org._t = t;
		var fl0 = org[$ "_fill"];
		org._fill = fl0 == undefined ? real_f : fl0 + (real_f - fl0) * min(1, dt * 4);
		var col = dep ? clamp(floor((0.8 - org.depositPulse) / 0.8 * 6), 0, 5) : floor(t * 8 / 1.048) mod 8;
		cv_fill_style("rgba(0,0,0,.3)"); cv_begin(); cv_ellipse(ox, oy + 40, 52, 16, 0, 0, TAU); cv_fill();
		ingBlit(ing_spr((dep ? "wd" : "wl") + k), col * 64, round(org._fill * 16) * 64, 64, 64, ox - 64, oy - 80, flash);
		return 70;
	}
	if (org.type == "colony") {
		var soil = ing_spr("s_" + ST.mapTheme);
		if (soil < 0) soil = spr_ing_s_abismo;
		ingBlit(soil, 0, 0, 64, 48, ox - 64, oy - 48, false);
		var dp = t - (org[$ "_dep"] ?? -9), on = dp >= 0 && dp < 0.6;
		var c2 = on ? floor(dp / 0.1) : (floor(t / 0.15) + round(abs(org.x + org.y))) mod 8, sh = ing_spr((on ? "cd" : "cr") + k);
		for (var row = 0; row < 2; row++) ingBlit(sh, c2 * 64, row * 48, 64, 48, ox - 64, oy - 48, flash);
		return 48;
	}
	if (org.type != "turret" && org.type != "heal") return 0;
	var mom = org.team == "enemy" ? ST.enemyMother : ST.allyMother;
	var e = clamp((mom != undefined ? mom.stage : 2) - 1, 1, 3);
	if (org.type == "turret") {
		// Al construir sale del suelo; al evolucionar la Madre crece desde su etapa anterior
		var est = org[$ "_est"];
		if (est != e) { org._gfrom = est == undefined ? 0 : (est > e ? e * 12 : est * 12); org._est = e; org._grow = t; }
		var fila = mom != undefined ? (((round(arctan2(mom.y - org.y, mom.x - org.x) / (pi / 3)) mod 6) + 6) mod 6) : 0;
		var cg = org._gfrom + floor((t - org._grow) * 12);
		ingBlit(spr_ing_ts, (e - 1) * 72, fila * 72, 72, 72, ox - 72, oy - 96, false);
		if (cg < e * 12) {   // hoja de crecimiento partida en dos bloques de 19 columnas
			var half = cg >= 19;
			ingBlit(ing_spr("tg" + k), (half ? cg - 19 : cg) * 72, fila * 72 + (half ? 432 : 0), 72, 72, ox - 72, oy - 96, flash);
		} else ingBlit(ing_spr("t" + string(e) + k), (floor(t * 8) mod 8) * 72, fila * 72, 72, 72, ox - 72, oy - 96, flash);
		return e == 1 ? 58 : (e == 2 ? 74 : 86);
	}
	if (org[$ "_est"] != e) { org._grow = org[$ "_est"] == e - 1 ? t : -9; org._est = e; }
	var gp = floor((t - org._grow) / 0.09), cp = floor((t - (org[$ "_cure"] ?? -9)) / 0.09);
	var key = "h" + string(e), ch = floor(t / 0.15) mod 8;
	if (e > 1 && gp >= 0 && gp < 14) { key = "g" + string(e - 1); ch = gp; }
	else if (cp >= 0 && cp < 12) { key = "c" + string(e); ch = cp; }
	ingBlit(ing_spr(key), ch * 96, 0, 96, 96, ox - 96, oy - 140, flash);
	return e == 1 ? 60 : (e == 2 ? 76 : 90);
}
function drawBeaconArt(bc) {
	var k = bc.team == "enemy" ? "r" : "a", t = ST.timeElapsed;
	if (bc.alert > 0 && !sget(bc, "_al", false)) bc._det = t;
	bc._al = bc.alert > 0;
	var xx = bc[$ "px"] ?? bc.x, yy = bc[$ "py"] ?? bc.y, idl = sget(bc, "idle", 0);
	var det = floor((t - (bc[$ "_det"] ?? -9)) * 12), open = floor((t - (bc[$ "_op"] ?? -9)) * 10), key, col;
	if (sget(bc, "closed", false)) {
		var c = floor((t - bc._cl) * 14);
		if (c < 6) { key = "bc"; col = max(0, c); } else { key = "bz"; col = floor(t * 8) mod 8; }
	} else if (open >= 0 && open < 6) { key = "ba"; col = open; }
	else if (bc._al && det >= 0 && det < 8) { key = "bd"; col = det; }
	else if (sget(bc, "moving", false)) { key = bc.dir == "N" ? "b_n_" : "b_s_"; col = floor(t * 10) mod 8; }   // de lado se ve igual que arriba y abajo
	else if (bc._al || idl == 2) { key = "bv"; col = floor(t * 7) mod 12; }
	else if (idl == 1) { key = "bo"; col = floor(t * 7) mod 16; }
	else { key = "bf"; col = floor(t * 10) mod 12; }
	// 1.9.64: el centinela también salta lo saltable; la sombra queda en el suelo
	var e = bc[$ "_hopE"];
	if (e == undefined) { e = { radius: 30, x: xx, y: yy, team: bc.team }; bc._hopE = e; }
	e.x = xx; e.y = yy;
	global.hopSelf = bc; var z = hopOf(e).z; global.hopSelf = undefined; bc._air = z > 10;
	rolFrame(spr_rol_bs, 0, xx, yy, 68, false);
	rolFrame(rol_spr(key + k), col, xx, yy - z, 68, bc.hitFlash > 0);
}
/// Postes-ojo sobre el borde de la zona vigilada (uno cada ~140 unidades)
function beacon_marker_spr(bc) { return rol_spr(((bc.alert > 0 || sget(bc, "closed", false)) ? "ma" : "mg") + (bc.team == "ally" ? "a" : "r")); }
function drawBeaconMarkers(bc) {
	var ally = bc.team == "ally", spr = beacon_marker_spr(bc), n = max(6, round(TAU * bc.radius / 140)), col = floor(ST.timeElapsed * 8);
	for (var i = 0; i < n; i++) {
		var a = i / n * TAU, xx = bc.x + cos(a) * bc.radius, yy = bc.y + sin(a) * bc.radius;
		if (!inViewPad(xx, yy, 48) || (!ally && !isPointVisibleToAlly(xx, yy))) continue;
		ingBlit(spr, ((col + i) mod 8) * 16, 0, 16, 24, round(xx) - 16, round(yy) - 42, false);
	}
}
function drawNodeArt(c, fill) {
	var k = c.team == "enemy" ? "r" : "a", t = ST.timeElapsed, s0 = c[$ "_s"];
	// Recolectando = el almacén sube de golpe (absorbe orbes); el goteo pasivo cuenta como reposo
	if (s0 != undefined && c.stock - s0 > 0.5) c._up = t;
	c._s = c.stock;
	var lvn = floor(fill * 4) * 25, lv = lvn == 0 ? "000" : (lvn < 100 ? "0" + string(lvn) : "100"), work = t - (c[$ "_up"] ?? -9) < 1.2;
	var g = floor((t - (c[$ "_g"] ?? -9)) * 14), hitn = g >= 0 && g < 6;
	var key = (hitn ? "ng" + lv : (fill >= 1 ? "nl" : (work ? "nc" : "nr") + lv)) + k;
	rolFrame(spr_rol_ns, 0, c.x, c.y, 62, false);
	rolFrame(rol_spr(key), hitn ? g : floor(t * (fill >= 1 ? 9 : (work ? 10 : 7))) mod 8, c.x, c.y, 62, c.hitFlash > 0);
}

// ---------- arte vectorial de las obras (vista previa, Torre+ e iconos) ----------
function engG(fl, xx, yy, r, c0, c1) { if (fl) return "#fff"; return cv_radial(xx - r * 0.35, yy - r * 0.4, r * 0.08, xx, yy, r * 1.2).add(0, c0).add(1, c1); }
function engLeg(fl, col, w, x1, y1, qx, qy, x2, y2) { artStroke(global.ENG_LN, w + 2.2, x1, y1, qx, qy, x2, y2); artStroke(fl ? "#fff" : col, w, x1, y1, qx, qy, x2, y2); }
function engLine(col, w, x1, y1, x2, y2) { cv_line_cap("round"); cv_stroke_style(col); cv_line_width(w); cv_begin(); cv_move(x1, y1); cv_line(x2, y2); cv_stroke(); }
function eng_ov(fl, fill, line, xx, yy, rx, ry, w) { artOval(fl ? "#fff" : fill, line, xx, yy, rx, ry, w); }
function eng_rect(fill, xx, yy, w, h, lw) { cv_begin(); cv_rect(xx, yy, w, h); art_end(fill, global.ENG_LN, lw); }
function drawEngStructArt(type, fl, lvl, f) {
	var p = f * 6, LN = global.ENG_LN, NO = "rgba(0,0,0,0)", glow = 0.5 + 0.5 * sin(p), i;
	switch (type) {
		case "turret": {
			var L = [[-7, 6, -14, 9, -16, 15], [-3, 8, -6, 15, -9, 18], [3, 8, 6, 15, 9, 18], [7, 6, 14, 9, 16, 15]];
			for (i = 0; i < 4; i++) engLeg(fl, "#2a7fb0", 2.6, L[i][0], L[i][1], L[i][2], L[i][3], L[i][4], L[i][5]);
			engLine(LN, 7, 3, -7, 13, -16); engLine(fl ? "#fff" : "#6fd0f4", 4.2, 3, -7, 13, -16); engLine(fl ? "#fff" : "#d8f6ff", 1.4, 3, -8.4, 12, -15.4);
			eng_ov(fl, "#17536f", LN, 13.8, -16.8, 3.6, 3.2, 1.2);
			eng_ov(fl, glow > 0.5 ? "#fff8c4" : "#8fe8ff", NO, 13.8, -16.8, 1.9 + glow * 0.8, 1.7 + glow * 0.7, 0.1);
			artOval(engG(fl, -1, -1, 12, "#d9f8ff", "#3aa2d8"), LN, -1, -1, 12.5, 11.5, 1.8);
			eng_ov(fl, "rgba(255,255,255,.55)", NO, -7, -8, 3.4, 1.5, 0.1);
			eng_ov(fl, "#f4fdff", "rgba(8,40,60,.9)", -2.5, -1.5, 7, 6.6, 1.4); eng_ov(fl, "#2f8fd6", "rgba(8,30,60,.9)", -2.5, -1.2, 4, 4, 1);
			eng_ov(fl, "#08141f", NO, -2.5, -1.2, 2, 2, 0.1); eng_ov(fl, "#ffffff", NO, -4, -3.2, 1.2, 1.1, 0.1);
			break; }
		case "heal": {
			var s = 1 + 0.1 * sin(p), H = [[-8, 6, -15, 8, -15, 15], [0, 9, 0, 15, 0, 18], [8, 6, 15, 8, 15, 15]], S = [[-10, -14, 0], [0, -17, 2], [10, -13, 4]];
			for (i = 0; i < 3; i++) engLeg(fl, "#1c7f58", 2.6, H[i][0], H[i][1], H[i][2], H[i][3], H[i][4], H[i][5]);
			for (i = 0; i < 3; i++) eng_ov(fl, "#caffe3", "rgba(10,70,45,.9)", S[i][0], S[i][1] + sin(p + S[i][2]) * 1.4, 2.8, 2.8, 1.1);
			artOval(engG(fl, 0, 0, 14, "#d6ffe9", "#1d9c66"), LN, 0, 0, 15, 12.5, 1.8);
			eng_ov(fl, "rgba(255,255,255,.55)", NO, -8, -7.5, 3.6, 1.5, 0.1);
			if (!fl) { cv_stroke_style("rgba(14,90,58,.75)"); cv_line_width(1.3); cv_line_cap("round");
				for (i = -1; i <= 1; i += 2) { cv_begin(); cv_move(i * 12, 3); cv_line(i * 10, -1); cv_line(i * 8, 4); cv_stroke(); } }
			cv_save(); cv_scale(s, s);   // cruz blanca
			artPolyShape("#ffffff", "rgba(10,80,50,.95)", [[-2.6, -7.4], [2.6, -7.4], [2.6, -2.6], [7.4, -2.6], [7.4, 2.6], [2.6, 2.6], [2.6, 7.4], [-2.6, 7.4], [-2.6, 2.6], [-7.4, 2.6], [-7.4, -2.6], [-2.6, -2.6]], 1, 1.4);
			cv_restore();
			break; }
		case "nest": {
			var bob = sin(p) * 0.8, E = [[-9, -4 - bob * 0.5, 6.4, 7.8, "#e2d6ff", "#8d6ad8"], [9, -3.5 + bob * 0.5, 6, 7.4, "#e2d6ff", "#8d6ad8"], [0, -10 + bob, 8, 9.6, "#f6f0ff", "#a584ee"]];
			eng_ov(fl, "#3a2275", LN, 0, 6, 17, 5.5, 1.6);
			for (i = 0; i < 3; i++) { var g = E[i];
				artOval(engG(fl, g[0], g[1], g[2], g[4], g[5]), "rgba(40,20,90,.9)", g[0], g[1], g[2], g[3], 1.5);
				if (!fl) artOval("rgba(255,255,255,.65)", NO, g[0] - g[2] * 0.42, g[1] - g[3] * 0.5, g[2] * 0.26, g[3] * 0.18, 0.1); }
			if (!fl) { var ey = -10 + bob;
				cv_fill_style("#1d1038"); cv_circle(-2.8, ey, 1.6); cv_circle(2.8, ey, 1.6); cv_circle(-9, -4.5, 1.2); cv_circle(9, -4, 1.2);
				cv_fill_style("#fff"); cv_circle(-3.3, ey - 0.6, 0.65); cv_circle(2.3, ey - 0.6, 0.65);
				cv_fill_style("rgba(122,86,208,.85)"); cv_circle(-1, -15.5 + bob, 1.2); cv_circle(4.5, -7.5 + bob, 1.2); }
			cv_begin(); cv_ellipse(0, 5, 17.5, 10, 0, 0, pi); cv_close(); art_end(engG(fl, 0, 10, 16, "#c0a6ff", "#5a3bb0"), LN, 1.8);
			eng_ov(fl, "#9a79ea", "rgba(40,20,90,.9)", 0, 5, 17.5, 3.8, 1.2);
			if (!fl) { cv_fill_style("#ece2ff"); cv_circle(-9, 12, 1.3); cv_circle(0, 12, 1.3); cv_circle(9, 12, 1.3); }
			break; }
		case "heavy": {
			artPolyShape(engG(fl, 0, 10, 20, "#b8502a", "#6a2112"), LN, [[-19, 16], [19, 16], [14, 4], [-14, 4]], 1, 1.8);
			if (!fl) { cv_fill_style("#ffc58a"); cv_circle(-10, 11, 1.4); cv_circle(0, 11, 1.4); cv_circle(10, 11, 1.4); }
			eng_rect(fl ? "#fff" : "#e7792f", -3.8, -22, 7.6, 18, 1.6);
			if (!fl) fill_r(-2.2, -21, 1.6, 15, "#ffc58a");
			eng_rect(fl ? "#fff" : "#4a1b0e", -5.4, -26, 10.8, 5, 1.4);
			for (i = -1; i <= 1; i += 2) artPolyShape(engG(fl, i * 12, -2, 12, "#ffc287", "#d3601f"), LN, [[i * 20, 5], [i * 16, -9], [i * 7, -7], [i * 6, 7]], 1, 1.6);
			artOval(engG(fl, 0, -1, 10, "#ffe2bd", "#e0702a"), LN, 0, -1, 9.5, 10, 1.7);
			eng_ov(fl, "#3a1209", LN, 0, 0, 5.8, 5.8, 1.2);
			eng_ov(fl, glow > 0.5 ? "#fff1c2" : "#ffb25e", NO, 0, 0, 3.6 + glow * 0.8, 3.6 + glow * 0.8, 0.1);
			break; }
		case "colony": {
			var wave = sin(p) * 1.4, LNB = "rgba(70,38,4,.92)", C = [[-16, 5, 9, 8], [16, 5, 9, 8], [-8, 12, 9, 6.4], [9, 12, 9, 6.4]];
			for (i = 0; i < 4; i++) { var c = C[i];
				artOval(engG(fl, c[0], c[1], c[2], "#fff3b8", "#d49a14"), LNB, c[0], c[1], c[2], c[3], 1.7);
				eng_ov(fl, "#8a5612", NO, c[0] + 1, c[1] + 1, 2.8, 2.8, 0.1); eng_ov(fl, "rgba(255,255,255,.7)", NO, c[0] - c[2] * 0.4, c[1] - c[3] * 0.5, 1.8, 1.1, 0.1); }
			engLine(LN, 3.4, 0, -12, 0, -25); engLine(fl ? "#fff" : "#7a4a14", 1.6, 0, -12, 0, -25);
			artPolyShape(fl ? "#fff" : "#f9924d", LN, [[0.6, -25], [11, -22 + wave * 0.6], [0.6, -18.5]], 1, 1.2);
			artOval(engG(fl, 0, -1, 15, "#fff3b8", "#d49a14"), LNB, 0, -1, 15, 13.5, 1.7);
			eng_ov(fl, "#fffbe0", "rgba(90,50,6,.9)", 0, -1, 8, 8, 1.4); eng_ov(fl, "#b9741a", "rgba(70,38,4,.9)", 0.8, -0.6, 4.6, 4.6, 1);
			eng_ov(fl, "#2a1404", NO, 0.8, -0.6, 2.2, 2.2, 0.1); eng_ov(fl, "#ffffff", NO, -1.2, -2.8, 1.3, 1.2, 0.1);
			if (!fl) fill_r(-12, -9, 3, 2, "#fff3b8");
			break; }
		case "warehouse": {
			var R = 16.5, inner = 13.4;
			eng_ov(fl, "#123a40", LN, 0, 16, 19, 5.4, 1.6);
			artPolyShape(fl ? "#fff" : "#1c5a60", LN, [[-11, 19], [11, 19], [8, 13], [-8, 13]], 1, 1.4);
			eng_rect(fl ? "#fff" : "#2e7f86", -5, -21, 10, 5, 1.4);   // tapón
			eng_ov(fl, "#9ff0e2", NO, 0, -21, 5, 1.4, 0.1);
			eng_ov(fl, "#0e2e34", "#6bd3c7", 0, 0, R, R, 2);
			if (!fl) {
				if (lvl > 0) {   // líquido recortado al círculo interior
					var top = inner - 2 * inner * (lvl / 6) + 1, w1 = sin(p) * 1.1, sy = clamp(top + 1, -inner, inner), a0 = arcsin(sy / inner), hx = cos(a0) * inner;
					cv_fill_style("#2fbfa0"); cv_begin(); cv_move(-hx, sy); cv_quad(-hx / 2, sy - 3 + w1, 0, sy); cv_quad(hx / 2, sy + 3 - w1, hx, sy); cv_arc(0, 0, inner, a0, pi - a0); cv_close(); cv_fill();
					cv_stroke_style("#a6f7dc"); cv_line_width(1.6); cv_begin(); cv_move(-hx, sy); cv_quad(-hx / 2, sy - 3 + w1, 0, sy); cv_quad(hx / 2, sy + 3 - w1, hx, sy); cv_stroke();
					cv_fill_style("#b8f23c");
					var bl = [[-6, 7], [2, 9], [7, 5], [-1, 3], [-8, 1], [5, -1]];
					for (i = 0; i < min(6, lvl); i++) if (bl[i][1] > top + 2) cv_circle(bl[i][0], bl[i][1] + sin(p + i) * 0.7, 1.9);
				}
				cv_stroke_style("rgba(255,255,255,.85)"); cv_line_width(1.8); cv_line_cap("round"); cv_begin(); cv_arc(0, 0, 11.6, pi * 1.08, pi * 1.42); cv_stroke();
				cv_fill_style("#fff"); cv_circle(-9.4, 4.8, 0.9);
			}
			break; }
	}
}
function eng_stamp_fn(tt, d) { cv_scale(2, 2); drawEngStructArt(d.type, d.fl, d.q, tt); }
/// Dibuja una construcción centrada en (xx, yy). lvl: llenado del Almacén 0..1
function drawEngStruct(type, xx, yy, flash, lvl, t) {
	var q = round(clamp(lvl, 0, 1) * 6);
	cv_save(); cv_translate(xx, yy); cv_scale(0.5, 0.5);
	stampPixel("eng_" + type + (flash ? "F" : "N") + (type == "warehouse" ? string(q) : ""), 32, 0, t, eng_stamp_fn, { type: type, fl: flash, q: q });
	cv_restore();
}

// ---------- profundidad ----------
/* 1.9.64: las obras se vuelven a pintar encima de quien está detrás de su base (quien está delante o saltando
   sigue por encima). El original recorta huecos en el lienzo; aquí se repintan las unidades de delante y los
   rótulos de quien queda tapado. */
function _depth_draw(t) {
	switch (t.kind) {
		case "beacon": drawBeaconArt(t.o); break;
		case "eye": ingBlit(beacon_marker_spr(t.o), (floor(ST.timeElapsed * 8) mod 8) * 16, 0, 16, 24, round(t.x) - 16, round(t.base - 4) - 42, false); break;
		case "node": drawNodeArt(t.o, clamp(t.o.stock / (t.o.cap != 0 ? t.o.cap : global.ROLE_TUNING.harvester.nodeCap), 0, 1)); break;
		case "organ": draw_organ(t.o); break;
		case "mother": drawMotherCell(t.o, ST.timeElapsed); break;
	}
}
function _depth_unit(u, kind) {
	switch (kind) {
		case 0: draw_agent(u); break;
		case 1: draw_mob(u); break;
		case 2: draw_minion(u); break;
		case 3: draw_battle_pet(u); break;
		case 4: draw_contaminado(u); break;
	}
}
function drawDepthPass() {
	var TH = [], i, j;
	for (i = 0; i < array_length(ST.beacons); i++) { var b = ST.beacons[i];
		if (b.team != "ally" && !isPointVisibleToAlly(b.x, b.y)) continue;
		var bx = b[$ "px"] ?? b.x, by = (b[$ "py"] ?? b.y) + 4;
		if (!(b.life < 12 && (floor(b.life * 3) mod 2) == 0) && inViewPad(bx, by, 180)) array_push(TH, { x: bx, base: by, hw: 52, up: 128, kind: "beacon", o: b });
		if (!inViewPad(b.x, b.y, b.radius + 60)) continue;
		var E = beaconEyes(b.x, b.y, b.radius);
		for (j = 0; j < array_length(E); j++) if (inViewPad(E[j].x, E[j].y, 60)) array_push(TH, { x: E[j].x, base: E[j].y + 4, hw: 14, up: 46, kind: "eye", o: b });
	}
	for (i = 0; i < array_length(ST.collectors); i++) { var c = ST.collectors[i];
		if ((c.team == "ally" || isPointVisibleToAlly(c.x, c.y)) && inViewPad(c.x, c.y, 174)) array_push(TH, { x: c.x, base: c.y + 14, hw: 48, up: 126, kind: "node", o: c }); }
	for (i = 0; i < array_length(ST.organs); i++) { var o = ST.organs[i], h;
		switch (o.type) { case "turret": h = [16, 46, 110]; break; case "heal": h = [16, 56, 140]; break; case "warehouse": h = [40, 54, 120]; break; case "heavy": h = [14, 24, 48]; break; case "wall": h = [15, 14, 30]; break; default: h = undefined; }
		if (h == undefined || (o.team == "enemy" && !isPointVisibleToAlly(o.x, o.y)) || !inViewPad(o.x, o.y, 200)) continue;
		array_push(TH, { x: o.x, base: o.y + h[0], hw: h[1], up: h[2], kind: "organ", o: o }); }
	var M = [ST.allyMother, ST.enemyMother];
	for (i = 0; i < 2; i++) if (M[i] != undefined && !sget(M[i], "burst", false) && inViewPad(M[i].x, M[i].y, M[i].radius * 2.5) && (i == 0 || isPointVisibleToAlly(M[i].x, M[i].y))) array_push(TH, { x: M[i].x, base: M[i].y + M[i].radius * .55, hw: M[i].radius, up: M[i].radius * 1.5, kind: "mother", o: M[i] });
	if (array_length(TH) == 0) return;
	var U = [], LS = [ST.agents, ST.mobs, ST.minions, ST.battlePets, sget(ST, "contaminados", undefined) ?? []];
	for (i = 0; i < 5; i++) for (j = 0; j < array_length(LS[i]); j++) { var u = LS[i][j];
		if (sget(u, "respawnTimer", 0) > 0 || sget(u, "dead", false) || u.hp <= 0 || !inViewPad(u.x, u.y, 220)) continue;
		array_push(U, { u: u, k: i, r: u[$ "radius"] ?? sget(u, "size", 14) }); }
	array_sort(TH, function(a, b) { return a.base - b.base; });
	for (i = 0; i < array_length(TH); i++) { var t = TH[i], front = [], behind = [];
		for (j = 0; j < array_length(U); j++) { var q = U[j], uu = q.u, r = q.r;
			if (abs(uu.x - t.x) > t.hw + r * 1.6 + 60 || uu.y + r * 1.8 < t.base - t.up || uu.y - r - 34 > t.base) continue;
			array_push((uu.y + r * .45 >= t.base || (sget(uu, "_air", false) && uu.y + r * .45 > t.base - 44)) ? front : behind, q); }
		if (array_length(behind) == 0) continue;
		_depth_draw(t);
		for (j = 0; j < array_length(front); j++) _depth_unit(front[j].u, front[j].k);
		for (j = 0; j < array_length(behind); j++) if (behind[j].k == 0) draw_agent_label(behind[j].u);   // el nombre se sigue leyendo
	}
}
