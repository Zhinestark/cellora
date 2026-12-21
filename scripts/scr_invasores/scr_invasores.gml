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
	for (var i = array_length(ST.biomassOrbs) - 1; i >= 0; i--) {
		var o = ST.biomassOrbs[i];
		if (dist(m.x, m.y, o.x, o.y) <= m.radius + B.eatReach) {
			m.evoMass += o.value;
			array_delete(ST.biomassOrbs, i, 1);
			spawnParticles(o.x, o.y, "#d97df5", 3, 60);
		}
	}
	if (m.evoCd > 0) m.evoCd -= dt;
	if (m.evo < 3 && m.evoCd <= 0 && m.evoMass >= m.evoNeed[m.evo]) { evolveInvader(m, m.evo + 1); m.evoCd = B.evoCooldown; }
	if (hasTarget) return undefined;
	var best = undefined, bd = B.forageOrb;
	for (var j = 0; j < array_length(ST.biomassOrbs); j++) { var ob = ST.biomassOrbs[j], d = dist(m.x, m.y, ob.x, ob.y); if (d < bd) { bd = d; best = ob; } }
	var prey = undefined, pd = B.foragePrey;
	for (var k = 0; k < array_length(ST.mobs); k++) { var om = ST.mobs[k];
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
	var fd = sget(global.DIFFICULTIES[$ ST.difficulty] ?? global.DIFFICULTIES.normal, "faunaPower", 1);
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
	if (c != undefined) m.centerRaid = { x: c.x, y: c.y, t: c.t };
	if (pl != undefined) { m.x = pl.x; m.homeX = pl.x; m.y = pl.y; m.homeY = pl.y; m.entering = false; return m; }
	var entry = invaderEntryPoint(mother, radius, g != undefined || c != undefined);
	m.x = entry.x; m.homeX = entry.x; m.y = entry.y; m.homeY = entry.y;
	m.entering = true;
	m.entryTarget = g != undefined ? g : (c != undefined ? { x: c.x, y: c.y } : undefined);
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
	spawnShockwave(mom.x, mom.y, mom.radius + 140, "#ff576d");
	var label = mom.team == "ally" ? "MADRE ALIADA" : "MADRE RIVAL";
	addFloatingText(mom.x, mom.y - mom.radius - 20, "¡" + label + " DEBILITADA: ETAPA " + string(mom.stage) + "!", "#ff576d");
	pushToast("⚠ ¡" + label + " DEBILITADA: ETAPA " + string(mom.stage) + "!");
	if (mom.team == "ally") sfx_play("lose");
}
function spawnInvaderWave(lvl) {
	var pool = lvl <= 2 ? ["larva", "tick"] : (lvl == 3 ? ["larva", "tick", "worm", "spiky"] : ["tick", "worm", "spiky", "giant"]);
	var total = 0, boss = false;
	var perSide = min(14, lvl - 1), picks = [];
	for (var i = 0; i < perSide; i++) array_push(picks, pool[irandom(array_length(pool) - 1)]);
	var bossKind = random(1) < 0.5 ? "giant" : "worm";
	var bossWave = lvl >= ST.nextBossThreat;
	var moms = [ST.allyMother, ST.enemyMother];
	for (var mi = 0; mi < 2; mi++) {
		var mother = moms[mi], nonBoss = 0, hasBoss = false;
		for (var k = 0; k < array_length(ST.mobs); k++) { var m = ST.mobs[k];
			if (m.type == "invader" && m.mother == mother && m.centerRaid == undefined) { if (m.boss) hasBoss = true; else nonBoss++; } }
		var count = max(0, perSide - nonBoss);
		for (var j = 0; j < count; j++) spawnMatchInvader(mother, picks[j mod array_length(picks)], lvl, false);
		total += count;
		if (bossWave && !hasBoss) { spawnMatchInvader(mother, bossKind, lvl, true); boss = true; }
	}
	if (bossWave) ST.nextBossThreat = lvl + 3;
	var dcfg = global.DIFFICULTIES[$ ST.difficulty] ?? global.DIFFICULTIES.normal;
	var centerN = 0, ic = dcfg[$ "invCenter"] ?? 0;
	if (ic > 0) {
		var aliveC = 0;
		for (var q = 0; q < array_length(ST.mobs); q++) if (ST.mobs[q].type == "invader" && ST.mobs[q].centerRaid != undefined && ST.mobs[q].hp > 0) aliveC++;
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
		sfx_play("lose");
	}
}
function invaderGuardPosts() {
	var far = [], S = global.MAP_SECTORS;
	for (var i = 0; i < array_length(S); i++) { var s = S[i];
		if (dist(s.x, s.y, global.ALLY_BASE.x, global.ALLY_BASE.y) > 1500 && dist(s.x, s.y, global.ENEMY_BASE.x, global.ENEMY_BASE.y) > 1500) array_push(far, { x: s.x, y: s.y }); }
	if (array_length(far) > 1) { var first = far[0]; array_delete(far, 0, 1); array_push(far, first); }
	return far;
}
function spawnGuardInvaders(initial) {
	var cfg = global.DIFFICULTIES[$ ST.difficulty] ?? global.DIFFICULTIES.normal;
	var cap = cfg[$ "invGuards"] ?? 0;
	if (cap == 0) return;
	var posts = invaderGuardPosts();
	if (array_length(posts) == 0) return;
	var lvl = cfg[$ "guardLvl"] ?? 3;
	var pool = lvl <= 3 ? ["tick", "worm", "spiky"] : ["tick", "worm", "spiky", "giant"];
	var alive = [];
	for (var i = 0; i < array_length(ST.mobs); i++) if (ST.mobs[i].type == "invader" && ST.mobs[i].guard && ST.mobs[i].hp > 0) array_push(alive, ST.mobs[i]);
	var need = cap - array_length(alive);
	var lim = initial ? need : min(1, need);
	for (var k = 0; k < lim; k++) {
		var pidx = 0, bestN = 1000000000;
		for (var p = 0; p < array_length(posts); p++) { var n = 0;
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
