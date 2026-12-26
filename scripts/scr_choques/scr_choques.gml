/// scr_choques — Choques sólidos con el escenario (collisions.js) y salto automático sobre obstáculos.
/// Solo choca la BASE de cada pieza; las piezas bajas, las obras y las Madres se saltan.
#macro FEET_DY .45
#macro FEET_R .72
#macro HOP_MIN_SPEED 4

global.hop_top = 0;
global.hop_base = 0;
global.hopTeam = "";
global.hopSelf = undefined;
global.HOP_BIG = { turret: [16, 44, 15, 62], heal: [16, 52, 16, 72], warehouse: [38, 52, 18, 64], colony: [24, 50, 20, 40] };

/// Saca a un cuerpo de una elipse y le quita la velocidad que empuja contra ella. Los bots además rodean la pieza.
function solid_out(a, r, f, steer) {
	var A = f.rx + r * FEET_R, B = f.ry + r * FEET_R * .6, dx = a.x - f.x, dy = a.y + r * FEET_DY - f.y;
	if (abs(dx) >= A || abs(dy) >= B) return;
	var k = point_distance(0, 0, dx / A, dy / B);
	if (k >= 1) return;
	if (k < .001) { dx = 0; dy = B; } else { dx /= k; dy /= k; }
	var ox = a.x, oy = a.y;
	a.x = f.x + dx; a.y = f.y + dy - r * FEET_DY;
	var nx = dx / (A * A), ny = dy / (B * B), n = max(.0000001, point_distance(0, 0, nx, ny)), pen = point_distance(a.x, a.y, ox, oy);
	nx /= n; ny /= n;
	var vx = a[$ "vx"] ?? 0, vy = a[$ "vy"] ?? 0, vn = vx * nx + vy * ny;
	if (vn < 0) { a.vx = vx - vn * nx; a.vy = vy - vn * ny; }
	if (!steer) return;
	var crs = nx * vy - ny * vx, sd = a[$ "_side"] ?? 0;
	if (sd == 0 || abs(crs) > abs(vn) * .8) { sd = crs > 0 ? 1 : (crs < 0 ? -1 : choose(1, -1)); a._side = sd; }
	var s = min(pen, 12) * .9 * sd;
	a.x += -ny * s; a.y += nx * s;
}
function esc_feet(m, xx, yy) { return esc_cell(m.feet, m.fgw, floor(xx / ESC_FINO), floor(yy / ESC_FINO)); }
/// Altura de la pieza baja que hay bajo los pies (0 = ninguna)
function solids_lowAt(xx, yy, r, margin) {
	var m = global.esc; if (m == undefined) return 0;
	var py = yy + r * FEET_DY, L = esc_cell(m.hops, m.fgw, floor(xx / ESC_FINO), floor(py / ESC_FINO)), top = 0;
	if (L == undefined) return 0;
	for (var i = 0; i < array_length(L); i++) { var f = L[i];
		if (f.top > top && point_distance(0, 0, (xx - f.x) / (f.rx + r * margin * .6), (py - f.y) / (f.ry + r * margin * .4)) < 1) top = f.top; }
	return top;
}
/// Punto libre más cercano: para construir sin quedar metido en una roca
function solids_free(xx, yy, r) {
	var m = global.esc, p = { x: xx, y: yy };
	if (m != undefined) repeat (3) {
		var L = esc_feet(m, p.x, p.y), moved = false;
		if (L == undefined) break;
		for (var i = 0; i < array_length(L); i++) { var f = L[i], dx = p.x - f.x, dy = p.y - f.y, A = f.rx + r, B = f.ry + r;
			if (abs(dx) >= A || abs(dy) >= B) continue;
			var k = point_distance(0, 0, dx / A, dy / B);
			if (k < 1) { moved = true; p.x = f.x + (k < .001 ? 0 : dx / k); p.y = f.y + (k < .001 ? B : dy / k); } }
		if (!moved) break;
	}
	return p;
}
/// ¿Hay alguna pieza donde caería algo de radio r? tallOnly: ignora lo que se puede saltar
function solids_blocked(xx, yy, r, tallOnly) {
	var m = global.esc; if (m == undefined) return false;
	var L = esc_feet(m, xx, yy);
	if (L != undefined) for (var i = 0; i < array_length(L); i++) { var f = L[i];
		if (!(tallOnly && f.low) && point_distance(0, 0, (xx - f.x) / (f.rx + r), (yy - f.y) / (f.ry + r * .6)) < 1) return true; }
	return !tallOnly && solids_lowAt(xx, yy - r * FEET_DY, r, 1) > 0;
}
/// Los muros protegen a la Madre: quien va hacia ella choca primero con el muro y debe romperlo
function solid_walls(who, dt) {
	var W = [];
	for (var i = 0, _q1 = ST.organs; i < array_length(_q1); i++) { var o = _q1[i]; if (o.type == "wall" && o.hp > 0) array_push(W, o); }
	var nw = array_length(W);
	for (var q = 0; q < array_length(who); q++) {
		var a = who[q][0], r = who[q][1], pv = a[$ "_wp"], px = a.x, py = a.y;
		if (pv != undefined) { px = pv[0]; py = pv[1]; }
		if (nw > 0) {
			var best = undefined, bd = 230, isP = a[$ "isPlayer"] ?? false, tm = a[$ "team"], inv = (a[$ "type"] ?? "") == "invader";
			for (var w = 0; w < nw; w++) { var b = W[w], d = point_distance(b.x, b.y, px, py);
				if (d >= bd || !(inv || (tm != undefined && tm != b.team && tm != "neutral_mob"))) continue;
				var mom = b.team == "enemy" ? ST.enemyMother : ST.allyMother;
				if (mom == undefined) continue;
				var mx = mom.x - px, my = mom.y - py, md = point_distance(0, 0, mx, my);
				if (point_distance(mom.x, mom.y, b.x, b.y) < md && (b.x - px) * mx + (b.y - py) * my > .3 * d * md) { best = b; bd = d; } }
			if (best != undefined) {
				var R = 24 + r, dd = max(1, bd);
				if (!isP) { var go = min(point_distance(a.x, a.y, px, py), max(0, bd - R)); a.x = px + (best.x - px) / dd * go; a.y = py + (best.y - py) / dd * go; }
				var dx = a.x - best.x, dy = a.y - best.y, dq = max(.001, point_distance(0, 0, dx, dy));
				if (dq <= R + 3) { if (dq < R) { a.x = best.x + dx / dq * R; a.y = best.y + dy / dq * R; } best.hp -= 30 * dt; best.hitFlash = .1; }
			}
		}
		if (pv == undefined) a._wp = [a.x, a.y]; else { pv[@ 0] = a.x; pv[@ 1] = a.y; }
	}
}
function resolveMatchSolids(dt) {
	var who = [], i, a;
	for (i = 0; i < array_length(ST.agents); i++) { a = ST.agents[i]; if (!(a.respawnTimer > 0) && a.fly == undefined) array_push(who, [a, a.radius, !a.isPlayer]); }
	for (i = 0; i < array_length(ST.mobs); i++) { a = ST.mobs[i]; if (!a._quieto && a.hp > 0 && !(a[$ "entering"] ?? false)) array_push(who, [a, a.radius, true]); }
	for (i = 0; i < array_length(ST.minions); i++) { a = ST.minions[i]; if (a.hp > 0) array_push(who, [a, a.radius, true]); }
	for (i = 0; i < array_length(ST.battlePets); i++) { a = ST.battlePets[i]; if (a.hp > 0) array_push(who, [a, a.size, true]); }
	if (is_array(ST.contaminados)) for (i = 0; i < array_length(ST.contaminados); i++) { a = ST.contaminados[i]; if (!a.dead) array_push(who, [a, a.radius, true]); }
	solid_walls(who, dt);
	// los cuerpos GRANDES no caben sobre un centinela ni un órgano (los pequeños los saltan)
	var B = [], nq = array_length(who), q;
	for (i = 0; i < array_length(ST.beacons); i++) { a = ST.beacons[i]; if (a.hp > 0) array_push(B, [a[$ "px"] ?? a.x, a[$ "py"] ?? a.y]); }
	for (i = 0; i < array_length(ST.collectors); i++) { a = ST.collectors[i]; if (a.hp > 0) array_push(B, [a.x, a.y]); }
	var m = esc_current();
	for (q = 0; q < nq; q++) { a = who[q][0]; var r = who[q][1], steer = who[q][2];
		if (r >= 30 && steer) for (i = 0; i < array_length(B); i++) {
			var R = 46 + r * .8, dx = a.x - B[i][0], dy = (a.y - B[i][1]) / .65, d = point_distance(0, 0, dx, dy);
			if (d >= R) continue;
			a.x = B[i][0] + (d < 1 ? R : dx * R / d); a.y = B[i][1] + (d < 1 ? 0 : dy * R / d * .65); }
		if (m == undefined) continue;
		var L = esc_cell(m.solid, m.gw, floor(a.x / ESC_SPAN), floor(a.y / ESC_SPAN));
		if (L != undefined) for (i = 0; i < array_length(L); i++) solid_out(a, r, L[i], steer); }
	if (m == undefined) return;
	for (i = 0; i < array_length(ST.biomassOrbs); i++) { var orb = ST.biomassOrbs[i];
		if (orb[$ "_fx"] != undefined && abs(orb.x - orb._fx) + abs(orb.y - orb._fy) < .5) continue;   // quieta y ya libre
		var p = solids_free(orb.x, orb.y, orb.radius);
		orb.x = p.x; orb.y = p.y; orb._fx = p.x; orb._fy = p.y; }
}

