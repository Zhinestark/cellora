/// scr_contaminados — Mascotas contaminadas del bando vírico (modules/contaminados.js, 1.9.25-1.9.32).
/// Cada virus lleva mascotas según la dificultad; una sola tanda por partida (no reaparecen).
/// Arte: la criatura libre con el tono vírico, tejido infectado, cristales, ojos encendidos y esporas,
/// pasada por el mismo pixelado que la fauna (stampPixel).

global.CONT_CFG = { hpMul: 1.15, atkMul: 1.15, spdMul: 1.15, aggro: 460, leash: 900, cooldown: 0.9,
	count: { normal: 0, hard: 1, nightmare: 2, extinction: 3 },
	size: 1.15, cargo: 60, mark: 2500, markEvery: 6, heal: 0.08, healEvery: 3.2,
	bosses: ["reina", "coloso", "inv_titan", "inv_queen"], bossFrom: ["nightmare", "extinction"] };
global.CONT_ANIM = { idle: { frames: 6, fps: 8 }, move: { frames: 6, fps: 12 }, attack: { frames: 6, fps: 14 }, hurt: { frames: 3, fps: 12 }, death: { frames: 8, fps: 12 } };
global.CONT_IDS = ["wild_bacteria", "wild_protozoa", "wild_macrophage", "euglena", "volvox", "ameba", "bacilo", "bacilo_ambar", "arquea", "flagelado", "caldera", "reina", "coloso", "inv_larva", "inv_tick", "inv_worm", "inv_spiky", "inv_giant", "inv_titan", "inv_queen"];

