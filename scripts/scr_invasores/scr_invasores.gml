/// scr_invasores — Invasores: oleadas contra ambos bandos, guardianes, evolución por masa y daño a las Madres.

function invaderStrength(m) {
	var B = global.BAL, R = B.evoRef;
	var dps = m.bulletDmg / max(0.45, m.fireRate != 0 ? m.fireRate : 1.6) + 0.5 * m.contact;
	var abil = 1 + (m.boss ? 0.25 : 0) + (m.charge != undefined ? 0.10 : 0) + (m.ringN != 0 ? 0.15 : 0) + (m.special != undefined ? 0.10 : 0);
	var S = power(max(1, m.maxHp) / R.hp, 0.40) * power(max(1, dps) / R.dps, 0.35) * power(max(1, m.speed) / R.speed, 0.15) * abil;
	return clamp(S, B.evoStrengthMin, B.evoStrengthMax);
}
function initInvaderEvo(m, startTier) {
	var E = global.INVADER_EVO[startTier];
	m.evo = startTier;
	m.evoStrength = invaderStrength(m);
	m.evoNeed = [];
	for (var i = 0; i < array_length(global.BAL.evoMass); i++) array_push(m.evoNeed, round(global.BAL.evoMass[i] * m.evoStrength));
	m.evoCd = 0;
	m.evoMass = startTier > 0 ? m.evoNeed[startTier - 1] : 0;
	var nm = string(m.name);
	if (string_pos("★", nm) == 1) nm = string_trim_start(string_delete(nm, 1, 1));
	m.baseName = nm;
	m.evoBase = { hp: m.maxHp / E.hp, dmg: m.bulletDmg / E.dmg, contact: m.contact / E.dmg, speed: m.speed / E.speed, fire: m.fireRate / E.fire, radius: m.radius / E.radius };
	if (E[$ "tag"] != undefined) m.tagColor = E.tag;
}
function evolveInvader(m, tier) {
	if (m.evoBase == undefined || tier <= m.evo || tier > 3) return;
	var E = global.INVADER_EVO[tier], B = m.evoBase, oldMax = m.maxHp;
	m.evo = tier;
	m.maxHp = round(B.hp * E.hp);
	m.hp = min(m.maxHp, m.hp + (m.maxHp - oldMax) + round(m.maxHp * 0.25));
	m.bulletDmg = round(B.dmg * E.dmg);
	m.contact = round(B.contact * E.dmg);
	m.speed = round(B.speed * E.speed);
	m.fireRate = max(0.45, B.fire * E.fire);
	m.radius = round(B.radius * E.radius);
	m.tagColor = E.tag;
	m.name = tier == 3 ? "☠ BERSERKER " + m.baseName : (tier == 2 ? "★ " + m.baseName : "ÉLITE " + m.baseName);
	m.biomassDrop = round(m.biomassDrop * 1.5); m.orbs = (m.orbs != 0 ? m.orbs : 4) + 2;
	if (m.reward != 0) m.reward = round(m.reward * 1.6);
	if (tier == 3) { m.ringN = 10; m.ringEvery = 2; m.bulletColor = "#ff2d55"; m.berserk = true; }
	spawnShockwave(m.x, m.y, m.radius * (tier == 3 ? 6 : 4), E.tag);
	spawnParticles(m.x, m.y, E.tag, tier == 3 ? 30 : 18, 220);
	addFloatingText(m.x, m.y - m.radius - 30, tier == 3 ? "¡FRENESÍ!" : "¡" + E.label + "!", E.tag);
	pushToast(tier == 3 ? "☠ ¡" + m.baseName + " ENTRA EN FRENESÍ: BERSERKER!" : "⚠ Un invasor evolucionó a " + E.label + ": " + m.baseName);
	if (tier >= 2) sfx_play("lose");
}
/// Come masa (orbes cercanos) y, si no tiene objetivo, caza presas salvajes.
function invaderForage(m, dt, hasTarget) {
	if (m.evoBase == undefined) return undefined;
	var B = global.BAL;
	for (var _q1 = ST.biomassOrbs, i = array_length(_q1) - 1; i >= 0; i--) {
		var o = _q1[i];
		if (dist(m.x, m.y, o.x, o.y) <= m.radius + B.eatReach) {
			m.evoMass += o.value;
			array_delete(_q1, i, 1);
			spawnParticles(o.x, o.y, "#d97df5", 3, 60);
		}
	}
	if (m.evoCd > 0) m.evoCd -= dt;
	if (m.evo < 3 && m.evoCd <= 0 && m.evoMass >= m.evoNeed[m.evo]) { evolveInvader(m, m.evo + 1); m.evoCd = B.evoCooldown; }
	if (hasTarget) return undefined;
	var best = undefined, bd = B.forageOrb;
	for (var j = 0, _q2 = ST.biomassOrbs; j < array_length(_q2); j++) { var ob = _q2[j], d = dist(m.x, m.y, ob.x, ob.y); if (d < bd) { bd = d; best = ob; } }
	var prey = undefined, pd = B.foragePrey;
	for (var k = 0, _q3 = ST.mobs; k < array_length(_q3); k++) { var om = _q3[k];
		if (om == m || om.hp <= 0 || om.type == "invader") continue;
		var d2 = dist(m.x, m.y, om.x, om.y) - om.radius;
		if (d2 < pd) { pd = d2; prey = om; } }
	if (prey != undefined && pd <= m.radius + 10) damageMob(prey, m.contact * B.preyBite * dt, undefined);
	return (prey != undefined && (pd <= bd || best == undefined)) ? prey : best;
}
function invader_type(kind) { return arr_find_by(global.INVADER_TYPES, "kind", kind); }
function spawnMatchInvader(mother, kind, lvl, boss, opts = {}) {
	var t = invader_type(kind);
	var m = spawnMob("macrophage", mother.x, mother.y);
	var pw = lvl * 0.5;
	var fd = sget(currentDifficulty(), "faunaPower", 1) * sget(currentDifficulty(), "invPow", 1);
	var hp = round(t.hp * (1 + lvl * 2) * (boss ? 3 : 1) * fd);
	var radius = round(t.size * 1.4) + 24 + (boss ? 28 : 0);
	var species = boss ? (kind == "worm" ? "inv_queen" : "inv_titan") : "inv_" + kind;
	var color = boss ? (kind == "worm" ? "#d97df5" : "#f9683c") : t.color;
	m.type = "invader"; m.kind = kind; m.boss = boss; m.species = species; m.color = color; m.mother = mother;
	m.name = boss ? (kind == "worm" ? "★ REINA ABISAL" : "★ TITÁN PRIMIGENIO") : global.INVADER_NAMES[$ kind];
	m.hp = hp; m.maxHp = hp; m.radius = radius; m.speed = t.speed + 40; m.aggroRange = boss ? 800 : 620;
	m.bulletDmg = round((8 + t.atk * 0.7) * pw * (boss ? 1.4 : 1) * fd); m.fireRate = boss ? 1.1 : 1.6;
	m.contact = round((12 + t.atk) * pw * (boss ? 1.4 : 1) * fd);
	m.biomassDrop = t.dna * 2 * lvl * (boss ? 2 : 1); m.orbs = boss ? 16 : 10; m.reward = t.dna * lvl * (boss ? 3 : 1);
	m.palette = { main: color, highlight: "#d8cbae", halo: color, shade: color, cheek: color };
	initInvaderEvo(m, boss ? 2 : 0);
	var g = opts[$ "guard"], c = opts[$ "center"], pl = opts[$ "place"];
	if (g != undefined) { m.guard = true; m.mother = undefined; m.post = g; m.postIdx = opts.postIdx; }
	if (c != undefined) m.centerRaid = { x: c.x, y: c.y, t: c.t, route: undefined, i: 0 };
	var rt = opts[$ "route"];
	if (rt != undefined && m.centerRaid != undefined) { m.roamer = true; m.centerRaid.route = rt; m.centerRaid.i = 0; m.centerRaid.x = rt[0].x; m.centerRaid.y = rt[0].y; }   // merodeador
	if (pl != undefined) { m.x = pl.x; m.homeX = pl.x; m.y = pl.y; m.homeY = pl.y; m.entering = false; return m; }
	var entry = invaderEntryPoint(mother, radius, g != undefined || c != undefined);
	m.x = entry.x; m.homeX = entry.x; m.y = entry.y; m.homeY = entry.y;
	m.entering = true;
	m.entryTarget = g != undefined ? g : (m.centerRaid != undefined ? { x: m.centerRaid.x, y: m.centerRaid.y } : undefined);
	return m;
}
function invaderEntryPoint(mother, radius, anyEdge) {
	var W = global.WORLD_SIZE, out = radius + 140;
	var sides = anyEdge ? ["left", "right", "top", "bottom"] : [mother.x < W / 2 ? "left" : "right", mother.y < W / 2 ? "top" : "bottom"];
	var best = undefined, bestD = -1;
	for (var i = 0; i < 24; i++) {
		var side = sides[irandom(array_length(sides) - 1)];
		var t = 150 + random(W - 300), p;
		if (side == "left") p = { x: -out, y: t }; else if (side == "right") p = { x: W + out, y: t };
		else if (side == "top") p = { x: t, y: -out }; else p = { x: t, y: W + out };
		var d = anyEdge ? min(dist(p.x, p.y, global.ALLY_BASE.x, global.ALLY_BASE.y), dist(p.x, p.y, global.ENEMY_BASE.x, global.ENEMY_BASE.y)) : dist(p.x, p.y, mother.x, mother.y);
		if (d > bestD) { best = p; bestD = d; }
		if (d >= 1800) break;
	}
	return best;
}
/// La Madre no muere de golpe por invasores: baja de etapa (salvo en la etapa 1).
function damageMotherByInvader(mom, amount) {
	if (mom.hp <= 0 || mom.shield > 0) return;
	mom.hp -= amount;
	if (mom.hp > 0) return;
	if (mom.stage <= 1) { mom.hp = 0; mom.diedByInvader = true; return; }
	mom.stage--;
	var st = global.MOTHER_STAGES[mom.stage - 1];
	mom.maxHp = st.maxHp; mom.radius = st.radius; mom.biomass = st.reqBio;
	mom.hp = round(st.maxHp * 0.5); mom.shield = 3; mom.hitFlash = 0.6;
	mom.invRelief = global.INV_SIEGE.relief;   // los invasores se reagrupan: ventana para reparar y reconstruir
	spawnShockwave(mom.x, mom.y, mom.radius + 140, "#ff576d");
	var label = mom.team == "ally" ? "MADRE ALIADA" : "MADRE RIVAL";
	addFloatingText(mom.x, mom.y - mom.radius - 20, "¡" + label + " DEBILITADA: ETAPA " + string(mom.stage) + "!", "#ff576d");
	pushToast("⚠ ¡" + label + " DEBILITADA: ETAPA " + string(mom.stage) + "!");
	if (mom.team == "ally") { sfx_play("lose"); pushToast("Los invasores se reagrupan unos segundos: aprovecha para defender."); }
}
function spawnInvaderWave(lvl) {
	if (global.tut.active) return;
	var pool = lvl <= 2 ? ["larva", "tick"] : (lvl == 3 ? ["larva", "tick", "worm", "spiky"] : ["tick", "worm", "spiky", "giant"]);
	var total = 0, boss = false, roamers = 0;
	var perSide = min(14, lvl - 1), picks = [];
	for (var i = 0; i < perSide; i++) array_push(picks, pool[irandom(array_length(pool) - 1)]);
	var bossKind = random(1) < 0.5 ? "giant" : "worm";
	var bossWave = lvl >= ST.nextBossThreat;
	var moms = [ST.allyMother, ST.enemyMother];
	for (var mi = 0; mi < 2; mi++) {
		var mother = moms[mi], nDirect = 0, nRoam = 0, hasBoss = false;
		for (var k = 0, _q4 = ST.mobs; k < array_length(_q4); k++) { var m = _q4[k];
			if (m.type == "invader" && m.mother == mother && (m.centerRaid == undefined || m.roamer)) { if (m.boss) hasBoss = true; else if (m.roamer) nRoam++; else nDirect++; } }
		// 1.8.0: la presión directa sobre la Madre crece con la dificultad; los merodeadores son EXTRA
		var dc = currentDifficulty(), roamShare = sget(dc, "invRoam", 0), roamT = sget(dc, "roamTime", 0);
		var want = max(1, round(perSide * sget(dc, "invMul", 1)));
		var directs = max(0, want - nDirect), extra = max(0, round(want * roamShare) - nRoam);
		var count = directs + extra;
		for (var j = 0; j < count; j++) {
			var pk = array_length(picks) > 0 ? picks[j mod array_length(picks)] : pool[irandom(array_length(pool) - 1)];
			if (j >= directs) {
				var route = invaderRoamRoute(mother);
				spawnMatchInvader(mother, pk, lvl, false, { center: { x: route[0].x, y: route[0].y, t: roamT * (0.8 + random(0.4)) }, route: route });
				roamers++;
			} else spawnMatchInvader(mother, pk, lvl, false);
		}
		total += count;
		if (bossWave && !hasBoss) { spawnMatchInvader(mother, bossKind, lvl, true); boss = true; }
	}
	if (bossWave) ST.nextBossThreat = lvl + 3;
	var dcfg = global.DIFFICULTIES[$ ST.difficulty] ?? global.DIFFICULTIES.normal;
	var centerN = 0, ic = dcfg[$ "invCenter"] ?? 0;
	if (ic > 0) {
		var aliveC = 0;
		for (var q = 0, _q5 = ST.mobs; q < array_length(_q5); q++) if (_q5[q].type == "invader" && _q5[q].centerRaid != undefined && _q5[q].hp > 0) aliveC++;
		centerN = max(0, ic - aliveC);
		var c = { x: global.WORLD_SIZE / 2, y: global.WORLD_SIZE / 2, t: 80 };
		for (var n = 0; n < centerN; n++) {
			var mom = random(1) < 0.5 ? ST.allyMother : ST.enemyMother;
			spawnMatchInvader(mom, pool[irandom(array_length(pool) - 1)], lvl, false, { center: c });
		}
		total += centerN;
	}
	if (total > 0 || boss) {
		pushToast(boss ? "☠☠ ¡Los JEFES INVASORES atacan a ambos bandos!" : "☠ Invasión de amenaza " + string(lvl) + " contra ambos bandos");
		if (centerN > 0) pushToast("☠ Otros invasores entran por el centro del mapa a cazar fauna");
		if (roamers > 0 && !ST.roamToastDone) { ST.roamToastDone = true; pushToast("☠ Parte de los invasores merodea por el mapa antes de ir a las Madres"); }
		sfx_play("lose");
	}
}
function invaderGuardPosts() {
	var far = [], S = global.MAP_SECTORS;
	for (var i = 0; i < array_length(S); i++) { var s = S[i];
		if (dist(s.x, s.y, global.ALLY_BASE.x, global.ALLY_BASE.y) > 1500 && dist(s.x, s.y, global.ENEMY_BASE.x, global.ENEMY_BASE.y) > 1500) array_push(far, { x: s.x, y: s.y, w: 1 }); }
	// 1.5.27: el centro (Núcleo Abisal) es el puesto principal: va primero y admite el doble de guardias
	var ci = -1;
	for (var j = 0; j < array_length(far) && ci < 0; j++) if (dist(far[j].x, far[j].y, global.WORLD_SIZE / 2, global.WORLD_SIZE / 2) < 400 * global.MAP_SCALE) ci = j;
	if (ci < 0) return far;
	var ctr = far[ci]; ctr.w = 2;
	array_delete(far, ci, 1); array_insert(far, 0, ctr);
	return far;
}
function spawnGuardInvaders(initial) {
	if (global.tut.active) return;
	var cfg = global.DIFFICULTIES[$ ST.difficulty] ?? global.DIFFICULTIES.normal;
	var cap = cfg[$ "invGuards"] ?? 0;
	if (cap == 0) return;
	var posts = invaderGuardPosts();
	if (array_length(posts) == 0) return;
	var lvl = cfg[$ "guardLvl"] ?? 3;
	var pool = lvl <= 3 ? ["tick", "worm", "spiky"] : ["tick", "worm", "spiky", "giant"];
	var alive = [];
	for (var i = 0, _q6 = ST.mobs; i < array_length(_q6); i++) if (_q6[i].type == "invader" && _q6[i].guard && _q6[i].hp > 0) array_push(alive, _q6[i]);
	var need = cap - array_length(alive);
	var lim = initial ? need : min(1, need);
	for (var k = 0; k < lim; k++) {
		var pidx = 0, bestN = 1000000000;
		var ctrQuota = posts[0].w == 2 ? ceil(cap * 0.4) : 0, nCtr = 0;   // el centro concentra ~40 % de los guardianes
		for (var a0 = 0; a0 < array_length(alive); a0++) if (alive[a0].postIdx == 0) nCtr++;
		if (ctrQuota > 0 && nCtr < ctrQuota) pidx = 0;
		else for (var p = 0; p < array_length(posts); p++) { var n = 0;
			if (p == 0 && ctrQuota > 0 && array_length(posts) > 1) continue;
			for (var a = 0; a < array_length(alive); a++) if (alive[a].postIdx == p) n++;
			if (n < bestN) { bestN = n; pidx = p; } }
		var post = posts[pidx], ang = random(TAU), rad = 120 + random(260);
		var place = initial ? { x: post.x + cos(ang) * rad, y: post.y + sin(ang) * rad } : undefined;
		var opts = { guard: post, postIdx: pidx };
		if (place != undefined) opts.place = place;
		var g = spawnMatchInvader(ST.allyMother, pool[irandom(array_length(pool) - 1)], lvl, false, opts);
		array_push(alive, g);
	}
}

