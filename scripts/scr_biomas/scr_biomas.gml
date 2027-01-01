/// scr_biomas — Mapas aleatorios (Abismo, Ciénaga, Fumarolas): sectores, fauna, IA extra de mobs y peligros del terreno.

global.MOB_EXTRA_KEYS = ["art", "base", "skittish", "spreadN", "spreadArc", "bulletSpeed", "bulletLife", "bulletColor", "bulletRadius", "ringN", "ringEvery", "charge", "contact", "tagColor", "special", "impactBurst"];
global.lastMapTheme = undefined;

function mapTheme() { return global.THEMES[$ ST.mapTheme] ?? global.THEMES.abismo; }
function to_world(list) {
	if (global.MAP_SCALE == 1) return list;
	var out = [];
	for (var i = 0; i < array_length(list); i++) array_push(out, [list[i][0] * global.MAP_SCALE, list[i][1] * global.MAP_SCALE]);
	return out;
}
function bossSpots() { var L = sget(mapTheme(), "layout", undefined); return to_world((L != undefined && L[$ "bossSpots"] != undefined) ? L.bossSpots : global.DEFAULT_BOSS_SPOTS); }
function mobAnchors() { var L = sget(mapTheme(), "layout", undefined); return (L != undefined && L[$ "mobAnchors"] != undefined) ? to_world(L.mobAnchors) : bossSpots(); }

/// Puntos (jefes, anclas de fauna y centros de sector) donde NO deben aparecer las Madres.
function mapAvoidSpots(tid) {
	var th = global.THEMES[$ tid] ?? global.THEMES.abismo, L = th[$ "layout"] ?? {};
	var pts = [], bs = L[$ "bossSpots"] ?? global.DEFAULT_BOSS_SPOTS, ma = L[$ "mobAnchors"] ?? [];
	for (var i = 0; i < array_length(bs); i++) array_push(pts, bs[i]);
	for (var j = 0; j < array_length(ma); j++) array_push(pts, ma[j]);
	for (var k = 0; k < array_length(th.sectors); k++) { var s = th.sectors[k], b = global.BASEPOS[k];
		array_push(pts, [s[$ "x"] ?? b.x, s[$ "y"] ?? b.y]); }
	var out = [];
	for (var q = 0; q < array_length(pts); q++) array_push(out, [pts[q][0] * global.MAP_SCALE, pts[q][1] * global.MAP_SCALE]);
	return out;
}
function pickMapTheme() {
	var ids = struct_get_names(global.THEMES), pick = [];
	array_sort(ids, true);
	for (var i = 0; i < array_length(ids); i++) if (ids[i] != global.lastMapTheme) array_push(pick, ids[i]);
	global.lastMapTheme = pick[irandom(array_length(pick) - 1)];
	return global.lastMapTheme;
}
function applyMapTheme(tid) {
	var th = global.THEMES[$ tid] ?? global.THEMES.abismo;
	ST.mapTheme = th.id;
	ST.mapSeed = irandom(999999999);
	for (var i = 0; i < array_length(th.sectors); i++) {
		var s = th.sectors[i], t = global.MAP_SECTORS[i], b = global.BASEPOS[i];
		t.name = s.name; t.color = s.color; t.stroke = s.stroke;
		t.x = (s[$ "x"] ?? b.x) * global.MAP_SCALE;
		t.y = (s[$ "y"] ?? b.y) * global.MAP_SCALE;
		t.r = (s[$ "r"] ?? b.r) * sqrt(global.MAP_SCALE);
	}
	rebuildMapDecor();
	buildHazards(th);
	ST.mapBanner = { name: th.name, blurb: th.blurb, accent: th.accent, short: th.short, t: 5, tag: 6 };
}