function contamFoes(team) {
	if (team != "ally" || !is_array(sget(ST, "contaminados", undefined))) return [];
	var out = [];
	for (var i = 0, _q1 = ST.contaminados; i < array_length(_q1); i++) if (!_q1[i].dead) array_push(out, _q1[i]);
	return out;
}
/// Referencia: la versión LIBRE tal como aparece en partida (tamaño, arte, color y poder).
function cont_free_ref(cid) {
	var d = getFaunaDef(cid), diff = currentDifficulty();
	if (string_copy(cid, 1, 4) == "inv_") {
		var boss = cid == "inv_titan" || cid == "inv_queen";
		var kind = cid == "inv_titan" ? "giant" : (cid == "inv_queen" ? "worm" : string_delete(cid, 1, 4));
		var t = invader_type(kind), E = global.INVADER_EVO[boss ? 2 : 0];
		var lvl = 2, pw = sget(diff, "faunaPower", 1) * sget(diff, "invPow", 1);
		return { kind: kind, art: "inv", color: boss ? d.color : t.color, radius: round((round(t.size * 1.4) + 24 + (boss ? 28 : 0)) * E.radius),
			hp: round(t.hp * (1 + lvl * 2) * (boss ? 3 : 1) * pw * E.hp), atk: round((12 + t.atk) * lvl * 0.5 * (boss ? 1.4 : 1) * pw * E.dmg), speed: (t.speed + 40) * E.speed };
	}
	var mk = string_replace(cid, "wild_", ""), m = global.MOB_TYPES[$ mk], pw2 = sget(diff, "faunaPower", 1);
	return { kind: undefined, art: sget(m, "art", undefined) ?? cid, color: (m[$ "palette"] != undefined) ? m.palette.main : d.color, radius: m.radius,
		hp: round(m.maxHp * pw2), atk: round(max(sget(m, "bulletDmg", 0), sget(m, "contact", 0)) * pw2), speed: m.speed };
}
/// 100 % de poder = la mascota a su nivel máximo; nunca por debajo de la versión libre.
function cont_species(cid) {
	var d = getFaunaDef(cid);
	if (d == undefined) return undefined;
	var f = cont_free_ref(cid), q = petPower(d, d.role, petMax(d, true, false), 0, false);
	return { name: d.name, radius: f.radius, baseHp: max(q.hp, f.hp), baseAtk: max(q.atk, f.atk), speed: max(d.speed, f.speed), ref: f };
}
function initContaminados() {
	var C = global.CONT_CFG;
	ST.contamKey = ST.enemyMother;
	ST.contaminados = [];
	global.cont_species = {};
	var owners = [];
	for (var i = 0, _q2 = ST.agents; i < array_length(_q2); i++) if (_q2[i].team == "enemy") array_push(owners, _q2[i]);
	if (array_length(owners) == 0) owners = [ST.enemyMother];
	var per = sget(C.count, ST.difficulty, 0);
	if (per == 0) return;
	var pool = [];
	for (var p = 0; p < array_length(global.CONT_IDS); p++) { var cid = global.CONT_IDS[p];
		if (arr_includes(C.bosses, cid)) continue;
		var s = cont_species(cid);
		if (s != undefined) { global.cont_species[$ cid] = s; array_push(pool, cid); } }
	for (var n = 0; n < array_length(owners); n++) {
		if (array_length(pool) == 0) break;
		var o = owners[n], pIdx = irandom(array_length(pool) - 1), sid = pool[pIdx];   // una especie por virus
		array_delete(pool, pIdx, 1);
		var sp = global.cont_species[$ sid], hp = round(sp.baseHp * C.hpMul);
		for (var k = 0; k < per; k++) array_push(ST.contaminados, { uid: "cont" + string(n) + "_" + string(k), id: "cont" + string(n) + "_" + string(k), type: sid, contaminated: true, team: "enemy",
			owner: o, role: sget(o, "role", "hunter"), slot: k, x: o.x + 60 + k * 30, y: o.y + 40, radius: round(sp.radius * C.size), hp: hp, maxHp: hp,
			atk: round(sp.baseAtk * C.atkMul), speed: sp.speed * C.spdMul, cargo: 0, skillCd: 2 + k, vx: 0, vy: 0, mass: 3, markTimer: 0,
			anim: "idle", t: 0, cd: 0, lock: 0, angle: 0, dead: false, gone: false, foe: undefined, foeT: 0, markedUntil: 0, slowUntil: 0, ai: undefined, respawnTimer: 0 });
	}
	// Pesadilla y Extinción: una de las mascotas del cazador es un jefe
	if (array_length(ST.contaminados) > 0 && arr_includes(C.bossFrom, ST.difficulty)) {
		var lead = ST.contaminados[0];
		for (var q = 0, _q3 = ST.contaminados; q < array_length(_q3); q++) if (_q3[q].role == "hunter") { lead = _q3[q]; break; }
		var bid = C.bosses[irandom(array_length(C.bosses) - 1)], bs = cont_species(bid);
		if (bs != undefined) {
			global.cont_species[$ bid] = bs;
			var bhp = round(bs.baseHp * C.hpMul);
			lead.type = bid; lead.radius = round(bs.radius * C.size); lead.hp = bhp; lead.maxHp = bhp; lead.atk = round(bs.baseAtk * C.atkMul); lead.speed = bs.speed * C.spdMul;
		}
	}
}
function cont_play(p, a, lock = 0) { if (p.anim != a) { p.anim = a; p.t = 0; } p.lock = lock; }
function cont_target_list() {
	var out = [];
	for (var i = 0, _q4 = ST.agents; i < array_length(_q4); i++) { var a = _q4[i]; if (a.team == "ally" && !(a.respawnTimer > 0)) array_push(out, a); }
	for (var j = 0, _q5 = ST.battlePets; j < array_length(_q5); j++) { var b = _q5[j]; if (b.hp > 0) array_push(out, { x: b.x, y: b.y, hp: b.hp, radius: b.size, pet: b }); }
	array_push(out, ST.allyMother);
	return out;
}
function cont_hit(t, dmg) {
	var mom = ST.allyMother;
	if (t == mom) { damageMotherByInvader(mom, dmg); mom.hitFlash = 0.25; }
	else if (t[$ "pet"] != undefined) damageBattlePet(t.pet, dmg);
	else damageAgent(t, dmg, undefined);
	spawnParticles(t.x, t.y, "#ff5ad0", 8, 110);
}
function cont_heal(t, n) {
	t.hp = min(t.maxHp, t.hp + n);
	if (isPointVisibleToAlly(t.x, t.y)) addFloatingText(t.x, t.y - 30, "+" + string(n), "#ff9ae0");
}
/// hunter ataca · harvester recoge masa y la lleva a su Madre · scout se adelanta y marca · engineer cura a su virus y repara.
function updateContaminados(dt) {
	if (sget(ST, "contamKey", undefined) != ST.enemyMother) initContaminados();
	var C = global.CONT_CFG, R = ST.contaminados, targets = cont_target_list(), em = ST.enemyMother;
	for (var i = 0; i < array_length(R); i++) { var p = R[i];
		p.t += dt; p.cd -= dt; p.lock -= dt; p.skillCd -= dt;
		if (p.dead) { if (p.t > 8 / 12) p.gone = true; continue; }
		var o = p.owner, alive = o != undefined && o.hp > 0 && !(sget(o, "respawnTimer", 0) > 0);
		var home = alive ? o : em, a = p.slot * 2.1 + 0.6;
		if (p.role == "engineer" && p.skillCd <= 0) {
			p.skillCd = C.healEvery;
			if (alive && o.hp > 0 && o.hp < o.maxHp && dist(o.x, o.y, p.x, p.y) < 260) cont_heal(o, round(o.maxHp * C.heal));
			if (em.hp > 0 && em.hp < em.maxHp && dist(em.x, em.y, p.x, p.y) < 260) cont_heal(em, 20);
			for (var s = 0, _q6 = ST.organs; s < array_length(_q6); s++) { var so = _q6[s];
				if (so.team == "enemy" && so.hp > 0 && so.hp < so.maxHp && dist(so.x, so.y, p.x, p.y) < 260) { cont_heal(so, 15); break; } }
		}
		if (p.role == "scout" && p.skillCd <= 0) {
			var seen = 0;
			for (var q = 0; q < array_length(targets); q++) { var tx = targets[q];
				if (tx.hp > 0 && tx[$ "pet"] == undefined && tx != ST.allyMother && dist(tx.x, tx.y, p.x, p.y) < 560) { tx.markedUntil = current_time + C.mark; seen++; } }
			if (seen > 0) p.skillCd = C.markEvery;
		}
		if (p.lock > 0) continue;
		// Solo el asalto persigue; los demás se defienden de quien se les pegue.
		var reach = (p.role == "hunter") ? C.aggro : p.radius + 50;
		var best = undefined, bd = reach;
		for (var k = 0; k < array_length(targets); k++) { var x1 = targets[k];
			if (!(x1.hp > 0)) continue;
			var d = dist(x1.x, x1.y, p.x, p.y) - sget(x1, "radius", 0);
			if (d < bd) { bd = d; best = x1; } }
		if (p.foeT > 0) {   // 1.9.32: el asalto responde a quien lo golpea de lejos
			p.foeT -= dt;
			if (p.role == "hunter" && p.foe != undefined && p.foe.hp > 0 && !(sget(p.foe, "respawnTimer", 0) > 0)) best = p.foe;
		}
		if (dist(home.x, home.y, p.x, p.y) > C.leash) best = undefined;
		var goal = best, stp = best != undefined ? p.radius + sget(best, "radius", 0) + 6 : 0;
		if (goal == undefined && p.role == "harvester") {
			if (p.cargo >= C.cargo) {
				goal = em; stp = em.radius + p.radius;
				if (dist(em.x, em.y, p.x, p.y) <= stp + 8) { em.biomass += floor(p.cargo); em.depositPulse = 0.7; p.cargo = 0; }
			} else {
				var od = 700, O = ST.biomassOrbs;
				for (var b = array_length(O) - 1; b >= 0; b--) { var orb = O[b], db = dist(orb.x, orb.y, p.x, p.y);
					if (db <= p.radius + 20 && p.cargo < C.cargo) { p.cargo = min(C.cargo, p.cargo + orb.value); array_delete(O, b, 1); }
					else if (db < od) { od = db; goal = orb; stp = 0; } }
			}
		}
		if (goal == undefined) {   // acompaña a su virus, cada mascota en su sitio; la exploradora va por delante
			var gap = sget(home, "radius", 24) + p.radius + 30, fwd = (p.role == "scout" && alive) ? 240 : 0, ang = o != undefined ? sget(o, "angle", 0) : 0;   // sin virus rivales su dueña es la Madre, que no tiene ángulo
			goal = { x: home.x + cos(ang) * fwd + cos(a) * gap, y: home.y + sin(ang) * fwd + sin(a) * gap }; stp = 12;
		}
		var dx = goal.x - p.x, dy = goal.y - p.y, dd = point_distance(0, 0, dx, dy);
		if (dd == 0) dd = 1;
		p.angle = arctan2(dy, dx);
		if (dd > stp) { var sv = min(dd - stp, p.speed * (p.slowUntil > current_time ? 0.55 : 1) * dt); p.x += dx / dd * sv; p.y += dy / dd * sv; cont_play(p, "move"); }
		else if (best != undefined && p.cd <= 0) { p.cd = C.cooldown; cont_play(p, "attack", 6 / 14); p.t = 0; cont_hit(best, p.atk); }
		else cont_play(p, "idle");
	}
	// no se amontonan
	for (var i2 = 0; i2 < array_length(R); i2++) for (var j2 = i2 + 1; j2 < array_length(R); j2++) {
		var A = R[i2], B = R[j2];
		if (A.dead || B.dead) continue;
		var ddx = B.x - A.x, ddy = B.y - A.y, d2 = point_distance(0, 0, ddx, ddy), mn = (A.radius + B.radius) * 1.3;
		if (d2 >= mn) continue;
		if (d2 == 0) { ddx = 1; ddy = 0; d2 = 1; }
		var push = min((mn - d2) / 2, 220 * dt), ux = ddx / d2, uy = ddy / d2;
		A.x -= ux * push; A.y -= uy * push; B.x += ux * push; B.y += uy * push;
	}
	for (var c = 0; c < array_length(R); c++) if (!R[c].dead) contamAbility(R[c], targets, dt);
	for (var g = array_length(R) - 1; g >= 0; g--) if (R[g].gone) array_delete(R, g, 1);
}
/// Las especies con disparo o habilidad propia también las usan contaminadas (contra el bando aliado).
function contamAbility(c, targets, dt) {
	var t = undefined, best = 400;
	for (var i = 0; i < array_length(targets); i++) { var x1 = targets[i];
		if (!(x1.hp > 0) || x1 == ST.allyMother) continue;
		var d = dist(c.x, c.y, x1.x, x1.y);
		if (d < best) { best = d; t = x1; } }
	var m = c.ai;
	if (m == undefined) {
		var mid = string_replace(c.type, "wild_", ""), def = global.MOB_TYPES[$ mid];
		if (def == undefined) {   // invasores: sin disparo propio, solo contacto
			m = spawn_mob_template("macrophage");
			m.spreadN = 1; m.special = undefined; m.charge = undefined;
		} else m = spawn_mob_template(mid);
		var sp = m.special;
		if (sp == undefined && ST.mapTheme == "abismo") { var abyss = { bacteria: "abyss_flash", protozoa: "abyss_prism", macrophage: "abyss_vortex" }; sp = abyss[$ mid]; }
		m.id = c.uid; m.special = sp; m.specialCd = 3; m.fire = 1.2; m.dash = 0; m.dashCd = 2; m.dx = 0; m.dy = 0;
		m.bulletDmg = max(def != undefined ? sget(def, "bulletDmg", 8) : 8, round(c.atk * 0.5));
		m.type = "contaminado";
		c.ai = m;
	}
	m.x = c.x; m.y = c.y; m.radius = c.radius; m.angle = c.angle; m.hp = c.hp; m.maxHp = c.maxHp; m.vx = 0; m.vy = 0;
	m.fire -= dt; m.dashCd -= dt;
	if (m.dash > 0) { m.dash -= dt; c.x += m.dx * dt; c.y += m.dy * dt; }
	var before = array_length(ST.bullets), agAll = ST.agents, allies = [];
	for (var a = 0; a < array_length(agAll); a++) if (agAll[a].team == "ally") array_push(allies, agAll[a]);
	ST.agents = allies;   // sus habilidades no dañan a su propio virus
	mobSpecialAI(m, (t != undefined && arr_includes(allies, t)) ? t : undefined, dt);
	if (t != undefined) {
		var ang = arctan2(t.y - c.y, t.x - c.x);
		if (m.charge != undefined && m.dashCd <= 0 && best > 80 && best < 300) {
			m.dashCd = sget(m.charge, "cd", 2.4); m.dash = sget(m.charge, "dur", 0.5);
			var csp = sget(m.charge, "speed", 520); m.dx = cos(ang) * csp; m.dy = sin(ang) * csp;
		} else if (m.fire <= 0 && !(m.specialState != 0) && best > c.radius + 30) { m.fire = max(1.2, m.fireRate != 0 ? m.fireRate : 1.6); mobFire(m, ang); c.angle = ang; }
	}
	ST.agents = agAll;
	for (var b = before; b < array_length(ST.bullets); b++) { ST.bullets[b].team = "enemy"; ST.bullets[b].siege = false; ST.bullets[b].war = false; }
}
/// Plantilla de mob (sin añadirla a la partida) para reutilizar su IA especial y sus disparos.
function spawn_mob_template(typeKey) {
	var m = spawnMob(typeKey, 0, 0);
	array_pop(ST.mobs);
	return m;
}
function damageContaminado(c, amount, attacker) {
	if (c.dead) return;
	if (attacker != undefined) { c.foe = attacker; c.foeT = 4; if (sget(attacker, "isPlayer", false)) rival_golpe("contam", c); }
	c.hp -= amount;
	pul_golpe(c, "#b6e34a");
	if (c.hp <= 0) {
		c.hp = 0; c.dead = true; c.anim = "death"; c.t = 0;
		spawnShockwave(c.x, c.y, c.radius * 2.4, "#ff5ad0");
		addFloatingText(c.x, c.y - c.radius - 30, "¡CONTAMINADO ELIMINADO!", "#ff9ae0");
		return;
	}
	if (c.anim != "attack") cont_play(c, "hurt", 3 / 12);
}