// ---------- Salto automático ----------
function hop_hit(xx, r, margin, cx, cy, rx, ry, h, fy) {
	var ex = rx + r * margin * .6;
	if (h <= global.hop_top || abs(xx - cx) >= ex) return;
	if (point_distance(0, 0, (xx - cx) / ex, (fy - cy) / (ry + r * margin * .45)) < 1) { global.hop_top = h; global.hop_base = cy + ry; }
}
/// Altura de lo que hay que saltar en ese punto. hab: 0 partida, 1 hábitat, 2 hábitat sin muros
function obstacleAt(xx, yy, r, margin, hab) {
	var fy = yy + r * .45, i;
	global.hop_top = 0;
	if (hab != 0) {
		var h = PF.habitat, D = sget(h, "decors", []);
		for (i = 0; i < array_length(D); i++) { var dc = D[i]; if (abs(xx - dc.x) < 110 && abs(yy - dc.y) < 110) hop_hit(xx, r, margin, dc.x, dc.y - 4, 34, 15, dc.type == "stone" ? 46 : 66, fy); }
		if (hab != 2) { var WL = sget(h, "walls", []); for (i = 0; i < array_length(WL); i++) { var wl = WL[i]; if (abs(xx - wl.x) < 100 && abs(yy - wl.y) < 100) hop_hit(xx, r, margin, wl.x, wl.y + 7, 21, 15, 36, fy); } }
		return global.hop_top;
	}
	global.hop_top = solids_lowAt(xx, yy, r, margin);
	var M = ST.allyMother;
	if (M != undefined && !M.burst) hop_hit(xx, r, margin, M.x, M.y + M.radius * .5, M.radius * .82, M.radius * .26, M.radius * .72, fy);
	M = ST.enemyMother;
	if (M != undefined && !M.burst) hop_hit(xx, r, margin, M.x, M.y + M.radius * .5, M.radius * .82, M.radius * .26, M.radius * .72, fy);
	for (i = 0; i < array_length(ST.organs); i++) { var o = ST.organs[i];
		if (abs(o.x - xx) > 160 || o.hp <= 0 || (o.type == "wall" && o.team != global.hopTeam)) continue;
		var b = global.HOP_BIG[$ o.type];
		if (b != undefined) hop_hit(xx, r, margin, o.x, o.y + b[0], b[1], b[2], b[3], fy);
		else { var R = global.STRUCT_RADIUS[$ o.type] ?? 18; hop_hit(xx, r, margin, o.x, o.y, R, R * .75, R + 24, fy); } }
	for (i = 0; i < array_length(ST.beacons); i++) { var bc = ST.beacons[i]; if (bc.hp > 0 && bc != global.hopSelf) hop_hit(xx, r, margin, bc[$ "px"] ?? bc.x, (bc[$ "py"] ?? bc.y) - 4, 44, 15, 72, fy); }
	for (i = 0; i < array_length(ST.collectors); i++) { var c = ST.collectors[i]; if (c.hp > 0) hop_hit(xx, r, margin, c.x, c.y + 8, 42, 15, 70, fy); }
	return global.hop_top;
}
/// 2 zanja, 1 loma, -1 hoya, 0 llano (con margen para no rebotar en el borde)
function groundKind(xx, yy, prev, hab = 0) {
	var m = global.esc;
	if (hab != 0 || m == undefined) return 0;
	if (esc_trench_at(m, xx / ESC_S, yy / ESC_S) > (prev == 2 ? .2 : .26)) return 2;
	var h = esc_height(m, xx, yy);
	return h > (prev == 1 ? 9 : 15) ? 1 : (h < (prev == -1 ? -7 : -12) ? -1 : 0);
}
/// Salto de una criatura en este fotograma: { z, sx, sy, baseY }. Solo es el dibujo.
function hopOf(e, hab = 0) {
	global.hopTeam = e[$ "team"] ?? "";
	var t = ST.timeElapsed, p = e[$ "_hj"];
	if (p == undefined) { p = { x: e.x, y: e.y, t: t, dx: 0, dy: 0, kind: groundKind(e.x, e.y, 0, hab), u: -1, dur: .5, high: 0, goal: 0, perch: 0, hover: 0, landed: 9, baseY: 0, z: 0, sx: 1, sy: 1 }; e._hj = p; }
	var dt = t - p.t;
	if (dt == 0) return p;      // mismo fotograma o pausa
	var mv = point_distance(e.x, e.y, p.x, p.y);
	if (dt < 0 || mv > 220) { p.u = -1; p.perch = 0; p.hover = 0; p.landed = 9; p.dx = 0; p.dy = 0; p.kind = groundKind(e.x, e.y, 0, hab); dt = 0; }   // reaparición o partida nueva
	var spd = dt > 0 ? mv / dt : 0, going = spd > HOP_MIN_SPEED;
	if (going) { p.dx = (e.x - p.x) / mv; p.dy = (e.y - p.y) / mv; }
	p.x = e.x; p.y = e.y; p.t = t;
	var r = e[$ "radius"] ?? (e[$ "size"] ?? 14), air = p.u >= 0, reach = r * .8 + 18;
	global.hop_base = 0;
	var top = obstacleAt(e.x, e.y, r, (air || p.perch > 1) ? 1.3 : 1.05, hab);
	var ahead = going ? obstacleAt(e.x + p.dx * reach, e.y + p.dy * reach, r, 1.05, hab) : 0;
	var kind = groundKind(e.x, e.y, p.kind, hab);
	var gap = kind == 2 || (going && groundKind(e.x + p.dx * reach, e.y + p.dy * reach, 0, hab) == 2);
	var stp = going && kind != p.kind && kind != 2 && !(hab == 0 && esc_behind(e, true));
	var need = going && (top > 0 || ahead > 0 || gap);
	var want = max((top > 0 || ahead > 0) ? max(top, ahead) + 16 : 0, gap ? 46 : 0, stp ? 30 : 0);
	if (p.u < 0 && (need || stp)) { p.u = 0; p.high = want; p.goal = want; p.dur = need ? .5 : .42; p.landed = 9; }
	else if (p.u >= 0) {
		if (need) p.goal = max(want, p.u < .5 ? p.goal : 0);
		p.high += (p.goal - p.high) * min(1, dt * 9);
		p.u += dt / p.dur;
		if (need && p.u > .5) p.u = .5;         // planea hasta dejar atrás el obstáculo
		if (p.u >= 1) { p.u = -1; p.landed = 0; p.goal = 0; }
	} else p.landed += dt;
	p.kind = kind;
	p.perch += (top * .8 - p.perch) * min(1, dt * 12);
	p.hover += ((kind == 2 ? 34 + sin(t * 3) * 3 : 0) - p.hover) * min(1, dt * 10);   // grieta: flota por encima
	var u = p.u;
	p.z = max(u >= 0 ? 4 * p.high * u * (1 - u) : 0, p.perch > .5 ? p.perch : 0, p.hover > .5 ? p.hover : 0);
	p.baseY = p.z > 1 ? max(p.baseY, global.hop_base) : 0;
	var fly = e[$ "fly"];
	if (fly != undefined) {                     // lanzado por un géiser: arco alto
		var v = min(1, fly.t / fly.time);
		p.z = max(24, 4 * fly.height * v * (1 - v)); p.u = -1; p.perch = 0; p.baseY = e.y + 220; p.sx = .94; p.sy = 1.08;
	} else {
		// se estira al despegar y caer, y se aplasta al aterrizar
		var k = u >= 0 ? .14 * abs(1 - 2 * u) : (p.landed < .16 ? -.22 * sin(pi * p.landed / .16) : 0);
		p.sy = 1 + k; p.sx = 1 - k * .8;
	}
	e._air = p.z > 10; e._z = p.z;
	return p;
}
