/// scr_render — Dibujo de la partida (renderGameplay del original): fondo, suelo, mobs, estructuras, agentes, efectos, niebla y radar.

function view_w() { return display_get_gui_width(); }
function view_h() { return display_get_gui_height(); }
function mouse_world_x() { return ST.camera.x + (ST.mouse.x - view_w() / 2) / ST.camera.zoom; }
function mouse_world_y() { return ST.camera.y + (ST.mouse.y - view_h() / 2) / ST.camera.zoom; }
function inViewPad(xx, yy, pad) {
	var z = ST.camera.zoom;
	return abs(xx - ST.camera.x) < view_w() / 2 / z + pad && abs(yy - ST.camera.y) < view_h() / 2 / z + pad;
}
function px_text(str, xx, yy, col, px = 8, sh = 1, align = "center") {
	cv_font("ps2p", px); cv_text_align(align); cv_text_baseline("alphabetic");
	if (sh != 0) { cv_fill_style("#080e10"); cv_fill_text(str, xx + sh, yy + sh); }
	cv_fill_style(col); cv_fill_text(str, xx, yy);
}
function ring_stroke(xx, yy, r, col, w, dash = undefined) {
	cv_stroke_style(col); cv_line_width(w);
	if (dash != undefined) cv_line_dash(dash);
	cv_begin(); cv_arc(xx, yy, max(0, r), 0, TAU); cv_stroke();
	if (dash != undefined) cv_line_dash([]);
}
function fill_r(xx, yy, w, h, col) { cv_fill_style(col); cv_fill_rect(xx, yy, w, h); }

function drawPixelGridBackground(camX, camY, w, h) {
	var th = mapTheme();
	fill_r(0, 0, w, h, th.bg);
	var stp = 64;
	var sx = -((camX - w / 2) mod stp), sy = -((camY - h / 2) mod stp);
	cv_stroke_style(th.grid); cv_line_width(2);
	cv_begin();
	for (var xx = sx; xx < w; xx += stp) { cv_move(round(xx), 0); cv_line(round(xx), h); }
	for (var yy = sy; yy < h; yy += stp) { cv_move(0, round(yy)); cv_line(w, round(yy)); }
	cv_stroke();
}

function drawMotherCell(m, time) {
	var ally = m.team == "ally";
	if (sget(m, "burst", false)) {   // restos: trozos de membrana que salen despedidos y quedan en el suelo
		var kb = 1 - power(1 - min(1, (time - m.burstAt) / 1.1), 3), cols = ally ? ["#4fc1ee", "#2a7fae", "#d8f4ff"] : ["#ff576d", "#a82f48", "#ffd0d6"];
		for (var q0 = 0; q0 < 70; q0++) {
			var a0 = q0 * 2.39996, far = m.radius * (0.25 + ((q0 * 37) mod 100) / 38) * kb, sz = 6 + ((q0 * 13) mod 4) * 4;
			fill_r(round((m.x + cos(a0) * far) / 3) * 3, round((m.y + sin(a0) * far) / 3) * 3, sz, sz, cols[q0 mod 3]);
		}
		return;
	}
	floorShadow(m.x, m.y + m.radius * 1.12, m.radius * 1.15);
	var pal = ally ? { main: "#4fc1ee", shade: "#0b7899", highlight: "#bce7fb", halo: "#4fc1ee", cheek: "#0c94bd" }
		: { main: "#ff576d", shade: "#9f122e", highlight: "#faa7af", halo: "#ff576d", cheek: "#e11d38" };
	var breathe = sin(m.breathePhase != 0 ? m.breathePhase : time * 2.5) * (3 + m.stage * 0.9);
	var animRadius = round(m.radius + breathe + m.depositPulse * 14);
	cv_save();
	cv_translate(m.x, m.y); cv_rotate(m.orbitAngle * 0.25);
	cv_alpha(0.28 + m.depositPulse * 0.35);
	ring_stroke(0, 0, m.radius + 170, pal.halo, 3, [12, 10]);
	cv_restore();
	if (m.stage >= 4) {
		cv_save();
		cv_stroke_style(ally ? "#4ddb8f" : "#f3c349"); cv_line_width(3); cv_alpha(0.55);
		for (var i = 0; i < 6; i++) {
			var fa = m.orbitAngle * 0.6 + i * pi / 3, len = animRadius + 30 + sin(time * 5 + i) * 10;
			cv_begin(); cv_move(m.x + cos(fa) * animRadius, m.y + sin(fa) * animRadius); cv_line(m.x + cos(fa) * len, m.y + sin(fa) * len); cv_stroke();
		}
		cv_restore();
	}
	if (m.stage >= 2) {
		var oc = m.stage + 2;
		for (var j = 0; j < oc; j++) {
			var oa = m.orbitAngle + j * TAU / oc, ox = round(m.x + cos(oa) * (animRadius + 24)), oy = round(m.y + sin(oa) * (animRadius + 24));
			fill_r(ox - 7, oy - 7, 14, 14, "#080e10"); fill_r(ox - 5, oy - 5, 10, 10, m.stage >= 3 ? "#f3c349" : pal.highlight);
		}
	}
	if (m.stage >= 3) {
		for (var k = 0; k < 8; k++) {
			var aa = -m.orbitAngle * 1.4 + k * TAU / 8, ax = round(m.x + cos(aa) * (animRadius + 42)), ay = round(m.y + sin(aa) * (animRadius + 42));
			fill_r(ax - 5, ay - 5, 10, 10, "#080e10"); fill_r(ax - 3, ay - 3, 6, 6, ally ? "#8cd9f8" : "#faa7af");
		}
	}
	var manim = { bobPhase: m.breathePhase * 0.45, hitFlash: m.hitFlash, isBlinking: sin(time * 0.9) > 0.985 };
	var opts = { anim: manim, isEnemy: !ally, paletteOverride: pal };
	if (m.stage == 5) {
		var so = 18 + sin(time * 6) * 8, cr = { race: "amoeba", skin: "crown", colorId: "race" };
		drawPolishedPixelCell(m.x - so, m.y, round(animRadius * 0.78), cr, m.eyeAngle, time, opts);
		drawPolishedPixelCell(m.x + so, m.y, round(animRadius * 0.78), cr, m.eyeAngle, time, opts);
	} else drawPolishedPixelCell(m.x, m.y, animRadius, { race: "amoeba", skin: m.stage >= 4 ? "crown" : "classic", colorId: "race" }, m.eyeAngle, time, opts);
	var tt = (ally ? "MADRE ALIADA" : "MADRE RIVAL") + " · ET." + string(m.stage);
	cv_font("ps2p", 11); cv_text_align("center"); cv_text_baseline("alphabetic");
	label_push(m.x, m.y - animRadius - 24, cv_measure_text(tt), 15);
	cv_fill_style("#080e10"); cv_fill_text(tt, round(m.x) + 2, round(m.y - animRadius - 22));
	cv_fill_style(ally ? "#8cd9f8" : "#faa7af"); cv_fill_text(tt, round(m.x), round(m.y - animRadius - 24));
}

global.trail_sprs = {};
function drawTrailShape(tid, xx, yy, size, color) {
	var key = global.TRAIL_SHAPES[$ tid] != undefined ? tid : "bubbles";
	if (!variable_global_exists("trail_cells")) global.trail_cells = {};
	var cells = global.trail_cells[$ key];
	if (cells == undefined) {
		cells = [];
		var rows = global.TRAIL_SHAPES[$ key];
		for (var j = 0; j < array_length(rows); j++) { var row = rows[j];
			for (var i = 0; i < string_length(row); i++) { var ch = string_char_at(row, i + 1); if (ch != ".") array_push(cells, [i, j, ch]); } }
		global.trail_cells[$ key] = cells;
	}
	// cada forma y color se pinta una vez y se guarda como sprite
	var u = max(1, round(size / 5)), sk = key + "|" + color, spr = global.trail_sprs[$ sk];
	if (spr == undefined) {
		var C = cv_canvas(16, 16);
		cv_target_push(C, true);
		for (var n = 0; n < array_length(cells); n++) { var q = cells[n]; fill_r(q[0], q[1], 1, 1, q[2] == "W" ? "#fff" : (q[2] == "K" ? "#0e0822" : color)); }
		cv_target_pop();
		spr = sprite_create_from_surface(C.surf, 0, 0, 16, 16, false, false, 0, 0);
		surface_free(C.surf);
		global.trail_sprs[$ sk] = spr;
	}
	draw_sprite_ext(spr, 0, round(xx - 2.5 * u), round(yy - 2.5 * u), u, u, 0, c_white, global.cv.alpha);
}

function drawWorldFloor() {
	var z = ST.camera.zoom, hw = view_w() / 2 / z + 40, hh = view_h() / 2 / z + 40;
	var vx0 = ST.camera.x - hw, vx1 = ST.camera.x + hw, vy0 = ST.camera.y - hh, vy1 = ST.camera.y + hh, W = global.WORLD_SIZE;
	drawMapDecor();
	for (var s = 0, _q1 = ST.sporeClouds; s < array_length(_q1); s++) { var sc = _q1[s];
		if (sc.x + sc.radius < vx0 || sc.x - sc.radius > vx1 || sc.y + sc.radius < vy0 || sc.y - sc.radius > vy1) continue;
		cv_fill_style("rgba(77,219,143, 0.16)"); cv_begin(); cv_arc(sc.x, sc.y, sc.radius, 0, TAU); cv_fill();
		cv_stroke_style("#4ddb8f"); cv_line_width(2); cv_line_dash([8, 8]); cv_stroke(); cv_line_dash([]); }
	for (var t = 0, _q2 = ST.trailParticles; t < array_length(_q2); t++) { var tp = _q2[t];
		if (tp.x < vx0 || tp.x > vx1 || tp.y < vy0 || tp.y > vy1) continue;
		cv_alpha(tp.life / tp.maxLife); drawTrailShape(tp.id, tp.x, tp.y, tp.size, tp.color); }
	cv_alpha(1);
	for (var d = 0, _q3 = ST.dashGhosts; d < array_length(_q3); d++) { var dg = _q3[d];
		cv_alpha(dg.life / dg.maxLife * 0.35); drawPolishedPixelCell(dg.x, dg.y, dg.radius, dg.custom, dg.angle, ST.timeElapsed); }
	cv_alpha(1);
}

