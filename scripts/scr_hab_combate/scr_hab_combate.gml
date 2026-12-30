/// scr_hab_combate — Combate del hábitat: inercia, choques y efectos, y la vida de tu célula (si muere, se cierra 5 minutos).
#macro HAB_LIFE 120
#macro HAB_LOCK_MS 300000
global.habfx = { parts: [], rings: [], texts: [], splats: [], dead: [], shake: 0 };

function habfx_reset() { global.habfx = { parts: [], rings: [], texts: [], splats: [], dead: [], shake: 0 }; }
function hab_burst(xx, yy, col, n, spd, ang = undefined) {
	var P = global.habfx.parts;
	for (var i = 0; i < n && array_length(P) < 260; i++) {
		var a = ang == undefined ? random(TAU) : ang + (random(1) - .5) * 1.6, s = spd * (.35 + random(.85)), l = .35 + random(.35);
		array_push(P, { x: xx, y: yy, vx: cos(a) * s, vy: sin(a) * s, size: 3 + irandom(4), color: col, life: l, mx: l }); }
}
function hab_ring(xx, yy, r, col) { array_push(global.habfx.rings, { x: xx, y: yy, r: 6, maxR: r, color: col, life: .35 }); }
function hab_number(xx, yy, txt, col, big) { array_push(global.habfx.texts, { x: xx + (random(1) - .5) * 18, y: yy, vx: (random(1) - .5) * 50, vy: -150, text: txt, color: col, size: big ? 15 : 11, life: .85 }); }
function hab_hit(p, b) {
	var sp = max(1, point_distance(0, 0, b.vx, b.vy)), ux = b.vx / sp, uy = b.vy / sp, push = 3600 / max(12, p.size), F = global.habfx;   // los pequeños salen más lejos
	p.vx += ux * push; p.vy += uy * push;
	p.anim.hitFlash = .2; p.squash = 1; p.hitAng = arctan2(uy, ux); p.stun = .16; p.ghostT = .25;
	hab_burst(b.x, b.y, "#ffffff", 4, 190, p.hitAng); hab_burst(b.x, b.y, p.color, 7, 170, p.hitAng); hab_ring(b.x, b.y, 22, b.color);
	hab_number(p.x, p.y - p.size - 6, "-" + string(round(b.dmg)), b.owner == "player" ? "#ffffff" : "#fbe88d", b.dmg >= 30);
	F.shake = min(7, F.shake + (b.owner == "player" ? 2.5 : 1)); sfx_play("bounce");
}
function hab_death(p) {
	var F = global.habfx;
	hab_burst(p.x, p.y, p.color, 26, 260); hab_burst(p.x, p.y, "#ffffff", 8, 150); hab_ring(p.x, p.y, p.size * 3.4, p.color);
	array_push(F.splats, { x: p.x, y: p.y, r: p.size * 1.3, color: p.color, life: 3, seed: random(6) });
	array_push(F.dead, { p: p, t: .22 });
	F.shake = min(12, F.shake + 4 + p.size / 5);
}
/// Separa dos cuerpos según su masa; devuelve si se tocan
function hab_push(a, ra, b, rb, ma, mb) {
	var dx = b.x - a.x, dy = b.y - a.y, d = point_distance(0, 0, dx, dy), mn = ra + rb;
	if (d >= mn) return false;
	if (d == 0) { dx = 1; dy = 0; d = 1; }
	var ov = mn - d, nx = dx / d, ny = dy / d, ka = mb / (ma + mb), kb = 1 - ka;
	a.x -= nx * ov * ka; a.y -= ny * ov * ka; b.x += nx * ov * kb; b.y += ny * ov * kb;
	a.vx -= nx * ov * ka * 6; a.vy -= ny * ov * ka * 6; b.vx += nx * ov * kb * 6; b.vy += ny * ov * kb * 6;
	return true;
}
function hab_physics(dt) {
	var A = ST.habitatParasites, P = ST.habitatPlayer, W = PF.habitat.walls, F = ST.habitatFauna, j;
	for (var i = 0; i < array_length(A); i++) {
		var p = A[i], m = p.size * p.size;
		for (j = i + 1; j < array_length(A); j++) hab_push(p, p.size * 1.35, A[j], A[j].size * 1.35, m, A[j].size * A[j].size);
		if (hab_push(p, p.size, P, P.radius, m, P.radius * P.radius * 2)) {
			if (p.attackCd <= 0 && hab_hurt(p.atk, p)) { p.attackCd = 1.1; p.squash = .6; p.hitAng = p.angle; }
			else if (p.bumpCd <= 0) { p.bumpCd = .35; p.squash = .6; p.hitAng = p.angle; hab_burst((p.x + P.x) / 2, (p.y + P.y) / 2, "#bce7fb", 4, 90); } }
		for (j = 0; j < array_length(F); j++) hab_push(p, p.size, F[j], F[j].size, m, F[j].size * F[j].size);
		for (j = 0; j < array_length(W); j++) { var w = W[j];
			if (abs(w.x - p.x) > 20 + p.size || abs(w.y - p.y) > 20 + p.size) continue;
			var cx = clamp(p.x, w.x - 20, w.x + 20), cy = clamp(p.y, w.y - 20, w.y + 20), dx = p.x - cx, dy = p.y - cy, d = point_distance(0, 0, dx, dy);
			if (d > 0 && d < p.size) { p.x = cx + dx / d * p.size; p.y = cy + dy / d * p.size; var v = (p.vx * dx + p.vy * dy) / d; if (v < 0) { p.vx -= 1.5 * v * dx / d; p.vy -= 1.5 * v * dy / d; } } }
		var edge = global.HABITAT_RADIUS - p.size - 8;
		if (p.inside && habDist(p.x, p.y) > edge) { p.x = clamp(p.x, -edge, edge); p.y = clamp(p.y, -edge, edge); p.vx *= -.5; p.vy *= -.5; }
		else if (habDist(p.x, p.y) <= edge) p.inside = true;
	}
}
function habfx_paso(dt) {
	var F = global.habfx, B = ST.habitatBolts, P = ST.habitatPlayer, i, q, drag = power(.02, dt);
	for (i = 0; i < array_length(B); i++) { q = B[i]; if (q[$ "born"] ?? false) continue;   // fogonazo y retroceso al disparar
		q.born = true; var a = arctan2(q.vy, q.vx); hab_burst(q.x, q.y, q.color, 5, 130, a);
		if (q.owner == "player") { P.vx -= cos(a) * 90; P.vy -= sin(a) * 90; } }
	for (i = array_length(F.parts) - 1; i >= 0; i--) { q = F.parts[i]; q.x += q.vx * dt; q.y += q.vy * dt; q.vx *= drag; q.vy *= drag; q.life -= dt; if (q.life <= 0) array_delete(F.parts, i, 1); }
	for (i = array_length(F.rings) - 1; i >= 0; i--) { q = F.rings[i]; q.r += (q.maxR - q.r) * min(1, 12 * dt); q.life -= dt; if (q.life <= 0) array_delete(F.rings, i, 1); }
	for (i = array_length(F.texts) - 1; i >= 0; i--) { q = F.texts[i]; q.x += q.vx * dt; q.y += q.vy * dt; q.vy += 330 * dt; q.life -= dt; if (q.life <= 0) array_delete(F.texts, i, 1); }
	for (i = array_length(F.splats) - 1; i >= 0; i--) { q = F.splats[i]; q.life -= dt; if (q.life <= 0) array_delete(F.splats, i, 1); }
	for (i = array_length(F.dead) - 1; i >= 0; i--) { q = F.dead[i]; q.t -= dt; if (q.t <= 0) array_delete(F.dead, i, 1); }
	F.shake = max(0, F.shake - 30 * dt);
}

