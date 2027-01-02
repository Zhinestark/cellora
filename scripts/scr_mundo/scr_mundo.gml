/// scr_mundo — Simulación de la partida: agentes, colisiones, Madres y estructuras, IA rival,
/// escuadrón, mobs y minions, orbes/balas/efectos, herramientas de rol y fin de partida.

function agent_by_id(aid) {
	var ag = ST.agents;
	for (var i = 0; i < array_length(ag); i++) if (ag[i].id == aid) return ag[i];
	return undefined;
}
function mother_of(team) { return team == "ally" ? ST.allyMother : ST.enemyMother; }
function count_organs(team, type) {
	var n = 0, o = ST.organs;
	for (var i = 0; i < array_length(o); i++) if (o[i].team == team && o[i].type == type && o[i].hp > 0) n++;
	return n;
}

// ---------- habilidades ----------
function activateRacialSkill(agent) {
	if (agent != undefined && agent.isPlayer && global.tut.active) global.tut.ev.skill++;
	if (agent == undefined || agent.respawnTimer > 0 || agent.skillCooldown > 0) return;
	var r = global.RACES[$ agent.race] ?? global.RACES.amoeba;
	if (agent.isPlayer && agent.raceLvl < 2) {
		if (current_time - agent._lvToast > 2500) { agent._lvToast = current_time; pushToast(r.skillName + " se aprende en el nivel 2. Sube tu personaje con ADN en PERSONAJE."); }
		return;
	}
	var up5 = agent.raceLvl >= 5;   // nivel 5: habilidad racial mejorada
	var kit = kitOf(agent.race);
	var dur = r.duration * ((up5 && kit != "virus") ? 1.3 : 1);
	agent.skillCooldown = agent.skillMaxCd;
	agent.skillActive = dur;
	switch (kit) {
		case "amoeba": spawnShockwave(agent.x, agent.y, 75, "#ff8fa9"); addFloatingText(agent.x, agent.y - 30, "¡MITOSIS!", "#ff8fa9"); break;
		case "virus":
			spawnShockwave(agent.x, agent.y, 130, "#4ddb8f");
			var nB = up5 ? 12 : 8;
			for (var i = 0; i < nB; i++) fireBullet(agent, agent.angle + (i * pi * 2) / nB, agent.bulletDmg * 0.9);
			addFloatingText(agent.x, agent.y - 30, "¡BROTE VIRAL!", "#4ddb8f"); break;
		case "fungus":
			array_push(ST.sporeClouds, { x: agent.x, y: agent.y, radius: up5 ? 175 : 135, team: agent.team, life: dur });
			addFloatingText(agent.x, agent.y - 30, "¡ESPORAS!", "#b092f7"); break;
		case "parasite":
			spawnShockwave(agent.x, agent.y, 85, "#f3c349");
			var foeMother = agent.team == "ally" ? ST.enemyMother : ST.allyMother;
			if (dist(agent.x, agent.y, foeMother.x, foeMother.y) < foeMother.radius + 130) {
				var stolen = up5 ? min(70, floor(foeMother.biomass * 0.2) + 25) : min(45, floor(foeMother.biomass * 0.15) + 15);
				foeMother.biomass = max(0, foeMother.biomass - stolen);
				agent.cargo = min(agent.maxCargo, agent.cargo + stolen);
				addFloatingText(agent.x, agent.y - 34, "-" + string(stolen) + " ROBADO", "#f3c349");
			} else addFloatingText(agent.x, agent.y - 30, "¡PROPULSIÓN!", "#f3c349");
			break;
		case "leukocyte":
			spawnShockwave(agent.x, agent.y, 120, "#8cd9f8");
			for (var k = 0, _q1 = ST.agents; k < array_length(_q1); k++) { var o = _q1[k];
				if (o.team != agent.team && o.respawnTimer <= 0 && dist(agent.x, agent.y, o.x, o.y) < (up5 ? 190 : 150)) {
					var ang = arctan2(o.y - agent.y, o.x - agent.x), pw = up5 ? 520 : 380; o.vx += cos(ang) * pw; o.vy += sin(ang) * pw; } }
			addFloatingText(agent.x, agent.y - 30, "¡ESCUDO!", "#8cd9f8"); break;
		case "anti": case "neutro": case "nk":
			var rid = agent.race, rad = rid == "anti" ? (up5 ? 340 : 260) : (rid == "neutro" ? (up5 ? 220 : 170) : (up5 ? 160 : 120));
			if (rid == "nk") { agent.vx += cos(agent.angle) * 620; agent.vy += sin(agent.angle) * 620; }
			var foes = [];
			for (var a1 = 0, _q2 = ST.agents; a1 < array_length(_q2); a1++) { var oa = _q2[a1]; if (oa.team != agent.team && oa.respawnTimer <= 0) array_push(foes, oa); }
			for (var m1 = 0, _q3 = ST.mobs; m1 < array_length(_q3); m1++) if (_q3[m1].hp > 0) array_push(foes, _q3[m1]);
			var cf = contamFoes(agent.team); for (var c1 = 0; c1 < array_length(cf); c1++) array_push(foes, cf[c1]);
			for (var q = 0; q < array_length(foes); q++) { var oo = foes[q];
				if (dist(agent.x, agent.y, oo.x, oo.y) > rad) continue;
				if (rid == "anti") { oo.markedUntil = current_time + (up5 ? 8000 : 6000); continue; }
				if (rid == "neutro") oo.slowUntil = current_time + (up5 ? 4500 : 3000);
				var mult = rid == "neutro" ? 1.2 : (oo.hp < sget(oo, "maxHp", oo.hp) * 0.4 ? (up5 ? 4 : 3) : 1.5);
				if (arr_includes(ST.agents, oo)) damageAgent(oo, agent.bulletDmg * mult, agent); else damageMob(oo, agent.bulletDmg * mult, agent);
			}
			spawnShockwave(agent.x, agent.y, rad, "#f3c349");
			addFloatingText(agent.x, agent.y - 30, "¡" + r.skillName + "!", "#f3c349"); break;
		case "tcell":
			fireBullet(agent, agent.angle, agent.bulletDmg * (up5 ? 4.5 : 3.5));
			addFloatingText(agent.x, agent.y - 30, "¡CITOTOXINA!", "#ff576d"); break;
		case "bcell":
			agent.abTick = 0;
			addFloatingText(agent.x, agent.y - 30, "¡ANTICUERPOS!", "#4fc1ee"); break;
		case "plaq":
			for (var p1 = 0, _q4 = ST.agents; p1 < array_length(_q4); p1++) { var al = _q4[p1];
				if (al.team == agent.team && al.respawnTimer <= 0 && dist(agent.x, agent.y, al.x, al.y) < (up5 ? 220 : 160)) al.hp = min(al.maxHp, al.hp + al.maxHp * (up5 ? 0.4 : 0.3)); }
			spawnShockwave(agent.x, agent.y, up5 ? 220 : 160, "#ff8fa9");
			addFloatingText(agent.x, agent.y - 30, "¡COÁGULO!", "#ff8fa9"); break;
	}
	if (agent.isPlayer) sfx_play("skill");
}
function triggerDash(agent) {
	if (agent != undefined && agent.isPlayer && global.tut.active) global.tut.ev.dash++;
	if (agent == undefined || agent.respawnTimer > 0 || agent.dashCooldown > 0 || agent.fly != undefined) return;
	agent.dashCooldown = max(1.4, 3.2 - 0.45 * runLv(agent, "sc_dash"));
	agent.dashTimer = 0.24;
	var imp = 470 * (1 + 0.12 * runLv(agent, "sc_dash")) / sqrt(agent.mass);
	agent.vx += cos(agent.angle) * imp; agent.vy += sin(agent.angle) * imp;
	spawnShockwave(agent.x, agent.y, 55, "#4fc1ee");
	if (agent.isPlayer) sfx_play("dash");
}

// ---------- construcción (Ingeniero) ----------
function selectOrganToPlace(type) {
	var p = runPlayer();
	if (p == undefined) return;
	if (p.role != "engineer") { pushToast("Solo el INGENIERO construye. Tu rol hace otro trabajo."); return; }
	if (ST.allyMother == undefined || ST.allyMother.stage < 2) { pushToast("Requiere Célula Madre en Etapa 2+."); return; }
	ST.placingOrganType = (ST.placingOrganType == type) ? undefined : type;
	if (ST.placingOrganType != undefined) {
		var sp = global.SPECIAL_BUILDS[$ type];
		pushToast(sp != undefined ? "Haz clic en tu territorio (a " + string(global.ROLE_TUNING.engineer.buildRange) + " de ti) para construir " + sp.name + "." : "Haz clic cerca de tu base para cultivar el órgano.");
		sfx_play("mech");
	}
}
function getColonies(team) {
	var out = [], o = ST.organs;
	for (var i = 0; i < array_length(o); i++) if (o[i].team == team && o[i].type == "colony" && o[i].hp > 0) array_push(out, o[i]);
	return out;
}
function getEngineerWarehouse(owner) {
	if (owner == undefined) return undefined;
	var o = ST.organs;
	for (var i = 0; i < array_length(o); i++) if (o[i].team == owner.team && o[i].type == "warehouse" && o[i].ownerId == owner.id && o[i].hp > 0) return o[i];
	return undefined;
}
function getEngineerStoredBiomass(owner) { var w = getEngineerWarehouse(owner); return w != undefined ? max(0, w.storedBiomass) : 0; }
function checkBuildSpot(player, type, wx, wy) {
	if (onBeaconEye(wx, wy, 44)) return "Ahí hay un ojo del centinela.";
	if (overlapsStructure(type, wx, wy)) return "Ya hay una obra ahí: déjale espacio.";
	var zone = org_place_error(type, wx, wy);
	if (zone != undefined) return zone;
	var m = ST.allyMother, E = global.ROLE_TUNING.engineer, sp = global.SPECIAL_BUILDS[$ type];
	var cols = getColonies("ally");
	if (sp == undefined) {
		var capBase = undefined;
		if (type == "turret") capBase = E.turretTeamMax; else if (type == "heal") capBase = E.healTeamMax;
		if (capBase != undefined) {
			var capN = capBase + floor(runLv(player, "en_shop") / 2);
			if (count_organs("ally", type) >= capN) return "Límite del equipo (" + string(capN) + ").";
		}
		var nearMother = dist(wx, wy, m.x, m.y) <= m.radius + 260, nearColony = false;
		for (var i = 0; i < array_length(cols); i++) if (dist(wx, wy, cols[i].x, cols[i].y) <= 300) nearColony = true;
		if (!nearMother && !nearColony) return "Demasiado lejos de la Célula Madre aliada.";
		return undefined;
	}
	if (dist(wx, wy, player.x, player.y) > E.buildRange) return "Fuera de tu alcance de construcción.";
	if (wx < 80 || wy < 80 || wx > global.WORLD_SIZE - 80 || wy > global.WORLD_SIZE - 80) return "Demasiado cerca del borde del mundo.";
	var mine = [];
	for (var k = 0, _q5 = ST.organs; k < array_length(_q5); k++) { var o = _q5[k]; if (o.team == "ally" && o.type == type && o.hp > 0) array_push(mine, o); }
	if (type == "warehouse") {
		for (var w = 0; w < array_length(mine); w++) if (mine[w].ownerId == player.id) return "Ya tienes un Almacén activo.";
		return undefined;
	}
	// Colonia
	if (dist(wx, wy, ST.enemyMother.x, ST.enemyMother.y) < 600) return "Demasiado cerca de la Madre enemiga.";
	if (array_length(mine) >= E.colonyTeamMax) return "Límite de Colonias del equipo (" + string(E.colonyTeamMax) + ").";
	for (var c = 0; c < array_length(mine); c++) if (mine[c].ownerId == player.id) return "Ya tienes una Colonia activa.";
	for (var c2 = 0; c2 < array_length(mine); c2++) if (dist(wx, wy, mine[c2].x, mine[c2].y) < E.colonySpacing) return "Demasiado cerca de otra Colonia.";
	return undefined;
}
function createStructure(type, team, xx, yy, builder) {
	var fr = solids_free(xx, yy, global.STRUCT_RADIUS[$ type] ?? 18); xx = fr.x; yy = fr.y;
	for (var e = 0; e < 6 && onBeaconEye(xx, yy, 44); e++) xx += 48;   // bots: corre la obra fuera del ojo
	var sp = global.SPECIAL_BUILDS[$ type];
	var engineer = builder != undefined && builder.role == "engineer";
	var hp = round((sp != undefined ? sp.hp : (engineer ? 360 : 260)) * (1 + global.ROLE_TUNING.engineer.hullPerLv * runLv(builder, "en_hull")));
	var org = { x: xx, y: yy, type: type, team: team, hp: hp, maxHp: hp, boosted: engineer && sp == undefined, timer: 0.6,
		ownerId: builder != undefined ? builder.id : undefined, hitFlash: 0, life: undefined, maxLife: undefined, storedBiomass: 0, capacity: 0, depositPulse: 0 };
	if (sp != undefined && sp[$ "life"] != undefined) { org.life = sp.life; org.maxLife = sp.life; }
	if (type == "warehouse") { org.storedBiomass = 0; org.capacity = sp.capacity; org.depositPulse = 0; }
	array_push(ST.organs, org);
	if (builder != undefined && builder.isPlayer && team == "ally") trackProgressEvent("build", 1);
	return org;
}
function organ_cost(player, type) {
	var sp = global.SPECIAL_BUILDS[$ type];
	var costs = { turret: 60, heal: 70 };
	var baseCost = sp != undefined ? sp.cost : (costs[$ type] ?? 60);
	var rd = global.ROLES[$ player.role] ?? global.ROLES.hunter;
	return round(baseCost * rd.organCostMult * (1 - global.ROLE_TUNING.engineer.shopPerLv * runLv(player, "en_shop")));
}
function placeOrganAt(player) {
	var type = ST.placingOrganType;
	if (type == undefined) return;
	var special = global.SPECIAL_BUILDS[$ type];
	if (player.role != "engineer") { pushToast("Solo el Ingeniero puede construir."); ST.placingOrganType = undefined; return; }
	var cost = organ_cost(player, type);
	var pw = pointerWorld(), wx = pw.x, wy = pw.y;
	var err = checkBuildSpot(player, type, wx, wy);
	if (err != undefined) { pushToast(err); sfx_play("lose"); return; }
	var warehouse = getEngineerWarehouse(player);
	if (warehouse == undefined && type != "warehouse") { pushToast("Primero construye tu ALMACÉN. Después tus obras se pagarán con su biomasa exclusiva."); sfx_play("lose"); return; }
	var fund = warehouse != undefined ? warehouse.storedBiomass : ST.allyMother.biomass;
	if (fund < cost) {
		pushToast(warehouse != undefined ? "Biomasa insuficiente en tu Almacén (" + string(floor(fund)) + "/" + string(cost) + ")." : "Biomasa insuficiente en la Madre para iniciar tu Almacén/obra (requiere " + string(cost) + ").");
		sfx_play("lose"); return;
	}
	if (warehouse != undefined) warehouse.storedBiomass = max(0, warehouse.storedBiomass - cost); else ST.allyMother.biomass -= cost;
	createStructure(type, "ally", wx, wy, player);
	gainXp(player, cost * global.RUN_TUNING.xp.engineer.buildPerCost, "engineer");
	ST.placingOrganType = undefined;
	if (special == undefined) ST.stats.organsBuilt++;
	updateQuestProgress("q_organs", 1);
	spawnShockwave(wx, wy, special != undefined ? 90 : 60, special != undefined ? "#f3c349" : "#4ddb8f");
	addFloatingText(wx, wy - 20, special != undefined ? "¡" + special.name + " CONSTRUIDA!" : "¡ÓRGANO CULTIVADO!", special != undefined ? "#f3c349" : "#4ddb8f");
	sfx_play("built");
}

