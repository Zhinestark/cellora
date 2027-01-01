/// scr_apex — 1.9.18: jefes salvajes ÁPICE (solo Pesadilla y Extinción). Port de modules/salvajes-apex.js.
/// Fuerza: entre el JEFE y el BERSERKER invasor. Las hojas (spr_apex_*) ya vienen horneadas con luz y contorno.

global.APEX_DIFFS = ["nightmare", "extinction"];
global.APEX_POWER = { hp: 1.5, dmg: 1.2 };
global.APEX_DEFS = {
	abismo:    { id: "apex_leviatan",   sheet: "leviatan",   name: "LEVIATÁN ABISAL",    radius: 66, speed: 100, aggroRange: 520, fireRate: 1.8, ringN: 18, contact: 30, palette: { main: "#41349c", highlight: "#eaffff", halo: "#63e6ff", shade: "#41349c", cheek: "#41349c" }, bulletColor: "#8cf2ff" },
	cienaga:   { id: "apex_emperatriz", sheet: "emperatriz", name: "EMPERATRIZ TÓXICA",  radius: 66, speed: 92,  aggroRange: 540, fireRate: 1.6, ringN: 20, contact: 26, palette: { main: "#8a2a9e", highlight: "#e6ff4f", halo: "#d65ae8", shade: "#8a2a9e", cheek: "#8a2a9e" }, bulletColor: "#e4ff4a" },
	fumarolas: { id: "apex_titan",      sheet: "titan",      name: "TITÁN DE OBSIDIANA", radius: 70, speed: 108, aggroRange: 500, fireRate: 2.0, ringN: 16, contact: 34, palette: { main: "#8a5240", highlight: "#fff0a8", halo: "#ff5a14", shade: "#8a5240", cheek: "#8a5240" }, bulletColor: "#ff7a1a" }
};
global.APEX_META = { frame: 104, radiusArt: 22, anims: {
	idle: { row: 0, frames: 6, fps: 7 }, move: { row: 1, frames: 8, fps: 11 }, attack: { row: 2, frames: 8, fps: 12 },
	hurt: { row: 3, frames: 2, fps: 10 }, die: { row: 4, frames: 10, fps: 11 } } };
#macro APEX_ATTACK_S 0.67
global.apex_dead = [];

function apexActive() { return arr_includes(global.APEX_DIFFS, ST.difficulty); }
function apex_reset() { global.apex_dead = []; }
function apex_def_by_id(tid) {
	var k = struct_get_names(global.APEX_DEFS);
	for (var i = 0; i < array_length(k); i++) if (global.APEX_DEFS[$ k[i]].id == tid) return global.APEX_DEFS[$ k[i]];
	return undefined;
}
/// ref: { maxHp, bulletDmg } de un invasor JEFE ya escalado por dificultad
function apex_stats(theme, ref) {
	var d = global.APEX_DEFS[$ theme];
	if (d == undefined) return undefined;
	var o = struct_copy(d);
	o.behavior = "boss"; o.apex = true;
	o.maxHp = round(ref.maxHp * global.APEX_POWER.hp); o.bulletDmg = round(ref.bulletDmg * global.APEX_POWER.dmg);
	o.bulletSpeed = 340; o.bulletLife = 1.6;
	o.charge = { speed: 640, windup: 0.75, dur: 0.55, cd: 3.2, range: 520 };
	o.biomassDrop = 600; o.orbs = 14;
	return o;
}
function spawnApex() {
	var theme = mapTheme().id, diff = currentDifficulty();
	var t = invader_type("giant"), fp = sget(diff, "faunaPower", 1) * sget(diff, "invPow", 1), R = global.APEX_REF_THREAT;
	// misma fórmula que los jefes de oleada (spawnMatchInvader)
	var ref = { maxHp: round(t.hp * (1 + R * 2) * 3 * fp), bulletDmg: round((8 + t.atk * 0.7) * R * 0.5 * 1.4 * fp) };
	var d = apex_stats(theme, ref);
	if (d == undefined) return undefined;
	var p = apexSpot();
	var m = spawnMob("macrophage", p.x, p.y);
	var k = struct_get_names(d);
	for (var i = 0; i < array_length(k); i++) if (k[i] != "id" && k[i] != "sheet") m[$ k[i]] = d[$ k[i]];
	m.type = d.id; m.hp = d.maxHp; m.x = p.x; m.y = p.y; m.homeX = p.x; m.homeY = p.y; m.tagColor = d.bulletColor; m.fireTimer = 1;
	m.special = undefined; m.apexAttackUntil = 0;
	return m;
}
function apex_attack(m, t) { m.apexAttackUntil = t + APEX_ATTACK_S; }
function apex_die(m, t) { array_push(global.apex_dead, { type: m.type, x: m.x, y: m.y, angle: m.angle, radius: m.radius, t: t }); }