// ---------- vida de tu célula ----------
function hab_lock_left() {
	var u = PF[$ "habitatLockUntil"] ?? 0; if (!is_numeric(u) || u <= 0) return 0;
	var l = u - epoch_ms();
	if (l > HAB_LOCK_MS) { PF.habitatLockUntil = epoch_ms() + HAB_LOCK_MS; return HAB_LOCK_MS; }   // reloj del equipo atrasado
	return max(0, l);
}
function hab_lock_text(ms) { var s = ceil(ms / 1000), r = s mod 60; return string(s div 60) + ":" + (r < 10 ? "0" : "") + string(r); }
function hab_hurt(dmg, from) {
	var P = ST.habitatPlayer, F = global.habfx;
	if (global.tut.active || global.tour.active || hab_lock_left() > 0 || P.inv > 0) return false;
	P.life -= dmg; P.inv = .7; P.hurt = 1; P.anim.hitFlash = .3;
	var a = arctan2(P.y - from.y, P.x - from.x);
	P.vx += cos(a) * 320; P.vy += sin(a) * 320;
	hab_burst(P.x, P.y, "#ff576d", 10, 190, a); hab_number(P.x, P.y - 30, "-" + string(round(dmg)), "#ff576d", true);
	F.shake = min(12, F.shake + 7); sfx_play("bounce");
	if (P.life <= 0) { P.life = 0; PF.habitatLockUntil = epoch_ms() + HAB_LOCK_MS; saveProfile(); sfx_play("lose"); pushToast("Tu célula murió. El Hábitat se abre en 5 minutos."); }
	return true;
}