// ---------- herramientas de rol ----------
function clampToolTarget(a, tx, ty, range) {
	var d = dist(a.x, a.y, tx, ty);
	if (d > range && d > 0) { var k = range / d; tx = a.x + (tx - a.x) * k; ty = a.y + (ty - a.y) * k; }
	return { x: clamp(tx, 60, global.WORLD_SIZE - 60), y: clamp(ty, 60, global.WORLD_SIZE - 60) };
}
function placeBeacon(a, tx, ty) {
	var fr = solids_free(tx, ty, 16); tx = fr.x; ty = fr.y;
	var T = global.ROLE_TUNING.scout;
	if (a.role != "scout" || a.respawnTimer > 0) return false;
	if (a.toolCd > 0) { if (a.isPlayer) pushToast("Baliza en recarga (" + fmt1(a.toolCd) + "s)."); return false; }
	var p = clampToolTarget(a, tx, ty, T.beaconRange), B = ST.beacons;
	for (var i = 0; i < array_length(B); i++) if (B[i].team == a.team && dist(B[i].x, B[i].y, p.x, p.y) < T.beaconSpacing) { if (a.isPlayer) pushToast("Ya hay una baliza cubriendo esa zona."); return false; }
	var spot = beaconSpot(p.x, p.y, T.beaconRadius * (1 + 0.12 * runLv(a, "sc_beacon")));
	if (spot.error != "") { if (a.isPlayer) pushToast(spot.error); return false; }
	var mine = [];
	for (var j = 0; j < array_length(B); j++) if (B[j].ownerId == a.id) array_push(mine, B[j]);
	if (array_length(mine) >= T.beaconMax + runLv(a, "sc_net")) {
		var oldest = mine[0];
		for (var k = 0; k < array_length(mine); k++) if (mine[k].life < oldest.life) oldest = mine[k];
		array_delete(B, array_get_index(B, oldest), 1);
		if (a.isPlayer) pushToast("Límite de balizas: se retiró la más antigua.");
	}
	var kb = 1 + 0.12 * runLv(a, "sc_beacon");
	array_push(B, { x: p.x, y: p.y, team: a.team, ownerId: a.id, radius: T.beaconRadius * kb, life: T.beaconLife * kb, maxLife: T.beaconLife * kb,
		hp: T.beaconHp, maxHp: T.beaconHp, pulse: 0, pingCd: 0, alert: 0, hitFlash: 0 });
	a.toolCd = toolCdFor(a, T.beaconCd - 0.7 * runLv(a, "sc_net"));
	spawnShockwave(p.x, p.y, 70, "#4fc1ee");
	if (a.isPlayer) { trackProgressEvent("beacon", 1); addFloatingText(p.x, p.y - 26, "BALIZA VIGÍA", "#4fc1ee"); sfx_play("skill", "scout"); gainXp(a, global.RUN_TUNING.xp.scout.beacon, "scout"); }
	return true;
}
function placeCollector(a, tx, ty) {
	var fr = solids_free(tx, ty, 16); tx = fr.x; ty = fr.y;
	var T = global.ROLE_TUNING.harvester;
	if (a.role != "harvester" || a.respawnTimer > 0) return false;
	var nodeCost = max(10, T.nodeCost - 4 * runLv(a, "hv_swarm"));
	if (a.toolCd > 0) { if (a.isPlayer) pushToast("Nodo en recarga (" + fmt1(a.toolCd) + "s)."); return false; }
	if (a.cargo < nodeCost) { if (a.isPlayer) pushToast("Necesitas " + string(nodeCost) + " de carga para sembrar un nodo."); return false; }
	var p = clampToolTarget(a, tx, ty, T.nodeRange), C = ST.collectors, teamN = 0;
	for (var i = 0; i < array_length(C); i++) {
		if (C[i].team == a.team && dist(C[i].x, C[i].y, p.x, p.y) < T.nodeSpacing) { if (a.isPlayer) pushToast("Ya hay un nodo demasiado cerca."); return false; }
		if (C[i].team == a.team) teamN++;
	}
	if (teamN >= T.nodeTeamMax + runLv(a, "hv_swarm")) { if (a.isPlayer) pushToast("Límite de nodos del equipo (" + string(T.nodeTeamMax) + ")."); return false; }
	if (onBeaconEye(p.x, p.y, 40)) { if (a.isPlayer) pushToast("Ahí hay un ojo del centinela."); return false; }
	var mine = [];
	for (var j = 0; j < array_length(C); j++) if (C[j].ownerId == a.id) array_push(mine, C[j]);
	if (array_length(mine) >= T.nodeMax + runLv(a, "hv_swarm")) {
		var oldest = mine[0];
		for (var k = 0; k < array_length(mine); k++) if (mine[k].born < oldest.born) oldest = mine[k];
		array_delete(C, array_get_index(C, oldest), 1);
		if (a.isPlayer) pushToast("Límite de nodos: se retiró el más antiguo.");
	}
	a.cargo -= nodeCost;
	var hp = T.nodeHp * (1 + 0.2 * runLv(a, "hv_roots"));
	array_push(C, { x: p.x, y: p.y, team: a.team, ownerId: a.id, radius: T.nodeRadius, hp: hp, maxHp: hp, stock: 0, absorbTimer: 1.0, pulse: 0, hitFlash: 0,
		born: ST.timeElapsed, cap: T.nodeCap, link: undefined, linkAcc: 0 });
	a.toolCd = toolCdFor(a, T.nodeCd - 0.7 * runLv(a, "hv_swarm"));
	spawnShockwave(p.x, p.y, 70, "#4ddb8f");
	if (a.isPlayer) { trackProgressEvent("node", 1); addFloatingText(p.x, p.y - 26, "NODO COSECHA", "#4ddb8f"); sfx_play("skill", "harvester"); }
	return true;
}
function castWarCry(a) {
	var T = global.ROLE_TUNING.hunter;
	if (a.role != "hunter" || a.respawnTimer > 0 || a.toolCd > 0) { if (a.isPlayer && a.toolCd > 0) pushToast("Grito en recarga (" + fmt1(a.toolCd) + "s)."); return false; }
	var kc = runLv(a, "hn_cry"), kp = runLv(a, "hn_prey");
	var cryR = T.cryRadius * (1 + 0.14 * kc);
	a.toolCd = toolCdFor(a, max(8, T.cryCd - 2.5 * kc));
	var marked = 0;
	for (var i = 0, _q6 = ST.agents; i < array_length(_q6); i++) { var o = _q6[i];
		if (o.respawnTimer > 0 || dist(a.x, a.y, o.x, o.y) > cryR) continue;
		if (o.team == a.team) o.warCry = T.cryTime + 0.8 * kc; else { o.markTimer = T.markTime + 0.6 * kp; marked++; } }
	if (marked > 0) gainXp(a, marked * global.RUN_TUNING.xp.hunter.cry, "hunter");
	spawnShockwave(a.x, a.y, cryR, "#ff576d");
	addFloatingText(a.x, a.y - 34, "¡GRITO DE GUERRA!", "#ff576d");
	if (a.isPlayer) sfx_play("skill", "hunter");
	return true;
}
function useRoleTool(a, tx = undefined, ty = undefined) {
	if (a == undefined || a.respawnTimer > 0) return false;
	var range = a.role == "scout" ? global.ROLE_TUNING.scout.beaconRange : global.ROLE_TUNING.harvester.nodeRange;
	if (tx == undefined || ty == undefined) { tx = a.x + cos(a.angle) * range * 0.7; ty = a.y + sin(a.angle) * range * 0.7; }
	var ok = false;
	if (a.role == "scout") ok = placeBeacon(a, tx, ty);
	else if (a.role == "harvester") ok = placeCollector(a, tx, ty);
	else if (a.role == "hunter") ok = castWarCry(a);
	if (ok && a.isPlayer) { updateQuestProgress("q_organs", 1); trackProgressEvent("ability", 1); }
	return ok;
}
function roleToolStatus(a) {
	var none = { kind: undefined, label: "", cd: 0, cdMax: 0, reason: "NO DISPONIBLE", ready: false, count: 0, max: 0, cost: 0 };
	if (a == undefined) return none;
	var RT = global.ROLE_TUNING, kind, label, count = 0, mx = 0, cost = 0, cdMax = 0;
	if (a.role == "scout") {
		kind = "beacon"; label = "BALIZA";
		for (var i = 0, _q7 = ST.beacons; i < array_length(_q7); i++) if (_q7[i].ownerId == a.id) count++;
		mx = RT.scout.beaconMax + runLv(a, "sc_net"); cdMax = toolCdFor(a, RT.scout.beaconCd - 0.7 * runLv(a, "sc_net"));
	} else if (a.role == "harvester") {
		kind = "node"; label = "NODO";
		for (var j = 0, _q8 = ST.collectors; j < array_length(_q8); j++) if (_q8[j].ownerId == a.id) count++;
		mx = RT.harvester.nodeMax + runLv(a, "hv_swarm"); cost = max(10, RT.harvester.nodeCost - 4 * runLv(a, "hv_swarm"));
		cdMax = toolCdFor(a, RT.harvester.nodeCd - 0.7 * runLv(a, "hv_swarm"));
	} else if (a.role == "hunter") { kind = "cry"; label = "GRITO"; cdMax = toolCdFor(a, max(8, RT.hunter.cryCd - 2.5 * runLv(a, "hn_cry"))); }
	else return none;
	var cd = max(0, a.toolCd), reason = undefined;
	if (a.respawnTimer > 0) reason = "REAPARECIENDO";
	else if (cd > 0) reason = fmt1(cd) + "s";
	else if (kind == "node" && a.cargo < cost) reason = "FALTA CARGA";
	return { kind: kind, label: label, cd: cd, cdMax: cdMax, count: count, max: mx, cost: cost, reason: reason, ready: reason == undefined };
}
function roleToolRange(role) { return role == "scout" ? global.ROLE_TUNING.scout.beaconRange : global.ROLE_TUNING.harvester.nodeRange; }
function pressRoleToolButton(p = undefined) {
	if (p == undefined) p = runPlayer();
	if (p == undefined) return false;
	var ui = global.ROLE_TOOL_UI[$ p.role];
	if (ui == undefined || ST.mode != "playing" || p.respawnTimer > 0) return false;
	if (ui.tool != undefined) {
		if (ST.placingRoleTool == ui.tool) { ST.placingRoleTool = undefined; return true; }
		if (p.toolCd > 0) { pushToast(ui.cdName + " en recarga (" + fmt1(p.toolCd) + "s)."); return false; }
		if (p.role == "harvester") {
			var cost = max(10, global.ROLE_TUNING.harvester.nodeCost - 4 * runLv(p, "hv_swarm"));
			if (p.cargo < cost) { pushToast("Necesitas " + string(cost) + " de carga para sembrar un nodo."); return false; }
		}
		ST.placingOrganType = undefined;
		ST.placingRoleTool = ui.tool;
		pushToast(ui.tool == "beacon" ? "Elige en el mapa dónde poner la baliza (a " + string(global.ROLE_TUNING.scout.beaconRange) + " de ti como máximo)."
			: "Elige en el mapa dónde sembrar el nodo (a " + string(global.ROLE_TUNING.harvester.nodeRange) + " de ti como máximo).");
		return true;
	}
	return useRoleTool(p);
}
function placeRoleToolAt(p) {
	var tool = ST.placingRoleTool;
	if (tool == undefined) return;
	var want = tool == "beacon" ? "scout" : "harvester";
	if (p == undefined || p.role != want || p.respawnTimer > 0) { ST.placingRoleTool = undefined; return; }
	var pw = pointerWorld(), wx = pw.x, wy = pw.y, range = roleToolRange(p.role);
	if (dist(p.x, p.y, wx, wy) > range) { pushToast("Fuera de alcance (máx. " + string(range) + ")."); sfx_play("lose"); return; }
	if (wx < 60 || wy < 60 || wx > global.WORLD_SIZE - 60 || wy > global.WORLD_SIZE - 60) { pushToast("Demasiado cerca del borde del mundo."); sfx_play("lose"); return; }
	if (useRoleTool(p, wx, wy)) ST.placingRoleTool = undefined; else sfx_play("lose");
}

// ---------- pasar masa ----------
function massPassFree(a) { return max(0, floor(a.maxCargo - a.cargo)); }
function massPassAmount(giver, receiver) { if (giver == undefined || receiver == undefined) return 0; return max(0, min(floor(giver.cargo), massPassFree(receiver))); }
function massPassNearby(p) {
	if (p == undefined || p.respawnTimer > 0 || p.hp <= 0) return [];
	var out = [], R = global.MASS_PASS.range;
	for (var i = 0, _q9 = ST.agents; i < array_length(_q9); i++) { var a = _q9[i];
		if (a == p || a.team != p.team || a.respawnTimer > 0 || a.hp <= 0) continue;
		var d = dist(p.x, p.y, a.x, a.y);
		if (d <= p.radius + a.radius + R) array_push(out, { a: a, d: d }); }
	for (var j = 0, _q10 = ST.minions; j < array_length(_q10); j++) { var mn = _q10[j];
		if (mn.squadOwnerId != p.id || mn.squadRole != "harvester" || mn.hp <= 0) continue;
		var d2 = dist(p.x, p.y, mn.x, mn.y);
		if (d2 <= p.radius + mn.radius + R) array_push(out, { a: mn, d: d2 }); }
	array_sort(out, function(u, v) { return u.d - v.d; });
	var res = [];
	for (var k = 0; k < array_length(out); k++) array_push(res, out[k].a);
	return res;
}
function massPassStatus(p) {
	var none = { show: false, ready: false, target: undefined, amount: 0, reason: "" };
	if (p == undefined || ST.mode != "playing") return none;
	var near = massPassNearby(p);
	if (array_length(near) == 0) return none;
	var target = near[0];
	for (var i = 0; i < array_length(near); i++) if (massPassFree(near[i]) >= 1) { target = near[i]; break; }
	var amount = massPassAmount(p, target), reason = "";
	if (floor(p.cargo) < 1) reason = "SIN CARGA"; else if (amount < 1) reason = "LLENO";
	return { show: true, ready: amount >= 1, target: target, amount: amount, reason: reason };
}
function passMassToAlly(p = undefined) {
	if (p == undefined) p = runPlayer();
	if (p == undefined || ST.mode != "playing") return 0;
	var st = massPassStatus(p);
	if (!st.show) { pushToast("No hay ningún aliado cerca."); return 0; }
	if (!st.ready) { pushToast(st.reason == "SIN CARGA" ? "No llevas masa para pasar." : sget(st.target, "name", "Tu aliado") + " ya va lleno."); return 0; }
	var r = st.target, n = st.amount, before = p.cargo;
	var giverNode = min(before, p.nodeCargo), movedNode = before > 0 ? giverNode * n / before : 0;
	var recvNode = min(r.cargo, sget(r, "nodeCargo", 0));
	p.cargo = max(0, before - n); p.nodeCargo = max(0, giverNode - movedNode);
	r.cargo = min(r.maxCargo, r.cargo + n); r.nodeCargo = recvNode + movedNode;
	addFloatingText(p.x, p.y - 34, "-" + string(n) + " MASA", "#f3c349");
	addFloatingText(r.x, r.y - 34, "+" + string(n) + " MASA", "#4ddb8f");
	spawnParticles(r.x, r.y, "#4ddb8f", 8, 90); spawnShockwave(r.x, r.y, r.radius + 26, "#4ddb8f");
	sfx_play("pickup");
	if (r[$ "squadOwnerId"] == p.id) trackProgressEvent("handoff", 1);
	pushToast("Pasaste " + string(n) + " de masa a " + sget(r, "name", "tu aliado") + ".");
	return n;
}