/// El ápice planta cara a los invasores: descargas de tres entre ambos (cuerpos sólidos).
function apexDuel(m, targetAgent, dt) {
	var foe = undefined, best = m.aggroRange;
	for (var i = 0, _q1 = ST.mobs; i < array_length(_q1); i++) { var o = _q1[i];
		if (o.type != "invader" || o.hp <= 0 || o.entering) continue;
		var d = dist(m.x, m.y, o.x, o.y) - o.radius;
		if (d < best) { best = d; foe = o; } }
	if (foe == undefined) return undefined;
	var gap = (m.radius + foe.radius) * 0.9;
	var dx = foe.x - m.x, dy = foe.y - m.y, dd = point_distance(0, 0, dx, dy);
	if (dd < gap) {
		if (dd < 1) { dx = 1; dy = 0; dd = 1; }
		var push = (gap - dd) / 2;
		m.x -= dx / dd * push; m.y -= dy / dd * push; foe.x += dx / dd * push; foe.y += dy / dd * push;
	}
	foe.duelCd -= dt;
	if (foe.duelCd <= 0) { foe.duelCd = foe.fireRate != 0 ? foe.fireRate : 1.6; apex_volley(foe, m, foe.color, 7); }
	if (targetAgent != undefined) return undefined;   // con un jugador o bot a la vista, va primero a por él
	m.duelCd -= dt;
	if (m.duelCd <= 0) { m.duelCd = m.fireRate; apex_attack(m, ST.timeElapsed); apex_volley(m, foe, m.bulletColor, 8); }
	return foe;
}
function apex_shot(from, tx, ty, toId, dmg, color, radius) {
	var a = arctan2(ty - from.y, tx - from.x);
	array_push(ST.bullets, { x: from.x + cos(a) * (from.radius + 7), y: from.y + sin(a) * (from.radius + 7), vx: cos(a) * 420, vy: sin(a) * 420,
		team: "neutral_mob", ownerId: from.id, src: from, dmg: dmg, radius: radius, color: color, life: 1.6, vsMob: toId, war: false, siege: false, isInfector: false });
}
function apex_volley(from, to, color, radius) { for (var k = -1; k <= 1; k++) apex_shot(from, to.x + k * 20, to.y + k * 20, to.id, from.bulletDmg, color, radius); }

// ---------- dibujo ----------
function apex_frame(sheet, name, i, xx, yy, angle, radius) {
	var spr = asset_get_index("spr_apex_" + sheet);
	if (spr < 0) return;
	var M = global.APEX_META, S = M.frame, a = M.anims[$ name];
	var k = max(2, round(radius / M.radiusArt));   // píxel entero, alineado a la rejilla del suelo
	var step = ((round(angle / TAU * 24) mod 24) + 24) mod 24;
	cv_draw_part_rot(spr, i * S, a.row * S, S, S, round(xx / k) * k, round(yy / k) * k, k, step / 24 * TAU);
}
/// Presencia: sombra pesada en escalones de píxel y un cerco de motas de su color que late.
function apex_presence(m, d, t) {
	var r = m.radius, pulse = (sin(t * 2.4) + 1) / 2;
	cv_save();
	cv_fill_style("rgba(2,4,8,0.38)");
	var rx = r * 1.55, ry = r * 1.15, cy = m.y + r * 0.35;
	for (var yy = -floor(ry / 3) * 3; yy < ry; yy += 3) {
		var w = round(rx * sqrt(max(0, 1 - (yy * yy) / (ry * ry))) / 3) * 3;
		cv_fill_rect(round(m.x / 3) * 3 - w, round((cy + yy) / 3) * 3, w * 2, 3);
	}
	cv_fill_style(d.bulletColor);
	for (var i = 0; i < 18; i++) {
		var a = i / 18 * TAU + t * 0.35, rr = r * (1.85 + 0.12 * pulse + (i mod 3) * 0.08);
		cv_alpha(0.25 + 0.45 * ((i mod 2) ? pulse : 1 - pulse));
		cv_fill_rect(round((m.x + cos(a) * rr) / 3) * 3, round((m.y + sin(a) * rr) / 3) * 3, 6, 6);
	}
	cv_restore();
}
function apex_draw(m, t) {
	var d = apex_def_by_id(m.type);
	if (d == undefined) return;
	var name = "idle", at = t;
	if (m.anim.hitFlash > 0) name = "hurt";
	else if (t < sget(m, "apexAttackUntil", 0)) { name = "attack"; at = t - m.apexAttackUntil + APEX_ATTACK_S; }
	else if (point_distance(0, 0, m.vx, m.vy) > 8) name = "move";
	var a = global.APEX_META.anims[$ name];
	apex_presence(m, d, t);
	var i = name == "attack" ? min(a.frames - 1, floor(max(0, at) * a.fps)) : floor(max(0, at) * a.fps) mod a.frames;
	apex_frame(d.sheet, name, i, m.x, m.y, m.angle, m.radius);
}
function apex_draw_corpses(t) {
	var a = global.APEX_META.anims.die, D = global.apex_dead;
	for (var i = array_length(D) - 1; i >= 0; i--) { var q = D[i];
		if (t < q.t || t - q.t >= a.frames / a.fps) { array_delete(D, i, 1); continue; }
		var d = apex_def_by_id(q.type);
		if (d != undefined) apex_frame(d.sheet, "die", floor((t - q.t) * a.fps), q.x, q.y, q.angle, q.radius);
	}
}