// ---------- dibujo ----------
function habfx_manchas() {
	var S = global.habfx.splats;
	for (var i = 0; i < array_length(S); i++) { var s = S[i]; cv_alpha(min(1, s.life / 1.5) * .45); cv_fill_style(s.color);
		for (var k = 0; k < 9; k++) { var a = s.seed + k * 2.4, d = k > 0 ? s.r * (.3 + (k mod 4) * .25) : 0, w = round(s.r * (k > 0 ? .32 : 1)); cv_fill_rect(round(s.x + cos(a) * d - w / 2), round(s.y + sin(a) * d * .7 - w / 3), w, round(w * .66)); } }
	cv_alpha(1);
}
function habfx_dibujar() {
	var F = global.habfx, i, q;
	for (i = 0; i < array_length(F.dead); i++) { q = F.dead[i]; var k = clamp(q.t / .22, 0, 1), p = q.p; cv_save(); cv_alpha(k); cv_translate(p.x, p.y); cv_scale(1 + (1 - k) * .9, k * .8 + .2); cv_translate(-p.x, -p.y); p.anim.hitFlash = .1; drawHabitatParasite(p, ST.timeElapsed); cv_restore(); }
	for (i = 0; i < array_length(F.rings); i++) { q = F.rings[i]; cv_alpha(min(1, q.life / .35)); ring_stroke(q.x, q.y, q.r, q.color, 3); }
	for (i = 0; i < array_length(F.parts); i++) { q = F.parts[i]; cv_alpha(q.life / q.mx); fill_r(round(q.x), round(q.y), q.size, q.size, q.color); }
	for (i = 0; i < array_length(F.texts); i++) { q = F.texts[i]; cv_alpha(min(1, q.life / .4)); px_text(q.text, round(q.x), round(q.y), q.color, q.size, 2); }
	cv_alpha(1);
}
function hab_parasite_draw(p) {
	var k = p.squash, run = min(.18, point_distance(0, 0, p.vx, p.vy) / 1400), a = k > .05 ? p.hitAng : p.angle;
	cv_save(); cv_translate(p.x, p.y); cv_rotate(a); cv_scale(k > .05 ? 1 - .34 * k : 1 + run, k > .05 ? 1 + .28 * k : 1 - run * .7); cv_rotate(-a); cv_translate(-p.x, -p.y);
	drawHabitatParasite(p, ST.timeElapsed); cv_restore();
	var w = p.size * 2, xx = p.x - p.size, yy = p.y - p.size * 1.8 - 6;
	fill_r(xx - 2, yy - 2, w + 4, 8, "#080e10"); fill_r(xx, yy, w * clamp(p.ghost / p.maxHp, 0, 1), 4, "#ffffff"); fill_r(xx, yy, w * clamp(p.hp / p.maxHp, 0, 1), 4, "#ff576d");   // blanco: daño recién recibido
}
function hab_bolt_draw(b) {
	var sp = max(1, point_distance(0, 0, b.vx, b.vy)), ux = b.vx / sp, uy = b.vy / sp, a0 = global.cv.alpha;
	for (var i = 3; i > 0; i--) { cv_alpha(a0 * (.6 - i * .15)); var s = 10 - i * 2; fill_r(round(b.x - ux * i * 9 - s / 2), round(b.y - uy * i * 9 - s / 2), s, s, b.color); }
	cv_alpha(a0);
	fill_r(round(b.x - 6), round(b.y - 4), 12, 8, "#080e10"); fill_r(round(b.x - 4), round(b.y - 6), 8, 12, "#080e10"); fill_r(round(b.x - 4), round(b.y - 4), 8, 8, b.color); fill_r(round(b.x - 2), round(b.y - 2), 3, 3, "#ffffff");
}
function hab_life_draw(vw, vh) {
	var P = ST.habitatPlayer;
	if (P.hurt > 0) { cv_alpha(P.hurt * .22); fill_r(ST.habitatCam.x - vw, ST.habitatCam.y - vh, vw * 2, vh * 2, "#ff2b45"); cv_alpha(1); }
	if (P.life >= HAB_LIFE && array_length(ST.habitatParasites) == 0) return;
	var xx = round(P.x - 28), yy = round(P.y - P.radius - 24), k = clamp(P.life / HAB_LIFE, 0, 1);
	fill_r(xx - 2, yy - 2, 60, 10, "#080e10"); fill_r(xx, yy, 56 * k, 6, k > .5 ? "#4ddb8f" : (k > .25 ? "#f3c349" : "#ff576d"));
}