// ---------- aparición de fauna ----------
function spawnThemeMob(type, xx, yy, themeId) {
	var m = spawnMob(type, xx, yy);
	if (apexActive() && m.behavior == "boss") m.genericElite = true;   // sin rótulo ni marca de jefe
	if (themeId == "abismo") {
		if (type == "bacteria") { m.special = "abyss_flash"; m.specialCd = 1.0; }
		else if (type == "protozoa") { m.special = "abyss_prism"; m.specialCd = 2.0; }
		else if (type == "macrophage") { m.special = "abyss_vortex"; m.specialCd = 3.0; }
	}
	return m;
}
function apexSpot() { var b = bossSpots()[0]; return { x: b[0], y: b[1] }; }
function bossSpotsFree() { var bs = bossSpots(); if (apexActive() && array_length(bs) > 1) array_delete(bs, 0, 1); return bs; }   // el 1er puesto es del ápice
function mapSpawnInitial() {
	var th = mapTheme(), W = global.WORLD_SIZE, AB = global.ALLY_BASE, EB = global.ENEMY_BASE;
	for (var q = 0; q < array_length(th.plan.initial); q++) {
		var e = th.plan.initial[q];
		if ((e[$ "where"] ?? "") == "boss") {
			var bs = bossSpotsFree();
			for (var i = 0; i < array_length(bs); i++) spawnThemeMob(e.type, bs[i][0], bs[i][1], th.id);
		} else if (e[$ "spots"] != undefined) {
			var anchors = mobAnchors(), start = e.spots[0], fin = e.spots[0] + round((e.spots[1] - e.spots[0]) * global.MAP_SCALE);
			for (var j = start; j < fin; j++) {
				var a = anchors[j mod array_length(anchors)], ang = j * 2.399 + random(0.35), rad = 170 + random(300);
				spawnThemeMob(e.type, a[0] + cos(ang) * rad, a[1] + sin(ang) * rad, th.id);
			}
		} else {
			var nMob = round(e.n * global.MAP_SCALE);
			for (var k = 0; k < nMob; k++) {
				var an = mobAnchors(), anchor = an[(k + irandom(array_length(an) - 1)) mod array_length(an)];
				var rx = anchor[0] + (random(1) - 0.5) * 1050, ry = anchor[1] + (random(1) - 0.5) * 1050;
				for (var tries = 0; tries < 12 && (rx < 280 || ry < 280 || rx > W - 280 || ry > W - 280 || dist(rx, ry, AB.x, AB.y) < 650 || dist(rx, ry, EB.x, EB.y) < 650); tries++) {
					rx = anchor[0] + (random(1) - 0.5) * 1050; ry = anchor[1] + (random(1) - 0.5) * 1050;
				}
				spawnThemeMob(e.type, rx, ry, th.id);
			}
		}
	}
}
function mapRespawnTick() {
	var th = mapTheme(), R = th.plan.respawn;
	for (var q = 0; q < array_length(R); q++) {
		var e = R[q], isBoss = (e[$ "where"] ?? "") == "boss", n = 0;
		for (var i = 0, _q1 = ST.mobs; i < array_length(_q1); i++) if (_q1[i].type == e.type) n++;
		if (n >= (isBoss ? e.cap - (apexActive() ? 1 : 0) : round(e.cap * global.MAP_SCALE))) continue;
		if (isBoss) { var spots = bossSpotsFree(), p = spots[irandom(array_length(spots) - 1)]; spawnThemeMob(e.type, p[0], p[1], th.id); }
		else { var anchors = mobAnchors(), a = anchors[irandom(array_length(anchors) - 1)]; spawnThemeMob(e.type, a[0] + (random(1) - 0.5) * 1200, a[1] + (random(1) - 0.5) * 1200, th.id); }
		return;
	}
}