function drawRoleTools() {
	for (var i = 0, _q4 = ST.beacons; i < array_length(_q4); i++) { var bc = _q4[i];
		if (bc.team != "ally" && !isPointVisibleToAlly(bc.x, bc.y)) continue;   // balizas rivales solo si la niebla las deja ver
		if (!inViewPad(bc.x, bc.y, bc.radius + 140)) continue;
		var pulseR = 16 + sin(bc.pulse) * 6, fading = bc.life < 12 && (floor(bc.life * 3) mod 2) == 0;
		ring_stroke(bc.x, bc.y, bc.radius, bc.alert > 0 ? "rgba(255,87,109, 0.55)" : "rgba(79,193,238, 0.12)", 2, [10, 10]);
		ring_stroke(bc.x, bc.y, pulseR + 22, "rgba(79,193,238, 0.38)", 2, [6, 6]);
		drawBeaconMarkers(bc);
		if (!fading) drawBeaconArt(bc);
		if (bc.hp < bc.maxHp) { var bpx = bc[$ "px"] ?? bc.x, bpy = bc[$ "py"] ?? bc.y;
			fill_r(round(bpx - 14), round(bpy - 132), 28, 5, "#080e10"); fill_r(round(bpx - 13), round(bpy - 131), round(26 * clamp(bc.hp / bc.maxHp, 0, 1)), 3, "#4fc1ee"); }
	}
	for (var j = 0, _q5 = ST.collectors; j < array_length(_q5); j++) { var c = _q5[j];
		if ((c.team != "ally" && !isPointVisibleToAlly(c.x, c.y)) || !inViewPad(c.x, c.y, c.radius + 700)) continue;
		var cx = round(c.x), cy = round(c.y), fill = clamp(c.stock / (c.cap != 0 ? c.cap : global.ROLE_TUNING.harvester.nodeCap), 0, 1);
		if (c.link != undefined) { cv_stroke_style("rgba(77,219,143, 0.22)"); cv_line_width(2); cv_line_dash([4, 10]); cv_begin(); cv_move(c.x, c.y); cv_line(c.link.x, c.link.y); cv_stroke(); cv_line_dash([]); }
		ring_stroke(c.x, c.y, c.radius, "rgba(77,219,143, 0.16)", 2, [5, 7]);
		ring_stroke(c.x, c.y, 20 + sin(c.pulse) * 3, "rgba(77,219,143, 0.4)", 2);
		drawNodeArt(c, fill);
		if (c.hp < c.maxHp) { fill_r(cx - 15, cy - 92, 30, 5, "#080e10"); fill_r(cx - 14, cy - 91, round(28 * clamp(c.hp / c.maxHp, 0, 1)), 3, "#4ddb8f"); }
	}
}

function drawOrbsAndMothers() {
	for (var i = 0, _q6 = ST.biomassOrbs; i < array_length(_q6); i++) { var orb = _q6[i];
		if (!isPointVisibleToAlly(orb.x, orb.y)) continue;
		if (!inViewPad(orb.x, orb.y, 60)) continue;
		var s = orb.radius * 2, oyy = orb.y - liftAt(orb.x, orb.y);
		fill_r(round(orb.x - s / 2 - 2), round(oyy - s / 2 - 2), s + 4, s + 4, "#080e10");
		fill_r(round(orb.x - s / 2), round(oyy - s / 2), s, s, orb.value >= 25 ? "#f3c349" : "#4ddb8f"); }
	var am = ST.allyMother, em = ST.enemyMother;
	if (inViewPad(am.x, am.y, am.radius + 340)) drawMotherCell(am, ST.timeElapsed);
	if (isPointVisibleToAlly(em.x, em.y) && inViewPad(em.x, em.y, em.radius + 340)) drawMotherCell(em, ST.timeElapsed);
}