// ---------- escuadrón ----------
function squadMinionsFor(owner) {
	var out = [];
	if (owner == undefined) return out;
	for (var i = 0, _q11 = ST.minions; i < array_length(_q11); i++) if (_q11[i].squadOwnerId == owner.id && _q11[i].hp > 0) array_push(out, _q11[i]);
	return out;
}
function recruitMinion(mn, owner, role) {
	if (mn == undefined || owner == undefined || mn.team != owner.team || mn.squadOwnerId != undefined || mn.hp <= 0) return false;
	if (role != "hunter" && role != "harvester") return false;
	var current = squadMinionsFor(owner);
	if (array_length(current) >= global.SQUAD_MINION_MAX) { if (owner.isPlayer) pushToast("Tu escuadrón ya tiene 2 unidades. Libera una antes de reclutar otra."); return false; }
	mn.squadRecruitPending = false; mn.squadOwnerId = owner.id; mn.squadRole = role;
	mn.name = role == "hunter" ? "tu Cazador" : "tu Recolector";
	mn.cargo = 0; mn.maxCargo = initMinionStats(mn).cap; mn.fireTimer = 0.35; mn.followSlot = array_length(current);
	if (owner.isPlayer) {
		pushToast(role == "hunter" ? "Unidad reclutada como CAZADOR." : "Unidad reclutada como RECOLECTOR."); sfx_play("pickup");
		var sq = squadMinionsFor(owner), rolesNow = [];
		for (var i = 0; i < array_length(sq); i++) array_push(rolesNow, sq[i].squadRole);
		array_sort(rolesNow, true);
		if (array_length(rolesNow) >= 2) addProgressSet("combos", string_join_ext("+", rolesNow));   // hunter+hunter, harvester+hunter...
	}
	return true;
}
function cancelPendingSquadRecruit() {
	if (ST.squadPending == undefined) return;
	var mn = ST.squadPending;
	mn.squadRecruitPending = false;
	ST.squadPending = undefined;
}
function showSquadRecruitChoice(mn) {
	var owner = runPlayer();
	if (mn == undefined || owner == undefined || array_length(squadMinionsFor(owner)) >= global.SQUAD_MINION_MAX) return false;
	cancelPendingSquadRecruit();
	mn.squadRecruitPending = true; mn.vx = 0; mn.vy = 0;
	ST.squadPending = mn;
	return true;
}
function nearestRecruitableMinion(owner, maxDistance = 112) {
	if (owner == undefined) return undefined;
	var best = undefined, bestD = maxDistance;
	for (var i = 0, _q12 = ST.minions; i < array_length(_q12); i++) { var mn = _q12[i];
		if (mn.team != owner.team || mn.squadOwnerId != undefined || mn.squadRecruitPending || mn.hp <= 0 || !isPointVisibleToAlly(mn.x, mn.y)) continue;
		var d = dist(owner.x, owner.y, mn.x, mn.y);
		if (d <= bestD) { best = mn; bestD = d; } }
	return best;
}
function updateSquadRecruitContext(owner) {
	if (owner == undefined || owner.respawnTimer > 0 || ST.mode != "playing") cancelPendingSquadRecruit();
	if (ST.squadPending != undefined && ST.squadPending.hp <= 0) cancelPendingSquadRecruit();
	var full = array_length(squadMinionsFor(owner)) >= global.SQUAD_MINION_MAX;
	ST.squadNearby = (!full && owner != undefined && owner.respawnTimer <= 0) ? nearestRecruitableMinion(owner) : undefined;
}
function releaseSquadMinion(mn) {
	if (mn == undefined) return;
	mn.squadOwnerId = undefined; mn.squadRole = undefined; mn.squadRecruitPending = false;
	mn.cargo = max(0, mn.cargo); mn.followSlot = 0; mn.vx = 0; mn.vy = 0;
}
function squadFollowPoint(mn, owner) {
	var slot = mn.followSlot, back = owner.radius + mn.radius + 28;
	var sway = sin(ST.timeElapsed * 0.8 + slot * 2.7) * 16;   // cada una se mueve a su aire, no como pareja rígida
	var side = (slot == 0 ? -25 : 25) + sway, ang = owner.angle + pi;
	return { x: owner.x + cos(ang) * back + cos(ang + pi / 2) * side, y: owner.y + sin(ang) * back + sin(ang + pi / 2) * side };
}
function squadMoveToward(mn, tx, ty, dt, spd = 172, stop = 12) {
	var dx = tx - mn.x, dy = ty - mn.y, d = point_distance(0, 0, dx, dy), falta = d;
	if (d > 260) { var kr = ruta_meta(mn, tx, ty, mn.radius); dx = kr.x - mn.x; dy = kr.y - mn.y; d = max(1, point_distance(0, 0, dx, dy)); }   // lejos: por las rutas
	if (d > stop) {
		var mst = mn[$ "stats"];
		if (mst != undefined) spd *= (d > 220 ? max(1, mst.speed) : mst.speed);
		var step = min(d - stop, spd * max(0, dt));
		mn.x += dx / d * step; mn.y += dy / d * step;
		mn.vx = dx / d * spd; mn.vy = dy / d * spd;
	} else { mn.vx *= 0.35; mn.vy *= 0.35; }
	mn.x = clamp(mn.x, mn.radius + 30, global.WORLD_SIZE - mn.radius - 30);
	mn.y = clamp(mn.y, mn.radius + 30, global.WORLD_SIZE - mn.radius - 30);
	return falta;
}
function squad_near_ally(mn, owner, t, r) {
	for (var i = 0, _q13 = ST.agents; i < array_length(_q13); i++) { var al = _q13[i];
		if (al != owner && al.team == mn.team && al.respawnTimer <= 0 && al.hp > 0 && dist(t.x, t.y, al.x, al.y) < r) return true; }
	return false;
}
function squadCombatTarget(mn, owner) {
	var best = undefined, bestScore = infinity, S = global.SQUAD_AI;
	for (var i = 0, _q14 = ST.agents; i < array_length(_q14); i++) { var a = _q14[i];
		if (a.team == mn.team || a.respawnTimer > 0 || !(a.hp > 0)) continue;
		var threat = dist(a.x, a.y, owner.x, owner.y) < 210 ? -65 : 0;
		if (threat == 0 && squad_near_ally(mn, owner, a, 200)) threat = -40;
		var oD = dist(owner.x, owner.y, a.x, a.y), mD = dist(mn.x, mn.y, a.x, a.y);
		if (oD > S.combatLeash || mD > S.combatRange + 90) continue;
		var sc = mD + oD * 0.35 + threat + squad_bias(mn, owner, a, mD, oD);
		if (sc < bestScore) { best = a; bestScore = sc; } }
	for (var j = 0, _q15 = ST.mobs; j < array_length(_q15); j++) { var m = _q15[j];
		if (m.behavior == "neutral" || m.entering || !(m.hp > 0)) continue;
		var oD2 = dist(owner.x, owner.y, m.x, m.y), mD2 = dist(mn.x, mn.y, m.x, m.y);
		if (oD2 > S.combatLeash || mD2 > S.combatRange + 90) continue;
		var sc2 = mD2 + oD2 * 0.35 + (squad_near_ally(mn, owner, m, 180) ? 0 : 25) + squad_bias(mn, owner, m, mD2, oD2);
		if (sc2 < bestScore) { best = m; bestScore = sc2; } }
	for (var k = 0, _q16 = ST.minions; k < array_length(_q16); k++) { var xm = _q16[k];
		if (xm.team == mn.team || !(xm.hp > 0)) continue;
		var oD3 = dist(owner.x, owner.y, xm.x, xm.y), mD3 = dist(mn.x, mn.y, xm.x, xm.y);
		if (oD3 > S.combatLeash || mD3 > S.combatRange + 90) continue;
		var sc3 = mD3 + oD3 * 0.35 + 30 + squad_bias(mn, owner, xm, mD3, oD3);
		if (sc3 < bestScore) { best = xm; bestScore = sc3; } }
	mn.targetRef = best;
	return best;
}
function squadFireAt(mn, target, dt, cadence = 1.18, damage = 8) {
	mn.fireTimer = max(0, mn.fireTimer - dt);
	if (target == undefined || mn.fireTimer > 0 || dist(mn.x, mn.y, target.x, target.y) > global.SQUAD_AI.combatRange) return;
	var st = initMinionStats(mn);
	mn.fireTimer = cadence * st.cadence;
	damage *= st.dmg;
	var lead = dist(mn.x, mn.y, target.x, target.y) / 430;   // apunta adonde estará el objetivo
	var ang = arctan2(target.y + sget(target, "vy", 0) * lead - mn.y, target.x + sget(target, "vx", 0) * lead - mn.x);
	array_push(ST.bullets, { x: mn.x, y: mn.y, vx: cos(ang) * 430, vy: sin(ang) * 430, team: mn.team, ownerId: "squad_minion", src: mn, dmg: damage, radius: 4, color: "#4fc1ee", life: 0.9, siege: false, isInfector: false });
}
function updateSquadMinionAI(mn, owner, dt) {
	var S = global.SQUAD_AI;
	var role = mn.squadRole == "harvester" ? "harvester" : "hunter";
	var ownerDistance = dist(mn.x, mn.y, owner.x, owner.y);
	var follow = squadFollowPoint(mn, owner);
	var combat = squadCombatTarget(mn, owner);
	var tactical = undefined, td = infinity;
	for (var i = 0, _q17 = ST.tacticalMarkers; i < array_length(_q17); i++) { var tm = _q17[i];
		if (tm.team == mn.team && tm.life > 0) { var dd = dist(owner.x, owner.y, tm.x, tm.y); if (dd <= S.gatherLeash && dd < td) { td = dd; tactical = tm; } } }
	initMinionStats(mn);
	var danger = squadThreatNear(mn.team, mn.x, mn.y, 140);
	if (danger == undefined && ownerDistance < 110) mn.hp = min(mn.maxHp, mn.hp + mn.maxHp * 0.03 * dt);   // se recupera junto al dueño
	if (role == "hunter") {
		if (combat != undefined) {
			mn.squadState = "COMBATE";
			squadHuntMove(mn, combat, owner, dt);
			squadFireAt(mn, combat, dt, 1.12, 8);
		} else if (tactical != undefined && (tactical.kind == "attack" || tactical.kind == "support" || tactical.kind == "danger" || tactical.kind == "rally" || tactical.kind == "defend") && ownerDistance <= S.gatherLeash) {
			mn.squadState = "ORDEN";
			squadMoveToward(mn, tactical.x, tactical.y, dt, 174, tactical.kind == "defend" ? 42 : 24);
			mn.fireTimer = max(0, mn.fireTimer - dt);
		} else {
			mn.squadState = "SIGUE";
			squadMoveToward(mn, follow.x, follow.y, dt, ownerDistance > S.leash ? 220 : 174, 10);
			mn.fireTimer = max(0, mn.fireTimer - dt);
		}
		return;
	}
	var mother = mother_of(mn.team);
	var warehouse = owner.role == "engineer" ? getEngineerWarehouse(owner) : undefined;
	var depositTarget = warehouse != undefined ? warehouse : (owner.role == "engineer" ? undefined : mother);
	var targetRadius = warehouse != undefined ? 28 : (depositTarget != undefined ? mother.radius : 0);
	var targetDistance = depositTarget != undefined ? dist(mn.x, mn.y, depositTarget.x, depositTarget.y) : infinity;
	var cargoRatio = mn.maxCargo > 0 ? mn.cargo / mn.maxCargo : 0;
	var canDeposit = targetDistance <= S.depositLeash && (warehouse == undefined || ownerDistance <= S.gatherLeash);
	if (owner.isPlayer && owner.role == "engineer" && warehouse == undefined && cargoRatio >= S.returnAt) {
		mn.hintCd -= dt;
		if (mn.hintCd <= 0) { mn.hintCd = 25; pushToast("Tu Recolector va lleno: construye tu ALMACÉN para que pueda entregar."); }
	}
	var earlyDelivery = canDeposit && cargoRatio >= 0.35 && (danger != undefined || mn.hp < mn.maxHp * 0.4);
	if ((mn.cargo > 0 && cargoRatio >= S.returnAt && canDeposit) || earlyDelivery) {
		mn.squadState = "ENTREGA";
		var d2 = squadMoveToward(mn, depositTarget.x, depositTarget.y, dt, 190, targetRadius + mn.radius + 12);
		if (d2 <= targetRadius + mn.radius + 16) {
			var delivered = warehouse != undefined ? min(mn.cargo, max(0, warehouse.capacity - warehouse.storedBiomass)) : mn.cargo;
			if (warehouse != undefined) {
				warehouse.storedBiomass += delivered; warehouse.depositPulse = 0.8;
				if (owner.isPlayer && delivered > 0) { trackProgressEvent("squadDeposit", delivered); trackProgressEvent("warehouseDeposit", delivered); }
			}
			else {
				mother.biomass += delivered;
				if (mn.team == "ally" && owner.isPlayer && delivered > 0) { ST.stats.bioDeposited += delivered; updateQuestProgress("q_bio", delivered); trackProgressEvent("deposit", delivered); trackProgressEvent("squadDeposit", delivered); }
			}
			mn.cargo = max(0, mn.cargo - delivered);
			if (warehouse != undefined && delivered <= 0) { squadMoveToward(mn, follow.x, follow.y, dt, 170, 10); return; }
			if (mn.team == "ally" && owner.isPlayer && delivered > 0) addFloatingText(depositTarget.x, depositTarget.y - 36, "+" + string(floor(delivered)) + " " + (warehouse != undefined ? "ALMACÉN" : "ESCUADRÓN"), "#4ddb8f");
		}
		return;
	}
	// 1.5.33: el recolector ya no esquiva; planta cara a lo que lo amenaza (o a su dueño) y aguanta el daño.
	var foe = combat ?? ((danger != undefined && ownerDistance <= S.gatherLeash) ? danger : undefined);
	if (foe != undefined && ownerDistance < 300) {
		mn.squadState = "DEFIENDE";
		mn.orbRef = undefined;
		if (dist(mn.x, mn.y, foe.x, foe.y) > S.combatRange - 60) squadMoveToward(mn, foe.x, foe.y, dt, 180, S.combatRange - 70);
		else { mn.vx *= 0.35; mn.vy *= 0.35; }
		squadFireAt(mn, foe, dt, 1.35, 6);
		return;
	}
	if (ownerDistance > S.gatherLeash || (mn.cargo > 0 && !canDeposit && cargoRatio >= S.returnAt)) { squadMoveToward(mn, follow.x, follow.y, dt, 220, 10); return; }
	var orb = undefined, best = S.gatherRange;
	if (cargoRatio < S.returnAt) for (var k = 0, _q18 = ST.biomassOrbs; k < array_length(_q18); k++) { var o = _q18[k];
		if (mn.team == "ally" && !isPointVisibleToAlly(o.x, o.y)) continue;
		if (!(o.value > 0)) continue;
		if (dist(owner.x, owner.y, o.x, o.y) > S.gatherLeash) continue;
		if (squad_orb_taken(mn, o)) continue;   // no van dos a la misma
		if (squadThreatNear(mn.team, o.x, o.y, 150) != undefined) continue;
		var dd2 = dist(mn.x, mn.y, o.x, o.y) - min(o.value, 30) * 4 - (sget(mn, "orbRef", undefined) == o ? 40 : 0);
		var bias = (tactical != undefined && tactical.kind == "collect" && dist(tactical.x, tactical.y, o.x, o.y) < 190) ? -85 : 0;
		if (dd2 + bias < best) { best = dd2 + bias; orb = o; } }
	mn.orbRef = orb;
	if (orb != undefined) {
		mn.squadState = "RECOLECTA";
		var d3 = squadMoveToward(mn, orb.x, orb.y, dt, 160, 5);
		if (d3 <= mn.radius + orb.radius + 7) {
			var take = min(max(0, mn.maxCargo - mn.cargo), orb.value);
			mn.cargo += take; orb.value -= take;
			if (orb.value <= 0.01) array_delete(ST.biomassOrbs, array_get_index(ST.biomassOrbs, orb), 1);
			else orb.radius = orb.value >= 25 ? 11 : 7;
		}
	} else { mn.squadState = "SIGUE"; squadMoveToward(mn, follow.x, follow.y, dt, ownerDistance > S.leash ? 220 : 172, 10); }
	mn.fireTimer = max(0, mn.fireTimer - dt);
}

// ---------- apuntado ----------
function findAutoAimTarget(a, maxD, hostileOnly = false) {
	var best = undefined, bestD = maxD, bestN = undefined, bestND = maxD;
	var lists = [ST.agents, ST.mobs, ST.organs, ST.beacons, ST.collectors, ST.minions, contamFoes(a.team)];
	for (var L = 0; L < 7; L++) {
		var arr = lists[L];
		for (var i = 0; i < array_length(arr); i++) {
			var o = arr[i];
			if (L == 0) { if (o.team == a.team || o.respawnTimer > 0) continue; }
			else if (L >= 2 && L <= 5) { if (sget(o, "team", "ally") == a.team) continue; }
			if (!(o.hp > 0) || sget(o, "entering", false)) continue;
			if (a.isPlayer && !isPointVisibleToAlly(o.x, o.y)) continue;
			var d = dist(a.x, a.y, o.x, o.y) - (L == 5 ? sget(o, "radius", 12) - 60 : sget(o, "radius", 0));   // los súbditos, con menos prioridad
			if (L == 1 && o.behavior == "neutral") { if (d < bestND) { bestND = d; bestN = o; } }
			else if (d < bestD) { bestD = d; best = o; }
		}
	}
	var fm = a.team == "ally" ? ST.enemyMother : ST.allyMother;
	if (fm != undefined && fm.hp > 0 && !(a.isPlayer && !isPointVisibleToAlly(fm.x, fm.y))) { var dm = dist(a.x, a.y, fm.x, fm.y) - fm.radius; if (dm < bestD) { bestD = dm; best = fm; } }
	if (best != undefined) return best;
	return hostileOnly ? undefined : bestN;
}
function aim_edge(a, o) { return dist(a.x, a.y, o.x, o.y) - sget(o, "radius", 0); }
function updateAimLock(a) {
	var AA = global.AIM_ASSIST, t = ST.lockTarget;
	if (t != undefined && (!isLiveTarget(t) || !(t.hp > 0) || sget(t, "respawnTimer", 0) > 0 || sget(t, "entering", false) || aim_edge(a, t) > AA.release || !isPointVisibleToAlly(t.x, t.y))) t = undefined;
	var cand = findAutoAimTarget(a, AA.acquire);
	if (t == undefined) t = cand;
	else if (cand != undefined && cand != t) {
		var tN = sget(t, "behavior", "") == "neutral", cN = sget(cand, "behavior", "") == "neutral";
		if ((tN && !cN) || (tN == cN && aim_edge(a, cand) + AA.switchGain < aim_edge(a, t))) t = cand;
	}
	ST.lockTarget = t;
	return t;
}
function findInfectorTarget(a, maxD) {
	var best = undefined, bestD = maxD;
	for (var i = 0, _q19 = ST.mobs; i < array_length(_q19); i++) { var m = _q19[i];
		if (!(m.hp > 0) || m.eggLaid) continue;
		var d = dist(a.x, a.y, m.x, m.y) - m.radius;
		if (d < bestD) { bestD = d; best = m; } }
	return best;
}
function toggleAutoAim() { ST.autoAim = !ST.autoAim; pushToast("Apuntado automático: " + (ST.autoAim ? "ON" : "OFF")); }
function findNearestFoeStructure(a, maxD) {
	var best = undefined, bestD = maxD, lists = [ST.organs, ST.beacons, ST.collectors];
	for (var L = 0; L < 3; L++) { var arr = lists[L];
		for (var i = 0; i < array_length(arr); i++) { var s = arr[i];
			if (s.team == a.team || s.hp <= 0) continue;
			var d = dist(a.x, a.y, s.x, s.y);
			if (d < bestD) { bestD = d; best = s; } } }
	return best;
}
function damageStructure(s, dmg) { s.hp -= dmg; s.hitFlash = 0.2; }
function hitEnemyStructure(b) {
	for (var i = 0, _q20 = ST.organs; i < array_length(_q20); i++) { var org = _q20[i];
		if (org.team == b.team || org.hp <= 0) continue;
		if (dist(b.x, b.y, org.x, org.y) <= obra_radio(org) + b.radius) { damageStructure(org, b.dmg); org.aggroId = b.ownerId; org.aggroT = 4; spawnParticles(b.x, b.y, b.color, 4, 80); return true; } }
	for (var j = 0, _q21 = ST.beacons; j < array_length(_q21); j++) { var bc = _q21[j];
		if (bc.team == b.team || bc.hp <= 0) continue;
		if (dist(b.x, b.y, bc[$ "px"] ?? bc.x, (bc[$ "py"] ?? bc.y) - 50) <= 40 + b.radius) { damageStructure(bc, b.dmg); spawnParticles(b.x, b.y, b.color, 4, 80); return true; } }
	for (var k = 0, _q22 = ST.collectors; k < array_length(_q22); k++) { var c = _q22[k];
		if (c.team == b.team || c.hp <= 0) continue;
		if (dist(b.x, b.y, c.x, c.y - 36) <= 36 + b.radius) { damageStructure(c, b.dmg); spawnParticles(b.x, b.y, b.color, 4, 80); return true; } }
	return false;
}