// ---------- IA extra de mobs ----------
function mobFire(m, ang) {
	var boss = m.behavior == "boss";
	var n = m.spreadN != 0 ? m.spreadN : (boss ? 3 : 1), arc = m.spreadArc != 0 ? m.spreadArc : 0.24;
	var sp = m.bulletSpeed != 0 ? m.bulletSpeed : 420, life = m.bulletLife != 0 ? m.bulletLife : 1.1;
	var col = m.bulletColor ?? (boss ? "#ef4459" : "#f9924d"), rad = m.bulletRadius != 0 ? m.bulletRadius : (boss ? 7 : 6);
	for (var i = 0; i < n; i++) {
		var sa = ang + (i - (n - 1) / 2) * arc;
		array_push(ST.bullets, { x: m.x + cos(sa) * (m.radius + 7), y: m.y + sin(sa) * (m.radius + 7), vx: cos(sa) * sp, vy: sin(sa) * sp,
			team: "neutral_mob", ownerId: m.id, src: m, dmg: m.bulletDmg, siege: m.type == "invader" && !m.retreating, war: m.type == "invader", radius: rad, color: col, life: life, isInfector: false });
	}
	m.volley++;
	if (m.apex) apex_attack(m, ST.timeElapsed);
	if (m.ringN != 0 && m.volley mod (m.ringEvery != 0 ? m.ringEvery : 3) == 0) mobRing(m);
}
function mobRing(m) {
	var n = m.ringN, off = random(6.283), sp = (m.bulletSpeed != 0 ? m.bulletSpeed : 420) * 0.7;
	for (var i = 0; i < n; i++) {
		var sa = off + i / n * 6.283;
		array_push(ST.bullets, { x: m.x + cos(sa) * (m.radius + 7), y: m.y + sin(sa) * (m.radius + 7), vx: cos(sa) * sp, vy: sin(sa) * sp,
			team: "neutral_mob", ownerId: m.id, src: m, dmg: max(4, round((m.bulletDmg != 0 ? m.bulletDmg : 10) * 0.75)), siege: false,
			radius: 6, color: m.bulletColor ?? "#f9924d", life: m.bulletLife != 0 ? m.bulletLife : 1.2, isInfector: false });
	}
	spawnShockwave(m.x, m.y, m.radius * 2.2, m.bulletColor ?? "#f9924d");
}
function mobSkitter(m) {
	var best = undefined, bd = m.skittish;
	for (var i = 0, _q2 = ST.agents; i < array_length(_q2); i++) { var a = _q2[i];
		if (a.respawnTimer > 0) continue;
		var d = dist(m.x, m.y, a.x, a.y);
		if (d < bd) { bd = d; best = a; } }
	if (best != undefined) { m.angle = arctan2(m.y - best.y, m.x - best.x) + (random(1) - 0.5) * 0.7; m.fleeTimer = 1.1; }
}
function mobChargeAI(m, t, dt) {
	var C = m.charge, d = dist(m.x, m.y, t.x, t.y), ang = arctan2(t.y - m.y, t.x - m.x);
	if (m.chCd == undefined) m.chCd = 0.8 + random(1.0);
	var fr = power(0.85, dt * 60);
	if (m.chState == 0) {
		m.angle = ang;
		var dir = d > C.range * 0.7 ? 1 : 0.25;
		m.vx += (cos(ang) * m.speed * dir - m.vx) * 5 * dt;
		m.vy += (sin(ang) * m.speed * dir - m.vy) * 5 * dt;
		m.chCd -= dt;
		if (m.chCd <= 0 && d < C.range) { m.chState = 1; m.chT = C.windup; m.chAng = ang; if (sget(t, "isPlayer", false)) flecha_ataca(m); }
	} else if (m.chState == 1) {
		m.chT -= dt; m.vx *= fr; m.vy *= fr;
		if (m.chT > 0.18) m.chAng = ang;
		m.angle = m.chAng;
		if (m.chT <= 0) { m.chState = 2; m.chT = C.dur; }
	} else if (m.chState == 2) {
		m.chT -= dt;
		m.vx = cos(m.chAng) * C.speed; m.vy = sin(m.chAng) * C.speed;
		if (m.chT <= 0) { m.chState = 3; m.chT = 0.5; if (m.ringN != 0) mobRing(m); if (m.impactBurst != undefined) mobImpactBurst(m); }
	} else {
		m.chT -= dt; m.vx *= fr; m.vy *= fr;
		if (m.chT <= 0) { m.chState = 0; m.chCd = C.cd; }
	}
}
function area_hit(xx, yy, radius, damage, push) {
	for (var i = 0, _q3 = ST.agents; i < array_length(_q3); i++) { var a = _q3[i];
		if (a.respawnTimer > 0) continue;
		var dx = a.x - xx, dy = a.y - yy, d = point_distance(0, 0, dx, dy);
		if (d >= radius) continue;
		damageAgent(a, damage, undefined);
		var k = d != 0 ? d : 1; a.vx += dx / k * push; a.vy += dy / k * push; }
}
function mobImpactBurst(m) {
	var B = m.impactBurst;
	if (B == undefined) return;
	spawnShockwave(m.x, m.y, B.radius * 1.45, B.color);
	spawnParticles(m.x, m.y, B.color, 18, 210);
	area_hit(m.x, m.y, B.radius, B.damage * m.dmgK, B.knock);
}
function mobSpecialAI(m, target, dt) {
	if (m.special == undefined) return;
	var sp = m.special;
	if (sp == "abyss_flash" && target == undefined) {
		var nearest = undefined, best = 175;
		for (var i = 0, _q4 = ST.agents; i < array_length(_q4); i++) { var a = _q4[i];
			if (a.respawnTimer > 0) continue;
			var d0 = dist(m.x, m.y, a.x, a.y);
			if (d0 < best) { best = d0; nearest = a; } }
		if (nearest != undefined) target = nearest;
	}
	if (sp == "abyss_vortex") {
		if (m.specialState == 2) {
			m.specialT -= dt;
			for (var j = 0, _q5 = ST.agents; j < array_length(_q5); j++) { var b = _q5[j];
				if (b.respawnTimer > 0) continue;
				var dx = m.x - b.x, dy = m.y - b.y, dd = point_distance(0, 0, dx, dy);
				if (dd > 285 || dd < 1) continue;
				var pull = 560 * (1 - dd / 340);
				b.vx += dx / dd * pull * dt; b.vy += dy / dd * pull * dt; }
			if (m.specialT <= 0) {
				spawnShockwave(m.x, m.y, 410, "#4fc1ee");
				spawnParticles(m.x, m.y, "#9cefff", 34, 260);
				area_hit(m.x, m.y, 190, 24 * m.dmgK, 320);
				m.specialState = 0; m.specialCd = 8.5;
			}
			return;
		}
		if (m.specialState == 1) {
			m.specialT -= dt;
			if (m.specialT <= 0) { m.specialState = 2; m.specialT = 1.05; }
			return;
		}
	}
	if (m.specialState == 1) {
		m.specialT -= dt;
		if (m.specialT <= 0) {
			var xx = m.specialX, yy = m.specialY;
			if (sp == "abyss_flash") {
				spawnShockwave(xx, yy, 255, "#8cecff");
				spawnParticles(xx, yy, "#b9f5ff", 22, 190);
				area_hit(xx, yy, 125, 7 * m.dmgK, 260);
				m.specialState = 0; m.specialCd = 5.5; return;
			}
			if (sp == "abyss_prism") {
				var victims = [];
				for (var k = 0, _q6 = ST.agents; k < array_length(_q6); k++) { var v = _q6[k]; if (v.respawnTimer <= 0 && dist(v.x, v.y, xx, yy) < 250) array_push(victims, { a: v, d: dist(v.x, v.y, xx, yy) }); }
				array_sort(victims, function(u, w) { return u.d - w.d; });
				spawnShockwave(xx, yy, 300, "#65dff5");
				spawnParticles(xx, yy, "#b5f7ff", 18, 220);
				if (array_length(victims) > 0) {
					damageAgent(victims[0].a, 18 * m.dmgK, undefined);
					for (var q = 1; q < min(4, array_length(victims)); q++) {
						if (dist(victims[q].a.x, victims[q].a.y, victims[q - 1].a.x, victims[q - 1].a.y) < 155) damageAgent(victims[q].a, 10 * m.dmgK, undefined);
					}
				}
				m.specialState = 0; m.specialCd = 6.2; return;
			}
			var isMagma = sp == "magma_eruption";
			var radius = sp == "queen_mire" ? 155 : (isMagma ? 165 : 178);
			var damage = sp == "queen_mire" ? 17 : (isMagma ? 21 : 18);
			var color = isMagma ? "#f9924d" : "#9ce635";
			spawnShockwave(xx, yy, radius * 1.55, color);
			spawnParticles(xx, yy, color, isMagma ? 26 : 20, isMagma ? 250 : 145);
			area_hit(xx, yy, radius, damage * m.dmgK, isMagma ? 430 : 190);
			m.specialState = 0;
			m.specialCd = sp == "queen_mire" ? 6.5 : (isMagma ? 4.8 : 5.2);
		}
		return;
	}
	m.specialCd = max(0, (m.specialCd == undefined ? 2.2 : m.specialCd) - dt);
	if (target == undefined || m.specialCd > 0) return;
	var d = dist(m.x, m.y, target.x, target.y);
	var abyss = string_pos("abyss_", sp) == 1, magma = string_pos("magma", sp) == 1;
	var range = sp == "abyss_flash" ? 175 : (sp == "abyss_prism" ? 250 : (sp == "abyss_vortex" ? 340 : (sp == "acid_bloom" ? 275 : (sp == "queen_mire" ? 440 : (sp == "magma_eruption" ? 390 : 215)))));
	if (d > range) return;
	if (sget(target, "isPlayer", false)) flecha_ataca(m);
	m.specialState = 1;
	m.specialT = sp == "magma_eruption" ? 0.95 : (sp == "abyss_vortex" ? 0.85 : (sp == "abyss_flash" ? 0.5 : 0.72));
	var self_c = sp == "magma_stomp" || sp == "abyss_vortex" || sp == "abyss_flash";
	m.specialX = self_c ? m.x : target.x;
	m.specialY = self_c ? m.y : target.y;
	var col = magma ? "#f9924d" : (abyss ? "#65dff5" : "#9ce635");
	spawnShockwave(m.specialX, m.specialY, range * 0.55, col);
	var callout = sp == "abyss_flash" ? "¡DESTELLO!" : (sp == "abyss_prism" ? "¡PRISMA!" : (sp == "abyss_vortex" ? "¡VÓRTICE!" : (magma ? "¡ERUPCIÓN!" : "¡ÁCIDO!")));
	addFloatingText(m.specialX, m.specialY - 24, callout, col);
}
function mobContact(m, a) {
	if (m.charge != undefined) {
		if (m.contactCd > 0) return;
		m.contactCd = 0.7;
		damageAgent(a, m.contact != 0 ? m.contact : 14, undefined);
		if (m.chState == 2) { m.chState = 3; m.chT = 0.55; if (m.ringN != 0) mobRing(m); if (m.impactBurst != undefined) mobImpactBurst(m); }
	} else damageAgent(a, m.contact != 0 ? m.contact : (m.behavior == "boss" ? 14 : 8), undefined);
}