// ---------- arte de fauna salvaje e invasores ----------
function art_mirror_poly(fill, line, pts, r, w) {
	for (var s = -1; s <= 1; s += 2) { var q = []; for (var i = 0; i < array_length(pts); i++) array_push(q, [pts[i][0], pts[i][1] * s]); artPolyShape(fill, line, q, r, w); }
}
function drawWildBeast(type, r, color, hit, t) {
	var skin = hit ? "#fff" : color, dark = "#12101a", sway = sin(t * 9);
	var g = cv_linear(r, 0, -r, 0).add(0, skin).add(1, hit ? "#fff" : "#2a1620");
	switch (type) {
		case "wild_euglena": wild_extra_euglena(r, color, hit, t); return;
		case "wild_volvox": wild_extra_volvox(r, color, hit, t); return;
		case "wild_ameba": case "wild_ameba_reina": wild_extra_ameba(r, color, hit, t); return;
		case "wild_archaea": wild_archaea(r, color, hit, t, false); return;
		case "wild_caldera": wild_archaea(r, color, hit, t, true); return;
	}
	if (type == "wild_ameba_acida") {
		for (var i = 0; i < 7; i++) {
			var a = i * TAU / 7 + sway * 0.08, rr = r * (0.85 + (i mod 2) * 0.22);
			artStroke(skin, r * 0.17, cos(a) * r * 0.52, sin(a) * r * 0.52, cos(a) * rr, sin(a) * rr, cos(a + 0.18) * r * 0.7, sin(a + 0.18) * r * 0.7);
		}
		cv_begin(); for (var k = 0; k < 16; k++) { var ak = k / 16 * TAU, rk = r * (0.72 + 0.16 * sin(k * 2.7 + t)); cv_line(cos(ak) * rk, sin(ak) * rk); } cv_close(); art_end(g, dark, 2.5);
		artOval("#d9ff8a", dark, -r * 0.18, -r * 0.08, r * 0.28, r * 0.24, 1);
		artOval("#f4ffc9", "transparent", r * 0.35, r * 0.28, r * 0.13, r * 0.13, 0.5);
	} else if (type == "wild_bacteria") {
		var ys = [-0.35, 0, 0.35];
		for (var b = 0; b < 3; b++) artStroke(skin, 1.8, -r, ys[b] * r, -r * 1.7, ys[b] * r * 3 + sway * (b - 1) * 6 + 5, -r * 2.2, ys[b] * r * 2 - sway * 5);
		var xs = [-0.6, -0.1, 0.4];
		for (var s = -1; s <= 1; s += 2) for (var q = 0; q < 3; q++) { var xx = xs[q]; artPolyShape(dark, skin, [[xx, s * 0.45], [xx - 0.3, s * 1.1], [xx + 0.28, s * 0.45]], r, 1); }
		artPolyShape(g, dark, [[1.3, -0.2], [0.8, -0.6], [-0.8, -0.55], [-1.2, 0], [-0.8, 0.55], [0.8, 0.6], [1.3, 0.2], [0.85, 0]], r, 2.5);
	} else if (type == "wild_protozoa") {
		art_mirror_poly(dark, skin, [[-0.3, 0.5], [-1.5, 1.1], [-0.9, 0.3]], r, 1.2);
		artStroke(skin, r * 0.16, -r, 0, -r * 1.5, sway * r * 0.6, -r * 2, -sway * r * 0.3);
		artPolyShape(g, dark, [[1.55, -0.28], [0.75, -0.72], [-0.2, -0.55], [-1.2, -0.3], [-1, 0], [-1.2, 0.3], [-0.2, 0.55], [0.75, 0.72], [1.55, 0.28], [0.7, 0]], r, 2.5);
	} else {
		for (var s2 = -1; s2 <= 1; s2 += 2) artStroke(skin, r * 0.24, r * 0.3, s2 * r * 0.8, r * 1.35, s2 * r * 1.25, r * 1.55, s2 * r * (0.4 + sway * 0.1));
		cv_begin(); for (var m = 0; m < 22; m++) { var am = m / 22 * TAU, km = r * ((m mod 2) ? 0.92 : 1.2); cv_line(cos(am) * km, sin(am) * km); } cv_close(); art_end(g, dark, 2.5);
	}
	var nx = -r * 0.3;
	for (var n = 0; n < 5; n++) { var an = n * TAU / 5 + 0.6;
		artStroke(hit ? "#fff" : "#4a0f17", r * 0.09, nx, 0, nx + cos(an + 0.5) * r * 0.45, sin(an + 0.5) * r * 0.3, nx + cos(an) * r * 0.75, sin(an) * r * 0.48); }
	cv_begin(); for (var p = 0; p < 12; p++) { var ap = p * TAU / 12, kp = r * ((p mod 2) ? 0.22 : 0.42 + sway * 0.03); cv_line(nx + cos(ap) * kp, sin(ap) * kp); } cv_close(); art_end(hit ? "#fff" : "#7a101f", dark, 1);
	artOval("#fa5262", "#fa5262", nx, 0, r * 0.13, r * 0.13, 0.5);
	for (var k2 = -1; k2 <= 1; k2 += 2) artStroke(hit ? "#fff" : color, r * 0.11, -r * 0.8, k2 * r * 0.34, 0, k2 * r * 0.55, r * 0.7, k2 * r * 0.4);
	art_mirror_poly("#f8c626", dark, [[0.3, 0.45], [0.82, 0.2], [0.62, 0.46]], r, 1);
	art_mirror_poly("#f8f3e8", dark, [[1.02, 0.26], [1.45, 0.04], [1.18, 0.34]], r, 1);
	artStroke("rgba(0,0,0,.55)", 2, -r * 0.6, -r * 0.3, -r * 0.2, 0, -r * 0.55, r * 0.35);
}
// Arte extra de los mobs de bioma (biomes.js sustituye al de drawWildBeast para estos tipos)
function wild_archaea(r, color, hit, t, hostile) {
	var dark = "#150c0a", glow = 0.55 + 0.45 * sin(t * 5);
	var R = [1.05, 0.88, 1.18, 0.92, 1.12, 0.86, 1.15, 0.94, 1.08, 0.9];
	var g = cv_linear(r, -r, -r, r).add(0, hit ? "#fff" : mixHex(color, "#ffffff", 0.25)).add(1, hit ? "#fff" : shadeHex(color, 0.4));
	if (hostile) { var A = [0.4, 2.2, 3.9, 5.4]; for (var i = 0; i < 4; i++) { var a = A[i];
		artPolyShape(dark, "rgba(0,0,0,0)", [[cos(a - 0.2), sin(a - 0.2)], [cos(a) * 1.5, sin(a) * 1.5], [cos(a + 0.2), sin(a + 0.2)]], r, 1); } }
	cv_begin(); for (var k = 0; k < 10; k++) { var ak = k / 10 * TAU, xx = cos(ak) * r * R[k], yy = sin(ak) * r * R[k]; if (k > 0) cv_line(xx, yy); else cv_move(xx, yy); } cv_close(); art_end(g, dark, 2.6);
	var crack = hit ? "#fff" : "rgba(255," + string(150 + round(60 * glow)) + ",60," + string(0.5 + 0.4 * glow) + ")";
	var C = [[-0.7, -0.2, -0.2, 0.1, 0.2, -0.15], [0.1, 0.1, 0.4, 0.55, 0.8, 0.5], [-0.5, 0.5, -0.2, 0.3, 0, 0.45], [0, -0.7, 0.2, -0.45, 0.6, -0.5]];
	for (var c = 0; c < 4; c++) { var p = C[c]; artStroke(crack, max(1.6, r * 0.1), p[0] * r, p[1] * r, p[2] * r, p[3] * r, p[4] * r, p[5] * r); }
	artStroke("rgba(255,255,255,.22)", r * 0.1, -r * 0.7, -r * 0.5, -r * 0.2, -r * 0.8, r * 0.4, -r * 0.7);
	for (var s = -1; s <= 1; s += 2) {
		artOval(hit ? "#fff" : (hostile ? "#f8d54c" : "#fef5d7"), dark, r * 0.62, s * r * 0.28, r * 0.13, hostile ? r * 0.09 : r * 0.13, 1);
		if (!hostile) artOval("#11262d", "#11262d", r * 0.66, s * r * 0.28, r * 0.06, r * 0.07, 0.5);
	}
}
function wild_extra_euglena(r, color, hit, t) {
	var dark = "#0f1d15", acc = hit ? "#fff" : mixHex(color, "#ffffff", 0.55), sway = sin(t * 9);
	artStroke(acc, max(1.6, r * 0.13), r * 1.1, 0, r * 1.7, sway * r * 0.8, r * 2.3, -sway * r * 0.5);
	var g = cv_linear(-r, -r * 0.6, r * 0.4, r * 0.7).add(0, hit ? "#fff" : mixHex(color, "#ffffff", 0.35)).add(1, hit ? "#fff" : shadeHex(color, 0.55));
	cv_begin(); cv_move(-r * 1.3, 0); cv_bezier(-r * 0.6, -r, r * 0.7, -r * 0.85, r * 1.2, 0); cv_bezier(r * 0.7, r * 0.85, -r * 0.6, r, -r * 1.3, 0); art_end(g, dark, 2.4);
	var P = [[-0.75, -0.28], [-0.3, 0.3], [0.05, -0.3], [0.4, 0.26], [-0.5, 0.02]];
	for (var i = 0; i < 5; i++) artOval(hit ? "#fff" : "#15804f", "rgba(0,0,0,.4)", P[i][0] * r, P[i][1] * r, r * 0.17, r * 0.13, 0.8);
	artOval("#ef444f", dark, r * 0.8, -r * 0.2, r * 0.15, r * 0.15, 1);
	artOval("#fff", "#fff", r * 0.78, -r * 0.25, r * 0.05, r * 0.05, 0.4);
	artStroke("rgba(255,255,255,.55)", max(1.4, r * 0.12), -r * 0.9, -r * 0.3, 0, -r * 0.62, r * 0.7, -r * 0.38);
}
function wild_extra_volvox(r, color, hit, t) {
	var dark = "#0f1d15", acc = hit ? "#fff" : mixHex(color, "#ffffff", 0.5);
	var g = cv_radial(-r * 0.35, -r * 0.4, r * 0.1, 0, 0, r * 1.25).add(0, hit ? "#fff" : "#f0fff7").add(0.5, acc).add(1, hit ? "#fff" : shadeHex(color, 0.6));
	artOval(g, dark, 0, 0, r * 1.2, r * 1.2, 2.5);
	for (var i = 0; i < 16; i++) { var a = i / 16 * TAU + t * 0.5; artOval(acc, "rgba(0,0,0,.3)", cos(a) * r, sin(a) * r, r * 0.09, r * 0.09, 0.6); }
	for (var k = 0; k < 3; k++) {
		var ak = t * 0.9 + k * TAU / 3, xx = cos(ak) * r * 0.45, yy = sin(ak) * r * 0.45;
		artOval(hit ? "#fff" : shadeHex(color, 0.75), "rgba(0,0,0,.45)", xx, yy, r * 0.27, r * 0.27, 1.2);
		artOval("rgba(255,255,255,.6)", "rgba(255,255,255,0)", xx - r * 0.08, yy - r * 0.1, r * 0.08, r * 0.06, 0.1);
	}
	for (var s = -1; s <= 1; s += 2) artOval("#11262d", "#11262d", r * 0.7, s * r * 0.28, r * 0.12, r * 0.14, 1);
}
function wild_extra_ameba(r, color, hit, t) {
	var dark = "#12101a";
	var g = cv_radial(-r * 0.3, -r * 0.3, r * 0.1, 0, 0, r * 1.5).add(0, hit ? "#fff" : mixHex(color, "#ffffff", 0.5)).add(0.55, hit ? "#fff" : color).add(1, hit ? "#fff" : shadeHex(color, 0.45));
	cv_begin();
	var n = 10;
	for (var i = 0; i <= n; i++) {
		var a = i / n * TAU, m = (i - 0.5) / n * TAU, k = r * (1 + 0.12 * sin(t * 3 + i * 2.1));
		var tip = r * (1.2 + 0.28 * sin(t * 4 + i * 1.3)) * ((i mod 3 == 0) ? 1.45 : 1);
		if (i == 0) cv_move(cos(a) * k, sin(a) * k); else cv_quad(cos(m) * tip, sin(m) * tip, cos(a) * k, sin(a) * k);
	}
	cv_close(); art_end(g, dark, 2.5);
	artOval(hit ? "#fff" : shadeHex(color, 0.5), dark, -r * 0.2, 0, r * 0.38, r * 0.34, 1.5);
	artOval("rgba(255,255,255,.5)", "rgba(255,255,255,0)", -r * 0.3, -r * 0.1, r * 0.1, r * 0.08, 0.1);
	var V = [[-0.7, 0.4, 0.17], [0.1, -0.55, 0.14], [0.2, 0.5, 0.12]];
	for (var j = 0; j < 3; j++) artOval("rgba(255,255,255,.35)", shadeHex(color, 0.5), V[j][0] * r, V[j][1] * r, r * V[j][2], r * V[j][2], 1);
	art_mirror_poly("#f8c626", dark, [[0.45, 0.38], [0.95, 0.16], [0.72, 0.42]], r, 1);
	artStroke("rgba(0,0,0,.55)", 2, r * 0.5, -r * 0.12, r * 0.7, 0, r * 0.5, r * 0.12);
}
function inv_plate(xx, h, w, r, bone, dark) {
	artPolyShape(bone, dark, [[xx + w, -h * 0.55], [xx + w * 0.4, 0], [xx + w, h * 0.55], [xx, h], [xx - w, h * 1.15], [xx - w * 0.3, 0], [xx - w, -h * 1.15], [xx, -h]], r, 1.5);
}
function invaderBody(par, time, hit) {
	var r = par.size, bone = hit ? "#fff" : "#b7a88a", old = hit ? "#fff" : "#6f6250", dark = "#1d1812", sway = sin(time * 8);
	for (var s = -1; s <= 1; s += 2) { var A = [0.15, 1.15, 2.2];
		for (var i = 0; i < 3; i++) { var a = A[i];
			cv_begin(); cv_arc(-r * 0.1, 0, r * 1.25, s * a, s * (a + 0.7), s < 0);
			cv_stroke_style(old); cv_line_width(r * 0.2); cv_stroke();
			cv_stroke_style(bone); cv_line_width(r * 0.07); cv_stroke(); } }
	var kind = par.kind;
	if (kind == "larva") {
		var X = [-0.8, -0.35, 0.1, 0.55];
		for (var s1 = -1; s1 <= 1; s1 += 2) for (var j = 0; j < 4; j++) { var xx = X[j]; artPolyShape(old, dark, [[xx + 0.3, s1 * 0.35], [xx - 0.45, s1 * (1.2 + sin(time * 10 + j) * 0.15)], [xx - 0.15, s1 * 0.35]], r, 1); }
		for (var s2 = -1; s2 <= 1; s2 += 2) artStroke(old, r * 0.1, -r, s2 * r * 0.15, -r * 1.6, s2 * r * 0.3, -r * 2, s2 * r * 0.8);
		inv_plate(-0.75, 0.55, 0.4, r, bone, dark); inv_plate(-0.25, 0.55, 0.4, r, bone, dark); inv_plate(0.25, 0.55, 0.4, r, bone, dark);
		inv_plate(0.75, 0.45, 0.35, r, bone, dark);
	} else if (kind == "worm") {
		for (var w = 4; w >= 0; w--) { cv_save(); cv_translate(-w * r * 0.55, sin(time * 7 - w) * 4); inv_plate(0, 0.7 - w * 0.09, 0.4, r, bone, dark); cv_restore(); }
	} else {
		var X2 = [-0.7, -0.2, 0.3];
		for (var s3 = -1; s3 <= 1; s3 += 2) for (var k = 0; k < 3; k++) { var x2 = X2[k]; artStroke(old, r * 0.12, x2 * r, s3 * r * 0.6, (x2 + 0.2) * r, s3 * r * 1.45, (x2 - 0.25) * r + sway * (k - 1) * 3, s3 * r * 1.6); }
		if (kind == "spiky") { var X3 = [-0.6, 0, 0.5]; for (var s4 = -1; s4 <= 1; s4 += 2) for (var q = 0; q < 3; q++) { var x3 = X3[q]; artPolyShape("#d8cbae", dark, [[x3 + 0.2, s4 * 0.5], [x3 - 0.6, s4 * 1.75], [x3 - 0.2, s4 * 0.5]], r, 1); } }
		if (kind == "giant") for (var s5 = -1; s5 <= 1; s5 += 2) { cv_begin(); cv_move(r * 0.3, s5 * r * 0.8); cv_quad(r * 1.2, s5 * r * 1.7, r * 1.9, s5 * r * 0.85); cv_quad(r * 1.1, s5 * r * 1.15, r * 0.7, s5 * r * 0.55); art_end("#d8cbae", dark, 1.6); }
		inv_plate(-0.85, 0.5, 0.35, r, bone, dark); inv_plate(-0.35, 0.85, 0.4, r, bone, dark); inv_plate(0.15, 0.95, 0.4, r, bone, dark);
		cv_begin(); cv_move(r * 0.35, -r * 0.9); cv_bezier(r * 1.5, -r * 0.8, r * 1.5, r * 0.8, r * 0.35, r * 0.9); cv_quad(r * 0.65, 0, r * 0.35, -r * 0.9); art_end(bone, dark, 2);
		artStroke(old, r * 0.2, -r, 0, 0, 0, r * 0.45, 0);
	}
	for (var s6 = -1; s6 <= 1; s6 += 2) artStroke(bone, r * 0.17, r * 0.8, s6 * r * 0.35, r * 1.8, s6 * r * 0.8, r * 1.65, s6 * r * (0.08 + abs(sway) * 0.2));
	var nx = -r * 0.3;
	artOval(hit ? "#fff" : "#103a36", dark, nx, 0, r * 0.42, r * 0.42, 1.5);
	cv_stroke_style(bone); cv_line_width(r * 0.09); cv_begin();
	for (var aa = 0; aa < TAU * 2; aa += 0.4) cv_line(nx + cos(aa) * aa * r * 0.028, sin(aa) * aa * r * 0.028);
	cv_stroke();
	artOval("#f96031", "#f96031", nx, 0, r * (0.09 + abs(sway) * 0.04), r * 0.1, 0.5);
	for (var s7 = -1; s7 <= 1; s7 += 2) { artOval(dark, dark, r * 0.82, s7 * r * 0.34, r * 0.19, r * 0.14, 1); artOval("#6536f9", "#6536f9", r * 0.87, s7 * r * 0.34, r * 0.07, r * 0.06, 0.5); }
	artStroke(dark, 1, -r * 0.5, -r * 0.6, r * 0.05, -r * 0.3, -r * 0.2, r * 0.1);
}
function inv_stamp_fn(tt, d) { invaderBody(d.par, tt, d.hit); }
function drawHabitatParasite(par, time) {
	var r = par.size, hit = par.anim != undefined && par.anim.hitFlash > 0;
	cv_save(); cv_translate(par.x, par.y);
	cv_alpha(0.22); artOval(par.color, "transparent", 0, 0, r * 1.7, r * 1.7); cv_alpha(1);
	stampPixel("inv|" + par.kind + "|" + (hit ? "1" : "0"), r, par.angle, time, inv_stamp_fn, { par: par, hit: hit });
	cv_restore();
	if (sget(par, "noBar", false)) return;
	var by = par.y - r * 1.8 - 6;
	fill_r(par.x - r - 1, by - 1, r * 2 + 2, 5, "#080e10"); fill_r(par.x - r, by, r * 2 * clamp(par.hp / par.maxHp, 0, 1), 3, "#ff576d");
}
function mob_stamp_fn(tt, d) { drawWildBeast(d.art, d.r, d.col, d.hit, tt); }
function drawMobExtras(m) {
	if (m.specialState == 1 || (m.special == "abyss_vortex" && m.specialState == 2)) {
		var magma = m.special != undefined && string_pos("magma", m.special) == 1, abyss = m.special != undefined && string_pos("abyss_", m.special) == 1;
		var color = magma ? "#f9924d" : (abyss ? "#65dff5" : "#9ce635");
		var pulse = 0.5 + 0.5 * sin(ST.timeElapsed * 22);
		var radius = m.special == "abyss_flash" ? 125 : (m.special == "abyss_prism" ? 145 : (m.special == "abyss_vortex" ? 190 : (magma ? 150 : 165)));
		cv_save(); cv_alpha(0.22 + pulse * 0.18); cv_fill_style(color);
		cv_begin(); cv_arc(m.specialX, m.specialY, radius, 0, TAU); cv_fill();
		cv_alpha(0.9); ring_stroke(m.specialX, m.specialY, radius, color, 4, [12, 8]);
		if (m.special == "abyss_vortex" && m.specialState == 2) { cv_line_dash([12, 8]); cv_begin(); cv_arc(m.x, m.y, 285, ST.timeElapsed * 2, ST.timeElapsed * 2 + 4.8); cv_stroke(); cv_line_dash([]); }
		cv_restore();
	}
	if (m.chState == 1) {
		var C = m.charge, len = C.speed * C.dur, p = 0.5 + 0.5 * sin(ST.timeElapsed * 28);
		cv_save(); cv_translate(m.x, m.y); cv_rotate(m.chAng);
		fill_r(0, -m.radius * 0.8, len, m.radius * 1.6, cv_rgba(239, 68, 79, 0.10 + 0.12 * p));
		cv_stroke_style("rgba(252,204,207,.55)"); cv_line_width(2); cv_line_dash([10, 8]); cv_stroke_rect(0, -m.radius * 0.8, len, m.radius * 1.6); cv_line_dash([]);
		cv_restore();
		px_text("!", round(m.x), round(m.y - m.radius - 30), "#fccccf", 12, 0);
	} else if (m.chState == 2) {
		cv_save(); cv_alpha(0.35); cv_fill_style(m.palette.halo); cv_begin();
		cv_arc(m.x - cos(m.chAng) * m.radius * 0.9, m.y - sin(m.chAng) * m.radius * 0.9, m.radius * 0.8, 0, TAU); cv_fill(); cv_restore();
	}
}
function draw_mob(m) {
	var T = ST.timeElapsed;
	cv_save(); cv_translate(0, -liftAt(m.x, m.y));
	if (m.infected) ring_stroke(m.x, m.y, m.radius + 12 + sin(T * 10) * 3, "#b092f7", 3, [6, 6]);
	if (m.behavior != "neutral") ring_stroke(m.x, m.y, m.aggroRange, m.behavior == "boss" ? "rgba(239,68,89, 0.35)" : "rgba(249,146,77, 0.25)", 2, [8, 8]);
	var hopM = hopOf(m);
	if (hopM.z > 0) hopShadow(m.x, m.y + m.radius * 1.15, m.radius, hopM.z);
	cv_translate(0, -hopM.z);   // el restore del relieve lo deshace
	drawMobExtras(m);
	if (m.type == "invader") {
		floorShadow(m.x, m.y + m.radius * 1.15, m.radius);
		drawHabitatParasite({ x: m.x, y: m.y, angle: m.angle, kind: m.kind, size: m.radius, color: m.color, anim: m.anim, noBar: true }, T);
		if (m.evo > 0 && m.tagColor != undefined) {
			cv_save();
			var pulse = 0.5 + 0.5 * sin(T * (m.evo == 3 ? 12 : 4));
			cv_alpha((m.evo == 3 ? 0.35 : 0.2) + 0.25 * pulse);
			ring_stroke(m.x, m.y, m.radius + 6 + m.evo * 3 + 4 * pulse, m.tagColor, m.evo == 3 ? 4 : 2);
			cv_restore();
		}
	} else if (m[$ "apex"] ?? false) apex_draw(m, T);
	else {
		var artType = m.art ?? (m.type == "macrophage" ? "wild_macrophage" : (m.type == "protozoa" ? "wild_protozoa" : "wild_bacteria"));
		var hit = m.anim.hitFlash > 0;
		cv_save();
		artOval("rgba(0,0,0,.24)", "transparent", m.x + 3, m.y + 5, m.radius, m.radius * 0.65);
		cv_translate(m.x, m.y);
		stampPixel("mapmob|" + artType + "|" + m.palette.main + "|" + (hit ? "1" : "0"), round(m.radius), m.angle, T, mob_stamp_fn, { art: artType, r: m.radius, col: m.palette.main, hit: hit });
		cv_restore();
	}
	var tagColor = m.tagColor ?? (m.behavior == "boss" ? "#f3c349" : (m.behavior == "aggressive" ? "#f9924d" : "#3bceba"));
	var lift = (m[$ "apex"] ?? false) ? m.radius : 0;   // el dibujo del ápice llega a ~2 radios
	if (!sget(m, "genericElite", false)) {
		cv_font("ps2p", 8); label_push(m.x, m.y - m.radius - lift - 18, cv_measure_text(m.name), 11);
		px_text(m.name, round(m.x), round(m.y - m.radius - lift - 18), tagColor, 8, 1);
	}
	if (m.hp < m.maxHp) {
		var bw = m.radius * 2, bx = round(m.x - bw / 2), by = round(m.y - m.radius - lift - 12);
		fill_r(bx - 1, by - 1, bw + 2, 6, "#080e10"); fill_r(bx, by, round(bw * clamp(m.hp / m.maxHp, 0, 1)), 4, tagColor);
	}
	if (m.type == "invader" && m.evoBase != undefined && m.evo < 3) {
		var lo = m.evo > 0 ? m.evoNeed[m.evo - 1] : 0, hi = m.evoNeed[m.evo];
		var bw2 = m.radius * 2, bx2 = round(m.x - bw2 / 2), by2 = round(m.y - m.radius - 6);
		fill_r(bx2 - 1, by2 - 1, bw2 + 2, 4, "#080e10"); fill_r(bx2, by2, round(bw2 * clamp((m.evoMass - lo) / max(1, hi - lo), 0, 1)), 2, "#d97df5");
	}
	cv_restore();
}
function _minion_unit_fn(d) { drawMinionUnit(d.mn, d.t); }
function _minion_body_fn(d) { drawVirusBody(d.mn, d.t, _minion_unit_fn, d); }
function draw_minion(mn) {
	var T = ST.timeElapsed, h = hopOf(mn), foot = mn.y + mn.radius;
	cv_save(); cv_translate(0, -liftAt(mn.x, mn.y));
	hopShadow(mn.x, mn.y + mn.radius * 1.3, mn.radius, h.z);
	cv_save(); cv_pose(mn.x, foot - h.z, mn.x, foot, 0, h.sx, h.sy);
	swimPose(mn, T, _minion_body_fn, { mn: mn, t: T });
	cv_restore();
	if (mn.squadOwnerId == "player") {
		var hv = mn.squadRole == "harvester", col = hv ? "#4ddb8f" : "#f3c349";
		ring_stroke(mn.x, mn.y, mn.radius + 7, col, 2, [4, 3]);
		px_text(hv ? "REC" : "CAZ", mn.x, mn.y - mn.radius - 10, col, 7, 1);
	}
	cv_restore();
}
/// Se ve si algún punto del cuerpo toca la zona
function mob_explored(m) {
	if (isPointExplored(m.x, m.y)) return true;
	var r = m.radius;
	for (var i = 0; i < 12; i++) { var a = i / 12 * TAU; if (isPointExplored(m.x + cos(a) * r, m.y + sin(a) * r)) return true; }
	return false;
}
function drawMobsAndMinions() {
	// Mobs: se ven en el círculo de visión y en las zonas donde ya se limpió la niebla.
	for (var i = 0, _q7 = ST.mobs; i < array_length(_q7); i++) { var m = _q7[i];
		if (!inViewPad(m.x, m.y, m.aggroRange + m.radius + 140) || !mob_explored(m)) continue;
		draw_mob(m);
	}
	apex_draw_corpses(ST.timeElapsed);
	for (var k = 0, _q8 = ST.minions; k < array_length(_q8); k++) { var mn = _q8[k];
		if (mn.team == "enemy" && !isPointVisibleToAlly(mn.x, mn.y)) continue;
		if (!inViewPad(mn.x, mn.y, mn.radius + 80)) continue;
		draw_minion(mn);
	}
	drawVirusFx();
	drawTacticalMarkersWorld();
	drawLockReticle();
}
global.MARKER_STYLE = { support: ["+", "#4fc1ee"], collect: ["B", "#4ddb8f"], danger: ["!", "#ff576d"], rally: ["R", "#f3c349"], defend: ["D", "#b092f7"] };
function drawTacticalMarkersWorld() {
	for (var i = 0, _q9 = ST.tacticalMarkers; i < array_length(_q9); i++) { var mk = _q9[i];
		if (mk.life <= 0 || !isPointVisibleToAlly(mk.x, mk.y) || !inViewPad(mk.x, mk.y, 90)) continue;
		var st = global.MARKER_STYLE[$ mk.kind] ?? global.MARKER_STYLE.support, pulse = 1 + sin(ST.timeElapsed * 4) * 0.06;
		cv_save(); cv_alpha(min(0.85, mk.life / 4 + 0.2));
		ring_stroke(mk.x, mk.y, 46 * pulse, st[1], 2, [6, 5]);
		cv_fill_style("rgba(10,10,20,.75)"); cv_circle(mk.x, mk.y, 12);
		cv_fill_style(st[1]); cv_font("silkb", 12); cv_text_align("center"); cv_text_baseline("middle"); cv_fill_text(st[0], mk.x, mk.y + 1);
		cv_restore(); }
}
function drawLockReticle() {
	var t = ST.lockTarget;
	if (t == undefined || !((global.IS_TOUCH && ST.autoAim) || ST.autoFire) || ST.mode != "playing" || !(t.hp > 0)) return;
	if (!isLiveTarget(t) || sget(t, "respawnTimer", 0) > 0 || !isPointVisibleToAlly(t.x, t.y)) return;
	var p = runPlayer();
	if (p == undefined || p.respawnTimer > 0) return;
	var r = sget(t, "radius", 14) + 10, hostile = sget(t, "behavior", "") != "neutral";
	cv_save(); cv_translate(t.x, t.y); cv_rotate(ST.timeElapsed * 2);
	cv_stroke_style(hostile ? "#ff576d" : "#f3c349"); cv_line_width(3); cv_line_cap("round");
	for (var i = 0; i < 4; i++) { cv_begin(); cv_arc(0, 0, r, i * pi / 2 - 0.35, i * pi / 2 + 0.35); cv_stroke(); }
	cv_rotate(-ST.timeElapsed * 2); cv_line_width(2);
	cv_begin(); cv_move(-5, 0); cv_line(5, 0); cv_move(0, -5); cv_line(0, 5); cv_stroke();
	cv_restore();
}
function draw_battle_pet(pet) {
	var h = hopOf(pet), foot = pet.y + pet.size;
	cv_save(); cv_translate(0, -liftAt(pet.x, pet.y));
	if (h.z > 0) hopShadow(pet.x, foot, pet.size, h.z);
	cv_save(); cv_translate(pet.x, foot - h.z); cv_scale(h.sx, h.sy); cv_translate(-pet.x, -foot);
	drawHabitatFauna(pet, ST.timeElapsed);
	cv_restore();
	cv_translate(0, -h.z);
	var rTag = (global.PET_ROLES[$ pet.role] ?? global.PET_ROLES.defender).tag;
	var lbl = "[" + rTag + "] Nv." + string(pet.level) + (sget(pet, "mLvl", 0) > 0 ? " +" + string(pet.mLvl) : "");
	px_text(lbl, round(pet.x), round(pet.y - pet.size - 14), pet.color, 8, 1);
	var bw = pet.size * 2.2, bx = round(pet.x - bw / 2), by = round(pet.y - pet.size - 9);
	fill_r(bx - 1, by - 1, bw + 2, 5, "#080e10"); fill_r(bx, by, round(bw * clamp(pet.hp / pet.maxHp, 0, 1)), 3, "#4ddb8f");
	cv_restore();
}
function drawBattleCreatures() {
	for (var i = 0, _q10 = ST.battleEggs; i < array_length(_q10); i++) { var egg = _q10[i];
		if (!isPointVisibleToAlly(egg.x, egg.y)) continue;
		var bob = sin(egg.pulse) * 3 - liftAt(egg.x, egg.y);
		ring_stroke(egg.x, egg.y + bob, 16 + sin(egg.pulse) * 2, "#f3c349", 2);
		var spr = pixIconSprite("egg", sget(egg, "color", "#4ddb8f"), sget(egg, "accent", "#bbf7db"), 2);
		if (spr != undefined && spr != -1) cv_draw_sprite(spr, 0, round(egg.x - 16), round(egg.y - 16 + bob), 32, 32);
	}
	for (var k = 0, _q11 = ST.battlePets; k < array_length(_q11); k++) draw_battle_pet(_q11[k]);
}
function barrier_fn(tt, d) { drawBarrierArt(d.flash, d.bd); }
function drawBarrierArt(flash, dmg) {
	var hexpts = function(rad) { var o = []; for (var i = 0; i < 6; i++) array_push(o, [cos(-pi / 2 + i * pi / 3) * rad, sin(-pi / 2 + i * pi / 3) * rad]); return o; };
	artPolyShape(cv_linear(-12, -14, 12, 14).add(0, flash ? "#fff" : "#2fb6b1").add(1, flash ? "#fff" : "#174958"), "rgba(7,37,46,.95)", hexpts(15), 1, 2);
	artPolyShape(cv_radial(-3, -4, 1, 0, 0, 11).add(0, flash ? "#fff" : "#cbfdf5").add(1, flash ? "#fff" : "#4cc9c0"), "rgba(8,55,69,.7)", hexpts(10.2), 1, 1.2);
	if (!flash) {
		cv_fill_style("#e8fefb");
		for (var i = 0; i < 6; i++) { var a = -pi / 2 + i * pi / 3; cv_circle(cos(a) * 12.6, sin(a) * 12.6, 1.5); }
		artOval("#b092f7", "rgba(22,8,50,.85)", 0, 0.5, 4.6, 4.3, 1.2);
		artOval("rgba(255,255,255,.85)", "rgba(255,255,255,0)", -1.5, -1.2, 1.5, 1.2, 0.1);
		cv_line_cap("round"); cv_line_join("round");
		if (dmg >= 1) { cv_begin(); cv_move(5, -14); cv_line(2, -6); cv_line(7, -1); cv_line(3, 6); cv_line(5, 14); cv_stroke_style("#080e10"); cv_line_width(3); cv_stroke(); cv_stroke_style("#f9924d"); cv_line_width(1); cv_stroke(); }
		if (dmg >= 2) { cv_begin(); cv_move(-14, -3); cv_line(-8, 1); cv_line(-10, 6); cv_line(-4, 10); cv_stroke_style("#080e10"); cv_line_width(3); cv_stroke(); cv_stroke_style("#f9924d"); cv_line_width(1); cv_stroke(); }
	}
}
function eng_shadow(ox, oy, w, dy) { cv_fill_style("rgba(0,0,0,.26)"); cv_begin(); cv_ellipse(ox, oy + dy, w, max(3, w * 0.28), 0, 0, TAU); cv_fill(); }
function draw_organ(org) {
	var ox = round(org.x), oy = round(org.y), flash = org.hitFlash > 0, hs = 18, tt = ST.timeElapsed;
	cv_save(); cv_translate(0, -liftAt(org.x, org.y));
	switch (org.type) {
		case "colony":
			ring_stroke(org.x, org.y, global.ROLE_TUNING.engineer.territoryColony, "rgba(243,195,73, 0.14)", 2, [10, 10]);
			hs = drawIngArt(org, ox, oy, flash);
			break;
		case "warehouse": {
			hs = drawIngArt(org, ox, oy, flash);
			var wt = string(floor(org.storedBiomass)) + "/" + string(org.capacity != 0 ? org.capacity : global.SPECIAL_BUILDS.warehouse.capacity);
			cv_font("silkb", 10); cv_text_align("center"); cv_text_baseline("alphabetic");
			cv_fill_style("#080e10"); cv_fill_text(wt, ox + 1, oy + 61); cv_fill_style("#e7ffef"); cv_fill_text(wt, ox, oy + 60);
			break; }
		case "heavy": hs = 24; eng_shadow(ox, oy, 20, 17); drawEngStruct("heavy", ox, oy, flash, 0, tt); break;
		case "wall": {
			hs = 15;
			var bf = (org.life != undefined && org.maxLife != undefined && org.maxLife != 0) ? org.life / org.maxLife : 1, bd = bf < 0.3 ? 2 : (bf < 0.6 ? 1 : 0);
			fill_r(ox - 12, oy + 15, 26, 4, "rgba(0,0,0,.25)");
			cv_save(); cv_translate(ox, oy);
			stampPixel("barrier" + (flash ? "F" : "N") + string(bd), 14, 0, 0, barrier_fn, { flash: flash, bd: bd });
			cv_restore();
			if (org.life != undefined) { fill_r(ox - 15, oy + 17, 30, 4, "#080e10"); fill_r(ox - 14, oy + 18, round(28 * clamp(org.life / org.maxLife, 0, 1)), 2, "#94adb8"); }
			break; }
		default: {
			var artH = drawIngArt(org, ox, oy, flash);
			if (artH > 0) hs = artH; else { eng_shadow(ox, oy, 15, 17); drawEngStruct(org.type, ox, oy, flash, 0, tt); } }
	}
	if (org.hp < org.maxHp) {
		var colHp = org.type == "colony" ? "#f3c349" : (org.type == "heavy" ? "#f9924d" : (org.type == "wall" ? "#94adb8" : (org.type == "turret" ? "#4fc1ee" : (org.type == "heal" ? "#4ddb8f" : "#b092f7"))));
		fill_r(ox - hs, oy - hs - 8, hs * 2, 5, "#080e10"); fill_r(ox - hs + 1, oy - hs - 7, round((hs * 2 - 2) * clamp(org.hp / org.maxHp, 0, 1)), 3, colHp);
	}
	cv_restore();
}
function drawStructures() {
	var L = [];
	for (var i = 0, _q12 = ST.organs; i < array_length(_q12); i++) { var org = _q12[i];
		if (org.team == "enemy" && !isPointVisibleToAlly(org.x, org.y)) continue;
		if (org.type != "colony" && !inViewPad(org.x, org.y, 180)) continue;
		array_push(L, org); }
	array_sort(L, function(a, b) { return a.y - b.y; });
	for (var k = 0; k < array_length(L); k++) draw_organ(L[k]);
}
function _agent_body_fn(d) {
	var a = d.a, T = d.t;
	// Flotación: la sombra queda abajo, separada del cuerpo, y el cuerpo sube y baja
	var phase = sin(T * 2.4 + a.x * 0.004), bobY = a.y - 4 + phase * 5;
	if (d.z == 0 && !d.oc) { cv_fill_style("rgba(0,8,12,.5)"); cv_begin(); cv_ellipse(a.x, a.y + a.radius * 1.65, a.radius * (0.85 - phase * 0.1), a.radius * 0.28, 0, 0, TAU); cv_fill(); }
	if (a.team == "enemy") {
		if (a[$ "_look"] == undefined) a._look = global.VIRUS_LOOK_IDS[unitNumber(a.id) mod array_length(global.VIRUS_LOOK_IDS)];
		drawUnitLook(a._look, a.x, bobY, a.radius, T, a.anim);
	} else {
		if (a[$ "_ops"] == undefined || a._ops.c != a.custom) a._ops = { c: a.custom, anim: a.anim, isEnemy: false, fijo: true };
		a._ops.anim = a.anim;
		drawPolishedPixelCell(a.x, bobY, a.radius, a.custom, a.angle, T, a._ops);
	}
}
function draw_agent_label(b) {
	var rl = global.ROLES[$ b.role] ?? global.ROLES.hunter;
	var lbl = "[" + rl.tag + "] " + b.name + (array_length(b.carriedEggs) > 0 ? " HUEVO×" + string(array_length(b.carriedEggs)) : "");
	cv_save(); cv_translate(0, -liftAt(b.x, b.y) - hopOf(b).z);
	cv_font("ps2p", 8); var lw = ceil(cv_measure_text(lbl)) + 8;
	fill_r(round(b.x - lw / 2), round(b.y - b.radius - 30), lw, 14, "rgba(8,14,16,.7)");
	px_text(lbl, round(b.x), round(b.y - b.radius - 20), b.team == "ally" ? "#f8fafc" : "#faa7af", 8, 1);
	var bw = b.radius * 2.1, bx = round(b.x - bw / 2), by = round(b.y - b.radius - 13);
	fill_r(bx - 1, by - 1, bw + 2, 6, "#080e10"); fill_r(bx, by, round(bw * clamp(b.hp / b.maxHp, 0, 1)), 4, b.team == "ally" ? "#4ddb8f" : "#ff576d");
	cv_restore();
}
function draw_agent(b) {
	var T = ST.timeElapsed, hop = hopOf(b);
	if (kitOf(b.race) == "leukocyte" && b.skillActive > 0) ring_stroke(b.x, b.y, b.radius + 14, "#8cd9f8", 3);
	cv_save();
	var lft = liftAt(b.x, b.y), oc = scenery_behind(b);
	if (hop.z > 0 && !oc) hopShadow(b.x, b.y + b.radius * 1.65 - lft, b.radius, hop.z);
	cv_pose(b.x, b.y + b.radius - lft - hop.z, b.x, b.y + b.radius, 0, hop.sx, hop.sy);
	swimPose(b, T, _agent_body_fn, { a: b, t: T, z: hop.z, oc: oc });
	cv_restore();
	draw_agent_label(b);
}
function drawAgents() {
	var T = ST.timeElapsed, ag = ST.agents;
	for (var i = 0; i < array_length(ag); i++) { var a = ag[i];
		if (a.respawnTimer > 0 || (a.team == "enemy" && !isPointVisibleToAlly(a.x, a.y)) || !inViewPad(a.x, a.y, a.radius + 160)) continue;
		if (a.markTimer > 0) ring_stroke(a.x, a.y, a.radius + 10 + sin(T * 8) * 2, "rgba(255,87,109, 0.85)", 3, [5, 4]);
		if (a.warCry > 0) ring_stroke(a.x, a.y, a.radius + 6, "rgba(249,146,77, 0.7)", 2);
	}
	for (var k = 0; k < array_length(ag); k++) { var b = ag[k];
		if (b.respawnTimer > 0 || (b.team == "enemy" && !isPointVisibleToAlly(b.x, b.y)) || !inViewPad(b.x, b.y, b.radius + 160)) continue;
		draw_agent(b);
	}
}
function drawProjectilesAndEffects() {
	for (var i = 0, _q13 = ST.bullets; i < array_length(_q13); i++) { var b = _q13[i];
		if (!inViewPad(b.x, b.y, 80)) continue;
		if (b.team != "ally" && !(b.team == "neutral_mob" ? isPointExplored(b.x, b.y) : isPointVisibleToAlly(b.x, b.y))) continue;
		var s = b.radius * 2, byy = b.y - liftAt(b.x, b.y), x0 = round(b.x - s / 2), y0 = round(byy - s / 2), k0 = max(2, round(s / 4));
		fill_r(x0 - 2, y0 - 2, s + 4, s + 4, "#080e10"); fill_r(x0, y0, s, s, b.color);
		// esquinas recortadas y brillo: se lee como proyectil y no como un cuadro suelto
		fill_r(x0, y0, k0, k0, "#080e10"); fill_r(x0 + s - k0, y0, k0, k0, "#080e10"); fill_r(x0, y0 + s - k0, k0, k0, "#080e10"); fill_r(x0 + s - k0, y0 + s - k0, k0, k0, "#080e10");
		fill_r(x0 + k0, y0 + k0, k0, k0, "#ffffff"); }
	for (var k = 0, _q14 = ST.shockwaves; k < array_length(_q14); k++) { var sw = _q14[k];
		if (sw.x > 0 && !isPointVisibleToAlly(sw.x, sw.y)) continue;   // 1.5.20: lo que ocurre bajo la niebla no se delata
		cv_save(); cv_alpha(sw.life / sw.maxLife); ring_stroke(sw.x, sw.y - liftAt(sw.x, sw.y), sw.r, sw.color, 3); cv_restore(); }
	for (var p = 0, _q15 = ST.particles; p < array_length(_q15); p++) { var pt = _q15[p];
		if (!inViewPad(pt.x, pt.y, 60)) continue;
		cv_alpha(clamp(pt.life / pt.maxLife, 0, 1)); fill_r(round(pt.x), round(pt.y - liftAt(pt.x, pt.y)), pt.size, pt.size, pt.color); }
	cv_alpha(1);
}
function drawPlacementPreviews() {
	var at = (ST.placingOrganType != undefined || ST.placingRoleTool != undefined) ? pointerWorld() : runPlayer();
	cv_save();
	if (at != undefined) cv_translate(0, -liftAt(at.x, at.y));
	drawPreviewShapes();
	cv_restore();
}
function drawPreviewShapes() {
	var pl = runPlayer();
	if (ST.placingOrganType != undefined) {
		var pw = pointerWorld(), wx = pw.x, wy = pw.y, pType = ST.placingOrganType;
		var valid = pl != undefined && checkBuildSpot(pl, pType, wx, wy) == undefined;
		var col = valid ? "#4ddb8f" : "#ff576d";
		ring_stroke(wx, wy, (global.STRUCT_RADIUS[$ pType] ?? 18) + 6, col, 3, [6, 6]);
		if (pType != "wall") { cv_save(); cv_alpha(valid ? 0.62 : 0.32); drawEngStruct(pType, round(wx), round(wy), false, 0.5, ST.timeElapsed); cv_restore(); }
		if (global.SPECIAL_BUILDS[$ pType] != undefined && pl != undefined) {
			cv_alpha(0.35);
			ring_stroke(pl.x, pl.y, global.ROLE_TUNING.engineer.buildRange, col, 2, [6, 6]);
			if (pType == "heavy") ring_stroke(wx, wy, global.SPECIAL_BUILDS.heavy.range, col, 2, [6, 6]);
			cv_alpha(1);
		}
	}
	if (pl != undefined && pl.respawnTimer <= 0 && ST.placingRoleTool != undefined && ST.placingOrganType == undefined && (pl.role == "scout" || pl.role == "harvester")) {
		var sc = pl.role == "scout", rng = roleToolRange(pl.role), eff = sc ? global.ROLE_TUNING.scout.beaconRadius : global.ROLE_TUNING.harvester.nodeRadius;
		var pw2 = pointerWorld(), mx = pw2.x, my = pw2.y;
		var spot = sc ? beaconSpot(mx, my, eff * (1 + 0.12 * runLv(pl, "sc_beacon"))) : undefined;
		var okRange = dist(pl.x, pl.y, mx, my) <= rng && !(spot != undefined && spot.error != "") && !(!sc && onBeaconEye(mx, my, 40));
		if (spot != undefined) for (var se = 0; se < array_length(spot.eyes); se++) fill_r(spot.eyes[se].x - 5, spot.eyes[se].y - 5, 10, 10, spot.eyes[se].bad ? "#ff576d" : "#4fc1ee");
		ring_stroke(pl.x, pl.y, rng, sc ? "rgba(79,193,238, 0.45)" : "rgba(77,219,143, 0.45)", 2, [6, 8]);
		var c2 = okRange ? (sc ? "#4fc1ee" : "#4ddb8f") : "#ff576d";
		ring_stroke(mx, my, 14, c2, 3, [6, 8]);
		cv_alpha(0.5); ring_stroke(mx, my, eff, c2, 2, [6, 8]); cv_alpha(1);
	}
	if (pl != undefined && pl.respawnTimer <= 0) {
		if (pl.role == "hunter" && pl.toolCd <= 0 && ST.placingOrganType == undefined)
			ring_stroke(pl.x, pl.y, global.ROLE_TUNING.hunter.cryRadius * (1 + 0.14 * runLv(pl, "hn_cry")), "rgba(255,87,109, 0.3)", 2, [4, 8]);
		var PR = global.IS_TOUCH ? { scout: "ROL: BOTÓN BALIZA", harvester: "ROL: BOTÓN NODO", hunter: "ROL: BOTÓN GRITO", engineer: "ROL: CONSTRUIR (OBRAS)" }
			: { scout: "[R] BALIZA", harvester: "[R] NODO", hunter: "[R] GRITO", engineer: "[1]-[6] CONSTRUIR" };
		var prompt = PR[$ pl.role];
		if (prompt != undefined && ST.timeElapsed < 40 && (pl.role == "engineer" || pl.toolCd <= 0))
		{
			cv_font("ps2p", 9);
			var pwd = ceil(cv_measure_text(prompt)) + 12, py = round(labelY(pl.x, pl.y + pl.radius + 28, pwd, 20, 1));
			fill_r(round(pl.x - pwd / 2), py - 14, pwd, 20, "rgba(8,14,16,.85)");
			px_text(prompt, round(pl.x), py, (global.ROLES[$ pl.role] ?? global.ROLES.hunter).color, 9, 0);
		}
	}
}
function drawFogAndFloatingTexts() {
	perf("");
	drawSceneryFront();
	perf("drawSceneryFront");
	fog_build_surface();
	if (surface_exists(global.fogSurfOut)) {
		gpu_set_texfilter(true);
		gpu_set_blendmode(bm_normal);
		draw_surface_stretched(global.fogSurfOut, 0, 0, global.WORLD_SIZE, global.WORLD_SIZE);
		gpu_set_texfilter(false);
	}
	var fpx = global.IS_TOUCH ? 9 : 10;
	for (var i = 0, _q16 = ST.floatingTexts; i < array_length(_q16); i++) { var ft = _q16[i];
		if (!inViewPad(ft.x, ft.y, 300)) continue;
		cv_font("ps2p", fpx);
		var fy = labelY(ft.x, ft.y - liftAt(ft.x, ft.y), cv_measure_text(ft.text), 13, -1);
		cv_alpha(clamp(ft.life / ft.maxLife, 0, 1)); px_text(ft.text, round(ft.x), round(fy), ft.color, fpx, 2); }
	cv_alpha(1);
	global.labelBoxes = [];
}
function drawMapHazards(x0, x1, y0, y1) {
	var hz = ST.hazards, t = ST.timeElapsed;
	for (var i = 0; i < array_length(hz); i++) { var h = hz[i];
		if (h.x + h.r < x0 || h.x - h.r > x1 || h.y + h.r < y0 || h.y - h.r > y1) continue;
		cv_save(); cv_translate(round(h.x), round(h.y));
		if (h.kind == "pool") drawPool(h, t); else drawGeyser(h, t);
		cv_restore(); }
}
function drawPool(h, t) {
	var r = h.r;
	cv_fill_style("rgba(6,20,11,.55)"); cv_circle(0, 0, r * 1.08);
	cv_fill_style(cv_radial(0, 0, 0, 0, 0, r).add(0, "rgba(211,246,160,.62)").add(0.55, "rgba(126,204,22,.5)").add(1, "rgba(24,90,20,.45)"));
	cv_begin(); cv_arc(0, 0, r, 0, TAU); cv_fill();
	cv_stroke_style("rgba(233,251,204,.55)"); cv_line_width(3); cv_line_dash([14, 10]); cv_stroke(); cv_line_dash([]);
	for (var i = 0; i < 4; i++) {
		var yy = -r * 0.5 + i * r * 0.33, w = sqrt(max(0, r * r - yy * yy)) * 0.6, o = sin(t * 1.4 + i * 1.7 + h.ph) * r * 0.15;
		fill_r(round(-w / 2 + o), round(yy), round(w), 2, "rgba(233,251,204,.18)");
	}
	for (var k = 0; k < 8; k++) {
		var f = frac(t * 0.45 + k * 0.125 + h.ph), a = k * 2.4 + h.ph;
		var xx = cos(a) * r * 0.62 * (((k mod 3) + 1) / 3), y2 = sin(a) * r * 0.5 + r * 0.25 - f * r * 0.7, s = 3 + (k mod 3) * 2;
		fill_r(round(xx), round(y2), s, s, cv_rgba(233, 251, 204, 0.7 * (1 - f)));
		fill_r(round(xx), round(y2), 1, 1, cv_rgba(255, 255, 255, 0.6 * (1 - f)));
	}
}
function drawGeyser(h, t) {
	var r = h.r;
	ring_stroke(0, 0, r, "rgba(249,146,77,.16)", 2, [8, 10]);
	if (h.st == 1) {
		var p = 1 - h.t / 1.5, flick = 0.5 + 0.5 * sin(t * 26);
		cv_fill_style(cv_rgba(239, 68, 79, 0.06 + 0.2 * p * (0.6 + 0.4 * flick))); cv_circle(0, 0, r);
		ring_stroke(0, 0, r * (1 - 0.85 * p), cv_rgba(251, 213, 173, 0.4 + 0.5 * p), 3);
	}
	cv_fill_style("rgba(10,6,4,.7)"); cv_circle(0, 0, r * 0.34);
	ring_stroke(0, 0, r * 0.3, "#3b2922", 6);
	var hot = (h.st == 1 || h.st == 2) ? 1 : 0.35 + 0.15 * sin(t * 3 + h.ph);
	cv_fill_style(cv_radial(0, 0, 0, 0, 0, r * 0.28).add(0, cv_rgba(251, 232, 141, hot)).add(0.6, cv_rgba(242, 108, 29, hot * 0.9)).add(1, "rgba(124,38,18,.6)"));
	cv_begin(); cv_arc(0, 0, r * 0.27, 0, TAU); cv_fill();
	if (h.st == 2) {
		var p2 = 1 - h.t / 0.7;
		cv_fill_style(cv_radial(0, 0, 0, 0, 0, r).add(0, cv_rgba(254, 245, 221, 0.85 * (1 - p2))).add(0.6, cv_rgba(249, 146, 77, 0.5 * (1 - p2))).add(1, "rgba(249,146,77,0)"));
		cv_begin(); cv_arc(0, 0, r * (0.5 + 0.6 * p2), 0, TAU); cv_fill();
		for (var i = 0; i < 9; i++) {
			var a = i * 0.7 + h.ph, d = r * 0.2 + p2 * r * 0.9, yy = -p2 * 80 - (i mod 3) * 10;
			fill_r(round(cos(a) * d * 0.6), round(sin(a) * d * 0.4 + yy), 5, 5, cv_rgba(254, 236, 214, 0.6 * (1 - p2)));
		}
	} else if (h.st == 0) {
		for (var k = 0; k < 3; k++) {
			var f = frac(t * 0.4 + k / 3 + h.ph), s = 4 + f * 6;
			fill_r(round(sin(t + k * 2 + h.ph) * 6 - s / 2), round(-f * 50 - s / 2), round(s), round(s), cv_rgba(226, 234, 240, 0.22 * (1 - f)));
		}
	}
}