// ---------- dibujo ----------
global.CONT_EYES = { wild_euglena: [[0.62, -0.14]], wild_bacteria: [[0.52, -0.34], [0.52, 0.34]], wild_protozoa: [[0.52, -0.34], [0.52, 0.34]],
	wild_macrophage: [[0.52, -0.34], [0.52, 0.34]], wild_caldera: [[0.55, -0.38], [0.55, 0.38]], inv: [[0.84, -0.34], [0.84, 0.34]], other: [[0.52, -0.24], [0.52, 0.24]] };
/// Dibuja la criatura contaminada centrada en (0,0) mirando a +x. data = { c, ref, name, i, n, q, side, boss }
function cont_art(tt, D) {
	var ref = D.ref, r = D.r, n = D.n, i = D.i, name = D.name;
	var k = i / n, ph = k * TAU, t = ph / 9 * (name == "move" ? 2 : 1);
	var lunge = name == "attack" ? sin(pi * i / max(1, n - 1)) : 0;
	var shk = [-0.12, 0.1, -0.05];
	var shake = name == "hurt" ? shk[min(2, i)] : 0, sq = sin(ph) * (name == "move" ? 0.06 : 0.03);
	var inv = ref.art == "inv", col = ref.color, side = D.side;
	var body = inv ? "#a39079" : mixHex(col, "#3a1448", 0.36);   // hueso (invasor) o el color libre virado a púrpura
	cv_save();
	cv_translate((lunge * 0.3 + shake) * r, 0);
	cv_scale(1 + sq + lunge * 0.1, 1 - sq);
	if (inv) invaderBody({ kind: ref.kind, size: r, color: body, angle: 0, anim: { bobPhase: ph, hitFlash: 0 } }, t, false);
	else drawWildBeast(ref.art, r, body, false, t);
	// tejido infectado en la grupa (mancha ondulada)
	cv_fill_style("rgba(94,23,84,0.78)");
	cv_begin();
	for (var s = 0; s <= 20; s++) {
		var th = s / 20 * TAU, rr = (0.6 + 0.11 * sin(th * 5 + D.q)) * r * 0.62;
		var px = -0.62 * r + cos(th) * rr, py = side * 0.32 * r + sin(th) * rr;
		if (s == 0) cv_move(px, py); else cv_line(px, py);
	}
	cv_fill();
	// venas hacia la cabeza
	cv_stroke_style("#e8579f"); cv_line_width(max(2, r * 0.06));
	cv_begin(); cv_move(-0.55 * r, side * 0.3 * r); cv_line(-0.25 * r, side * 0.16 * r); cv_line(0, side * 0.3 * r); cv_line(0.22 * r, side * 0.2 * r); cv_stroke();
	cv_begin(); cv_move(-0.55 * r, side * 0.3 * r); cv_line(-0.4 * r, -side * 0.05 * r); cv_line(-0.12 * r, -side * 0.16 * r); cv_stroke();
	// cristales víricos que brotan del borde
	var shards = [[2.45, 0.9, 0.24], [2.95, 0.6, 0.2], [1.85, 0.55, 0.19], [-2.65, 0.42, 0.16]];
	if (D.boss) { array_push(shards, [1.3, 0.4, 0.17]); array_push(shards, [-2.1, 0.55, 0.18]); }
	for (var h = 0; h < array_length(shards); h++) {
		var an = shards[h][0] * side, ux = cos(an), uy = sin(an), w = shards[h][2];
		var L = shards[h][1] * (1 + 0.07 * sin(ph + shards[h][0] * 3)), b = 0.72;
		var bx = ux * b * r, by = uy * b * r, tx = ux * (b + 0.28 + L) * r, ty = uy * (b + 0.28 + L) * r;
		var mx = ux * (b + L * 0.3) * r, my = uy * (b + L * 0.3) * r;
		cv_fill_style("#9c2a72"); cv_begin(); cv_move(bx, by); cv_line(mx - uy * w * r, my + ux * w * r); cv_line(tx, ty); cv_close(); cv_fill();
		cv_fill_style("#e8579f"); cv_begin(); cv_move(bx, by); cv_line(mx + uy * w * r, my - ux * w * r); cv_line(tx, ty); cv_close(); cv_fill();
	}
	// ojos encendidos, rasgados, con cuenca
	var es = global.CONT_EYES[$ inv ? "inv" : ref.art] ?? global.CONT_EYES.other, er = max(3, r * 0.13);
	for (var e = 0; e < array_length(es); e++) {
		var ex = es[e][0] * r, ey = es[e][1] * r;
		cv_fill_style("#190818"); cv_begin(); cv_ellipse(ex, ey, er * 1.25, er * 1.05, 0, 0, TAU); cv_fill();
		cv_fill_style("#ff4466"); cv_begin(); cv_ellipse(ex, ey, er, er * 0.83, 0, 0, TAU); cv_fill();
		cv_fill_style("#ffd7de"); cv_fill_rect(ex - er * 0.6, ey - er * 0.55, er * 0.4, er * 0.4);
	}
	// esporas en órbita
	cv_fill_style("#e8579f");
	for (var j = 0; j < 3; j++) { var sa = ph * ((j mod 2) ? 1 : -1) / 3 + j * 2.1 + D.q; cv_fill_rect(cos(sa) * 1.7 * r - 3, sin(sa) * 1.45 * r - 3, 6, 6); }
	cv_restore();
}
function drawContaminados() {
	if (sget(ST, "contamKey", undefined) != ST.enemyMother || !is_array(ST.contaminados)) return;
	for (var i = 0, _q7 = ST.contaminados; i < array_length(_q7); i++) { var c = _q7[i];
		if (!c.gone && isPointVisibleToAlly(c.x, c.y) && inViewPad(c.x, c.y, c.radius * 4)) draw_contaminado(c); }
}
function draw_contaminado(c) {
	var C = global.CONT_CFG, sp = global.cont_species[$ c.type];
	if (sp == undefined) return;
	cv_save(); cv_translate(0, -liftAt(c.x, c.y));
	cv_fill_style("rgba(0,0,0,.28)"); cv_begin(); cv_ellipse(c.x, c.y + c.radius * 1.05, c.radius * 1.3, c.radius * 0.4, 0, 0, TAU); cv_fill();
	if (!c.dead) cv_translate(0, -hopOf(c).z);
	var A = global.CONT_ANIM[$ c.anim], f = floor(c.t * A.fps);
	f = (c.anim == "idle" || c.anim == "move") ? f mod A.frames : min(f, A.frames - 1);
	var q = array_get_index(global.CONT_IDS, c.type);
	var D = { ref: sp.ref, r: c.radius, name: c.anim, i: f, n: A.frames, q: q, side: (q mod 2) ? 1 : -1, boss: arr_includes(C.bosses, c.type) };
	cv_save(); cv_translate(c.x, c.y);
	if (c.dead) cv_alpha(max(0, 1 - f / (A.frames - 1) * 0.92));   // se deshace
	if (c.anim == "hurt" && f == 0) gpu_set_fog(true, c_white, 0, 0);
	stampPixel("cont_" + c.type + "_" + c.anim + string(f), c.radius, c.angle, 0, cont_art, D);
	if (c.anim == "hurt" && f == 0) gpu_set_fog(false, c_white, 0, 0);
	cv_restore();
	if (!c.dead) {
		var w = clamp(c.radius * 2, 44, 160), yy = c.y - c.radius * 1.4 - 12;
		cv_fill_style("rgba(10,4,16,.75)"); cv_fill_rect(c.x - w / 2 - 2, yy - 2, w + 4, 9);
		cv_fill_style("#e8359f"); cv_fill_rect(c.x - w / 2, yy, w * c.hp / c.maxHp, 5);
		var rns = { hunter: "CAZADOR", harvester: "RECOLECTOR", scout: "EXPLORADOR", engineer: "INGENIERO" }, rn = rns[$ c.role];
		px_text((rn != undefined ? rn + " · " : "") + "Contaminado", c.x, yy - 7, "#ffc2ee", 8, 0);
	}
	cv_restore();
}
