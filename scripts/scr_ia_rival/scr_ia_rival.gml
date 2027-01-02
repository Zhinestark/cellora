/// scr_ia_rival — 1.5.36-1.9.x: IA por roles de los bots (balizas y nodos planificados, escolta y apoyo del
/// Cazador rival, defensa del Ingeniero rival) y las marchas de los virus contra tu Célula Madre.

function rivalMother(a) { return a.team == "ally" ? ST.allyMother : ST.enemyMother; }
function rivalFoeBase(a) { return a.team == "ally" ? global.ENEMY_BASE : global.ALLY_BASE; }
/// El jugador solo ve lo que su visión alcanza
function rivalSay(a, text, color = "#ff9aa5") { if (a.team != "ally" && isPointVisibleToAlly(a.x, a.y)) addFloatingText(a.x, a.y - a.radius - 34, text, color); }
function inMap(p) { var W = global.WORLD_SIZE; return p.x > 300 && p.y > 300 && p.x < W - 300 && p.y < W - 300; }
function rivalScoutGoal(a) {
	var W = global.WORLD_SIZE, best = undefined, bestScore = -1;
	for (var i = 0; i < 10; i++) {
		var p = { x: clamp(W / 2 + (random(1) - 0.5) * W * 0.85, 260, W - 260), y: clamp(W / 2 + (random(1) - 0.5) * W * 0.85, 260, W - 260) };
		if (dist(a.x, a.y, p.x, p.y) > 2600) continue;
		var gap = 1000000000;
		for (var b = 0, _q1 = ST.beacons; b < array_length(_q1); b++) if (_q1[b].team == a.team) gap = min(gap, dist(_q1[b].x, _q1[b].y, p.x, p.y));
		var sc = min(gap, 1200) - dist(a.x, a.y, p.x, p.y) * 0.25;
		if (sc > bestScore) { bestScore = sc; best = p; }
	}
	return best;
}
function rivalEngineerWantsBuild(owner) {
	if (owner == undefined || owner.role != "engineer") return undefined;
	var w = getEngineerWarehouse(owner);
	if (w == undefined) return undefined;
	var R = global.RIVAL_ROLE_AI, mom = rivalMother(owner);
	if (mom.stage < 2) return undefined;
	var cm = sget(global.ROLES.engineer, "organCostMult", 1);
	var cost = round(R.buildCost.turret * cm), costH = round(R.buildCost.heal * cm);
	var nT = count_organs(owner.team, "turret"), nH = count_organs(owner.team, "heal");
	if (nT < R.turretMax && w.storedBiomass >= cost) return { type: "turret", cost: cost, w: w };
	if (nH < R.healMax && nT >= 1 && w.storedBiomass >= costH) return { type: "heal", cost: costH, w: w };
	return undefined;
}
function defenseAngles(type) { return type == "heal" ? [pi, pi - 0.7, pi + 0.7, 2, -2] : [0.5, -0.5, 1.2, -1.2, 0, 1.9, -1.9]; }
function rivalEngineerBuildDefense(owner) {
	var want = rivalEngineerWantsBuild(owner);
	if (want == undefined) return false;
	var mom = rivalMother(owner), fb = rivalFoeBase(owner), W = global.WORLD_SIZE;
	var base = arctan2(fb.y - mom.y, fb.x - mom.x), offs = defenseAngles(want.type);
	for (var i = 0; i < array_length(offs); i++) {
		var ang = base + offs[i], rr = mom.radius + 135;
		var xx = clamp(mom.x + cos(ang) * rr, 100, W - 100), yy = clamp(mom.y + sin(ang) * rr, 100, W - 100), taken = cerca_colonia(owner.team, xx, yy);
		for (var o = 0, _q2 = ST.organs; o < array_length(_q2); o++) if (_q2[o].hp > 0 && dist(_q2[o].x, _q2[o].y, xx, yy) < 82) { taken = true; break; }
		if (taken) continue;
		want.w.storedBiomass -= want.cost;
		createStructure(want.type, owner.team, xx, yy, owner);
		spawnShockwave(xx, yy, 55, "#b092f7");
		rivalSay(owner, want.type == "turret" ? "RIVAL: TORRE" : "RIVAL: CURACIÓN", "#b092f7");
		return true;
	}
	return false;
}
/// Cazador rival: acude en apoyo de un compañero herido, responde a la alerta de baliza o escolta a un recolector.
function rivalSupportGoal(a) {
	var R = global.RIVAL_ROLE_AI;
	if (a.role != "hunter") return undefined;
	var mates = [], foes = [];
	for (var i = 0, _q3 = ST.agents; i < array_length(_q3); i++) { var t = _q3[i];
		if (t.respawnTimer > 0 || t.hp <= 0) continue;
		if (t.team == a.team && t != a) array_push(mates, t); else if (t.team != a.team) array_push(foes, t); }
	for (var m = 0; m < array_length(mates); m++) { var tm = mates[m];
		if (tm.hp >= tm.maxHp * R.rallyHurt || dist(a.x, a.y, tm.x, tm.y) > R.rallyRange) continue;
		for (var f = 0; f < array_length(foes); f++) if (dist(foes[f].x, foes[f].y, tm.x, tm.y) < R.rallyFoeRange) return { x: foes[f].x, y: foes[f].y, why: "ACUDE EN APOYO" }; }
	for (var b = 0, _q4 = ST.beacons; b < array_length(_q4); b++) { var bc = _q4[b];
		if (bc.team != a.team || bc.hp <= 0 || dist(a.x, a.y, bc.x, bc.y) > R.rallyRange) continue;
		for (var f2 = 0; f2 < array_length(foes); f2++) if (dist(foes[f2].x, foes[f2].y, bc.x, bc.y) <= bc.radius) return { x: foes[f2].x, y: foes[f2].y, why: "ALERTA DE BALIZA" }; }
	var mom = rivalMother(a), fb = rivalFoeBase(a), ward = undefined, wardScore = -1;
	for (var k = 0; k < array_length(mates); k++) { var tw = mates[k];
		if (tw.role != "harvester" && tw.role != "engineer") continue;
		if (dist(tw.x, tw.y, mom.x, mom.y) < R.escortFar) continue;
		var sc = (tw.role == "harvester" ? 2 : 1) * 1000 + getCargoRatio(tw) * 500 - dist(a.x, a.y, tw.x, tw.y) * 0.2;
		if (sc > wardScore) { wardScore = sc; ward = tw; } }
	if (ward != undefined) {
		var dx = fb.x - ward.x, dy = fb.y - ward.y, d = point_distance(0, 0, dx, dy);
		if (d == 0) d = 1;
		return { x: ward.x + dx / d * R.escortSide, y: ward.y + dy / d * R.escortSide, why: "ESCOLTA" };
	}
	return undefined;
}
function lanePoint(mom, foe, t, side) {   // t: avance hacia la Madre rival; side: desvío lateral (fracción del trayecto)
	var dx = foe.x - mom.x, dy = foe.y - mom.y;
	return { x: mom.x + dx * t - dy * side, y: mom.y + dy * t + dx * side, t: t, side: side, sector: false, hasta: 0 };
}
function beaconPlanValid(a, p) {
	var r = global.ROLE_TUNING.scout.beaconRadius * (1 + 0.12 * runLv(a, "sc_beacon"));
	for (var i = 0, _q5 = ST.beacons; i < array_length(_q5); i++) { var b = _q5[i]; if (sget(b, "team", "ally") == a.team && dist(b.x, b.y, p.x, p.y) < r * global.BOT_PLAN.beaconGap) return false; }
	return beaconSpot(p.x, p.y, r).error == "";
}
function nodePlanValid(a, p) {
	for (var i = 0, _q6 = ST.collectors; i < array_length(_q6); i++) { var c = _q6[i]; if (c.team == a.team && dist(c.x, c.y, p.x, p.y) < global.BOT_PLAN.nodeGap) return false; }
	return !onBeaconEye(p.x, p.y, 40) && !overlapsStructure("heal", p.x, p.y);
}
/// La obra se corre al hueco libre más cercano al colocarla: el plan usa ya ese punto, o el bot repetiría sin fin un sitio que no vale
function plan_libre(p) { var f = solids_free(p.x, p.y, 16); p.x = f.x; p.y = f.y; return p; }
function planBeacon(a) {
	var mom = rivalMother(a), foe = a.team == "ally" ? ST.enemyMother : ST.allyMother;
	var L = max(1, dist(mom.x, mom.y, foe.x, foe.y)), best = undefined, top = -1000000000;
	var ts = [0.22, 0.36, 0.5, 0.64, 0.76], ss = [0, 0.17, -0.17, 0.34, -0.34];
	for (var i = 0; i < 5; i++) for (var j = 0; j < 5; j++) {
		var p = plan_libre(lanePoint(mom, foe, ts[i], ss[j]));
		if (!inMap(p) || dist(p.x, p.y, mom.x, mom.y) < 700 || dist(p.x, p.y, foe.x, foe.y) < 900) continue;
		// primero el centro de la ruta (por donde pasa el enemigo), luego los flancos
		var sc = 2 - abs(ss[j]) * 3 - abs(ts[i] - 0.45) * 2 - dist(a.x, a.y, p.x, p.y) / L * 1.5;
		if (sc > top && beaconPlanValid(a, p)) { top = sc; best = p; }
	}
	return best;
}
function planNode(a) {
	var mom = rivalMother(a), foe = a.team == "ally" ? ST.enemyMother : ST.allyMother, spots = [];
	var offs = [[0, 0], [0.55, 0], [-0.55, 0], [0, 0.55], [0, -0.55]];
	for (var s = 0; s < array_length(global.MAP_SECTORS); s++) { var sc = global.MAP_SECTORS[s];
		for (var o = 0; o < 5; o++) array_push(spots, { x: sc.x + offs[o][0] * sc.r, y: sc.y + offs[o][1] * sc.r, sector: true, hasta: 0 }); }
	var ts = [0.18, 0.3, 0.42], ss = [0, 0.2, -0.2];
	for (var i = 0; i < 3; i++) for (var j = 0; j < 3; j++) array_push(spots, lanePoint(mom, foe, ts[i], ss[j]));
	var best = undefined, top = -1000000000, NM = [];
	for (var m0 = 0, _qm = ST.mobs; m0 < array_length(_qm); m0++) if (_qm[m0].behavior == "neutral") array_push(NM, _qm[m0]);
	for (var k = 0; k < array_length(spots); k++) { var p = plan_libre(spots[k]);
		var own = dist(p.x, p.y, mom.x, mom.y), otherD = dist(p.x, p.y, foe.x, foe.y);
		if (!inMap(p) || own < global.RIVAL_ROLE_AI.nodeMinFromMother || own > otherD * 1.15 || !nodePlanValid(a, p)) continue;
		var sc = (p.sector ? 2 : 0) - dist(a.x, a.y, p.x, p.y) / 900 - own / 2500;
		for (var b = 0, _q7 = ST.biomassOrbs; b < array_length(_q7); b++) if (dist(_q7[b].x, _q7[b].y, p.x, p.y) < 260) sc += 0.25;
		for (var m = 0, _q8 = NM; m < array_length(_q8); m++) if (abs(_q8[m].x - p.x) < 400 && dist(_q8[m].x, _q8[m].y, p.x, p.y) < 400) sc += 0.3;
		for (var g = 0, _q9 = ST.agents; g < array_length(_q9); g++) { var og = _q9[g]; if (og.team != a.team && !(og.respawnTimer > 0) && dist(og.x, og.y, p.x, p.y) < 700) sc -= 3; }
		if (sc > top) { top = sc; best = p; }
	}
	return best;
}
function botToolPlan(a) {
	var scout = a.role == "scout";
	if (!scout && a.role != "harvester") return undefined;
	if (scout) {
		var nb = 0;
		for (var i = 0, _q10 = ST.beacons; i < array_length(_q10); i++) if (_q10[i].ownerId == a.id) nb++;
		if (nb >= (a.team == "ally" ? global.BOT_PLAN.allyBeacons : global.RIVAL_ROLE_AI.beaconMax)) { a.plan = undefined; return undefined; }
	} else {
		var H = global.ROLE_TUNING.harvester, cap = a.team == "ally" ? H.nodeTeamMax : global.RIVAL_ROLE_AI.nodeTeamMax, mine = 0, team = 0;
		for (var j = 0, _q11 = ST.collectors; j < array_length(_q11); j++) { if (_q11[j].ownerId == a.id) mine++; if (_q11[j].team == a.team) team++; }
		if (a.cargo < H.nodeCost + 15 || mine >= H.nodeMax || team >= cap) { a.plan = undefined; return undefined; }
	}
	if (a.toolCd > 2) return undefined;
	if (a.plan == undefined || ST.timeElapsed > a.plan.hasta || !(scout ? beaconPlanValid(a, a.plan) : nodePlanValid(a, a.plan))) {
		if (ST.timeElapsed < a._planT) { a.plan = undefined; return undefined; }   // sin sitio bueno, no se vuelve a buscar enseguida
		var p = scout ? planBeacon(a) : planNode(a);
		if (p == undefined) a._planT = ST.timeElapsed + 2;
		if (p != undefined) p.hasta = ST.timeElapsed + 25;
		a.plan = p;
	}
	return a.plan;
}
function botUseTool(a) {
	if (a.toolCd > 0) return;
	var p = a.plan;
	if (p == undefined || dist(a.x, a.y, p.x, p.y) > global.BOT_PLAN.reach) return;
	var ok = a.role == "scout" ? (beaconPlanValid(a, p) && placeBeacon(a, p.x, p.y)) : (nodePlanValid(a, p) && placeCollector(a, p.x, p.y));
	a.plan = undefined;
	if (!ok) a.toolCd = 3;
	else if (a.team != "ally") rivalSay(a, a.role == "scout" ? "RIVAL: BALIZA" : "RIVAL: NODO", "#ff9aa5");
}
/// Marchas de los virus contra tu Célula Madre: esperan, avanzan, presionan un tiempo y se retiran.
function updateRivalRaid(dt) {
	if (ST.timeElapsed <= 0) return;
	var RR = global.RIVAL_RAID, ai = currentDifficulty().aiInterval;
	var r = ST.rivalRaid;
	if (r == undefined || r.mother != ST.enemyMother) { r = { mother: ST.enemyMother, wait: RR.first + RR.firstAi * ai, on: false, n: 0, t: 0, hit: 0 }; ST.rivalRaid = r; }
	if (!r.on) {
		r.wait -= dt;
		if (r.wait <= 0) { r.on = true; r.t = 0; r.hit = 0; r.n++; pushToast("⚠ ¡LOS VIRUS MARCHAN CONTRA TU CÉLULA MADRE!"); }
		return;
	}
	r.t += dt;
	var m = ST.allyMother;
	for (var i = 0, _q12 = ST.agents; i < array_length(_q12); i++) { var a = _q12[i];
		if (a.team == "enemy" && a.respawnTimer <= 0 && dist(a.x, a.y, m.x, m.y) < m.radius + 340) { r.hit += dt; break; } }
	if (r.hit >= RR.push || r.t >= RR.max + r.hit) { r.on = false; r.wait = RR.rest + RR.restAi * ai; }
}
function isRaiding(a) {
	var r = ST.rivalRaid;
	return r != undefined && r.on && a.team == "enemy" && a.role != "engineer" && (a.role != "harvester" || r.n > 1) && a.hp > a.maxHp * global.RIVAL_RAID.retreatHp;
}