/// Fauna en batalla (mascotas desplegadas). Versión de partida: salvajes e invasores con su arte, domésticas con el de las especies.
function fauna_stamp_fn(tt, d) {
	drawStageLook(d, tt);
}
function drawHabitatFauna(f, time) {
	var df = getFaunaDef(f.type);
	if (f == undefined || df == undefined) return;
	var r = max(8, sget(f, "size", 14));
	var anim = sget(f, "anim", undefined);
	var yy = f.y + (anim != undefined ? sin(anim.bobPhase) * 2 : 0);
	var hit = anim != undefined && anim.hitFlash > 0;
	var inv = string_pos("inv_", string(f.type)) == 1;
	var wild = sget(df, "wild", false) || inv || string_pos("wild_", string(f.type)) == 1;
	var wildArt = df[$ "art"] ?? f.type;
	var dom = sget(f, "domesticVariant", false);
	var stageId = (sget(f, "level", 0) != 0 && sget(f, "maxLevel", 0) != 0) ? petStage(f.level, f.maxLevel).id : "adult";
	cv_save();
	artOval("rgba(0,0,0,.24)", "transparent", f.x + 3, yy + 5, r, r * 0.65);
	if (wild && sget(f, "untamed", false)) artOval("rgba(255,87,109,.14)", "rgba(255,87,109,.3)", f.x, yy, r * 1.7, r * 1.7, 1);
	cv_translate(f.x, yy);
	var key = (dom ? "petdom_" + f.type : (wild ? wildArt : f.type)) + "|" + string(f.color) + "|" + (hit ? "1" : "0") + "|" + stageId;
	stampPixel(key, round(r), f.type == "diatom" ? time * 0.6 : sget(f, "angle", 0), time, fauna_stamp_fn,
		{ inv: inv, kind: inv ? sget(df, "kind", "larva") : undefined, type: f.type, art: wildArt, r: r, col: f.color, acc: sget(f, "accent", f.color), hit: hit, wild: wild, dom: dom, stage: stageId });
	cv_restore();
}