// ---------- nodos de cosecha ----------
function updateCollectors(dt) {
	var T = global.ROLE_TUNING.harvester;
	for (var _q23 = ST.collectors, i = array_length(_q23) - 1; i >= 0; i--) {
		var c = _q23[i];
		c.pulse += dt * 3;
		if (c.hitFlash > 0) c.hitFlash = max(0, c.hitFlash - dt);
		var own = c.team == "ally" ? agent_by_id(c.ownerId) : undefined;
		var kF = runLv(own, "hv_fertile"), kR = runLv(own, "hv_roots");
		var capNow = T.nodeCap + 15 * kF;
		c.cap = capNow;
		if (c[$ "_hp"] != undefined && c.hp < c._hp && ST.timeElapsed - (c[$ "_g"] ?? -9) >= 6 / 14) c._g = ST.timeElapsed;   // golpe: animación de daño
		c._hp = c.hp;
		if (c.hp <= 0) {
			dieLikeMob(c.x, c.y, "#4ddb8f", 24, floor(c.stock * T.spillRatio));
			if (c.team == "ally") addFloatingText(c.x, c.y - 26, "¡NODO DESTRUIDO!", "#ff576d");
			array_delete(_q23, i, 1); continue;
		}
		var inSector = false;
		for (var s = 0; s < array_length(global.MAP_SECTORS); s++) { var sc = global.MAP_SECTORS[s]; if (dist(c.x, c.y, sc.x, sc.y) <= sc.r) { inSector = true; break; } }
		c.stock = min(capNow, c.stock + (inSector ? T.nodeTrickleSector : T.nodeTrickle) * (1 + 0.35 * kF) * dt);
		c.link = undefined;
		var linkMom = mother_of(c.team);
		if (linkMom != undefined) {
			var linkBest = undefined, linkD = T.linkRange * (1 + 0.15 * kR), linkEff = T.linkEff;
			var dMom = dist(c.x, c.y, linkMom.x, linkMom.y) - linkMom.radius;
			if (dMom <= linkD) { linkD = dMom; linkBest = { x: linkMom.x, y: linkMom.y }; }
			for (var o = 0, _q24 = ST.organs; o < array_length(_q24); o++) { var org = _q24[o];
				if (org.type != "colony" || org.team != c.team || org.hp <= 0) continue;
				var dc = dist(c.x, c.y, org.x, org.y);
				if (dc < linkD) { linkD = dc; linkBest = { x: org.x, y: org.y }; linkEff = T.linkEff * colonyDepositEff(c.team); } }
			if (linkBest != undefined) {
				c.link = linkBest;
				if (c.stock >= 1) {
					var send = min(c.stock, T.linkRate * (1 + 0.4 * kR) * dt);
					c.stock -= send;
					c.linkAcc += send * linkEff;
					if (c.linkAcc >= 1) {
						var nn = floor(c.linkAcc);
						c.linkAcc -= nn; linkMom.biomass += nn;
						var owner = agent_by_id(c.ownerId);
						if (owner != undefined && owner.isPlayer) { ST.stats.bioDeposited += nn; updateQuestProgress("q_bio", nn); trackProgressEvent("deposit", nn); addFloatingText(c.x, c.y - 26, "+" + string(nn) + " ENLACE", "#4ddb8f"); }
					}
				}
			}
		}
		c.absorbTimer -= dt;
		if (c.absorbTimer <= 0 && c.stock < capNow) {
			var bi = -1, bd = c.radius;
			for (var q = 0, _q25 = ST.biomassOrbs; q < array_length(_q25); q++) { var ob = _q25[q], d = dist(c.x, c.y, ob.x, ob.y); if (d < bd) { bd = d; bi = q; } }
			if (bi >= 0) {
				var ob2 = ST.biomassOrbs[bi];
				c.stock = min(capNow, c.stock + max(1, floor(ob2.value * T.nodeEfficiency)));
				array_delete(ST.biomassOrbs, bi, 1);
				c.absorbTimer = T.nodeAbsorbEvery;
				spawnParticles(c.x, c.y, "#4ddb8f", 4, 60);
			} else c.absorbTimer = 0.5;
		}
		if (c.stock >= 1) {
			for (var g = 0, _q26 = ST.agents; g < array_length(_q26); g++) { var a = _q26[g];
				if (a.team != c.team || a.respawnTimer > 0 || a.cargo >= a.maxCargo) continue;
				if (dist(a.x, a.y, c.x, c.y) <= 18 + a.radius + 10) {
					var take = min(floor(c.stock), floor(a.maxCargo - a.cargo));
					if (take <= 0) continue;
					a.cargo += take;
					gainXp(a, take * global.RUN_TUNING.xp.harvester.node, "harvester");
					a.nodeCargo += take; c.stock -= take;
					if (a.isPlayer) { addFloatingText(c.x, c.y - 26, "+" + string(take) + " COSECHA", "#4ddb8f"); sfx_play("pickup"); }
					if (c.stock < 1) break;
				}
			}
		}
	}
}