// ---------- peligros del terreno: charcos ácidos y géiseres ----------
function buildHazards(th) {
	ST.hazards = [];
	var H = th[$ "hazard"];
	if (H == undefined) return;
	var out = ST.hazards, W = global.WORLD_SIZE, S = global.MAP_SCALE;
	var hCount = round(H.count * S), bs = bossSpots(), cyc = H[$ "cycle"] ?? 1;
	for (var tries = 0; array_length(out) < hCount && tries < 800 * S * S; tries++) {
		var r = H.rMin + random(H.rMax - H.rMin);
		var xx = 300 + random(W - 600), yy = 300 + random(W - 600);
		if (dist(xx, yy, global.ALLY_BASE.x, global.ALLY_BASE.y) < 750 || dist(xx, yy, global.ENEMY_BASE.x, global.ENEMY_BASE.y) < 750) continue;
		var bad = false;
		for (var i = 0; i < array_length(bs) && !bad; i++) if (dist(bs[i][0], bs[i][1], xx, yy) < r + 220) bad = true;
		for (var j = 0; j < array_length(out) && !bad; j++) if (dist(out[j].x, out[j].y, xx, yy) < out[j].r + r + 260) bad = true;
		if (bad) continue;
		array_push(out, { kind: H.kind, x: xx, y: yy, r: r, ph: random(6.283), t: 2 + random(cyc), st: 0, tick: random(0.5) });
	}
}
function erupt(h) {
	spawnShockwave(h.x, h.y, h.r * 1.5, "#f9924d");
	spawnParticles(h.x, h.y, "#f9b778", 24, 280);
	spawnParticles(h.x, h.y, "#fbe88d", 10, 190);
	for (var i = 0, _q7 = ST.agents; i < array_length(_q7); i++) { var a = _q7[i];
		if (a.respawnTimer > 0) continue;
		var d = dist(a.x, a.y, h.x, h.y);
		if (d < h.r) {
			var k = d != 0 ? d : 1, ss = ST.screenShake;
			damageAgent(a, 26, undefined);
			ST.screenShake = ss;
			if (a.respawnTimer > 0) continue;
			launchGeyser(a);
		} }
	var p = runPlayer();
	if (p != undefined && dist(p.x, p.y, h.x, h.y) < 700) ST.screenShake = min(12, ST.screenShake + 5);
}
function updateMapHazards(dt) {
	var hz = ST.hazards;
	for (var q = 0; q < array_length(hz); q++) { var h = hz[q];
		if (h.kind == "pool") {
			h.tick -= dt;
			if (h.tick > 0) continue;
			h.tick = 0.5;
			for (var i = 0, _q8 = ST.agents; i < array_length(_q8); i++) { var a = _q8[i];
				if (a.respawnTimer > 0 || dist(a.x, a.y, h.x, h.y) > h.r * 0.92) continue;
				var ss = ST.screenShake;
				damageAgent(a, 3, undefined);
				ST.screenShake = ss;
				spawnParticles(a.x, a.y, "#9ce635", 3, 55); }
		} else {
			h.t -= dt;
			if (h.st == 0 && h.t <= 0) { h.st = 1; h.t = 1.5; }
			else if (h.st == 1 && h.t <= 0) { erupt(h); h.st = 2; h.t = 0.7; }
			else if (h.st == 2 && h.t <= 0) { h.st = 0; h.t = 7 + random(6); }
		} }
}

/// 1.9.41: el géiser te dispara hacia donde miras, por el aire y sobre los obstáculos
function launchGeyser(a) {
	var F = global.FLY;
	a.fly = { t: 0, time: F.time, height: F.height, extra: F.extra, vx: cos(a.angle) * F.speed, vy: sin(a.angle) * F.speed };
	a.vx = a.fly.vx; a.vy = a.fly.vy; a.dashTimer = 0; a._fly = true; a._air = true;
	if (a.isPlayer) sfx_play("dash");
}