// ---------- bucle de dibujo de la partida ----------
#macro MARGEN_HUD 56
/// El exterior no se muestra: la cámara se frena en el borde del mundo (deja 56 px arriba para las barras).
function limitarCamara(sx, sy) {
	var z = ST.camera.zoom, hw = view_w() / 2 / z, hh = view_h() / 2 / z, m = MARGEN_HUD / z, W = global.WORLD_SIZE;
	ST.camera.x = (hw > W - hw ? W / 2 : clamp(ST.camera.x + sx, hw, W - hw)) - sx;
	ST.camera.y = (hh - m > W - hh ? (W - m) / 2 : clamp(ST.camera.y + sy, hh - m, W - hh)) - sy;
}
/// Pared del mundo: membrana por dentro del borde y franja lisa sobre el margen superior.
function drawMembrana() {
	var W = global.WORLD_SIZE, g = 24, m = MARGEN_HUD / ST.camera.zoom + 20;
	cv_fill_style("#12081f");
	cv_fill_rect(-20, -m, W + 40, m);
	cv_fill_rect(0, 0, W, g); cv_fill_rect(0, W - g, W, g); cv_fill_rect(0, g, g, W - 2 * g); cv_fill_rect(W - g, g, g, W - 2 * g);
	cv_stroke_style(mapTheme().border); cv_line_width(6); cv_stroke_rect(g, g, W - 2 * g, W - 2 * g);
}
function renderGameplay() {
	var vw = view_w(), vh = view_h();
	var shx = ST.screenShake > 0 ? (random(1) - 0.5) * ST.screenShake : 0;
	var shy = ST.screenShake > 0 ? (random(1) - 0.5) * ST.screenShake : 0;
	cv_reset_transform();
	limitarCamara(shx, shy);
	drawPixelGridBackground(ST.camera.x + shx, ST.camera.y + shy, vw, vh);
	drawAmbientMotes();
	cv_save();
	cv_translate(round(vw / 2 - (ST.camera.x + shx) * ST.camera.zoom), round(vh / 2 - (ST.camera.y + shy) * ST.camera.zoom));
	cv_scale(ST.camera.zoom, ST.camera.zoom);
	perf("");
	drawWorldFloor();   // incluye la membrana, bajo las piezas del escenario
	perf("drawWorldFloor");
	drawRoleTools();
	perf("drawRoleTools");
	drawOrbsAndMothers();
	perf("drawOrbsAndMothers");
	drawMobsAndMinions();
	perf("drawMobsAndMinions");
	drawContaminados();
	perf("drawContaminados");
	drawBattleCreatures();
	perf("drawBattleCreatures");
	org_draw();
	perf("org_draw");
	drawStructures();
	perf("drawStructures");
	drawAgents();
	perf("drawAgents");
	drawDepthPass();
	perf("drawDepthPass");
	drawProjectilesAndEffects();
	perf("drawProjectilesAndEffects");
	drawPlacementPreviews();
	bench_draw();
	perf("drawPlacementPreviews");
	drawFogAndFloatingTexts();
	perf("drawFogAndFloatingTexts");
	cv_restore();
	cv_reset_transform();
}