// ---------- agentes ----------
function applyBotProgress(a) {
	if (a.team == "enemy") {   // virus: nivel 5 desde el inicio y más fuertes en cada dificultad
		var V = global.VIRUS_LV5, pw = sget(V.pow, ST.difficulty, 1), key = "lv5" + string(pw);
		if (a.botStage == key) return;
		var hpFrac = a.maxHp > 0 ? a.hp / a.maxHp : 1;
		a.botStage = key;
		a.maxHp = round(a.base.maxHp * V.hp * pw);
		a.hp = max(1, round(a.maxHp * hpFrac));
		a.bulletDmg = a.base.bulletDmg * V.dmg * pw;
		a.fireRate = a.base.fireRate / V.rate;
		return;
	}
	var mom = mother_of(a.team);
	var st = max(0, (mom != undefined ? mom.stage : 1) - 1);
	if (a.botStage == st) return;
	var hpf = a.maxHp > 0 ? a.hp / a.maxHp : 1;
	a.botStage = st;
	a.maxHp = round(a.base.maxHp * (1 + global.BAL.botHpPerStage * st));
	a.hp = max(1, round(a.maxHp * hpf));
	a.bulletDmg = a.base.bulletDmg * (1 + global.BAL.botDmgPerStage * st);
}
function tickAgentTimers(a, dt) {
	if (a.skillCooldown > 0) a.skillCooldown = max(0, a.skillCooldown - dt);
	if (a.skillActive > 0) a.skillActive = max(0, a.skillActive - dt);
	if (a.race == "bcell" && a.skillActive > 0 && a.respawnTimer <= 0) {   // anticuerpos: disparos teledirigidos al más cercano
		a.abTick -= dt;
		if (a.abTick <= 0) {
			a.abTick = 0.45;
			var best = undefined, bd = 380;
			for (var i = 0, _q27 = ST.agents; i < array_length(_q27); i++) { var o = _q27[i]; if (o.team != a.team && o.respawnTimer <= 0) { var d = dist(a.x, a.y, o.x, o.y); if (d < bd) { bd = d; best = o; } } }
			for (var j = 0, _q28 = ST.mobs; j < array_length(_q28); j++) { var mo = _q28[j]; if (mo.hp > 0) { var d2 = dist(a.x, a.y, mo.x, mo.y); if (d2 < bd) { bd = d2; best = mo; } } }
			var cf = contamFoes(a.team);
			for (var c = 0; c < array_length(cf); c++) { var d3 = dist(a.x, a.y, cf[c].x, cf[c].y); if (d3 < bd) { bd = d3; best = cf[c]; } }
			if (best != undefined) fireBullet(a, arctan2(best.y - a.y, best.x - a.x), a.bulletDmg * 0.6);
		}
	}
	if (a.dashCooldown > 0) a.dashCooldown = max(0, a.dashCooldown - dt);
	if (a.dashTimer > 0) {
		a.dashTimer = max(0, a.dashTimer - dt);
		array_push(ST.dashGhosts, { x: a.x, y: a.y, radius: a.radius, custom: a.custom, angle: a.angle, life: 0.22, maxLife: 0.22 });
	}
	if (a.fireTimer > 0) a.fireTimer = max(0, a.fireTimer - dt);
	if (a.toolCd > 0) a.toolCd = max(0, a.toolCd - dt);
	if (a.warCry > 0) a.warCry = max(0, a.warCry - dt);
	if (a.markTimer > 0) a.markTimer = max(0, a.markTimer - dt);
	if (a.ramCd > 0) a.ramCd = max(0, a.ramCd - dt);
}
function readPlayerIntent(a, intent) {
	var moveX = intent.x, moveY = intent.y, wantsFire;
	var K = ST.keys;
	if (K[$ "up"] ?? false) moveY -= 1;
	if (K[$ "down"] ?? false) moveY += 1;
	if (K[$ "left"] ?? false) moveX -= 1;
	if (K[$ "right"] ?? false) moveX += 1;
	if (ST.touch.active) { moveX = ST.touch.dx; moveY = ST.touch.dy; }
	else if (!global.IS_TOUCH) {
		var pw = pointerWorld();   // compensa el relieve
		a.angle = arctan2(pw.y - a.y, pw.x - a.x);
		a.manualAngle = a.angle;
	}
	var canShoot = ST.placingOrganType == undefined && ST.placingRoleTool == undefined;
	// Auto-disparo: mientras haya un objetivo a tiro (primero los hostiles; si no hay, los mobs neutrales).
	wantsFire = canShoot && (ST.mouse.down || (ST.autoFire && findAutoAimTarget(a, global.AIM_ASSIST.acquire) != undefined));
	// Apunta solo: táctil con AUTO, botón FUEGO con el ratón o auto-disparo (E). En PC, mientras mantienes el clic manda el ratón.
	var aimsAlone = canShoot && (global.tac.clic || (global.IS_TOUCH && ST.autoAim) || (ST.autoFire && (global.IS_TOUCH || !ST.mouse.down)));
	if (!aimsAlone) ST.lockTarget = undefined;
	if (aimsAlone) {
		var t = updateAimLock(a);
		if (t != undefined) {
			var dd = max(1, dist(a.x, a.y, t.x, t.y)), tl = min(0.6, dd / 520);
			// la bala hereda el 20 % de tu velocidad: se compensa para que no se desvíe al moverte
			var lx = t.x + (sget(t, "vx", 0) - sget(a, "vx", 0) * 0.2) * tl, ly = t.y + (sget(t, "vy", 0) - sget(a, "vy", 0) * 0.2) * tl;
			a.angle = arctan2(ly - a.y, lx - a.x);
			wantsFire = true;
		}
	}
	intent.x = moveX; intent.y = moveY; intent.fire = wantsFire;
}
function thinkBotIntent(a, dt, intent) {
	var moveX = intent.x, moveY = intent.y, wantsFire = intent.fire;
	a.aiTimer -= dt;
	var myMother = mother_of(a.team), foeMother = a.team == "ally" ? ST.enemyMother : ST.allyMother;
	var W = global.WORLD_SIZE;
	if (a.aiTimer <= 0) {
		a.aiTimer = 0.5 + random(0.35);
		if (a.role == "engineer") cup_ia(a);
		var returnThreshold = a.role == "harvester" ? 0.8 : 0.72;
		var plan = undefined;
		if (isRaiding(a)) { var blanco = cup_expuesta(foeMother.team, a.x, a.y) ?? foeMother; a.aiGoal = { x: blanco.x, y: blanco.y }; }
		else if (getCargoRatio(a) >= returnThreshold) a.aiGoal = { x: myMother.x, y: myMother.y };
		else if (a.team != "ally" && a.role == "hunter" && rival_support(a)) {
			a.aiGoal = { x: a.supportGoal.x, y: a.supportGoal.y };
			if (a.supportGoalWhy != a.supportGoal.why) { a.supportGoalWhy = a.supportGoal.why; rivalSay(a, "RIVAL: " + a.supportGoal.why, "#ffb3ba"); }
		} else if (botToolPlan(a) != undefined) {
			a.aiGoal = { x: a.plan.x, y: a.plan.y };
		} else if (a.team != "ally" && a.role == "scout") {
			a.aiGoal = rivalScoutGoal(a) ?? a.aiGoal;
		} else if (a.team == "ally" && a.role == "scout") {
			var bestFog = undefined, bestScore = infinity, G = global.FOG_GRID, cs = global.FOG_CELL_SIZE;
			for (var tries = 0; tries < 12; tries++) {
				var gx = 3 + irandom(G - 7), gy = 3 + irandom(G - 7);
				if (global.fogExp[# gx, gy] == 0) {
					var tx = (gx + 0.5) * cs, ty = (gy + 0.5) * cs, d = dist(a.x, a.y, tx, ty);
					if (d < bestScore) { bestScore = d; bestFog = { x: tx, y: ty }; }
				}
			}
			a.aiGoal = bestFog ?? { x: clamp(W / 2 + (random(1) - 0.5) * 4200, 260, W - 260), y: clamp(W / 2 + (random(1) - 0.5) * 4200, 260, W - 260) };
		} else if (a.team == "ally" && a.role == "engineer" && myMother.stage >= 2 && myMother.biomass >= 90 && organs_team_count("ally") < 5) {
			var nxt = (organs_team_count("ally") mod 3 == 2) ? "heal" : "turret";
			var front = arctan2(ST.enemyMother.y - myMother.y, ST.enemyMother.x - myMother.x), offs = defenseAngles(nxt);
			var ox = myMother.x, oy = myMother.y;
			for (var fo = 0; fo < array_length(offs); fo++) {   // primer hueco libre del abanico
				ox = clamp(myMother.x + cos(front + offs[fo]) * (myMother.radius + 135), 140, W - 140);
				oy = clamp(myMother.y + sin(front + offs[fo]) * (myMother.radius + 135), 140, W - 140);
				if (!overlapsStructure(nxt, ox, oy) && !cerca_colonia("ally", ox, oy)) break;
			}
			if (dist(a.x, a.y, myMother.x, myMother.y) < myMother.radius + 260 && !overlapsStructure(nxt, ox, oy) && !cerca_colonia("ally", ox, oy)) {
				myMother.biomass -= 55;
				array_push(ST.organs, { x: ox, y: oy, type: nxt, team: "ally", hp: 340, maxHp: 340, boosted: true, timer: 0.6, ownerId: undefined, hitFlash: 0, life: undefined, maxLife: undefined, storedBiomass: 0, capacity: 0, depositPulse: 0 });
				spawnShockwave(ox, oy, 55, "#b092f7");
				addFloatingText(ox, oy - 16, "INGENIERO: ÓRGANO", "#b092f7");
			} else a.aiGoal = { x: myMother.x + 120, y: myMother.y - 120 };
		} else if (a.team == "enemy" && a.role == "engineer" && myMother.stage >= 2 && (count_organs("enemy", "colony") == 0 || getEngineerWarehouse(a) == undefined)) {
			a.aiGoal = { x: myMother.x - 125, y: myMother.y + 125 };
		} else if (a.team == "enemy" && a.role == "engineer" && rivalEngineerWantsBuild(a) != undefined) {
			a.aiGoal = { x: myMother.x - 60, y: myMother.y + 60 };   // se queda junto a la Madre hasta levantar la defensa
			if (dist(a.x, a.y, myMother.x, myMother.y) < myMother.radius + 300) rivalEngineerBuildDefense(a);
		} else if (a.team == "ally" && a.role == "harvester" && getCargoRatio(a) < 0.6 && collector_with_stock(a.team, 35)) {
			var bn = undefined, bnD = 2600;
			for (var c = 0, _q30 = ST.collectors; c < array_length(_q30); c++) { var cc = _q30[c];
				if (cc.team != a.team || cc.stock < 35) continue;
				var d2 = dist(a.x, a.y, cc.x, cc.y);
				if (d2 < bnD) { bnD = d2; bn = cc; } }
			if (bn != undefined) a.aiGoal = { x: bn.x, y: bn.y };
		} else {
			var bestOrb = undefined, bestOrbD = a.role == "harvester" ? 860 : 540;
			for (var o = 0, _q31 = ST.biomassOrbs; o < array_length(_q31); o++) { var orb = _q31[o], d3 = dist(a.x, a.y, orb.x, orb.y); if (d3 < bestOrbD) { bestOrbD = d3; bestOrb = orb; } }
			if (bestOrb != undefined) a.aiGoal = { x: bestOrb.x, y: bestOrb.y };
			else {
				var bestMob = undefined, bestMobD = 2600;
				for (var m = 0, _q32 = ST.mobs; m < array_length(_q32); m++) { var mb = _q32[m];
					if (mb.behavior == "boss" && a.role != "hunter" && a.hp < a.maxHp * 0.75) continue;
					var d4 = dist(a.x, a.y, mb.x, mb.y);
					if (d4 < bestMobD) { bestMobD = d4; bestMob = mb; } }
				a.aiGoal = bestMob != undefined ? { x: bestMob.x, y: bestMob.y } : { x: clamp(W / 2 + (random(1) - 0.5) * 3800, 260, W - 260), y: clamp(W / 2 + (random(1) - 0.5) * 3800, 260, W - 260) };
			}
		}
	}
	if (a.role == "engineer") { var arreglo = cup_ia_meta(a); if (arreglo != undefined) a.aiGoal = arreglo; }
	var senal = allyPingGoal(a); if (senal != undefined) a.aiGoal = { x: senal.x, y: senal.y };   // las señales del jugador mandan
	var dx = a.aiGoal.x - a.x, dy = a.aiGoal.y - a.y, len = point_distance(0, 0, dx, dy);
	if (len > 18) { var ra = len > 260 ? ruta_ang(a, a.aiGoal.x, a.aiGoal.y, a.radius) : arctan2(dy, dx); moveX = cos(ra); moveY = sin(ra); }
	var nearestFoe = undefined, nearD = 430;
	for (var i = 0, _q33 = ST.agents; i < array_length(_q33); i++) { var ot = _q33[i];
		if (ot.team != a.team && ot.respawnTimer <= 0) { var d5 = dist(a.x, a.y, ot.x, ot.y); if (d5 < nearD) { nearD = d5; nearestFoe = ot; } } }
	var nearestMob = undefined, nearMobD = 360, ax = a.x, ay = a.y, _q34 = ST.mobs, nmb = array_length(_q34);
	for (var j = 0; j < nmb; j++) { var mm = _q34[j]; if (abs(mm.x - ax) >= nearMobD) continue; var d6 = dist(ax, ay, mm.x, mm.y); if (d6 < nearMobD) { nearMobD = d6; nearestMob = mm; } }
	var cfo = contamFoes(a.team);
	for (var j2 = 0; j2 < array_length(cfo); j2++) { var d7 = dist(a.x, a.y, cfo[j2].x, cfo[j2].y); if (d7 < nearMobD) { nearMobD = d7; nearestMob = cfo[j2]; } }
	// 1.9.32: si le disparan desde fuera de su radio, encara al atacante y se acerca
	if (a.foeT > 0) {
		a.foeT -= dt;
		var src = nearestFoe != undefined ? undefined : agent_by_id(a.foeId);
		if (src != undefined && !(src.respawnTimer > 0) && !(src.spawnGrace > 0)) {
			nearestFoe = src; nearD = dist(a.x, a.y, src.x, src.y);
			if (nearD > 380 && getCargoRatio(a) < 0.72) { var rf = ruta_ang(a, src.x, src.y, a.radius); moveX = cos(rf); moveY = sin(rf); }
		}
	}
	var nearStruct = findNearestFoeStructure(a, 380);
	var siege = isRaiding(a) && cup_expuesta(foeMother.team, a.x, a.y) == undefined && dist(a.x, a.y, foeMother.x, foeMother.y) < foeMother.radius + 300;
	if (siege) { moveX = 0; moveY = 0; }   // se planta a tiro de la Madre
	var fmn = nearestFoeMinion(a.team, a.x, a.y, 320);
	if (siege && !(nearestFoe != undefined && nearD < 250)) {
		a.angle = arctan2(foeMother.y - a.y, foeMother.x - a.x);
		wantsFire = true;
	} else if (nearestFoe != undefined) {
		a.angle = arctan2(nearestFoe.y - a.y, nearestFoe.x - a.x);
		wantsFire = true;
		if (a.skillCooldown <= 0 && nearD < 260) activateRacialSkill(a);
		if (a.role == "hunter" && a.toolCd <= 0 && nearD < 300) castWarCry(a);
	} else if (fmn != undefined) {
		a.angle = arctan2(fmn.y - a.y, fmn.x - a.x);
		wantsFire = true;
	} else if (nearestMob != undefined && getCargoRatio(a) < 0.85) {
		a.angle = arctan2(nearestMob.y - a.y, nearestMob.x - a.x);
		wantsFire = true;
		if (nearMobD < nearestMob.radius + 95) { moveX = -cos(a.angle) * 0.4; moveY = -sin(a.angle) * 0.4; }
	} else if (nearStruct != undefined) {
		a.angle = arctan2(nearStruct.y - a.y, nearStruct.x - a.x); wantsFire = true;
	} else if (dist(a.x, a.y, foeMother.x, foeMother.y) < foeMother.radius + 320) {
		a.angle = arctan2(foeMother.y - a.y, foeMother.x - a.x); wantsFire = true;
	} else if (len > 10) a.angle = arctan2(dy, dx);
	intent.x = moveX; intent.y = moveY; intent.fire = wantsFire;
}
function organs_team_count(team) { var n = 0; for (var i = 0, _q35 = ST.organs; i < array_length(_q35); i++) if (_q35[i].team == team) n++; return n; }
function collector_with_stock(team, amt) { for (var i = 0, _q36 = ST.collectors; i < array_length(_q36); i++) if (_q36[i].team == team && _q36[i].stock >= amt) return true; return false; }
function engineerDepositToWarehouse(a) {
	if (!(a.cargo >= 1)) return;
	var w = getEngineerWarehouse(a);
	if (w == undefined) return;
	if (dist(a.x, a.y, w.x, w.y) > global.STRUCT_RADIUS.warehouse + a.radius + 26) return;
	var free = floor((w.capacity != 0 ? w.capacity : global.SPECIAL_BUILDS.warehouse.capacity) - w.storedBiomass);
	var n = min(floor(a.cargo), free);
	if (n < 1) return;
	w.storedBiomass += n; w.depositPulse = 0.8;
	a.cargo = max(0, a.cargo - n);
	a.nodeCargo = min(a.nodeCargo, a.cargo);
	if (a.isPlayer) trackProgressEvent("warehouseDeposit", n);
	addFloatingText(w.x, w.y - 36, "+" + string(n) + " ALMACÉN", "#4ddb8f");
	sfx_play("deposit");
}
function deposit_to_mother(a, ownMother) {
	var rd = global.ROLES[$ a.role] ?? global.ROLES.hunter;
	var nodePart = min(a.cargo, a.nodeCargo);
	var deposited = floor((a.cargo - nodePart) * rd.depositBonus * (1 + 0.06 * runLv(a, "hv_pack"))) + floor(nodePart);
	a.cargo = 0; a.nodeCargo = 0;
	ownMother.biomass += deposited;
	ownMother.hp = min(ownMother.maxHp, ownMother.hp + deposited * 1.4);
	ownMother.depositPulse = 1.0;
	spawnShockwave(ownMother.x, ownMother.y, ownMother.radius + 45, "#4ddb8f");
	addFloatingText(a.x, a.y - 34, "+" + string(deposited) + " BIOMASA", "#4ddb8f");
	if (a.isPlayer) { ST.stats.bioDeposited += deposited; updateQuestProgress("q_bio", deposited); trackProgressEvent("deposit", deposited); sfx_play("deposit"); }
}
function updateAgents(dt) {
	var intent = global.AGENT_INTENT;
	var ag = ST.agents;
	for (var ai = 0; ai < array_length(ag); ai++) {
		var a = ag[ai];
		updateCellAnim(a.anim, dt);
		if (a.respawnTimer > 0) {
			a.respawnTimer -= dt;
			if (a.respawnTimer <= 0) {
				var base = mother_of(a.team);
				a.x = base.x + (random(1) - 0.5) * 140; a.y = base.y + (random(1) - 0.5) * 140;
				a.vx = 0; a.vy = 0; a.hp = a.maxHp;
				a.spawnGrace = global.INV_AI.grace;
				scatterInvadersFromSpawn(a);
				spawnShockwave(a.x, a.y, 70, "#4ddb8f");
			}
			continue;
		}
		if (a.spawnGrace > 0) a.spawnGrace = max(0, a.spawnGrace - dt);
		if (!a.isPlayer) applyBotProgress(a);
		tickAgentTimers(a, dt);
		// Pasivas / IA de herramientas de rol (el jugador coloca las suyas a mano)
		if (!a.isPlayer && (a.role == "scout" || a.role == "harvester")) {
			botUseTool(a);
		} else if (a.role == "engineer") {
			a.healAuraTimer -= dt;
			if (a.healAuraTimer <= 0) {
				a.healAuraTimer = 1.25;
				var healedHp = 0, fixedHp = 0, kA = runLv(a, "en_aura"), E = global.ROLE_TUNING.engineer;
				for (var k = 0; k < array_length(ag); k++) { var al = ag[k];
					if (al.team == a.team && al.respawnTimer <= 0 && al.hp < al.maxHp && dist(a.x, a.y, al.x, al.y) < 175 * (1 + 0.12 * kA)) {
						var add = min(al.maxHp - al.hp, 9 * (1 + E.auraHealPerLv * kA));
						al.hp += add;
						if (al != a) healedHp += add;
					} }
				var rep = E.repairRate * 1.25 * (1 + E.auraRepairPerLv * kA);
				var hurt = [], lists = [ST.organs, ST.beacons, ST.collectors];
				for (var L = 0; L < 3; L++) { var arr = lists[L];
					for (var q = 0; q < array_length(arr); q++) { var s = arr[q];
						if (s.team == a.team && s.hp > 0 && s.hp < s.maxHp && dist(a.x, a.y, s.x, s.y) < 200) array_push(hurt, s); } }
				array_sort(hurt, function(u, v) { return u.hp / u.maxHp - v.hp / v.maxHp; });
				for (var hh = 0; hh < min(array_length(hurt), E.repairTargets); hh++) { var sh = hurt[hh], ad = min(sh.maxHp - sh.hp, rep); sh.hp += ad; fixedHp += ad; }
				if (a.isPlayer) { var XE = global.RUN_TUNING.xp.engineer; gainXp(a, healedHp * XE.heal + fixedHp * XE.repair, "engineer"); }
			}
		}
		runTickAgent(a, dt);
		if (a.isPlayer && a.role == "engineer") engineerDepositToWarehouse(a);
		intent.x = 0; intent.y = 0; intent.fire = false;
		if (a.isPlayer) readPlayerIntent(a, intent);
		else {   // los bots deciden unas 30 veces por segundo y entre medias mantienen la decisión
			a._th += dt;
			if (a._th >= 0.03) { thinkBotIntent(a, min(a._th, 0.05), intent); a._th = 0; a._ix = intent.x; a._iy = intent.y; a._if = intent.fire; }
			else { intent.x = a._ix; intent.y = a._iy; intent.fire = a._if; }
			bot_desatasca(a, intent, dt);
		}
		var moveX = intent.x, moveY = intent.y, wantsFire = intent.fire;
		var mLen = point_distance(0, 0, moveX, moveY);
		if (mLen > 1) { moveX /= mLen; moveY /= mLen; }
		var topSpeed = a.baseSpeed * getSpeedMult(a);
		if (kitOf(a.race) == "parasite" && a.skillActive > 0) topSpeed *= 1.38;
		if (a.slowUntil > current_time) topSpeed *= 0.55;
		var hasInput = moveX != 0 || moveY != 0;
		var accel = (hasInput ? 11.5 : 8.5) / sqrt(a.mass);
		if (a.dashTimer > 0) accel *= 0.2;
		var kAcc = 1 - exp(-accel * dt);
		a.vx += (moveX * topSpeed - a.vx) * kAcc;
		a.vy += (moveY * topSpeed - a.vy) * kAcc;
		if (a.fly != undefined) {
			var fl = a.fly; fl.t += dt; a.vx = fl.vx; a.vy = fl.vy;
			// si fuera a caer dentro de una pieza sólida, planea un poco más hasta pasarla
			var blocked = false;
			if (fl.t >= fl.time && fl.t < fl.time + fl.extra) {
				var fy = a.y + a.radius * 0.45, pf = solids_free(a.x, fy, a.radius * 0.72);
				blocked = point_distance(pf.x, pf.y, a.x, fy) > 2;
			}
			if (fl.t >= fl.time && !blocked) { a.fly = undefined; a._fly = false; a.vx *= 0.35; a.vy *= 0.35; spawnShockwave(a.x, a.y, 45, "#f9b778"); }
		}
		var lim0 = a.radius + 20, lim1 = global.WORLD_SIZE - a.radius - 20;
		var nxp = a.x + a.vx * dt, nyp = a.y + a.vy * dt, hit = 0;
		if (nxp < lim0) { nxp = lim0; if (a.vx < 0) { hit = max(hit, -a.vx); a.vx = -a.vx * 0.45; } }
		else if (nxp > lim1) { nxp = lim1; if (a.vx > 0) { hit = max(hit, a.vx); a.vx = -a.vx * 0.45; } }
		if (nyp < lim0) { nyp = lim0; if (a.vy < 0) { hit = max(hit, -a.vy); a.vy = -a.vy * 0.45; } }
		else if (nyp > lim1) { nyp = lim1; if (a.vy > 0) { hit = max(hit, a.vy); a.vy = -a.vy * 0.45; } }
		a.x = nxp; a.y = nyp;
		if (hit > 220 && a.isPlayer) { sfx_play("bounce"); ST.screenShake = min(12, ST.screenShake + 2); }
		var tr = sget(a.custom, "trail", "none");
		if (tr != "none" && point_distance(0, 0, a.vx, a.vy) > 65 && random(1) < 0.35) {
			var trObj = arr_find_by(global.TRAILS_CATALOG, "id", tr) ?? global.TRAILS_CATALOG[1];
			array_push(ST.trailParticles, { x: a.x - cos(a.angle) * a.radius * 0.7 + (random(1) - 0.5) * 10, y: a.y - sin(a.angle) * a.radius * 0.7 + (random(1) - 0.5) * 10,
				id: trObj.id, size: 11, color: trObj.color, life: 0.6, maxLife: 0.6 });
		}
		if (wantsFire && a.fireTimer <= 0) {
			a.fireTimer = a.fireRate;
			fireBullet(a, a.angle, a.bulletDmg);
			runFireExtras(a);
			if (kitOf(a.race) == "amoeba" && a.skillActive > 0) { fireBullet(a, a.angle - 0.24, a.bulletDmg * 0.75); fireBullet(a, a.angle + 0.24, a.bulletDmg * 0.75); }
		}
		var ownMother = mother_of(a.team);
		if (a.cargo > 0) {
			for (var o = 0, _q37 = ST.organs; o < array_length(_q37); o++) { var col = _q37[o];
				if (col.type != "colony" || col.team != a.team || col.hp <= 0) continue;
				if (dist(a.x, a.y, col.x, col.y) <= global.STRUCT_RADIUS.colony + a.radius + 26) {
					var rd = global.ROLES[$ a.role] ?? global.ROLES.hunter;
					var np = min(a.cargo, a.nodeCargo);
					var raw = floor((a.cargo - np) * rd.depositBonus * (1 + 0.06 * runLv(a, "hv_pack"))) + floor(np);
					var dep = floor(raw * colonyDepositEff(a.team));
					a.cargo = 0; a.nodeCargo = 0; col._dep = ST.timeElapsed;
					ownMother.biomass += dep;
					spawnShockwave(col.x, col.y, 70, "#f3c349");
					addFloatingText(a.x, a.y - 34, "+" + string(dep) + " (COLONIA)", "#f3c349");
					if (a.isPlayer) { ST.stats.bioDeposited += dep; updateQuestProgress("q_bio", dep); trackProgressEvent("deposit", dep); sfx_play("deposit"); }
					break;
				}
			}
		}
		if (dist(a.x, a.y, ownMother.x, ownMother.y) <= ownMother.radius + a.radius + 26) {
			if (a.cargo > 0) deposit_to_mother(a, ownMother);
			if (a.isPlayer && array_length(a.carriedEggs) > 0) {
				for (var e = 0; e < array_length(a.carriedEggs); e++) { array_push(PF.inventory.eggs, a.carriedEggs[e]); pushToast("🥚 ¡" + a.carriedEggs[e].name + " asegurado para tu Hábitat!"); }
				addFloatingText(a.x, a.y - 52, "+" + string(array_length(a.carriedEggs)) + " HUEVO(S)!", "#f3c349");
				a.carriedEggs = []; saveProfile(); sfx_play("win");
			}
		}
	}
	perf("a:agentes"); resolveCollisions(dt); perf("a:choques");
	var p = runPlayer();
	if (p != undefined) { ST.camera.x += (p.x - ST.camera.x) * min(1, 8 * dt); ST.camera.y += (p.y - ST.camera.y) * min(1, 8 * dt); }
	if (ST.screenShake > 0) ST.screenShake = max(0, ST.screenShake - 24 * dt);
}
function mobMass(m) { return max(0.5, power(m.radius / 22, 2)); }
function resolveCollisions(dt) {
	var ags = [];
	for (var q = 0, _q38 = ST.agents; q < array_length(_q38); q++) if (_q38[q].respawnTimer <= 0 && _q38[q].fly == undefined) array_push(ags, _q38[q]);
	var n = array_length(ags);
	for (var i = 0; i < n; i++) { var a = ags[i];
		for (var j = i + 1; j < n; j++) { var b = ags[j];
			var dx = b.x - a.x, dy = b.y - a.y, d = point_distance(0, 0, dx, dy), minD = a.radius + b.radius + 2;
			if (d <= 0 || d >= minD) continue;
			var nx = dx / d, ny = dy / d, ia = 1 / a.mass, ib = 1 / b.mass, sum = ia + ib, pen = minD - d;
			a.x -= nx * pen * ia / sum; a.y -= ny * pen * ia / sum;
			b.x += nx * pen * ib / sum; b.y += ny * pen * ib / sum;
			var closing = (a.vx - b.vx) * nx + (a.vy - b.vy) * ny;
			if (closing > 0) { var imp = 1.55 * closing / sum; a.vx -= imp * ia * nx; a.vy -= imp * ia * ny; b.vx += imp * ib * nx; b.vy += imp * ib * ny; }
			if (a.team != b.team) {
				var bs = 5 + max(0, closing) * 0.025;
				if (!(a.ramCd > 0)) { damageAgent(a, bs * (b.dashTimer > 0 ? 1.8 : 1) * (0.8 + 0.2 * b.mass), b); a.ramCd = 0.35; }
				if (!(b.ramCd > 0)) { damageAgent(b, bs * (a.dashTimer > 0 ? 1.8 : 1) * (0.8 + 0.2 * a.mass), a); b.ramCd = 0.35; }
			}
		} }
	// 1.9.37: las Madres y las construcciones ya no empujan: todos las saltan (ver obstacleAt)
	// por columnas tan anchas como el par más grande: solo se comparan los vecinos
	var ms = ST.mobs, nm = array_length(ms), rmax = 20;
	for (var i0 = 0; i0 < nm; i0++) rmax = max(rmax, ms[i0].radius);
	var cw = rmax * 2, ncol = ceil(global.WORLD_SIZE / cw) + 2, cols = array_create(ncol, undefined);
	for (var i1 = 0; i1 < nm; i1++) { var mz = ms[i1]; if (mz.hp <= 0) continue; var ci = clamp(floor(mz.x / cw), 0, ncol - 1); if (cols[ci] == undefined) cols[ci] = [mz]; else array_push(cols[ci], mz); }
	for (var cc = 0; cc < ncol; cc++) {
		if (cols[cc] == undefined) continue;
		var own = array_length(cols[cc]);
		ms = (cc + 1 < ncol && cols[cc + 1] != undefined) ? array_concat(cols[cc], cols[cc + 1]) : cols[cc];
		nm = array_length(ms);
	for (var i2 = 0; i2 < own; i2++) { var ma = ms[i2];
		if (ma.hp <= 0) continue;
		for (var j2 = i2 + 1; j2 < nm; j2++) { var mb = ms[j2];
			if (mb.hp <= 0) continue;
			var mD = ma.radius + mb.radius, ddx = mb.x - ma.x, ddy = mb.y - ma.y;
			if (abs(ddx) > mD || abs(ddy) > mD) continue;
			var dd = point_distance(0, 0, ddx, ddy);
			if (dd <= 0 || dd >= mD) continue;
			var nnx = ddx / dd, nny = ddy / dd, iia = 1 / mobMass(ma), iib = 1 / mobMass(mb), ss = iia + iib, pp = (mD - dd) * 0.6;
			ma.x -= nnx * pp * iia / ss; ma.y -= nny * pp * iia / ss;
			mb.x += nnx * pp * iib / ss; mb.y += nny * pp * iib / ss; } } }
	var pets = [];
	for (var pq = 0, _q39 = ST.battlePets; pq < array_length(_q39); pq++) if (_q39[pq].hp > 0) array_push(pets, _q39[pq]);
	for (var pi2 = 0; pi2 < array_length(pets); pi2++) { var pt = pets[pi2];
		for (var k3 = 0; k3 < n; k3++) { var a4 = ags[k3];
			var dx4 = pt.x - a4.x, dy4 = pt.y - a4.y, d4 = point_distance(0, 0, dx4, dy4), minD4 = pt.size + a4.radius;
			if (d4 <= 0 || d4 >= minD4) continue;
			var nx4 = dx4 / d4, ny4 = dy4 / d4, pen4 = minD4 - d4;
			pt.x += nx4 * pen4; pt.y += ny4 * pen4; pt.vx += nx4 * 40; pt.vy += ny4 * 40; } }
	for (var i3 = 0; i3 < array_length(pets); i3++) for (var j3 = i3 + 1; j3 < array_length(pets); j3++) {
		var pa = pets[i3], pb = pets[j3];
		var dx5 = pb.x - pa.x, dy5 = pb.y - pa.y, d5 = point_distance(0, 0, dx5, dy5), minD5 = pa.size + pb.size + 4;
		if (d5 <= 0 || d5 >= minD5) continue;
		var nx5 = dx5 / d5, ny5 = dy5 / d5, pen5 = (minD5 - d5) * 0.5;
		pa.x -= nx5 * pen5; pa.y -= ny5 * pen5; pb.x += nx5 * pen5; pb.y += ny5 * pen5; }
}

// ---------- Madres y estructuras ----------
function checkMotherEvolution(mother, label) {
	while (mother.stage < 5 && mother.biomass >= global.MOTHER_STAGES[mother.stage].reqBio) {
		mother.stage++;
		var st = global.MOTHER_STAGES[mother.stage - 1];
		var hpGain = st.maxHp - mother.maxHp;
		mother.maxHp = st.maxHp; mother.hp += hpGain; mother.radius = st.radius; mother.depositPulse = 1.0;
		spawnShockwave(mother.x, mother.y, mother.radius + 90, "#f3c349");
		addFloatingText(mother.x, mother.y - mother.radius - 20, label + ": ETAPA " + string(mother.stage) + "!", "#f3c349");
		if (mother.team == "ally") sfx_play("win");
	}
}
function updateMothersAndOrgans(dt) {
	checkMotherEvolution(ST.allyMother, "MADRE ALIADA");
	checkMotherEvolution(ST.enemyMother, "MADRE RIVAL");
	var moms = [ST.allyMother, ST.enemyMother];
	for (var mi = 0; mi < 2; mi++) {
		var m = moms[mi];
		m.breathePhase += dt * (2.2 + m.stage * 0.45);
		m.orbitAngle += dt * (0.7 + m.stage * 0.25);
		if (m.depositPulse > 0) m.depositPulse = max(0, m.depositPulse - dt * 2.4);
		if (m.hitFlash > 0) m.hitFlash = max(0, m.hitFlash - dt * 3.0);
		if (m.shield > 0) m.shield = max(0, m.shield - dt);
		var closest = undefined, bestD = 520;
		for (var i = 0, _q40 = ST.agents; i < array_length(_q40); i++) { var a = _q40[i]; if (a.respawnTimer > 0) continue; var d = dist(m.x, m.y, a.x, a.y); if (d < bestD) { bestD = d; closest = a; } }
		if (closest != undefined) m.eyeAngle = arctan2(closest.y - m.y, closest.x - m.x);
		{   // 1.9.32: defensa desde la etapa 1 (débil en 1-2) y alcance que cubre el disparo del jugador
			var weak = m.stage < 3;
			m.turretTimer -= dt;
			if (m.turretTimer <= 0) {
				m.turretTimer = weak ? 2.0 : 1.25;
				var target = undefined;
				for (var j = 0, _q41 = ST.agents; j < array_length(_q41); j++) { var aa = _q41[j]; if (aa.team != m.team && aa.respawnTimer <= 0 && !(aa.spawnGrace > 0) && dist(m.x, m.y, aa.x, aa.y) < m.radius + 580) { target = aa; break; } }
				if (target != undefined) {
					var ang = arctan2(target.y - m.y, target.x - m.x);
					array_push(ST.bullets, { x: m.x + cos(ang) * m.radius, y: m.y + sin(ang) * m.radius, vx: cos(ang) * 480, vy: sin(ang) * 480,
						team: m.team, ownerId: "mother_" + m.team, src: m, dmg: weak ? 10 : 22, radius: 8, color: m.team == "ally" ? "#4fc1ee" : "#ff576d", life: 1.3, siege: false, isInfector: false });
				}
			}
		}
	}
	var SB = global.SPECIAL_BUILDS, E = global.ROLE_TUNING.engineer;
	org_tick(dt);
	for (var _q42 = ST.organs, oi = array_length(_q42) - 1; oi >= 0; oi--) {
		var org = _q42[oi];
		org.timer -= dt;
		if (sget(org, "aggroT", 0) > 0) org.aggroT -= dt;
		if (org.hitFlash > 0) org.hitFlash = max(0, org.hitFlash - dt);
		if (org.depositPulse > 0) org.depositPulse = max(0, org.depositPulse - dt * 2.2);
		if (org.life != undefined) { org.life -= dt; if (org.life <= 0) org.hp = 0; }
		if (sget(org, "_tiro", 0) > 0) { org._tiro -= dt; if (org._tiro <= 0 && org.hp > 0 && org._bl.hp > 0) torre_dispara(org, org._bl); }
		if (org.timer <= 0) {
			if (org.type == "turret") {
				var ojo = sget(org, "guardian", false);
				org.timer = ojo ? SB.heavy.interval : (org.boosted ? 0.85 : 1.1);
				if (org[$ "_an"] != undefined) { org.timer = 0.2; continue; }   // mientras camina no dispara
				var tRange = (ojo ? SB.heavy.range : 340) * (org.team == "ally" ? 1 + 0.04 * runTeamLv("en_sharp") : 1) * org_range(org);
				var tg = undefined;
				for (var k = 0, _q43 = ST.agents; k < array_length(_q43); k++) { var ta = _q43[k]; if (ta.team != org.team && ta.respawnTimer <= 0 && dist(org.x, org.y, ta.x, ta.y) < tRange) { tg = ta; break; } }
				// 1.9.32: sin nadie a tiro, responde a quien la está golpeando desde fuera
				if (tg == undefined && sget(org, "aggroT", 0) > 0) { var ag2 = agent_by_id(org.aggroId);
					if (ag2 != undefined && ag2.team != org.team && !(ag2.respawnTimer > 0) && !(ag2.spawnGrace > 0) && dist(org.x, org.y, ag2.x, ag2.y) < 640) tg = ag2; }
				if (tg != undefined) {
					if (ojo) { org._ata = ST.timeElapsed; org._tiro = 4 / 14; org._bl = tg; org._afila = ((round(arctan2(tg.y - org.y + 40, tg.x - org.x) / (pi / 3)) mod 6) + 6) mod 6; }   // el disparo sale en el cuarto cuadro
					else torre_dispara(org, tg);
				}
			} else if (org.type == "heal") {
				org.timer = 1.0;
				var nHeal = count_organs(org.team, "heal");
				var healK = org_power(org) * (1 + E.healStack * (nHeal - 1)) / max(1, nHeal);
				for (var h = 0, _q44 = ST.agents; h < array_length(_q44); h++) { var ha = _q44[h];
					if (ha.team == org.team && ha.respawnTimer <= 0 && dist(org.x, org.y, ha.x, ha.y) < org_reach(org)) {
						if (ha.hp < ha.maxHp) org._cure = ST.timeElapsed;
						ha.hp = min(ha.maxHp, ha.hp + 16 * healK); } }
			} else if (org.type == "colony" && sget(org, "expanded", false)) {
				org.timer = 5.5;
				var cnt = 0;
				for (var q = 0, _q45 = ST.minions; q < array_length(_q45); q++) if (_q45[q].team == org.team && _q45[q].squadOwnerId == undefined) cnt++;
				if (cnt < 16) spawnAuxMinion(org);
			}
		}
		if (org.hp <= 0) {
			if (org.type == "warehouse" && org.storedBiomass > 0) { var spill = floor(org.storedBiomass); if (spill > 0) spawnBiomassOrb(org.x, org.y, spill, 0, 0); }
			var big = org.type == "colony" || org.type == "warehouse";
			spawnParticles(org.x, org.y, org.team == "ally" ? "#4fc1ee" : "#ff576d", big ? 18 : 8, 150);
			spawnShockwave(org.x, org.y, big ? 110 : 50, "#ff576d");
			if (org.team == "ally" && org.life == undefined) addFloatingText(org.x, org.y - 24, big ? "¡COLONIA DESTRUIDA!" : "¡ESTRUCTURA DESTRUIDA!", "#ff576d");
			array_delete(_q42, oi, 1);
		}
	}
	var am = ST.allyMother, em = ST.enemyMother;
	am.hp = max(0, am.hp); em.hp = max(0, em.hp);
	if (ST.nexus != undefined) return;   // ya se está mostrando la caída
	if (am.hp <= 0 && am.diedByInvader) startNexus(am, [false, "COLONIA EXTINTA", "Los invasores destruyeron tu Célula Madre."]);
	else if (em.hp <= 0 && em.diedByInvader) startNexus(em, [false, "¡EMPATE!", "Los invasores acabaron con la Madre rival. No fue tu victoria: cobras un tercio de la recompensa.", true]);
	else if (em.hp <= 0) startNexus(em, [true, "¡DESTRUCCIÓN TOTAL!", "Erradicaste la Célula Madre enemiga."]);
	else if (am.hp <= 0) startNexus(am, [false, "COLONIA EXTINTA", "Tu Célula Madre fue destruida."]);
	else if (am.stage == 5) { ST.evoCountdown -= dt; if (ST.evoCountdown <= 0) finishMatch(true, "¡EVOLUCIÓN COMPLETADA!", "Tu Célula Madre alcanzó la Mitosis Final."); }
	else if (em.stage == 5) finishMatch(false, "EVOLUCIÓN RIVAL", "El organismo enemigo completó su mitosis.");
}
/// Disparo de una torre; el del ojo defensor sale de la punta del tentáculo
function torre_dispara(o, tg) {
	var SB = global.SPECIAL_BUILDS.heavy, ojo = sget(o, "guardian", false), oy = o.y - (ojo ? 40 : 0), an = arctan2(tg.y - oy, tg.x - o.x);
	array_push(ST.bullets, { x: o.x, y: oy, vx: cos(an) * 510, vy: sin(an) * 510, team: o.team, ownerId: "organ", src: o,
		dmg: (ojo ? SB.dmg : (o.boosted ? 22 : 18)) * (o.team == "ally" ? 1 + global.ROLE_TUNING.engineer.sharpDmgPerLv * runTeamLv("en_sharp") : 1) * org_power(o),
		radius: ojo ? 8 : 6, color: (ojo && o.team == "enemy") ? "#ff8a50" : "#4fc1ee", life: max(ojo ? 1.15 : 1.0, dist(o.x, oy, tg.x, tg.y) / 510 + 0.25), siege: false, isInfector: false });
}
function minion_new(xx, yy, team) {
	return { id: "minion_" + string(ST.minionSeq), x: xx, y: yy, vx: 0, vy: 0, team: team, hp: 55, maxHp: 55, radius: 12, fireTimer: 0.8,
		squadOwnerId: undefined, squadRole: undefined, squadRecruitPending: false, cargo: 0, maxCargo: 40, followSlot: 0, name: "minion", hintCd: 0, nodeCargo: 0 };
}

// ---------- IA rival ----------
function updateEnemyAI(dt) {
	if (sget(global.tut, "active", false)) return;
	var diff = global.DIFFICULTIES[$ ST.difficulty] ?? global.DIFFICULTIES.normal;
	var em = ST.enemyMother;
	em.aiDecisionTimer -= dt;
	if (em.aiDecisionTimer <= 0) {
		em.aiDecisionTimer = max(4.0, 9.0 * diff.aiInterval);
		var maxH = diff.waveSize, cur = 0;   // equipos parejos: 4 contra 4
		for (var i = 0, _q46 = ST.agents; i < array_length(_q46); i++) if (_q46[i].team == "enemy") cur++;
		if (cur < maxH) {
			var races = ["virus", "parasite", "leukocyte", "amoeba", "fungus"], roles = ["hunter", "harvester", "scout", "engineer"];
			var er = races[cur mod 5];
			array_push(ST.agents, createAgent({ id: "enemy_bot_" + string(current_time) + string(irandom(999)), name: "Cazador-0" + string(cur + 1), team: "enemy", race: er, role: roles[cur mod 4],
				custom: { race: er, skin: "classic", trail: "none", colorId: "race" }, x: global.ENEMY_BASE.x - 100, y: global.ENEMY_BASE.y + 100 }));
		}
	}
	updateRivalRaid(dt);
	updateEnemySquadAI(dt);
}
function enemySquadRole(owner, slot) {
	if (owner.role == "engineer") return "harvester";
	if (owner.role == "harvester") return slot == 0 ? "harvester" : "hunter";
	if (owner.role == "scout") return slot == 0 ? "hunter" : "harvester";
	return "hunter";
}
function enemy_build_at(owner, type, cost, ox, oy) {
	var mother = ST.enemyMother;
	if (mother.biomass < cost) return false;
	var xx = clamp(mother.x + ox, 100, global.WORLD_SIZE - 100), yy = clamp(mother.y + oy, 100, global.WORLD_SIZE - 100);
	for (var i = 0, _q47 = ST.organs; i < array_length(_q47); i++) if (_q47[i].hp > 0 && dist(_q47[i].x, _q47[i].y, xx, yy) < 82) return false;
	mother.biomass -= cost;
	createStructure(type, "enemy", xx, yy, owner);
	return true;
}
function ensureEnemyEngineerEconomy(owner) {
	if (owner == undefined || owner.team != "enemy" || owner.role != "engineer") return;
	var mother = ST.enemyMother;
	if (mother.stage < 2 || dist(owner.x, owner.y, mother.x, mother.y) > 520) return;
	if (count_organs("enemy", "colony") == 0) {
		var spots = [[-250, 170], [-170, 250], [-150, 110], [-150, -110], [150, 110], [150, -110]];   // con sitio para ampliarla
		for (var i = 0; i < 6; i++) if (enemy_build_at(owner, "colony", 85, spots[i][0], spots[i][1])) return;
		return;
	}
	if (getEngineerWarehouse(owner) == undefined) {
		var sp2 = [[105, 15], [-105, 15], [-15, -105], [-15, 105]];
		for (var j = 0; j < 4; j++) if (enemy_build_at(owner, "warehouse", global.SPECIAL_BUILDS.warehouse.cost, sp2[j][0], sp2[j][1])) return;
	}
}
function updateEnemySquadAI(dt) {
	var em = ST.enemyMother;
	em.squadRecruitTimer = max(0, sget(em, "squadRecruitTimer", 0) - dt);
	if (em.squadRecruitTimer > 0) return;
	em.squadRecruitTimer = 1.6;
	for (var i = 0, _q48 = ST.agents; i < array_length(_q48); i++) {
		var owner = _q48[i];
		if (owner.team != "enemy" || owner.hp <= 0 || owner.respawnTimer > 0) continue;
		ensureEnemyEngineerEconomy(owner);
		var current = squadMinionsFor(owner);
		if (array_length(current) >= global.SQUAD_MINION_MAX) continue;
		var cand = undefined, best = 205;
		for (var j = 0, _q49 = ST.minions; j < array_length(_q49); j++) { var mn = _q49[j];
			if (mn.team != "enemy" || mn.hp <= 0 || mn.squadOwnerId != undefined || mn.squadRecruitPending) continue;
			var d = dist(owner.x, owner.y, mn.x, mn.y);
			if (d < best) { best = d; cand = mn; } }
		if (cand != undefined) recruitMinion(cand, owner, enemySquadRole(owner, array_length(current)));
	}
}

// ---------- mobs y minions ----------
function updateMobsAndMinions(dt) {
	updateMapHazards(dt);
	var motherLvl = max(ST.allyMother.stage, ST.enemyMother.stage);
	if (ST.threat < 2 && motherLvl >= 2) { ST.threat = 2; ST.invTimer = 3; }
	if (motherLvl > ST.threat) { ST.threat = motherLvl; ST.invTimer = min(ST.invTimer, 3); }
	if (ST.threat >= 2) {
		ST.invTimer -= dt;
		if (ST.invTimer <= 0) {
			ST.invTimer = 50;
			spawnInvaderWave(ST.threat);
			ST.waveNum++;
			if (ST.waveNum mod 2 == 0) ST.threat++;
		}
	}
	var mms = [ST.allyMother, ST.enemyMother];
	for (var mmi = 0; mmi < 2; mmi++) if (mms[mmi] != undefined && mms[mmi].invRelief > 0) mms[mmi].invRelief = max(0, mms[mmi].invRelief - dt);
	if (apexActive()) {
		var hasApex = false;
		for (var ai = 0, _q50 = ST.mobs; ai < array_length(_q50); ai++) if (_q50[ai].apex) { hasApex = true; break; }
		if (!hasApex) { ST.apexTimer -= dt; if (ST.apexTimer <= 0) { ST.apexTimer = global.APEX_RESPAWN; spawnApex(); } }
	}
	ST.mobSpawnTimer -= dt;
	if (ST.mobSpawnTimer <= 0) { ST.mobSpawnTimer = 5.5; mapRespawnTick(); }
	ST.guardTimer -= dt;
	if (ST.guardTimer <= 0) { ST.guardTimer = 45; spawnGuardInvaders(false); }
	var W = global.WORLD_SIZE;
	// lo que cada agente ofrece como blanco se calcula una vez, no por cada criatura
	var AG = [], AR = [];
	for (var k0 = 0, _q51 = ST.agents; k0 < array_length(_q51); k0++) { var a0 = _q51[k0]; if (a0.respawnTimer > 0 || a0.spawnGrace > 0) continue; array_push(AG, a0); array_push(AR, (0.85 + getCargoRatio(a0) * 0.45) * a0.stealth); }
	var nAG = array_length(AG), pLv = pressureLevel();
	var TD = ST.agents, nTd = array_length(TD), lejP = point_distance(0, 0, view_w(), view_h()) / 2 / ST.camera.zoom + 320;
	var dt0 = dt;
	for (var _q52 = ST.mobs, i = array_length(_q52) - 1; i >= 0; i--) {
		if (i >= array_length(_q52)) continue;
		var m = _q52[i];
		if (m.hp <= 0) { array_delete(_q52, i, 1); continue; }
		// las criaturas lejos de todos (nunca en pantalla) avanzan unas 20 veces por segundo, con el tiempo acumulado
		dt = dt0; m._quieto = false;
		if (m._lej) {
			m._ac += dt0;
			if (m._ac < 0.045 && m.threat == undefined && m.fleeTimer <= 0 && m.warT <= 0) { m._quieto = true; continue; }
			dt = min(m._ac, 0.1);
		}
		m._ac = 0;
		updateCellAnim(m.anim, dt);
		if (m.fireTimer > 0) m.fireTimer = max(0, m.fireTimer - dt);
		if (m.contactCd > 0) m.contactCd -= dt;
		if (m.pLvl != pLv) applyMobPressure(m);
		if (m.entering) {
			var mom = m.entryTarget ?? m.mother;
			var eAng = arctan2(mom.y - m.y, mom.x - m.x), eSp = max(m.speed, 160) * 1.15;
			m.angle = eAng; m.vx = cos(eAng) * eSp; m.vy = sin(eAng) * eSp;
			m.x += m.vx * dt; m.y += m.vy * dt;
			var lim = m.radius + 30;
			if (m.x >= lim && m.x <= W - lim && m.y >= lim && m.y <= W - lim) { m.entering = false; spawnShockwave(m.x, m.y, m.radius * 3, m.color); }
			continue;
		}
		m._lej = !(m.type == "invader" || m.apex || m.special != undefined || m.infected);
		if (m._lej) { var lx = m.x, ly = m.y, lr = m.aggroRange * 1.6 + 260; for (var k1 = 0; k1 < nTd; k1++) if (point_distance(lx, ly, TD[k1].x, TD[k1].y) < (TD[k1].isPlayer ? max(lr, lejP) : lr)) { m._lej = false; break; } }
		if (m.infected) m.infectTimer -= dt;
		var targetAgent = undefined, isInvM = m.type == "invader";
		if (m.ignoreT > 0) m.ignoreT -= dt;
		if (m.scatterT > 0) m.scatterT -= dt;
		if (m.behavior != "neutral") {
			var bestD = m.aggroRange, isInv = m.type == "invader";
			var mxx = m.x, myy = m.y, aggro = bestD;
			for (var k = 0; k < nAG; k++) { var a = AG[k];   // 1.5.33: nadie persigue a quien acaba de reaparecer
				var d = point_distance(mxx, myy, a.x, a.y);
				if (d >= bestD || d >= aggro * AR[k] || a.respawnTimer > 0 || (isInv && !invaderMayTarget(m, a))) continue;
				bestD = d; targetAgent = a; }
			// quien lo golpea manda sobre la cercanía, aunque esté fuera de su radio o de sus correas
			var hunted = m.threat != undefined ? updateAggro(m, dt) : undefined;
			if (hunted != undefined) targetAgent = hunted;
			if (isInv) m.chaseId = targetAgent != undefined ? targetAgent.id : undefined;
			if (targetAgent != undefined) { if (m._aggro == 0) m._aggro = 1; if (targetAgent.isPlayer) m._alJug = ST.timeElapsed; } else m._aggro = 0;
		}
		if (m.special != undefined) mobSpecialAI(m, targetAgent, dt);
		if (isInvM) updateInvaderObjective(m, targetAgent, dt);
		if (isInvM || m.warT > 0) invaderWar(m, targetAgent, dt);
		else if (!m.apex && m.warCd > 0) m.warCd = max(0, m.warCd - dt);
		var foe = m.apex ? apexDuel(m, targetAgent, dt) : undefined;
		if (foe != undefined) {   // sin rivales a la vista: encara al invasor y le planta cara
			m.angle = arctan2(foe.y - m.y, foe.x - m.x);
			var go = (dist(m.x, m.y, foe.x, foe.y) > m.radius + foe.radius + 40 && dist(m.x, m.y, m.homeX, m.homeY) < 680) ? 1 : 0;
			m.vx += (cos(m.angle) * m.speed * go - m.vx) * 4 * dt; m.vy += (sin(m.angle) * m.speed * go - m.vy) * 4 * dt;
			m.x = clamp(m.x + m.vx * dt, m.radius + 30, W - m.radius - 30); m.y = clamp(m.y + m.vy * dt, m.radius + 30, W - m.radius - 30);
		} else if (m.behavior == "neutral") {
			if (m.skittish > 0 && m.fleeTimer <= 0) mobSkitter(m);
			if (m.fleeTimer > 0) {
				m.fleeTimer -= dt;
				m.vx += (cos(m.angle) * m.speed * 1.45 - m.vx) * 6 * dt;
				m.vy += (sin(m.angle) * m.speed * 1.45 - m.vy) * 6 * dt;
			} else {
				m.wanderTimer -= dt;
				if (m.wanderTimer <= 0) {
					m.wanderTimer = 1.6 + random(2.4);
					var toHome = dist(m.x, m.y, m.homeX, m.homeY);
					m.angle = toHome > 340 ? ruta_ang(m, m.homeX, m.homeY, m.radius) : random(TAU);
				}
				m.vx += (cos(m.angle) * m.speed * 0.55 - m.vx) * 4 * dt;
				m.vy += (sin(m.angle) * m.speed * 0.55 - m.vy) * 4 * dt;
			}
		} else if (m.charge != undefined && targetAgent != undefined && (m.aggroT > 0 || dist(m.x, m.y, m.homeX, m.homeY) < 760)) {
			mobChargeAI(m, targetAgent, dt);
		} else if (targetAgent != undefined && ((m.type == "invader" && !m.guard) || m.aggroT > 0 || dist(m.x, m.y, m.homeX, m.homeY) < 680)) {
			var ang = arctan2(targetAgent.y - m.y, targetAgent.x - m.x);
			m.angle = ang;
			var dT = dist(m.x, m.y, targetAgent.x, targetAgent.y);
			var desired = m.type == "invader" ? m.radius + 15 : (m.behavior == "boss" ? 175 : 135);
			var dirMult = dT > desired ? 1 : -0.25;
			var anda = dirMult > 0 ? ruta_anda(m, targetAgent.x, targetAgent.y, m.radius, dt) : ang;   // apunta a su presa, pero rodea los bosques
			m.vx += (cos(anda) * m.speed * dirMult - m.vx) * 5 * dt;
			m.vy += (sin(anda) * m.speed * dirMult - m.vy) * 5 * dt;
			if (m.fireTimer <= 0) { m.fireTimer = m.fireRate; mobFire(m, ang); }
		} else if (m.type == "invader" && m.forage != undefined && sget(m.forage, "hp", 1) != 0) {
			var ang2 = ruta_anda(m, m.forage.x, m.forage.y, m.radius, dt);
			m.angle = ang2;
			m.vx += (cos(ang2) * m.speed * 0.9 - m.vx) * 4 * dt;
			m.vy += (sin(ang2) * m.speed * 0.9 - m.vy) * 4 * dt;
		} else {
			if (m.chState != 0) m.chState = 0;
			var toHome2 = dist(m.x, m.y, m.homeX, m.homeY);
			var stopD = (m.type == "invader" && m.mother != undefined && !m.retreating && !(m.centerRaid != undefined && m.centerRaid.t > 0)) ? m.mother.radius + m.radius + 8 : 60;
			if (toHome2 > stopD) {
				m.angle = ruta_anda(m, m.homeX, m.homeY, m.radius, dt);
				m.vx += (cos(m.angle) * m.speed * 0.6 - m.vx) * 4 * dt;
				m.vy += (sin(m.angle) * m.speed * 0.6 - m.vy) * 4 * dt;
			} else { var mfr = power(0.9, dt * 60); m.vx *= mfr; m.vy *= mfr; }
		}
		// 1.9.32: de vuelta en su zona y sin atacante, el salvaje herido se recupera
		if (m.provoked && targetAgent == undefined && !(m.aggroT > 0) && m.type != "invader" && dist(m.x, m.y, m.homeX, m.homeY) < 90) {
			m.hp = min(m.maxHp, m.hp + m.maxHp * 0.1 * dt);
			if (m.hp >= m.maxHp) m.provoked = false;
		}
		if (foe == undefined) {
			m.x = clamp(m.x + m.vx * dt, m.radius + 30, W - m.radius - 30);
			m.y = clamp(m.y + m.vy * dt, m.radius + 30, W - m.radius - 30);
		}
		if (m.type == "invader") {
			var moms = [ST.allyMother, ST.enemyMother];
			for (var mi = 0; mi < 2; mi++) { var mo = moms[mi];
				if (mo == undefined || m.mother != mo || m.retreating || targetAgent != undefined) continue;   // si no la asedia, la salta
				var dx = m.x - mo.x, dy = m.y - mo.y, dm = point_distance(0, 0, dx, dy), minD = mo.radius + m.radius;
				if (dm < minD) {
					if (dm < 0.001) { var ra = random(TAU); dx = cos(ra); dy = sin(ra); dm = 1; }
					var nx = dx / dm, ny = dy / dm;
					m.x = mo.x + nx * minD; m.y = mo.y + ny * minD;
					var vin = m.vx * nx + m.vy * ny;
					if (vin < 0) { m.vx -= vin * nx; m.vy -= vin * ny; }
				} }
			for (var o2 = 0; o2 < array_length(_q52); o2++) { var ob = _q52[o2];
				if (ob == m || ob.type != "invader" || ob.hp <= 0 || ob.entering) continue;
				var dx2 = m.x - ob.x, dy2 = m.y - ob.y, d2 = point_distance(0, 0, dx2, dy2), minD2 = (m.radius + ob.radius) * 0.9;
				if (d2 > 0.001 && d2 < minD2) { var pen = (minD2 - d2) * 0.5; m.x += dx2 / d2 * pen; m.y += dy2 / d2 * pen; } }
			m.x = clamp(m.x, m.radius + 30, W - m.radius - 30);
			m.y = clamp(m.y, m.radius + 30, W - m.radius - 30);
		}
		for (var g = 0, _q53 = ST.agents; g < array_length(_q53); g++) { var ag = _q53[g];
			if (ag.respawnTimer > 0) continue;
			var dx3 = ag.x - m.x, dy3 = ag.y - m.y, d3 = point_distance(0, 0, dx3, dy3), minD3 = ag.radius + m.radius + 4;
			if (d3 > 0 && d3 < minD3) {
				var nx3 = dx3 / d3, ny3 = dy3 / d3;
				var mmass = mobMass(m), ia = 1 / ag.mass, im = 1 / mmass, sumI = ia + im, pen3 = minD3 - d3;
				ag.x += nx3 * pen3 * ia / sumI; ag.y += ny3 * pen3 * ia / sumI;
				m.x -= nx3 * pen3 * im / sumI; m.y -= ny3 * pen3 * im / sumI;
				var kbA = 260 * mmass / (ag.mass + mmass), kbM = 130 * ag.mass / (ag.mass + mmass);
				ag.vx += nx3 * kbA; ag.vy += ny3 * kbA; m.vx -= nx3 * kbM; m.vy -= ny3 * kbM;
				if (m.behavior != "neutral") mobContact(m, ag);
			} }
	}
	dt = dt0;
	perf("m:criaturas");
	for (var _q54 = ST.minions, ni = array_length(_q54) - 1; ni >= 0; ni--) {
		var mn = _q54[ni];
		if (mn.hp <= 0) {
			virusBurst(mn);
			if (sget(mn, "killedByUnit", false)) spawnBiomassOrb(mn.x, mn.y, mn.squadOwnerId != undefined ? global.MINION_MASS.squad : global.MINION_MASS.free, 0, 0);
			if (mn.squadOwnerId != undefined && mn.cargo > 0) spawnBiomassOrb(mn.x, mn.y, mn.cargo, (random(1) - 0.5) * 55, (random(1) - 0.5) * 55);
			if (ST.squadPending == mn) ST.squadPending = undefined;
			array_delete(_q54, ni, 1); continue;
		}
		initMinionStats(mn);
		virusTrack(mn);
		if (mn.squadRecruitPending) { mn.vx = 0; mn.vy = 0; continue; }
		var owner = undefined;
		if (mn.squadOwnerId != undefined) { var ow = agent_by_id(mn.squadOwnerId); if (ow != undefined && ow.team == mn.team) owner = ow; }
		if (mn.squadOwnerId != undefined && (owner == undefined || (owner.hp <= 0 && owner.respawnTimer <= 0))) releaseSquadMinion(mn);
		if (mn.squadOwnerId != undefined && owner != undefined && owner.respawnTimer > 0) {   // dueño reapareciendo: se queda pero se defiende
			mn.vx = 0; mn.vy = 0;
			squadFireAt(mn, squadThreatNear(mn.team, mn.x, mn.y, global.SQUAD_AI.combatRange), dt, 1.3, 6);
			continue;
		}
		if (mn.squadOwnerId != undefined && owner != undefined) { updateSquadMinionAI(mn, owner, dt); continue; }
		var goal = mn.team == "ally" ? ST.enemyMother : ST.allyMother;
		var ga = ruta_anda(mn, goal.x, goal.y, mn.radius, dt);
		mn.x += cos(ga) * 145 * mn.stats.speed * dt; mn.y += sin(ga) * 145 * mn.stats.speed * dt;
		mn.fireTimer -= dt;
		if (mn.fireTimer <= 0) {
			mn.fireTimer = 1.35 * mn.stats.cadence;
			var target = undefined;
			for (var t1 = 0, _q55 = ST.agents; t1 < array_length(_q55); t1++) { var ta = _q55[t1]; if (ta.team != mn.team && ta.respawnTimer <= 0 && dist(mn.x, mn.y, ta.x, ta.y) < 280) { target = ta; break; } }
			if (target == undefined) target = nearestFoeMinion(mn.team, mn.x, mn.y, 260);
			if (target == undefined) for (var t2 = 0, _q56 = ST.mobs; t2 < array_length(_q56); t2++) { var tm = _q56[t2]; if (tm.hp > 0 && dist(mn.x, mn.y, tm.x, tm.y) < 250) { target = tm; break; } }
			if (target == undefined) { var cf = contamFoes(mn.team); for (var t3 = 0; t3 < array_length(cf); t3++) if (cf[t3].hp > 0 && dist(mn.x, mn.y, cf[t3].x, cf[t3].y) < 250) { target = cf[t3]; break; } }
			if (target != undefined) {
				var fa = arctan2(target.y - mn.y, target.x - mn.x);
				array_push(ST.bullets, { x: mn.x, y: mn.y, vx: cos(fa) * 440, vy: sin(fa) * 440, team: mn.team, ownerId: "minion", src: mn, dmg: 10 * mn.stats.dmg, radius: 5, color: mn.team == "ally" ? "#4fc1ee" : "#ff576d", life: 0.9, siege: false, isInfector: false });
			}
		}
		if (dist(mn.x, mn.y, goal.x, goal.y) <= goal.radius + mn.radius) {
			goal.hp = max(0, goal.hp - 28); goal.hitFlash = 0.25;
			spawnParticles(mn.x, mn.y, "#4fc1ee", 6, 90);
			array_delete(_q54, ni, 1);
		}
	}
}

// ---------- orbes, balas y efectos ----------
function updateEntities(dt) {
	var ag = ST.agents, fr = power(0.92, dt * 60);
	// quién puede recoger y hasta dónde alcanza su imán, una vez por fotograma
	var CG = [], CM = 0;
	for (var c0 = 0; c0 < array_length(ag); c0++) { var g0 = ag[c0]; if (g0.respawnTimer > 0 || g0.cargo >= g0.maxCargo) continue; array_push(CG, g0); CM = max(CM, g0.radius + 105 * g0.magnetMult, g0.radius + 60); }
	var nCg = array_length(CG); CM += 40;
	for (var _q57 = ST.biomassOrbs, i = array_length(_q57) - 1; i >= 0; i--) {
		var orb = _q57[i];
		orb.pulse += dt * 5;
		orb.x += orb.vx * dt; orb.y += orb.vy * dt;
		orb.vx *= fr; orb.vy *= fr;
		var collected = false, ox = orb.x, oy = orb.y;
		for (var k = 0; k < nCg; k++) { var a = CG[k];
			if (abs(a.x - ox) > CM || abs(a.y - oy) > CM || a.cargo >= a.maxCargo) continue;
			var d = dist(a.x, a.y, orb.x, orb.y);
			var magnetR = a.radius + (a.role == "harvester" ? 105 : 54) * a.magnetMult;
			if (d < magnetR && d > 1) { var pull = (1 - d / magnetR) * 380; orb.x += ((a.x - orb.x) / d) * pull * dt; orb.y += ((a.y - orb.y) / d) * pull * dt; }
			if (d <= a.radius + orb.radius + 4) {
				var lg = (a.isPlayer && ST.run != undefined) ? run_gather(ST.run.level) : 1;
				var gain = min(a.maxCargo - a.cargo, max(1, round(orb.value * lg * (1 + 0.08 * runLv(a, "hv_rich")))));
				a.cargo += gain;
				if (a.isPlayer) trackProgressEvent("pickup", gain);
				gainXp(a, gain * global.RUN_TUNING.xp.harvester.orb, "harvester");
				if (a.isPlayer) for (var bp = 0, _q58 = ST.battlePets; bp < array_length(_q58); bp++) matchPetXp(_q58[bp], gain * 0.25);
				if (a.isPlayer) { sfx_play("pickup"); addFloatingText(orb.x, orb.y - 10, "+" + string(gain), "#4ddb8f"); }
				collected = true; break;
			} }
		if (collected) array_delete(_q57, i, 1);
	}
	perf("n:orbes");
	var W = global.WORLD_SIZE;
	for (var _q59 = ST.bullets, bi = array_length(_q59) - 1; bi >= 0; bi--) {
		var b = _q59[bi];
		var bpx = b.x, bpy = b.y;
		b.x += b.vx * dt; b.y += b.vy * dt; b.life -= dt;
		var bx0 = b.x, hit = b.life <= 0 || b.x < 10 || b.y < 10 || b.x > W - 10 || b.y > W - 10;
		if (!hit && cup_bala(b, bpx, bpy)) { spawnParticles(b.x, b.y, b.color, 3, 70); hit = true; }
		if (!hit) for (var q = 0; q < array_length(ag); q++) { var t = ag[q];
			if (t.team != b.team && t.respawnTimer <= 0 && abs(t.x - b.x) <= t.radius + b.radius && dist(b.x, b.y, t.x, t.y) <= t.radius + b.radius) {
				var att = agent_by_id(b.ownerId);
				damageAgent(t, b.dmg, att);
				if (t.isPlayer) flecha_ataca(att ?? b[$ "src"]);
				if (att != undefined && att.role == "hunter") t.markTimer = global.ROLE_TUNING.hunter.markTime + 0.6 * runLv(att, "hn_prey");
				else if (runLv(att, "sc_mark") > 0) t.markTimer = max(t.markTimer, 1 + 0.5 * runLv(att, "sc_mark"));
				t.vx += b.vx * 0.09 / t.mass; t.vy += b.vy * 0.09 / t.mass;
				spawnParticles(b.x, b.y, b.color, 5, 90);
				hit = true; break;
			} }
		if (!hit && b.team != "ally") for (var p = 0, _q60 = ST.battlePets; p < array_length(_q60); p++) { var pet = _q60[p];
			if (pet.hp > 0 && dist(b.x, b.y, pet.x, pet.y) <= pet.size + b.radius + 2) { damageBattlePet(pet, b.dmg); spawnParticles(b.x, b.y, "#ff576d", 5, 90); hit = true; break; } }
		if (!hit) {   // 1.5.33: las unidades del escuadrón reciben los disparos enemigos (aguantan el daño por su dueño)
			for (var u = 0, _q61 = ST.minions; u < array_length(_q61); u++) { var mn = _q61[u];
				if (abs(mn.x - b.x) > 60 || mn.hp <= 0 || mn.team == b.team || (mn.squadOwnerId == undefined && b.team == "neutral_mob" && !sget(b, "war", false))) continue;
				if (dist(b.x, b.y, mn.x, mn.y) <= mn.radius + b.radius) {
					if (mn.squadOwnerId != undefined) mn.hp -= b.dmg * 0.6; else mn.hp -= b.dmg;
					if (b.ownerId == "player") rival_golpe("minion", mn);
					mn.killedByUnit = b.team != "neutral_mob" && b.ownerId != "minion";   // los choques entre oleadas no dejan masa
					if (mn.team != "enemy") spawnParticles(b.x, b.y, "#ff576d", 4, 80);
					else {
						mn.vDir = arctan2(b.vy, b.vx);
						// cada impacto aliado deja un anticuerpo del lado por donde llegó (máximo 4)
						if (b.team == "ally") { if (mn[$ "antibodies"] == undefined) mn.antibodies = []; array_push(mn.antibodies, mn.vDir + pi + (random(1) - 0.5) * 1.8); if (array_length(mn.antibodies) > 4) array_delete(mn.antibodies, 0, 1); }
					}
					hit = true; break;
				} }
		}
		if (!hit) hit = hitEnemyStructure(b);   // 1.9.64: todo disparo no aliado daña las obras que se crucen
		if (!hit && b.siege) { var moms = [ST.allyMother, ST.enemyMother];
			for (var mi = 0; mi < 2; mi++) { var mom = moms[mi]; if (dist(b.x, b.y, mom.x, mom.y) <= mom.radius + b.radius) { damageMotherByInvader(mom, b.dmg); mom.hitFlash = 0.25; hit = true; break; } } }
		if (!hit && sget(b, "vsMob", undefined) != undefined) {
			for (var vm = 0, _q62 = ST.mobs; vm < array_length(_q62); vm++) { var vmob = _q62[vm];
				if (vmob.id != b.vsMob) continue;
				if (vmob.hp > 0 && dist(b.x, b.y, vmob.x, vmob.y) <= vmob.radius + b.radius) { damageMob(vmob, b.dmg, undefined); spawnParticles(b.x, b.y, b.color, 5, 90); hit = true; }
				break; }
		}
		if (!hit && b.team == "ally" && is_array(sget(ST, "contaminados", undefined))) {   // sin contamFoes: crearía una lista por bala
			var cfs = ST.contaminados;
			for (var cq = 0; cq < array_length(cfs); cq++) { var cc = cfs[cq];
				if (!cc.dead && abs(cc.x - b.x) <= cc.radius * 1.2 + b.radius && dist(b.x, b.y, cc.x, cc.y) <= cc.radius * 1.2 + b.radius) { damageContaminado(cc, b.dmg, agent_by_id(b.ownerId)); spawnParticles(b.x, b.y, "#ff5ad0", 6, 95); hit = true; break; } }
		}
		if (!hit && b.team != "neutral_mob") for (var mq = 0, _q63 = ST.mobs; mq < array_length(_q63); mq++) { var m = _q63[mq];
			if (abs(m.x - bx0) <= m.radius + b.radius && m.hp > 0 && dist(b.x, b.y, m.x, m.y) <= m.radius + b.radius) {
				var att2 = agent_by_id(b.ownerId);
				if (b.isInfector && m.apex) {   // los ápice no son domesticables
					PF.inventory.infectors += 1; saveProfile();
					addFloatingText(m.x, m.y - m.radius - 14, "NO SE PUEDE DOMESTICAR (inyector devuelto)", "#94adb8");
				} else if (b.isInfector) {
					if (m.eggLaid) { PF.inventory.infectors += 1; saveProfile(); addFloatingText(m.x, m.y - m.radius - 14, "YA DIO HUEVO (inyector devuelto)", "#94adb8"); }
					else { m.infected = true; spawnShockwave(m.x, m.y, m.radius + 28, "#b092f7"); sfx_play("skill"); layWildMobEgg(m); }
				}
				damageMob(m, b.dmg, att2);
				m.vx += b.vx * 0.05; m.vy += b.vy * 0.05;
				spawnParticles(b.x, b.y, b.isInfector ? "#b092f7" : m.palette.main, 6, 95);
				hit = true; break;
			} }
		if (!hit && b.team != "neutral_mob") {
			var tmom = b.team == "ally" ? ST.enemyMother : ST.allyMother;
			if (dist(b.x, b.y, tmom.x, tmom.y) <= tmom.radius + b.radius) { tmom.hp -= b.dmg * (b.team == "enemy" ? global.RIVAL_RAID.motherDmg : 1); tmom.hitFlash = 0.25; if (b.ownerId == "player") rival_golpe("mother", tmom); spawnParticles(b.x, b.y, b.color, 6, 95); hit = true; }
		}
		if (hit) array_delete(_q59, bi, 1);
	}
	perf("n:balas");
	for (var _q64 = ST.sporeClouds, s = array_length(_q64) - 1; s >= 0; s--) {
		var sc = _q64[s];
		sc.life -= dt;
		for (var g = 0; g < array_length(ag); g++) { var aa = ag[g];
			if (aa.respawnTimer > 0) continue;
			if (dist(sc.x, sc.y, aa.x, aa.y) < sc.radius) { if (aa.team == sc.team) aa.hp = min(aa.maxHp, aa.hp + 12 * dt); else damageAgent(aa, 18 * dt, undefined); } }
		if (sc.life <= 0) array_delete(_q64, s, 1);
	}
	fx_tick(ST.particles, dt, true);
	updateVirusFx(dt);
	for (var _q65 = ST.shockwaves, w = array_length(_q65) - 1; w >= 0; w--) { var sw = _q65[w]; sw.life -= dt; sw.r = sw.maxR * (1 - sw.life / sw.maxLife); if (sw.life <= 0) array_delete(_q65, w, 1); }
	fx_tick(ST.trailParticles, dt, false);
	fx_tick(ST.dashGhosts, dt, false);
	for (var _q66 = ST.floatingTexts, f = array_length(_q66) - 1; f >= 0; f--) { var ft = _q66[f]; ft.y -= 34 * dt; ft.life -= dt; if (ft.life <= 0) array_delete(_q66, f, 1); }
	perf("n:efectos"); resolveMatchSolids(dt); perf("n:solidos");
}
function fx_tick(arr, dt, move) {
	for (var i = array_length(arr) - 1; i >= 0; i--) { var p = arr[i];
		if (move) { p.x += p.vx * dt; p.y += p.vy * dt; }
		p.life -= dt;
		if (p.life <= 0) array_delete(arr, i, 1); }
}

// ---------- fin de partida ----------
function finishMatch(victory, title, subtitle, draw = false) {
	if (sget(global.tut, "active", false)) return;
	if (ST.mode == "gameover") return;
	global.aud.sup = true;
	ST.mode = "gameover";
	ST.runPick = undefined;
	var outcome = draw ? "draw" : (victory ? "win" : "loss");
	var reward = matchReward(outcome, ST.difficulty, ST.stats.kills, ST.stats.bioDeposited, ST.stats.bounty);
	ecoGrant("dna", reward.dna, "match");
	ecoGrant("gems", reward.gems, "match");
	addLabXp(reward.xp);
	if (outcome == "win") recordStageVictory(ST.difficulty, ST.enemyMother.stageAtFall > 0 ? ST.enemyMother.stageAtFall : ST.enemyMother.stage);
	var chestMsg = "";
	if (reward.chest != undefined) chestMsg = grantEarnedChest("play", randomCategory(), reward.chest);
	flushProgressSave();
	saveProfile();
	ST.endInfo = { title: title, subtitle: subtitle, victory: victory, draw: draw, chest: chestMsg,
		stats: "Nivel: " + string(ST.run != undefined ? ST.run.level : 1) + " | Biomasa: " + string(ST.stats.bioDeposited) + " | Bajas: " + string(ST.stats.kills) + " | "
			+ (outcome == "loss" ? "Sin recompensa: solo ganando o empatando se cobra" : "+" + string(reward.dna) + " ADN, +" + string(reward.gems) + " Núcleos"),
		color: draw ? "#4fc1ee" : (victory ? "#f3c349" : "#ff576d"), t: 0 };
	global.aud.sup = false;
	if (victory || draw) sfx_play("victory"); else sfx_play("defeat");
	membrana(draw ? "#8cd9f8" : (victory ? "#ffd45e" : "#ff5d7a"), 900);
}

function dieLikeMob(xx, yy, halo, radius, mass) {
	var n = mass > 0 ? min(3, max(1, floor(mass / 15))) : 0;
	for (var i = 0; i < n; i++) { var a = (i / n) * TAU + random(0.4), v = 75 + random(85); spawnBiomassOrb(xx, yy, ceil(mass / n), cos(a) * v, sin(a) * v); }
	spawnParticles(xx, yy, "#a0589f", 12, 160);
	spawnShockwave(xx, yy, radius * 2.6, halo);
}
function isLiveTarget(o) {
	if (o == ST.allyMother || o == ST.enemyMother) return true;
	var L = [ST.agents, ST.mobs, ST.minions, ST.organs, ST.beacons, ST.collectors];
	for (var i = 0; i < 6; i++) if (arr_includes(L[i], o)) return true;
	return false;
}
/// Punto del mundo bajo el puntero, corregido por la altura del suelo.
function pointerWorld() {
	var xx = mouse_world_x(), sy = mouse_world_y(), yy = sy;
	for (var i = 0; i < 4; i++) yy = sy + liftAt(xx, yy);
	return { x: xx, y: yy };
}

// Final tipo MOBA: la partida sigue viva mientras la cámara viaja a la Madre destruida y la ves reventar.
function startNexus(mom, args) {
	mom.stageAtFall = mom.stage;   // etapa al caer, antes de la animación final
	ST.nexus = { mom: mom, args: args, t: 0, fx: 0, x: ST.camera.x, y: ST.camera.y,
		travel: clamp(dist(ST.camera.x, ST.camera.y, mom.x, mom.y) / 2600, 1.2, 2.8) };
	pushToast(mom == ST.enemyMother ? "¡LA MADRE ENEMIGA ESTÁ CAYENDO!" : "¡TU CÉLULA MADRE ESTÁ CAYENDO!");
}
function updateNexus(dt) {
	var n = ST.nexus;
	if (n == undefined) return;
	var m = n.mom;
	if (m != ST.allyMother && m != ST.enemyMother) { ST.nexus = undefined; return; }
	if (ST.runPick != undefined) ST.runPick = undefined;
	n.t += dt;
	var k = min(1, n.t / n.travel), e = k * k * (3 - 2 * k);
	ST.camera.x = n.x + (m.x - n.x) * e;
	ST.camera.y = n.y + (m.y - n.y) * e;
	revealFogCircle(m.x, m.y, m.radius + 420);
	var color = m.team == "ally" ? "#4fc1ee" : "#ff576d";
	if (!m.burst) { n.fx -= dt; if (n.fx <= 0) {   // se va resquebrajando
		n.fx = 0.22; m.hitFlash = 0.12;
		var a = random(TAU), r = random(m.radius);
		spawnParticles(m.x + cos(a) * r, m.y + sin(a) * r, color, 8, 150); } }
	if (!m.burst && n.t >= n.travel + 0.9) {   // revienta con la cámara ya encima
		m.burst = true; m.burstAt = ST.timeElapsed; n.fx = 0.3; ST.screenShake = 16;
		spawnShockwave(m.x, m.y, m.radius * 1.6, color); spawnShockwave(m.x, m.y, m.radius * 2.6, color); spawnShockwave(m.x, m.y, m.radius * 4, color);
		spawnParticles(m.x, m.y, color, 70, 330);
		spawnParticles(m.x, m.y, "#ffffff", 30, 220);
		sfx_play("lose");
	}
	if (m.burst && n.t < n.travel + 2.4) { n.fx -= dt; if (n.fx <= 0) {   // detonaciones secundarias
		n.fx = 0.3; ST.screenShake = 7;
		var xx = m.x + (random(1) - 0.5) * m.radius * 2.5, yy = m.y + (random(1) - 0.5) * m.radius * 2.5;
		spawnShockwave(xx, yy, m.radius * 0.9, color);
		spawnParticles(xx, yy, color, 18, 200); } }
	if (n.t >= n.travel + 3.2) { var A = n.args; ST.nexus = undefined; finishMatch(A[0], A[1], A[2], array_length(A) > 3 ? A[3] : false); }
}

function rival_support(a) { a.supportGoal = rivalSupportGoal(a); return a.supportGoal != undefined; }

/// 1.5.33 — decisión propia de cada unidad: se defiende de lo que tiene encima, defiende al dueño si lo hieren
/// y evita elegir el mismo blanco que su compañera mientras haya otros.
function squad_bias(mn, owner, target, mD, oD) {
	var mhp = sget(target, "maxHp", 0), wounded = mhp > 0 ? (1 - target.hp / mhp) * 90 : 0;
	var selfD = mD < 170 ? -80 : 0;
	var guardOwner = (ST.timeElapsed - sget(owner, "hurtT", -99) < 3 && oD < 300) ? -55 : 0, mate = 0;
	for (var i = 0, _q67 = ST.minions; i < array_length(_q67); i++) { var x1 = _q67[i];
		if (x1 != mn && sget(x1, "squadOwnerId", "") == sget(mn, "squadOwnerId", "") && x1.hp > 0 && sget(x1, "targetRef", undefined) == target) { mate = 70; break; } }
	return selfD + guardOwner + mate - wounded - (sget(mn, "targetRef", undefined) == target ? 45 : 0);
}
function squad_orb_taken(mn, o) {
	for (var i = 0, _q68 = ST.minions; i < array_length(_q68); i++) { var x1 = _q68[i];
		if (x1 != mn && sget(x1, "squadOwnerId", "") == sget(mn, "squadOwnerId", "") && sget(x1, "orbRef", undefined) == o) return true; }
	return false;
}
function squadThreatNear(team, xx, yy, range) {
	var best = undefined, bd = range;
	for (var i = 0, _q69 = ST.agents; i < array_length(_q69); i++) { var a = _q69[i]; if (a.team != team && a.respawnTimer <= 0 && a.hp > 0) { var d = dist(xx, yy, a.x, a.y); if (d < bd) { bd = d; best = a; } } }
	for (var j = 0, _q70 = ST.mobs; j < array_length(_q70); j++) { var m = _q70[j]; if (m.behavior != "neutral" && !m.entering && m.hp > 0) { var d2 = dist(xx, yy, m.x, m.y) - m.radius; if (d2 < bd) { bd = d2; best = m; } } }
	return best ?? nearestFoeMinion(team, xx, yy, range);
}
/// 1.5.33: se planta a distancia de disparo y aguanta el daño; ya no rodea al objetivo ni retrocede.
function squadHuntMove(mn, target, owner, dt) {
	var S = global.SQUAD_AI, st = initMinionStats(mn), want = min(st.standoff + sget(target, "radius", 20), S.combatRange - 40);
	var d = dist(mn.x, mn.y, target.x, target.y);
	if (d <= want) { mn.vx *= 0.35; mn.vy *= 0.35; return; }
	var away = arctan2(mn.y - target.y, mn.x - target.x);
	var tx = target.x + cos(away) * want, ty = target.y + sin(away) * want;
	var far = dist(owner.x, owner.y, tx, ty);
	if (far > S.combatLeash) { var k = S.combatLeash / far; tx = owner.x + (tx - owner.x) * k; ty = owner.y + (ty - owner.y) * k; }
	squadMoveToward(mn, tx, ty, dt, 178, 8);
}