// ---------- 1.5.20-1.9.67: asedio, antiencierro, merodeo, agresión y guerra con la fauna ----------
/// Ruta de un invasor merodeador: 2-3 zonas lejos de las Madres (el centro casi siempre), por cercanía a su entrada.
function invaderRoamRoute(from) {
	var posts = invaderGuardPosts();
	if (array_length(posts) == 0) return [{ x: global.WORLD_SIZE / 2, y: global.WORLD_SIZE / 2 }];
	var pick = array_create(array_length(posts));
	array_copy(pick, 0, posts, 0, array_length(posts));
	array_shuffle_ext(pick);
	array_resize(pick, min(array_length(posts), 2 + (random(1) < 0.5 ? 1 : 0)));
	var ctr = posts[0].w == 2 ? posts[0] : undefined;
	if (ctr != undefined && !arr_includes(pick, ctr) && random(1) < 0.8) pick[array_length(pick) - 1] = ctr;
	var route = [], cur = from;
	while (array_length(pick) > 0) {
		var bi = 0;
		for (var i = 0; i < array_length(pick); i++) if (dist(cur.x, cur.y, pick[i].x, pick[i].y) < dist(cur.x, cur.y, pick[bi].x, pick[bi].y)) bi = i;
		var q = pick[bi]; array_delete(pick, bi, 1);
		array_push(route, { x: q.x, y: q.y }); cur = q;
	}
	return route;
}
/// Ciclo de asedio: presiona a la Madre un tiempo y luego se reagrupa fuera de su alcance.
function invaderSiegeTick(m, mom, dt) {
	m.retreating = false;
	if (mom == undefined || m.guard || m.entering || (m.centerRaid != undefined && m.centerRaid.t > 0)) return false;
	var S = global.INV_SIEGE;
	if (m.siegeClock == undefined) m.siegeClock = random(S.attack * 0.8);   // desfase: no se retiran todos a la vez
	if (mom.invRelief > 0 && !(m.retreatT > 0)) m.retreatT = mom.invRelief;
	if (m.retreatT > 0) { m.retreatT -= dt; m.retreating = true; return true; }
	if (dist(m.x, m.y, mom.x, mom.y) < mom.radius + m.radius + 90) {
		m.siegeClock += dt;
		if (m.siegeClock >= S.attack) { m.siegeClock = 0; m.retreatT = S.rest; m.retreating = true; }
	}
	return m.retreating;
}
function invaderStandoffPoint(m, mom) {
	var dx = m.x - mom.x, dy = m.y - mom.y, d = point_distance(0, 0, dx, dy);
	if (d < 1) { dx = 1; dy = 0; d = 1; }
	var R = mom.radius + m.radius + global.INV_SIEGE.standoff, W = global.WORLD_SIZE;
	return { x: clamp(mom.x + dx / d * R, 120, W - 120), y: clamp(mom.y + dy / d * R, 120, W - 120) };
}
/// 1.5.33: los invasores que acampan en el punto de aparición se dispersan y lo ignoran un rato.
function scatterInvadersFromSpawn(agent) {
	var A = global.INV_AI;
	for (var i = 0, _q7 = ST.mobs; i < array_length(_q7); i++) { var m = _q7[i];
		if (m.type != "invader" || m.hp <= 0 || m.entering) continue;
		if (dist(m.x, m.y, agent.x, agent.y) > A.scatterRadius) continue;
		m.ignoreId = agent.id; m.ignoreT = A.ignore; m.chaseId = undefined;
		if (!m.guard && m.mother != undefined && !(m.centerRaid != undefined && m.centerRaid.t > 0)) { m.scatterT = A.scatter; m.retreatT = max(m.retreatT, A.scatter); }
	}
}
function invaderMayTarget(m, a) {
	if (m.ignoreT > 0 && m.ignoreId == a.id) return false;
	return !(!m.guard && m.mother != undefined && !(m.centerRaid != undefined && m.centerRaid.t > 0) && dist(a.x, a.y, m.mother.x, m.mother.y) > global.INV_AI.motherLeash);
}
function nearestWildPrey(m, maxDist, cx = undefined, cy = undefined, cr = 0) {
	var best = undefined, bestD = maxDist;
	for (var i = 0, _q8 = ST.mobs; i < array_length(_q8); i++) { var o = _q8[i];
		if (o == m || o.hp <= 0 || o.type == "invader") continue;
		if (cx != undefined && dist(o.x, o.y, cx, cy) > cr) continue;
		var d = dist(m.x, m.y, o.x, o.y);
		if (d < bestD) { bestD = d; best = o; }
	}
	return best;
}
function nearestFoeMinion(team, xx, yy, range) {
	var best = undefined, bd = range;
	for (var i = 0, _q9 = ST.minions; i < array_length(_q9); i++) { var mn = _q9[i];
		if (mn.team != team && mn.hp > 0) { var d = dist(xx, yy, mn.x, mn.y); if (d < bd) { bd = d; best = mn; } } }
	return best;
}
function centerRaidGoal(m, dt) {
	var c = m.centerRaid;
	c.t -= dt;
	if (c.route == undefined) return nearestWildPrey(m, 1000000000, c.x, c.y, 1700 * global.MAP_SCALE) ?? c;
	var wp = c.route[c.i mod array_length(c.route)];
	if (dist(m.x, m.y, wp.x, wp.y) < 320) c.i++;
	return nearestWildPrey(m, 650) ?? c.route[c.i mod array_length(c.route)];
}
function updateInvaderObjective(m, targetAgent, dt) {
	var mom = m.mother, goal = mom;
	if (m.guard) goal = m.post;
	else if (m.centerRaid != undefined && m.centerRaid.t > 0) goal = centerRaidGoal(m, dt);
	else if (invaderSiegeTick(m, mom, dt)) goal = invaderStandoffPoint(m, mom);   // reagrupación
	if (goal != undefined) { m.homeX = goal.x; m.homeY = goal.y; }
	if (m.guard || m.centerRaid != undefined) m.retreating = false;
	if (mom != undefined && !m.retreating && dist(m.x, m.y, mom.x, mom.y) < mom.radius + m.radius + 60) damageMotherByInvader(mom, m.contact * 0.5 * dt);
	// Arrasan estructuras y súbditos de cualquier bando
	for (var q = 0, _q10 = ST.organs; q < array_length(_q10); q++) { var oo = _q10[q]; if (dist(m.x, m.y, oo.x, oo.y) < m.radius + 40 && !cup_cubre(oo, m.x, m.y)) oo.hp -= m.contact * 0.6 * dt; }
	for (var q2 = 0, _q11 = ST.minions; q2 < array_length(_q11); q2++) { var om = _q11[q2]; if (dist(m.x, m.y, om.x, om.y) < m.radius + 40) om.hp -= m.contact * 0.6 * dt; }
	m.forage = invaderForage(m, dt, targetAgent != undefined);
	if (m.guard && m.forage != undefined && dist(m.forage.x, m.forage.y, m.post.x, m.post.y) > 560) m.forage = undefined;
}
/// 1.9.67: se queda con quien atacó primero; el daño reciente de cada uno decide si cambia.
function updateAggro(m, dt) {
	if (m.threat == undefined) return undefined;
	var G = global.AGGRO, escape = max(G.escape, m.aggroRange * 1.4), fade = exp(-dt / G.memory), live = {};
	var top = undefined, ids = struct_get_names(m.threat);
	for (var i = 0; i < array_length(ids); i++) { var aid = ids[i], a = agent_by_id(aid);
		if (a == undefined || a.respawnTimer > 0 || a.spawnGrace > 0 || dist(m.x, m.y, a.x, a.y) > escape) { struct_remove(m.threat, aid); continue; }
		m.threat[$ aid] *= fade; live[$ aid] = a;
		if (top == undefined || m.threat[$ aid] > m.threat[$ top]) top = aid;
	}
	var cur = m.aggroTargetId;
	if (cur == undefined || live[$ cur] == undefined) cur = top;
	else if (top != cur && m.threat[$ top] > m.threat[$ cur] * G.switchRatio && m.threat[$ top] > m.maxHp * G.minShare) cur = top;
	m.aggroTargetId = cur; m.aggroT = cur != undefined ? 1 : 0;
	if (cur == undefined) { m.threat = undefined; return undefined; }
	return live[$ cur];
}
function war_shoot(m, to, mobId) {
	if (m.warCd > 0) return;
	m.warCd = m.fireRate != 0 ? m.fireRate : 1.4;
	var a = arctan2(to.y - m.y, to.x - m.x);
	array_push(ST.bullets, { x: m.x + cos(a) * (m.radius + 7), y: m.y + sin(a) * (m.radius + 7), vx: cos(a) * 420, vy: sin(a) * 420,
		team: "neutral_mob", ownerId: m.id, src: m, dmg: m.bulletDmg != 0 ? m.bulletDmg : 8, radius: 6, color: m.bulletColor ?? m.color ?? "#f9924d", life: 1.3,
		vsMob: mobId, war: m.type == "invader", siege: false, isInfector: false });
}
/// Los invasores pelean contra la fauna salvaje y los súbditos; el salvaje atacado responde.
function invaderWar(m, targetAgent, dt) {
	if (m.apex) return;
	m.warCd = max(0, m.warCd - dt);
	if (m.type != "invader") {
		if (!(m.warT > 0)) return;
		m.warT -= dt;
		var foe0 = undefined;
		for (var k = 0, _q12 = ST.mobs; k < array_length(_q12); k++) if (_q12[k].id == m.warWith && _q12[k].hp > 0) { foe0 = _q12[k]; break; }
		if (foe0 != undefined && targetAgent == undefined && m.behavior != "neutral" && dist(m.x, m.y, foe0.x, foe0.y) < 420) { m.angle = arctan2(foe0.y - m.y, foe0.x - m.x); war_shoot(m, foe0, foe0.id); }
		return;
	}
	var foe = undefined, best = 430;
	for (var i = 0, _q13 = ST.mobs; i < array_length(_q13); i++) { var o = _q13[i];
		if (o == m || o.type == "invader" || o.hp <= 0 || o.entering || o.contaminated) continue;
		var d = dist(m.x, m.y, o.x, o.y) - o.radius;
		if (d < best) { best = d; foe = o; } }
	var mn = undefined;
	for (var j = 0, _q14 = ST.minions; j < array_length(_q14); j++) { var om = _q14[j];
		var d2 = om.hp > 0 ? dist(m.x, m.y, om.x, om.y) : 1000000000;
		if (d2 < best) { best = d2; mn = om; foe = undefined; } }
	var t = mn ?? foe;
	if (t == undefined || (m.guard && dist(t.x, t.y, m.post.x, m.post.y) > 560)) return;
	if (targetAgent == undefined) m.forage = t;
	war_shoot(m, t, foe != undefined ? foe.id : undefined);
	if (foe != undefined) { foe.warWith = m.id; foe.warT = 4; }
}