// ---------- radar ----------
function radar_rect() { var s = 168; return { x: view_w() - s - 12 - 6, y: view_h() - s - 12 - 6 - 64, s: s }; }
function renderPixelRadar(ox, oy, s) {
	var sc = s / global.WORLD_SIZE;
	cv_save(); cv_translate(ox, oy);
	fill_r(0, 0, s, s, mapTheme().radar);
	var S = global.MAP_SECTORS;
	for (var i = 0; i < array_length(S); i++) ring_stroke(S[i].x * sc, S[i].y * sc, S[i].r * sc, S[i].stroke, 2);
	for (var h = 0, _q17 = ST.hazards; h < array_length(_q17); h++) { var hz = _q17[h];
		cv_fill_style(hz.kind == "pool" ? "rgba(156,230,53,.55)" : (hz.st == 1 ? "rgba(239,68,79,.95)" : "rgba(249,146,77,.8)"));
		cv_circle(hz.x * sc, hz.y * sc, max(2, hz.r * sc * 0.6)); }
	var am = ST.allyMother, em = ST.enemyMother;
	fill_r(round(am.x * sc - 6), round(am.y * sc - 6), 12, 12, "#4fc1ee");
	if (isPointVisibleToAlly(em.x, em.y)) fill_r(round(em.x * sc - 6), round(em.y * sc - 6), 12, 12, "#ff576d");
	for (var b = 0, _q18 = ST.beacons; b < array_length(_q18); b++) { var bc = _q18[b];
		if (sget(bc, "team", "ally") != "ally" && !isPointVisibleToAlly(bc.x, bc.y)) continue;
		ring_stroke(bc.x * sc, bc.y * sc, bc.radius * sc, bc.alert > 0 ? "#ff576d" : "rgba(79,193,238, 0.45)", 1);
		fill_r(round(bc.x * sc - 2), round(bc.y * sc - 2), 4, 4, bc.alert > 0 ? "#ff576d" : "#4fc1ee"); }
	// alertas: la Madre asediada y los compañeros con poca vida parpadean
	var tt = ST.timeElapsed, pulse = 0.5 + 0.5 * sin(tt * 8), besieged = am.hitFlash > 0;
	for (var z = 0, _q19 = ST.mobs; z < array_length(_q19) && !besieged; z++) { var iv = _q19[z];
		if (iv.type == "invader" && iv.hp > 0 && !sget(iv, "entering", false) && !sget(iv, "retreating", false) && dist(iv.x, iv.y, am.x, am.y) < am.radius + iv.radius + 260) besieged = true; }
	if (besieged) {
		ring_stroke(am.x * sc, am.y * sc, 9 + pulse * 5, cv_rgba(255, 87, 109, 0.45 + 0.5 * pulse), 2);
		if (tt - (ST[$ "motherAlertAt"] ?? -99) > 25) { ST.motherAlertAt = tt; pushToast("¡Tu Madre está siendo atacada!"); }
	}
	var me = runPlayer();
	if (me != undefined) for (var y1 = 0, _q20 = ST.minions; y1 < array_length(_q20); y1++) { var mz = _q20[y1];
		if (sget(mz, "squadOwnerId", undefined) != me.id || mz.hp <= 0 || mz.hp > (sget(mz, "maxHp", 55) ?? 55) * 0.3) continue;
		fill_r(round(mz.x * sc - 3), round(mz.y * sc - 3), 6, 6, cv_rgba(243, 195, 73, 0.4 + 0.6 * pulse)); }
	for (var c = 0, _q21 = ST.collectors; c < array_length(_q21); c++) if (sget(_q21[c], "team", "ally") == "ally" || isPointVisibleToAlly(_q21[c].x, _q21[c].y)) fill_r(round(_q21[c].x * sc - 2), round(_q21[c].y * sc - 2), 4, 4, "#4ddb8f");
	for (var o = 0, _q22 = ST.organs; o < array_length(_q22); o++) { var org = _q22[o];
		if (org.type != "colony" && org.type != "heavy" && org.type != "warehouse" && org.type != "nest" && org.type != "turret") continue;
		var vis = org.team == "ally" ? isPointVisibleToAlly(org.x, org.y) : isPointSeenByScout(org.x, org.y);
		if (!vis) continue;
		var sz = org.type == "colony" ? 6 : 4;
		fill_r(round(org.x * sc - sz / 2), round(org.y * sc - sz / 2), sz, sz, org.team == "enemy" ? "#ff576d" : (org.type == "colony" ? "#f3c349" : "#f9924d")); }
	for (var n = 0, _q23 = ST.minions; n < array_length(_q23); n++) { var mn = _q23[n];
		var v2 = mn.team == "ally" ? isPointVisibleToAlly(mn.x, mn.y) : isPointSeenByScout(mn.x, mn.y);
		if (v2) fill_r(round(mn.x * sc - 1), round(mn.y * sc - 1), 3, 3, mn.team == "ally" ? "#8cd9f8" : "#ff7b91"); }
	for (var m = 0, _q24 = ST.mobs; m < array_length(_q24); m++) { var mb = _q24[m];
		if (!isPointVisibleToAlly(mb.x, mb.y)) continue;
		if (mb.behavior == "boss" && !sget(mb, "genericElite", false)) fill_r(round(mb.x * sc - 3), round(mb.y * sc - 3), 6, 6, "#f3c349");
		else if (mb.behavior == "aggressive") fill_r(round(mb.x * sc - 2), round(mb.y * sc - 2), 4, 4, "#f9924d");
		else fill_r(round(mb.x * sc - 1), round(mb.y * sc - 1), 3, 3, "#3bceba"); }
	for (var a = 0, _q25 = ST.agents; a < array_length(_q25); a++) { var ag = _q25[a];
		if (ag.respawnTimer > 0 || (ag.team == "enemy" && !isPointSeenByScout(ag.x, ag.y))) continue;
		fill_r(round(ag.x * sc - 3), round(ag.y * sc - 3), 7, 7, ag.isPlayer ? "#ffffff" : (ag.team == "ally" ? "#8cd9f8" : "#ff576d")); }
	if (surface_exists(global.fogSurfOut)) {
		cv_apply_matrix();
		gpu_set_texfilter(true); gpu_set_blendmode(bm_normal);
		draw_surface_stretched(global.fogSurfOut, 0, 0, s, s);
		gpu_set_texfilter(false);
	}
	for (var k = 0, _q26 = ST.tacticalMarkers; k < array_length(_q26); k++) { var mk = _q26[k];
		if (!isPointVisibleToAlly(mk.x, mk.y)) continue;
		var st = global.MARKER_STYLE[$ mk.kind] ?? global.MARKER_STYLE.support, px = mk.x * sc, py = mk.y * sc;
		cv_alpha(min(1, mk.life / 5 + 0.25));
		ring_stroke(px, py, 5 + (1 - mk.life / mk.maxLife) * 3, st[1], 1.5);
		fill_r(px - 4, py - 4, 8, 8, "#101018");
		cv_fill_style(st[1]); cv_font("silkb", 8); cv_text_align("center"); cv_text_baseline("middle"); cv_fill_text(st[0], px, py + 0.5);
		cv_alpha(1); }
	var pl = runPlayer();
	if (pl != undefined && pl.respawnTimer <= 0) {
		var near = undefined, nd = infinity;
		for (var q = 0, _q27 = ST.biomassOrbs; q < array_length(_q27); q++) { var orb = _q27[q];
			if (!(orb.value > 0) || !isPointVisibleToAlly(orb.x, orb.y)) continue;
			var d = dist(pl.x, pl.y, orb.x, orb.y);
			if (d < nd && d <= max(0, pl.visionRadius)) { near = orb; nd = d; } }
		if (near != undefined) {
			cv_save(); cv_translate(pl.x * sc, pl.y * sc); cv_rotate(arctan2(near.y - pl.y, near.x - pl.x)); cv_translate(12, 0);
			cv_begin(); cv_move(8, 0); cv_line(-5, -6); cv_line(-2, 0); cv_line(-5, 6); cv_close();
			cv_stroke_style("#101018"); cv_line_width(2); cv_stroke(); cv_fill_style("#f3c349"); cv_fill();
			cv_restore();
		}
	}
	var vw = view_w() / ST.camera.zoom, vh = view_h() / ST.camera.zoom;
	var rx0 = clamp(round((ST.camera.x - vw / 2) * sc), 0, s), ry0 = clamp(round((ST.camera.y - vh / 2) * sc), 0, s);
	var rx1 = clamp(round((ST.camera.x + vw / 2) * sc), 0, s), ry1 = clamp(round((ST.camera.y + vh / 2) * sc), 0, s);
	cv_stroke_style("rgba(255,255,255, 0.55)"); cv_line_width(1);
	if (rx1 > rx0 && ry1 > ry0) cv_stroke_rect(rx0, ry0, rx1 - rx0, ry1 - ry0);
	cv_restore();
}
