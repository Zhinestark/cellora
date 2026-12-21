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
	if (agent == undefined || agent.respawnTimer > 0 || agent.skillCooldown > 0) return;
	if (agent.isPlayer && sget(global.tut, "active", false)) global.tut.ev.skill++;
	var r = global.RACES[$ agent.race] ?? global.RACES.amoeba;
	agent.skillCooldown = agent.skillMaxCd;
	agent.skillActive = r.duration;
	switch (agent.race) {
		case "amoeba": spawnShockwave(agent.x, agent.y, 75, "#ff8fa9"); addFloatingText(agent.x, agent.y - 30, "¡MITOSIS!", "#ff8fa9"); break;
		case "virus":
			spawnShockwave(agent.x, agent.y, 130, "#4ddb8f");
			for (var i = 0; i < 8; i++) fireBullet(agent, agent.angle + (i * pi) / 4, agent.bulletDmg * 0.9);
			addFloatingText(agent.x, agent.y - 30, "¡BROTE VIRAL!", "#4ddb8f"); break;
		case "fungus":
			array_push(ST.sporeClouds, { x: agent.x, y: agent.y, radius: 135, team: agent.team, life: r.duration });
			addFloatingText(agent.x, agent.y - 30, "¡ESPORAS!", "#b092f7"); break;
		case "parasite":
			spawnShockwave(agent.x, agent.y, 85, "#f3c349");
			var foeMother = agent.team == "ally" ? ST.enemyMother : ST.allyMother;
			if (dist(agent.x, agent.y, foeMother.x, foeMother.y) < foeMother.radius + 130) {
				var stolen = min(45, floor(foeMother.biomass * 0.15) + 15);
				foeMother.biomass = max(0, foeMother.biomass - stolen);
				agent.cargo = min(agent.maxCargo, agent.cargo + stolen);
				addFloatingText(agent.x, agent.y - 34, "-" + string(stolen) + " ROBADO", "#f3c349");
			} else addFloatingText(agent.x, agent.y - 30, "¡PROPULSIÓN!", "#f3c349");
			break;
		case "leukocyte":
			spawnShockwave(agent.x, agent.y, 120, "#8cd9f8");
			for (var k = 0; k < array_length(ST.agents); k++) { var o = ST.agents[k];
				if (o.team != agent.team && o.respawnTimer <= 0 && dist(agent.x, agent.y, o.x, o.y) < 150) {
					var ang = arctan2(o.y - agent.y, o.x - agent.x); o.vx += cos(ang) * 380; o.vy += sin(ang) * 380; } }
			addFloatingText(agent.x, agent.y - 30, "¡ESCUDO!", "#8cd9f8"); break;
	}
	if (agent.isPlayer) sfx_play("skill");
}
function triggerDash(agent) {
	if (agent == undefined || agent.respawnTimer > 0 || agent.dashCooldown > 0) return;
	if (agent.isPlayer && sget(global.tut, "active", false)) global.tut.ev.dash++;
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
	var m = ST.allyMother, E = global.ROLE_TUNING.engineer, sp = global.SPECIAL_BUILDS[$ type];
	var cols = getColonies("ally");
	if (sp == undefined) {
		var capBase = undefined;
		if (type == "turret") capBase = E.turretTeamMax; else if (type == "heal") capBase = E.healTeamMax; else if (type == "nest") capBase = E.nestTeamMax;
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
	for (var k = 0; k < array_length(ST.organs); k++) { var o = ST.organs[k]; if (o.team == "ally" && o.type == type && o.hp > 0) array_push(mine, o); }
	if (type == "warehouse") {
		for (var w = 0; w < array_length(mine); w++) if (mine[w].ownerId == player.id) return "Ya tienes un Almacén activo.";
		return undefined;
	}
	if (type == "colony") {
		if (dist(wx, wy, m.x, m.y) < E.colonyMinFromMother) return "La Colonia debe estar a " + string(E.colonyMinFromMother) + "+ de tu Madre.";
		if (dist(wx, wy, ST.enemyMother.x, ST.enemyMother.y) < 600) return "Demasiado cerca de la Madre enemiga.";
		if (array_length(mine) >= E.colonyTeamMax) return "Límite de Colonias del equipo (" + string(E.colonyTeamMax) + ").";
		for (var c = 0; c < array_length(mine); c++) if (mine[c].ownerId == player.id) return "Ya tienes una Colonia activa.";
		for (var c2 = 0; c2 < array_length(mine); c2++) if (dist(wx, wy, mine[c2].x, mine[c2].y) < E.colonySpacing) return "Demasiado cerca de otra Colonia.";
		return undefined;
	}
	var inT = dist(wx, wy, m.x, m.y) <= E.territoryMother;
	for (var j = 0; j < array_length(cols); j++) if (dist(wx, wy, cols[j].x, cols[j].y) <= E.territoryColony * (1 + 0.08 * runLv(player, "en_colony"))) inT = true;
	if (!inT) return "Fuera de tu territorio (Madre o Colonia).";
	var kS = runLv(player, "en_shop");
	var cap = (type == "heavy") ? E.heavyTeamMax + floor(kS / 2) : E.wallTeamMax + kS;
	if (array_length(mine) >= cap) return "Límite de " + sp.name + " del equipo (" + string(cap) + ").";
	return undefined;
}
function createStructure(type, team, xx, yy, builder) {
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
	var costs = { turret: 60, heal: 70, nest: 85 };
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
	var wx = mouse_world_x(), wy = mouse_world_y();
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
	var T = global.ROLE_TUNING.scout;
	if (a.role != "scout" || a.respawnTimer > 0) return false;
	if (a.toolCd > 0) { if (a.isPlayer) pushToast("Baliza en recarga (" + fmt1(a.toolCd) + "s)."); return false; }
	var p = clampToolTarget(a, tx, ty, T.beaconRange), B = ST.beacons;
	for (var i = 0; i < array_length(B); i++) if (B[i].team == a.team && dist(B[i].x, B[i].y, p.x, p.y) < T.beaconSpacing) { if (a.isPlayer) pushToast("Ya hay una baliza cubriendo esa zona."); return false; }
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
	if (a.isPlayer) { addFloatingText(p.x, p.y - 26, "NODO COSECHA", "#4ddb8f"); sfx_play("skill", "harvester"); }
	return true;
}
function castWarCry(a) {
	var T = global.ROLE_TUNING.hunter;
	if (a.role != "hunter" || a.respawnTimer > 0 || a.toolCd > 0) { if (a.isPlayer && a.toolCd > 0) pushToast("Grito en recarga (" + fmt1(a.toolCd) + "s)."); return false; }
	var kc = runLv(a, "hn_cry"), kp = runLv(a, "hn_prey");
	var cryR = T.cryRadius * (1 + 0.14 * kc);
	a.toolCd = toolCdFor(a, max(8, T.cryCd - 2.5 * kc));
	var marked = 0;
	for (var i = 0; i < array_length(ST.agents); i++) { var o = ST.agents[i];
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
		for (var i = 0; i < array_length(ST.beacons); i++) if (ST.beacons[i].ownerId == a.id) count++;
		mx = RT.scout.beaconMax + runLv(a, "sc_net"); cdMax = toolCdFor(a, RT.scout.beaconCd - 0.7 * runLv(a, "sc_net"));
	} else if (a.role == "harvester") {
		kind = "node"; label = "NODO";
		for (var j = 0; j < array_length(ST.collectors); j++) if (ST.collectors[j].ownerId == a.id) count++;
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
	var wx = mouse_world_x(), wy = mouse_world_y(), range = roleToolRange(p.role);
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
	for (var i = 0; i < array_length(ST.agents); i++) { var a = ST.agents[i];
		if (a == p || a.team != p.team || a.respawnTimer > 0 || a.hp <= 0) continue;
		var d = dist(p.x, p.y, a.x, a.y);
		if (d <= p.radius + a.radius + R) array_push(out, { a: a, d: d }); }
	for (var j = 0; j < array_length(ST.minions); j++) { var mn = ST.minions[j];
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
	pushToast("Pasaste " + string(n) + " de masa a " + sget(r, "name", "tu aliado") + ".");
	return n;
}

// ---------- escuadrón ----------
function squadMinionsFor(owner) {
	var out = [];
	if (owner == undefined) return out;
	for (var i = 0; i < array_length(ST.minions); i++) if (ST.minions[i].squadOwnerId == owner.id && ST.minions[i].hp > 0) array_push(out, ST.minions[i]);
	return out;
}
function recruitMinion(mn, owner, role) {
	if (mn == undefined || owner == undefined || mn.team != owner.team || mn.squadOwnerId != undefined || mn.hp <= 0) return false;
	if (role != "hunter" && role != "harvester") return false;
	var current = squadMinionsFor(owner);
	if (array_length(current) >= global.SQUAD_MINION_MAX) { if (owner.isPlayer) pushToast("Tu escuadrón ya tiene 2 unidades. Libera una antes de reclutar otra."); return false; }
	mn.squadRecruitPending = false; mn.squadOwnerId = owner.id; mn.squadRole = role;
	mn.name = role == "hunter" ? "tu Cazador" : "tu Recolector";
	mn.cargo = 0; mn.maxCargo = 40; mn.fireTimer = 0.35; mn.followSlot = array_length(current);
	if (owner.isPlayer) { pushToast(role == "hunter" ? "Unidad reclutada como CAZADOR." : "Unidad reclutada como RECOLECTOR."); sfx_play("pickup"); }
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
	for (var i = 0; i < array_length(ST.minions); i++) { var mn = ST.minions[i];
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
	var side = slot == 0 ? -25 : 25, ang = owner.angle + pi;
	return { x: owner.x + cos(ang) * back + cos(ang + pi / 2) * side, y: owner.y + sin(ang) * back + sin(ang + pi / 2) * side };
}
function squadMoveToward(mn, tx, ty, dt, spd = 172, stop = 12) {
	var dx = tx - mn.x, dy = ty - mn.y, d = point_distance(0, 0, dx, dy);
	if (d > stop) {
		var step = min(d - stop, spd * max(0, dt));
		mn.x += dx / d * step; mn.y += dy / d * step;
		mn.vx = dx / d * spd; mn.vy = dy / d * spd;
	} else { mn.vx *= 0.35; mn.vy *= 0.35; }
	mn.x = clamp(mn.x, mn.radius + 30, global.WORLD_SIZE - mn.radius - 30);
	mn.y = clamp(mn.y, mn.radius + 30, global.WORLD_SIZE - mn.radius - 30);
	return d;
}
function squad_near_ally(mn, owner, t, r) {
	for (var i = 0; i < array_length(ST.agents); i++) { var al = ST.agents[i];
		if (al != owner && al.team == mn.team && al.respawnTimer <= 0 && al.hp > 0 && dist(t.x, t.y, al.x, al.y) < r) return true; }
	return false;
}
function squadCombatTarget(mn, owner) {
	var best = undefined, bestScore = infinity, S = global.SQUAD_AI;
	for (var i = 0; i < array_length(ST.agents); i++) { var a = ST.agents[i];
		if (a.team == mn.team || a.respawnTimer > 0 || !(a.hp > 0)) continue;
		var threat = dist(a.x, a.y, owner.x, owner.y) < 210 ? -65 : 0;
		if (threat == 0 && squad_near_ally(mn, owner, a, 200)) threat = -40;
		var oD = dist(owner.x, owner.y, a.x, a.y), mD = dist(mn.x, mn.y, a.x, a.y);
		if (oD > S.combatLeash || mD > S.combatRange + 90) continue;
		var sc = mD + oD * 0.35 + threat;
		if (sc < bestScore) { best = a; bestScore = sc; } }
	for (var j = 0; j < array_length(ST.mobs); j++) { var m = ST.mobs[j];
		if (m.behavior == "neutral" || m.entering || !(m.hp > 0)) continue;
		var oD2 = dist(owner.x, owner.y, m.x, m.y), mD2 = dist(mn.x, mn.y, m.x, m.y);
		if (oD2 > S.combatLeash || mD2 > S.combatRange + 90) continue;
		var sc2 = mD2 + oD2 * 0.35 + (squad_near_ally(mn, owner, m, 180) ? 0 : 25);
		if (sc2 < bestScore) { best = m; bestScore = sc2; } }
	return best;
}
function squadFireAt(mn, target, dt, cadence = 1.18, damage = 8) {
	mn.fireTimer = max(0, mn.fireTimer - dt);
	if (target == undefined || mn.fireTimer > 0 || dist(mn.x, mn.y, target.x, target.y) > global.SQUAD_AI.combatRange) return;
	mn.fireTimer = cadence;
	var ang = arctan2(target.y - mn.y, target.x - mn.x);
	array_push(ST.bullets, { x: mn.x, y: mn.y, vx: cos(ang) * 430, vy: sin(ang) * 430, team: mn.team, ownerId: "squad_minion", dmg: damage, radius: 4, color: "#4fc1ee", life: 0.9, siege: false, isInfector: false });
}
function updateSquadMinionAI(mn, owner, dt) {
	var S = global.SQUAD_AI;
	var role = mn.squadRole == "harvester" ? "harvester" : "hunter";
	var ownerDistance = dist(mn.x, mn.y, owner.x, owner.y);
	var follow = squadFollowPoint(mn, owner);
	var combat = squadCombatTarget(mn, owner);
	var tactical = undefined, td = infinity;
	for (var i = 0; i < array_length(ST.tacticalMarkers); i++) { var tm = ST.tacticalMarkers[i];
		if (tm.team == mn.team && tm.life > 0) { var dd = dist(owner.x, owner.y, tm.x, tm.y); if (dd <= S.gatherLeash && dd < td) { td = dd; tactical = tm; } } }
	if (role == "hunter") {
		if (combat != undefined) {
			var d = squadMoveToward(mn, combat.x, combat.y, dt, 178, 92);
			squadFireAt(mn, combat, dt, 1.12, 8);
			if (d < 115) { mn.vx *= 0.2; mn.vy *= 0.2; }
		} else if (tactical != undefined && (tactical.kind == "support" || tactical.kind == "danger" || tactical.kind == "rally" || tactical.kind == "defend") && ownerDistance <= S.gatherLeash) {
			squadMoveToward(mn, tactical.x, tactical.y, dt, 174, tactical.kind == "defend" ? 42 : 24);
			mn.fireTimer = max(0, mn.fireTimer - dt);
		} else {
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
	if (mn.cargo > 0 && cargoRatio >= S.returnAt && canDeposit) {
		var d2 = squadMoveToward(mn, depositTarget.x, depositTarget.y, dt, 190, targetRadius + mn.radius + 12);
		if (d2 <= targetRadius + mn.radius + 16) {
			var delivered = warehouse != undefined ? min(mn.cargo, max(0, warehouse.capacity - warehouse.storedBiomass)) : mn.cargo;
			if (warehouse != undefined) { warehouse.storedBiomass += delivered; warehouse.depositPulse = 0.8; }
			else {
				mother.biomass += delivered;
				if (mn.team == "ally" && owner.isPlayer && delivered > 0) { ST.stats.bioDeposited += delivered; updateQuestProgress("q_bio", delivered); trackProgressEvent("deposit", delivered); }
			}
			mn.cargo = max(0, mn.cargo - delivered);
			if (warehouse != undefined && delivered <= 0) { squadMoveToward(mn, follow.x, follow.y, dt, 170, 10); return; }
			if (mn.team == "ally" && owner.isPlayer && delivered > 0) addFloatingText(depositTarget.x, depositTarget.y - 36, "+" + string(floor(delivered)) + " " + (warehouse != undefined ? "ALMACÉN" : "ESCUADRÓN"), "#4ddb8f");
		}
		return;
	}
	if (combat != undefined && ownerDistance < 245) { squadMoveToward(mn, follow.x, follow.y, dt, 180, 10); squadFireAt(mn, combat, dt, 1.65, 5); return; }
	if (ownerDistance > S.gatherLeash || (mn.cargo > 0 && !canDeposit && cargoRatio >= S.returnAt)) { squadMoveToward(mn, follow.x, follow.y, dt, 220, 10); return; }
	var orb = undefined, best = S.gatherRange;
	if (cargoRatio < S.returnAt) for (var k = 0; k < array_length(ST.biomassOrbs); k++) { var o = ST.biomassOrbs[k];
		if (mn.team == "ally" && !isPointVisibleToAlly(o.x, o.y)) continue;
		if (!(o.value > 0)) continue;
		if (dist(owner.x, owner.y, o.x, o.y) > S.gatherLeash) continue;
		var dd2 = dist(mn.x, mn.y, o.x, o.y);
		var bias = (tactical != undefined && tactical.kind == "collect" && dist(tactical.x, tactical.y, o.x, o.y) < 190) ? -85 : 0;
		if (dd2 + bias < best) { best = dd2 + bias; orb = o; } }
	if (orb != undefined) {
		var d3 = squadMoveToward(mn, orb.x, orb.y, dt, 160, 5);
		if (d3 <= mn.radius + orb.radius + 7) {
			var take = min(max(0, mn.maxCargo - mn.cargo), orb.value);
			mn.cargo += take; orb.value -= take;
			if (orb.value <= 0.01) array_delete(ST.biomassOrbs, array_get_index(ST.biomassOrbs, orb), 1);
			else orb.radius = orb.value >= 25 ? 11 : 7;
		}
	} else squadMoveToward(mn, follow.x, follow.y, dt, ownerDistance > S.leash ? 220 : 172, 10);
	mn.fireTimer = max(0, mn.fireTimer - dt);
}

// ---------- apuntado ----------
function findAutoAimTarget(a, maxD, hostileOnly = false) {
	var best = undefined, bestD = maxD, bestN = undefined, bestND = maxD;
	var lists = [ST.agents, ST.mobs, ST.organs, ST.beacons, ST.collectors];
	for (var L = 0; L < 5; L++) {
		var arr = lists[L];
		for (var i = 0; i < array_length(arr); i++) {
			var o = arr[i];
			if (L == 0) { if (o.team == a.team || o.respawnTimer > 0) continue; }
			else if (L >= 2) { if (o.team == a.team) continue; }
			if (!(o.hp > 0) || sget(o, "entering", false)) continue;
			if (a.isPlayer && !isPointVisibleToAlly(o.x, o.y)) continue;
			var d = dist(a.x, a.y, o.x, o.y) - sget(o, "radius", 0);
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
	if (t != undefined && (!(t.hp > 0) || sget(t, "respawnTimer", 0) > 0 || sget(t, "entering", false) || aim_edge(a, t) > AA.release || !isPointVisibleToAlly(t.x, t.y))) t = undefined;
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
	for (var i = 0; i < array_length(ST.mobs); i++) { var m = ST.mobs[i];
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
	for (var i = 0; i < array_length(ST.organs); i++) { var org = ST.organs[i];
		if (org.team == b.team || org.hp <= 0) continue;
		if (dist(b.x, b.y, org.x, org.y) <= (global.STRUCT_RADIUS[$ org.type] ?? 18) + b.radius) { damageStructure(org, b.dmg); spawnParticles(b.x, b.y, b.color, 4, 80); return true; } }
	for (var j = 0; j < array_length(ST.beacons); j++) { var bc = ST.beacons[j];
		if (bc.team == b.team || bc.hp <= 0) continue;
		if (dist(b.x, b.y, bc.x, bc.y) <= 14 + b.radius) { damageStructure(bc, b.dmg); spawnParticles(b.x, b.y, b.color, 4, 80); return true; } }
	for (var k = 0; k < array_length(ST.collectors); k++) { var c = ST.collectors[k];
		if (c.team == b.team || c.hp <= 0) continue;
		if (dist(b.x, b.y, c.x, c.y) <= 16 + b.radius) { damageStructure(c, b.dmg); spawnParticles(b.x, b.y, b.color, 4, 80); return true; } }
	return false;
}

// ---------- nodos de cosecha ----------
function updateCollectors(dt) {
	var T = global.ROLE_TUNING.harvester;
	for (var i = array_length(ST.collectors) - 1; i >= 0; i--) {
		var c = ST.collectors[i];
		c.pulse += dt * 3;
		if (c.hitFlash > 0) c.hitFlash = max(0, c.hitFlash - dt);
		var own = c.team == "ally" ? agent_by_id(c.ownerId) : undefined;
		var kF = runLv(own, "hv_fertile"), kR = runLv(own, "hv_roots");
		var capNow = T.nodeCap + 15 * kF;
		c.cap = capNow;
		if (c.hp <= 0) {
			var spill = floor(c.stock * T.spillRatio);
			if (spill > 0) { var n = min(3, max(1, floor(spill / 15)));
				for (var k = 0; k < n; k++) { var ang = (k / n) * TAU + random(1); spawnBiomassOrb(c.x, c.y, ceil(spill / n), cos(ang) * 80, sin(ang) * 80); } }
			spawnParticles(c.x, c.y, "#4ddb8f", 12, 140); spawnShockwave(c.x, c.y, 60, "#ff576d");
			if (c.team == "ally") addFloatingText(c.x, c.y - 26, "¡NODO DESTRUIDO!", "#ff576d");
			array_delete(ST.collectors, i, 1); continue;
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
			for (var o = 0; o < array_length(ST.organs); o++) { var org = ST.organs[o];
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
			for (var q = 0; q < array_length(ST.biomassOrbs); q++) { var ob = ST.biomassOrbs[q], d = dist(c.x, c.y, ob.x, ob.y); if (d < bd) { bd = d; bi = q; } }
			if (bi >= 0) {
				var ob2 = ST.biomassOrbs[bi];
				c.stock = min(capNow, c.stock + max(1, floor(ob2.value * T.nodeEfficiency)));
				array_delete(ST.biomassOrbs, bi, 1);
				c.absorbTimer = T.nodeAbsorbEvery;
				spawnParticles(c.x, c.y, "#4ddb8f", 4, 60);
			} else c.absorbTimer = 0.5;
		}
		if (c.stock >= 1) {
			for (var g = 0; g < array_length(ST.agents); g++) { var a = ST.agents[g];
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
		a.angle = arctan2(mouse_world_y() - a.y, mouse_world_x() - a.x);
		a.manualAngle = a.angle;
	}
	var canShoot = ST.placingOrganType == undefined && ST.placingRoleTool == undefined;
	wantsFire = canShoot && (ST.mouse.down || (ST.autoFire && findAutoAimTarget(a, global.AIM_ASSIST.acquire, true) != undefined));
	if (!(global.IS_TOUCH && ST.autoAim && canShoot)) ST.lockTarget = undefined;
	if (global.IS_TOUCH && ST.autoAim && canShoot) {
		var t = updateAimLock(a);
		if (t != undefined) {
			var dd = max(1, dist(a.x, a.y, t.x, t.y)), tl = min(0.6, dd / 520);
			var lx = t.x + sget(t, "vx", 0) * tl, ly = t.y + sget(t, "vy", 0) * tl;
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
		var returnThreshold = a.role == "harvester" ? 0.8 : 0.72;
		if (getCargoRatio(a) >= returnThreshold) a.aiGoal = { x: myMother.x, y: myMother.y };
		else if (a.team == "ally" && a.role == "scout") {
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
			var ang = random(TAU);
			var ox = clamp(myMother.x + cos(ang) * (myMother.radius + 135), 140, W - 140), oy = clamp(myMother.y + sin(ang) * (myMother.radius + 135), 140, W - 140);
			if (dist(a.x, a.y, myMother.x, myMother.y) < myMother.radius + 260) {
				var types = ["turret", "heal", "nest"];
				var heavyCost = round(global.SPECIAL_BUILDS.heavy.cost * global.ROLES.engineer.organCostMult);
				var heavyCount = 0;
				for (var h = 0; h < array_length(ST.organs); h++) if (ST.organs[h].team == "ally" && ST.organs[h].type == "heavy") heavyCount++;
				var wantHeavy = myMother.stage >= 3 && myMother.biomass >= heavyCost + 60 && heavyCount < 2;
				var pickType = wantHeavy ? "heavy" : types[array_length(ST.organs) mod 3];
				if (wantHeavy) { myMother.biomass -= heavyCost; createStructure("heavy", "ally", ox, oy, a); }
				else { myMother.biomass -= 55; array_push(ST.organs, { x: ox, y: oy, type: pickType, team: "ally", hp: 340, maxHp: 340, boosted: true, timer: 0.6, ownerId: undefined, hitFlash: 0, life: undefined, maxLife: undefined, storedBiomass: 0, capacity: 0, depositPulse: 0 }); }
				spawnShockwave(ox, oy, 55, "#b092f7");
				addFloatingText(ox, oy - 16, "INGENIERO: ÓRGANO", "#b092f7");
			} else a.aiGoal = { x: myMother.x + 120, y: myMother.y - 120 };
		} else if (a.team == "enemy" && a.role == "engineer" && myMother.stage >= 2 && (count_organs("enemy", "nest") == 0 || getEngineerWarehouse(a) == undefined)) {
			a.aiGoal = { x: myMother.x - 125, y: myMother.y + 125 };
		} else if (a.team == "ally" && a.role == "harvester" && getCargoRatio(a) < 0.6 && collector_with_stock(a.team, 35)) {
			var bn = undefined, bnD = 2600;
			for (var c = 0; c < array_length(ST.collectors); c++) { var cc = ST.collectors[c];
				if (cc.team != a.team || cc.stock < 35) continue;
				var d2 = dist(a.x, a.y, cc.x, cc.y);
				if (d2 < bnD) { bnD = d2; bn = cc; } }
			if (bn != undefined) a.aiGoal = { x: bn.x, y: bn.y };
		} else {
			var bestOrb = undefined, bestOrbD = a.role == "harvester" ? 860 : 540;
			for (var o = 0; o < array_length(ST.biomassOrbs); o++) { var orb = ST.biomassOrbs[o], d3 = dist(a.x, a.y, orb.x, orb.y); if (d3 < bestOrbD) { bestOrbD = d3; bestOrb = orb; } }
			if (bestOrb != undefined) a.aiGoal = { x: bestOrb.x, y: bestOrb.y };
			else {
				var bestMob = undefined, bestMobD = 2600;
				for (var m = 0; m < array_length(ST.mobs); m++) { var mb = ST.mobs[m];
					if (mb.behavior == "boss" && a.role != "hunter" && a.hp < a.maxHp * 0.75) continue;
					var d4 = dist(a.x, a.y, mb.x, mb.y);
					if (d4 < bestMobD) { bestMobD = d4; bestMob = mb; } }
				a.aiGoal = bestMob != undefined ? { x: bestMob.x, y: bestMob.y } : { x: clamp(W / 2 + (random(1) - 0.5) * 3800, 260, W - 260), y: clamp(W / 2 + (random(1) - 0.5) * 3800, 260, W - 260) };
			}
		}
	}
	var dx = a.aiGoal.x - a.x, dy = a.aiGoal.y - a.y, len = point_distance(0, 0, dx, dy);
	if (len > 18) { moveX = dx / len; moveY = dy / len; }
	var nearestFoe = undefined, nearD = 430;
	for (var i = 0; i < array_length(ST.agents); i++) { var ot = ST.agents[i];
		if (ot.team != a.team && ot.respawnTimer <= 0) { var d5 = dist(a.x, a.y, ot.x, ot.y); if (d5 < nearD) { nearD = d5; nearestFoe = ot; } } }
	var nearestMob = undefined, nearMobD = 360;
	for (var j = 0; j < array_length(ST.mobs); j++) { var mm = ST.mobs[j], d6 = dist(a.x, a.y, mm.x, mm.y); if (d6 < nearMobD) { nearMobD = d6; nearestMob = mm; } }
	var nearStruct = findNearestFoeStructure(a, 380);
	if (nearestFoe != undefined) {
		a.angle = arctan2(nearestFoe.y - a.y, nearestFoe.x - a.x);
		wantsFire = true;
		if (a.skillCooldown <= 0 && nearD < 260) activateRacialSkill(a);
		if (a.role == "hunter" && a.toolCd <= 0 && nearD < 300) castWarCry(a);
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
function organs_team_count(team) { var n = 0; for (var i = 0; i < array_length(ST.organs); i++) if (ST.organs[i].team == team) n++; return n; }
function collector_with_stock(team, amt) { for (var i = 0; i < array_length(ST.collectors); i++) if (ST.collectors[i].team == team && ST.collectors[i].stock >= amt) return true; return false; }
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
				spawnShockwave(a.x, a.y, 70, "#4ddb8f");
			}
			continue;
		}
		if (!a.isPlayer) applyBotProgress(a);
		tickAgentTimers(a, dt);
		if (a.team == "ally" && a.role == "scout") {
			if (!a.isPlayer && a.toolCd <= 0 && dist(a.x, a.y, ST.allyMother.x, ST.allyMother.y) > 480) {
				var tooClose = false;
				for (var b = 0; b < array_length(ST.beacons); b++) if (dist(ST.beacons[b].x, ST.beacons[b].y, a.x, a.y) < 460) { tooClose = true; break; }
				if (tooClose || !placeBeacon(a, a.x, a.y)) a.toolCd = 3.0;
			}
		} else if (a.team == "ally" && a.role == "harvester" && !a.isPlayer) {
			if (a.toolCd <= 0) {
				if (!(a.cargo >= global.ROLE_TUNING.harvester.nodeCost + 15 && dist(a.x, a.y, ST.allyMother.x, ST.allyMother.y) > 520 && placeCollector(a, a.x, a.y))) a.toolCd = 4.0;
			}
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
		if (a.isPlayer) readPlayerIntent(a, intent); else thinkBotIntent(a, dt, intent);
		var moveX = intent.x, moveY = intent.y, wantsFire = intent.fire;
		var mLen = point_distance(0, 0, moveX, moveY);
		if (mLen > 1) { moveX /= mLen; moveY /= mLen; }
		var topSpeed = a.baseSpeed * getSpeedMult(a);
		if (a.race == "parasite" && a.skillActive > 0) topSpeed *= 1.38;
		var hasInput = moveX != 0 || moveY != 0;
		var accel = (hasInput ? 11.5 : 8.5) / sqrt(a.mass);
		if (a.dashTimer > 0) accel *= 0.2;
		var kAcc = 1 - exp(-accel * dt);
		a.vx += (moveX * topSpeed - a.vx) * kAcc;
		a.vy += (moveY * topSpeed - a.vy) * kAcc;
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
			if (a.race == "amoeba" && a.skillActive > 0) { fireBullet(a, a.angle - 0.24, a.bulletDmg * 0.75); fireBullet(a, a.angle + 0.24, a.bulletDmg * 0.75); }
		}
		var ownMother = mother_of(a.team);
		if (a.cargo > 0) {
			for (var o = 0; o < array_length(ST.organs); o++) { var col = ST.organs[o];
				if (col.type != "colony" || col.team != a.team || col.hp <= 0) continue;
				if (dist(a.x, a.y, col.x, col.y) <= global.STRUCT_RADIUS.colony + a.radius + 26) {
					var rd = global.ROLES[$ a.role] ?? global.ROLES.hunter;
					var np = min(a.cargo, a.nodeCargo);
					var raw = floor((a.cargo - np) * rd.depositBonus * (1 + 0.06 * runLv(a, "hv_pack"))) + floor(np);
					var dep = floor(raw * colonyDepositEff(a.team));
					a.cargo = 0; a.nodeCargo = 0;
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
	resolveCollisions(dt);
	var p = runPlayer();
	if (p != undefined) { ST.camera.x += (p.x - ST.camera.x) * min(1, 8 * dt); ST.camera.y += (p.y - ST.camera.y) * min(1, 8 * dt); }
	if (ST.screenShake > 0) ST.screenShake = max(0, ST.screenShake - 24 * dt);
}
function mobMass(m) { return max(0.5, power(m.radius / 22, 2)); }
function resolveCollisions(dt) {
	var ags = [];
	for (var q = 0; q < array_length(ST.agents); q++) if (ST.agents[q].respawnTimer <= 0) array_push(ags, ST.agents[q]);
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
	var moms = [ST.allyMother, ST.enemyMother];
	for (var mi = 0; mi < 2; mi++) { var m = moms[mi], R = m.radius * 0.92;
		for (var k = 0; k < n; k++) { var a2 = ags[k];
			var dx2 = a2.x - m.x, dy2 = a2.y - m.y, d2 = point_distance(0, 0, dx2, dy2), minD2 = R + a2.radius;
			if (d2 <= 0 || d2 >= minD2) continue;
			var nx2 = dx2 / d2, ny2 = dy2 / d2;
			a2.x = m.x + nx2 * minD2; a2.y = m.y + ny2 * minD2;
			var vn = a2.vx * nx2 + a2.vy * ny2;
			if (vn < 0) { a2.vx -= 1.35 * vn * nx2; a2.vy -= 1.35 * vn * ny2; } } }
	for (var oi = 0; oi < array_length(ST.organs); oi++) { var o = ST.organs[oi];
		if (o.hp <= 0) continue;
		var r = global.STRUCT_RADIUS[$ o.type] ?? 18;
		for (var k2 = 0; k2 < n; k2++) { var a3 = ags[k2];
			var dx3 = a3.x - o.x, dy3 = a3.y - o.y, d3 = point_distance(0, 0, dx3, dy3), minD3 = r + a3.radius;
			if (d3 <= 0 || d3 >= minD3) continue;
			var nx3 = dx3 / d3, ny3 = dy3 / d3;
			a3.x = o.x + nx3 * minD3; a3.y = o.y + ny3 * minD3;
			var vn3 = a3.vx * nx3 + a3.vy * ny3;
			if (vn3 < 0) { a3.vx -= 1.3 * vn3 * nx3; a3.vy -= 1.3 * vn3 * ny3; } } }
	var ms = ST.mobs, nm = array_length(ms);
	for (var i2 = 0; i2 < nm; i2++) { var ma = ms[i2];
		if (ma.hp <= 0) continue;
		for (var j2 = i2 + 1; j2 < nm; j2++) { var mb = ms[j2];
			if (mb.hp <= 0) continue;
			var mD = ma.radius + mb.radius, ddx = mb.x - ma.x, ddy = mb.y - ma.y;
			if (abs(ddx) > mD || abs(ddy) > mD) continue;
			var dd = point_distance(0, 0, ddx, ddy);
			if (dd <= 0 || dd >= mD) continue;
			var nnx = ddx / dd, nny = ddy / dd, iia = 1 / mobMass(ma), iib = 1 / mobMass(mb), ss = iia + iib, pp = (mD - dd) * 0.6;
			ma.x -= nnx * pp * iia / ss; ma.y -= nny * pp * iia / ss;
			mb.x += nnx * pp * iib / ss; mb.y += nny * pp * iib / ss; } }
	var pets = [];
	for (var pq = 0; pq < array_length(ST.battlePets); pq++) if (ST.battlePets[pq].hp > 0) array_push(pets, ST.battlePets[pq]);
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
		for (var i = 0; i < array_length(ST.agents); i++) { var a = ST.agents[i]; if (a.respawnTimer > 0) continue; var d = dist(m.x, m.y, a.x, a.y); if (d < bestD) { bestD = d; closest = a; } }
		if (closest != undefined) m.eyeAngle = arctan2(closest.y - m.y, closest.x - m.x);
		if (m.stage >= 3) {
			m.turretTimer -= dt;
			if (m.turretTimer <= 0) {
				m.turretTimer = 1.25;
				var target = undefined;
				for (var j = 0; j < array_length(ST.agents); j++) { var aa = ST.agents[j]; if (aa.team != m.team && aa.respawnTimer <= 0 && dist(m.x, m.y, aa.x, aa.y) < m.radius + 360) { target = aa; break; } }
				if (target != undefined) {
					var ang = arctan2(target.y - m.y, target.x - m.x);
					array_push(ST.bullets, { x: m.x + cos(ang) * m.radius, y: m.y + sin(ang) * m.radius, vx: cos(ang) * 480, vy: sin(ang) * 480,
						team: m.team, ownerId: "mother_" + m.team, dmg: 22, radius: 8, color: m.team == "ally" ? "#4fc1ee" : "#ff576d", life: 1.3, siege: false, isInfector: false });
				}
			}
		}
	}
	var SB = global.SPECIAL_BUILDS, E = global.ROLE_TUNING.engineer;
	for (var oi = array_length(ST.organs) - 1; oi >= 0; oi--) {
		var org = ST.organs[oi];
		org.timer -= dt;
		if (org.hitFlash > 0) org.hitFlash = max(0, org.hitFlash - dt);
		if (org.depositPulse > 0) org.depositPulse = max(0, org.depositPulse - dt * 2.2);
		if (org.life != undefined) { org.life -= dt; if (org.life <= 0) org.hp = 0; }
		if (org.timer <= 0) {
			if (org.type == "turret" || org.type == "heavy") {
				var hv = org.type == "heavy";
				org.timer = hv ? SB.heavy.interval : (org.boosted ? 0.85 : 1.1);
				var tRange = (hv ? SB.heavy.range : 340) * (org.team == "ally" ? 1 + 0.04 * runTeamLv("en_sharp") : 1);
				var tg = undefined;
				for (var k = 0; k < array_length(ST.agents); k++) { var ta = ST.agents[k]; if (ta.team != org.team && ta.respawnTimer <= 0 && dist(org.x, org.y, ta.x, ta.y) < tRange) { tg = ta; break; } }
				if (tg != undefined) {
					var an = arctan2(tg.y - org.y, tg.x - org.x);
					array_push(ST.bullets, { x: org.x, y: org.y, vx: cos(an) * 510, vy: sin(an) * 510, team: org.team, ownerId: "organ",
						dmg: (hv ? SB.heavy.dmg : (org.boosted ? 22 : 18)) * (org.team == "ally" ? 1 + E.sharpDmgPerLv * runTeamLv("en_sharp") : 1),
						radius: hv ? 8 : 6, color: hv ? "#f9924d" : "#4fc1ee", life: hv ? 1.15 : 1.0, siege: false, isInfector: false });
				}
			} else if (org.type == "heal") {
				org.timer = 1.0;
				var nHeal = count_organs(org.team, "heal");
				var healK = (1 + E.healStack * (nHeal - 1)) / max(1, nHeal);
				for (var h = 0; h < array_length(ST.agents); h++) { var ha = ST.agents[h];
					if (ha.team == org.team && ha.respawnTimer <= 0 && dist(org.x, org.y, ha.x, ha.y) < 190) ha.hp = min(ha.maxHp, ha.hp + 16 * healK); }
			} else if (org.type == "nest") {
				org.timer = 7.5;
				var cnt = 0;
				for (var q = 0; q < array_length(ST.minions); q++) if (ST.minions[q].team == org.team && ST.minions[q].squadOwnerId == undefined) cnt++;
				if (cnt < 16) { ST.minionSeq++; array_push(ST.minions, minion_new(org.x, org.y, org.team)); }
			}
		}
		if (org.hp <= 0) {
			if (org.type == "warehouse" && org.storedBiomass > 0) { var spill = floor(org.storedBiomass); if (spill > 0) spawnBiomassOrb(org.x, org.y, spill, 0, 0); }
			var big = org.type == "colony" || org.type == "warehouse";
			spawnParticles(org.x, org.y, org.team == "ally" ? "#4fc1ee" : "#ff576d", big ? 18 : 8, 150);
			spawnShockwave(org.x, org.y, big ? 110 : 50, "#ff576d");
			if (org.team == "ally" && org.life == undefined) addFloatingText(org.x, org.y - 24, big ? "¡COLONIA DESTRUIDA!" : "¡ESTRUCTURA DESTRUIDA!", "#ff576d");
			array_delete(ST.organs, oi, 1);
		}
	}
	var am = ST.allyMother, em = ST.enemyMother;
	if (am.hp <= 0 && am.diedByInvader) finishMatch(false, "COLONIA EXTINTA", "Los invasores destruyeron tu Célula Madre.");
	else if (em.hp <= 0 && em.diedByInvader) finishMatch(false, "¡EMPATE!", "Los invasores acabaron con la Madre rival. No fue tu victoria, pero te llevas la mitad del botín.", true);
	else if (em.hp <= 0) finishMatch(true, "¡DESTRUCCIÓN TOTAL!", "Erradicaste la Célula Madre enemiga.");
	else if (am.hp <= 0) finishMatch(false, "COLONIA EXTINTA", "Tu Célula Madre fue destruida.");
	else if (am.stage == 5) { ST.evoCountdown -= dt; if (ST.evoCountdown <= 0) finishMatch(true, "¡EVOLUCIÓN COMPLETADA!", "Tu Célula Madre alcanzó la Mitosis Final."); }
	else if (em.stage == 5) finishMatch(false, "EVOLUCIÓN RIVAL", "El organismo enemigo completó su mitosis.");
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
		var maxH = diff.waveSize + (em.stage >= 3 ? 1 : 0), cur = 0;
		for (var i = 0; i < array_length(ST.agents); i++) if (ST.agents[i].team == "enemy") cur++;
		if (cur < maxH) {
			var races = ["virus", "parasite", "leukocyte", "amoeba", "fungus"], roles = ["hunter", "harvester", "scout", "engineer"];
			var er = races[cur mod 5];
			array_push(ST.agents, createAgent({ id: "enemy_bot_" + string(current_time) + string(irandom(999)), name: "Cazador-0" + string(cur + 1), team: "enemy", race: er, role: roles[cur mod 4],
				custom: { race: er, skin: "classic", trail: "none", colorId: "race" }, x: global.ENEMY_BASE.x - 100, y: global.ENEMY_BASE.y + 100 }));
		}
	}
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
	for (var i = 0; i < array_length(ST.organs); i++) if (ST.organs[i].hp > 0 && dist(ST.organs[i].x, ST.organs[i].y, xx, yy) < 82) return false;
	mother.biomass -= cost;
	createStructure(type, "enemy", xx, yy, owner);
	return true;
}
function ensureEnemyEngineerEconomy(owner) {
	if (owner == undefined || owner.team != "enemy" || owner.role != "engineer") return;
	var mother = ST.enemyMother;
	if (mother.stage < 2 || dist(owner.x, owner.y, mother.x, mother.y) > 520) return;
	if (count_organs("enemy", "nest") == 0) {
		var spots = [[-150, 110], [-150, -110], [150, 110], [150, -110]];
		for (var i = 0; i < 4; i++) if (enemy_build_at(owner, "nest", 85, spots[i][0], spots[i][1])) return;
		return;
	}
	if (getEngineerWarehouse(owner) == undefined) {
		var sp2 = [[-105, 15], [105, 15], [-15, -105], [-15, 105]];
		for (var j = 0; j < 4; j++) if (enemy_build_at(owner, "warehouse", global.SPECIAL_BUILDS.warehouse.cost, sp2[j][0], sp2[j][1])) return;
	}
}
function updateEnemySquadAI(dt) {
	var em = ST.enemyMother;
	em.squadRecruitTimer = max(0, sget(em, "squadRecruitTimer", 0) - dt);
	if (em.squadRecruitTimer > 0) return;
	em.squadRecruitTimer = 1.6;
	for (var i = 0; i < array_length(ST.agents); i++) {
		var owner = ST.agents[i];
		if (owner.team != "enemy" || owner.hp <= 0 || owner.respawnTimer > 0) continue;
		ensureEnemyEngineerEconomy(owner);
		var current = squadMinionsFor(owner);
		if (array_length(current) >= global.SQUAD_MINION_MAX) continue;
		var cand = undefined, best = 205;
		for (var j = 0; j < array_length(ST.minions); j++) { var mn = ST.minions[j];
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
	ST.mobSpawnTimer -= dt;
	if (ST.mobSpawnTimer <= 0) { ST.mobSpawnTimer = 5.5; mapRespawnTick(); }
	ST.guardTimer -= dt;
	if (ST.guardTimer <= 0) { ST.guardTimer = 45; spawnGuardInvaders(false); }
	var W = global.WORLD_SIZE;
	for (var i = array_length(ST.mobs) - 1; i >= 0; i--) {
		if (i >= array_length(ST.mobs)) continue;
		var m = ST.mobs[i];
		if (m.hp <= 0) { array_delete(ST.mobs, i, 1); continue; }
		updateCellAnim(m.anim, dt);
		if (m.fireTimer > 0) m.fireTimer = max(0, m.fireTimer - dt);
		if (m.contactCd > 0) m.contactCd -= dt;
		applyMobPressure(m);
		if (m.entering) {
			var mom = m.entryTarget ?? m.mother;
			var eAng = arctan2(mom.y - m.y, mom.x - m.x), eSp = max(m.speed, 160) * 1.15;
			m.angle = eAng; m.vx = cos(eAng) * eSp; m.vy = sin(eAng) * eSp;
			m.x += m.vx * dt; m.y += m.vy * dt;
			var lim = m.radius + 30;
			if (m.x >= lim && m.x <= W - lim && m.y >= lim && m.y <= W - lim) { m.entering = false; spawnShockwave(m.x, m.y, m.radius * 3, m.color); }
			continue;
		}
		if (m.infected) m.infectTimer -= dt;
		var targetAgent = undefined;
		if (m.behavior != "neutral") {
			var bestD = m.aggroRange;
			for (var k = 0; k < array_length(ST.agents); k++) { var a = ST.agents[k];
				if (a.respawnTimer > 0) continue;
				var d = dist(m.x, m.y, a.x, a.y);
				var eff = m.aggroRange * (0.85 + getCargoRatio(a) * 0.45) * a.stealth;
				if (d < eff && d < bestD) { bestD = d; targetAgent = a; } }
		}
		mobSpecialAI(m, targetAgent, dt);
		if (m.type == "invader") {
			var mm = m.mother;
			if (m.guard) { m.homeX = m.post.x; m.homeY = m.post.y; }
			else if (m.centerRaid != undefined && m.centerRaid.t > 0) {
				var c = m.centerRaid; c.t -= dt;
				var tx = c.x, ty = c.y, bd = 1000000000;
				for (var o = 0; o < array_length(ST.mobs); o++) { var om = ST.mobs[o];
					if (om == m || om.hp <= 0 || om.type == "invader") continue;
					if (dist(om.x, om.y, c.x, c.y) > 1700 * global.MAP_SCALE) continue;
					var dd = dist(m.x, m.y, om.x, om.y);
					if (dd < bd) { bd = dd; tx = om.x; ty = om.y; } }
				m.homeX = tx; m.homeY = ty;
			} else if (mm != undefined) { m.homeX = mm.x; m.homeY = mm.y; }
			if (mm != undefined && dist(m.x, m.y, mm.x, mm.y) < mm.radius + m.radius + 60) damageMotherByInvader(mm, m.contact * 0.5 * dt);
			for (var q = 0; q < array_length(ST.organs); q++) { var oo = ST.organs[q]; if (dist(m.x, m.y, oo.x, oo.y) < m.radius + 40) oo.hp -= m.contact * 0.6 * dt; }
			for (var q2 = 0; q2 < array_length(ST.minions); q2++) { var om2 = ST.minions[q2]; if (dist(m.x, m.y, om2.x, om2.y) < m.radius + 40) om2.hp -= m.contact * 0.6 * dt; }
			m.forage = invaderForage(m, dt, targetAgent != undefined);
			if (m.guard && m.forage != undefined && dist(m.forage.x, m.forage.y, m.post.x, m.post.y) > 560) m.forage = undefined;
		}
		if (m.behavior == "neutral") {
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
					m.angle = toHome > 340 ? arctan2(m.homeY - m.y, m.homeX - m.x) : random(TAU);
				}
				m.vx += (cos(m.angle) * m.speed * 0.55 - m.vx) * 4 * dt;
				m.vy += (sin(m.angle) * m.speed * 0.55 - m.vy) * 4 * dt;
			}
		} else if (m.charge != undefined && targetAgent != undefined && dist(m.x, m.y, m.homeX, m.homeY) < 760) {
			mobChargeAI(m, targetAgent, dt);
		} else if (targetAgent != undefined && ((m.type == "invader" && !m.guard) || dist(m.x, m.y, m.homeX, m.homeY) < 680)) {
			var ang = arctan2(targetAgent.y - m.y, targetAgent.x - m.x);
			m.angle = ang;
			var dT = dist(m.x, m.y, targetAgent.x, targetAgent.y);
			var desired = m.type == "invader" ? m.radius + 15 : (m.behavior == "boss" ? 175 : 135);
			var dirMult = dT > desired ? 1 : -0.25;
			m.vx += (cos(ang) * m.speed * dirMult - m.vx) * 5 * dt;
			m.vy += (sin(ang) * m.speed * dirMult - m.vy) * 5 * dt;
			if (m.fireTimer <= 0) { m.fireTimer = m.fireRate; mobFire(m, ang); }
		} else if (m.type == "invader" && m.forage != undefined && sget(m.forage, "hp", 1) != 0) {
			var ang2 = arctan2(m.forage.y - m.y, m.forage.x - m.x);
			m.angle = ang2;
			m.vx += (cos(ang2) * m.speed * 0.9 - m.vx) * 4 * dt;
			m.vy += (sin(ang2) * m.speed * 0.9 - m.vy) * 4 * dt;
		} else {
			if (m.chState != 0) m.chState = 0;
			var toHome2 = dist(m.x, m.y, m.homeX, m.homeY);
			var stopD = (m.type == "invader" && m.mother != undefined && !(m.centerRaid != undefined && m.centerRaid.t > 0)) ? m.mother.radius + m.radius + 8 : 60;
			if (toHome2 > stopD) {
				m.angle = arctan2(m.homeY - m.y, m.homeX - m.x);
				m.vx += (cos(m.angle) * m.speed * 0.6 - m.vx) * 4 * dt;
				m.vy += (sin(m.angle) * m.speed * 0.6 - m.vy) * 4 * dt;
			} else { var mfr = power(0.9, dt * 60); m.vx *= mfr; m.vy *= mfr; }
		}
		m.x = clamp(m.x + m.vx * dt, m.radius + 30, W - m.radius - 30);
		m.y = clamp(m.y + m.vy * dt, m.radius + 30, W - m.radius - 30);
		if (m.type == "invader") {
			var moms = [ST.allyMother, ST.enemyMother];
			for (var mi = 0; mi < 2; mi++) { var mo = moms[mi];
				var dx = m.x - mo.x, dy = m.y - mo.y, dm = point_distance(0, 0, dx, dy), minD = mo.radius + m.radius;
				if (dm < minD) {
					if (dm < 0.001) { var ra = random(TAU); dx = cos(ra); dy = sin(ra); dm = 1; }
					var nx = dx / dm, ny = dy / dm;
					m.x = mo.x + nx * minD; m.y = mo.y + ny * minD;
					var vin = m.vx * nx + m.vy * ny;
					if (vin < 0) { m.vx -= vin * nx; m.vy -= vin * ny; }
				} }
			for (var o2 = 0; o2 < array_length(ST.mobs); o2++) { var ob = ST.mobs[o2];
				if (ob == m || ob.type != "invader" || ob.hp <= 0 || ob.entering) continue;
				var dx2 = m.x - ob.x, dy2 = m.y - ob.y, d2 = point_distance(0, 0, dx2, dy2), minD2 = (m.radius + ob.radius) * 0.9;
				if (d2 > 0.001 && d2 < minD2) { var pen = (minD2 - d2) * 0.5; m.x += dx2 / d2 * pen; m.y += dy2 / d2 * pen; } }
			m.x = clamp(m.x, m.radius + 30, W - m.radius - 30);
			m.y = clamp(m.y, m.radius + 30, W - m.radius - 30);
		}
		for (var g = 0; g < array_length(ST.agents); g++) { var ag = ST.agents[g];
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
	for (var ni = array_length(ST.minions) - 1; ni >= 0; ni--) {
		var mn = ST.minions[ni];
		if (mn.hp <= 0) {
			if (mn.squadOwnerId != undefined && mn.cargo > 0) spawnBiomassOrb(mn.x, mn.y, mn.cargo, (random(1) - 0.5) * 55, (random(1) - 0.5) * 55);
			if (ST.squadPending == mn) ST.squadPending = undefined;
			array_delete(ST.minions, ni, 1); continue;
		}
		if (mn.squadRecruitPending) { mn.vx = 0; mn.vy = 0; continue; }
		var owner = undefined;
		if (mn.squadOwnerId != undefined) { var ow = agent_by_id(mn.squadOwnerId); if (ow != undefined && ow.team == mn.team) owner = ow; }
		if (mn.squadOwnerId != undefined && (owner == undefined || (owner.hp <= 0 && owner.respawnTimer <= 0))) releaseSquadMinion(mn);
		if (mn.squadOwnerId != undefined && owner != undefined && owner.respawnTimer > 0) { mn.vx = 0; mn.vy = 0; continue; }
		if (mn.squadOwnerId != undefined && owner != undefined) { updateSquadMinionAI(mn, owner, dt); continue; }
		var goal = mn.team == "ally" ? ST.enemyMother : ST.allyMother;
		var ga = arctan2(goal.y - mn.y, goal.x - mn.x);
		mn.x += cos(ga) * 145 * dt; mn.y += sin(ga) * 145 * dt;
		mn.fireTimer -= dt;
		if (mn.fireTimer <= 0) {
			mn.fireTimer = 1.35;
			var target = undefined;
			for (var t1 = 0; t1 < array_length(ST.agents); t1++) { var ta = ST.agents[t1]; if (ta.team != mn.team && ta.respawnTimer <= 0 && dist(mn.x, mn.y, ta.x, ta.y) < 280) { target = ta; break; } }
			if (target == undefined) for (var t2 = 0; t2 < array_length(ST.mobs); t2++) { var tm = ST.mobs[t2]; if (tm.hp > 0 && dist(mn.x, mn.y, tm.x, tm.y) < 250) { target = tm; break; } }
			if (target != undefined) {
				var fa = arctan2(target.y - mn.y, target.x - mn.x);
				array_push(ST.bullets, { x: mn.x, y: mn.y, vx: cos(fa) * 440, vy: sin(fa) * 440, team: mn.team, ownerId: "minion", dmg: 10, radius: 5, color: "#4fc1ee", life: 0.9, siege: false, isInfector: false });
			}
		}
		if (dist(mn.x, mn.y, goal.x, goal.y) <= goal.radius + mn.radius) {
			goal.hp -= 28; goal.hitFlash = 0.25;
			spawnParticles(mn.x, mn.y, "#4fc1ee", 6, 90);
			array_delete(ST.minions, ni, 1);
		}
	}
}

// ---------- orbes, balas y efectos ----------
function updateEntities(dt) {
	var ag = ST.agents;
	for (var i = array_length(ST.biomassOrbs) - 1; i >= 0; i--) {
		var orb = ST.biomassOrbs[i];
		orb.pulse += dt * 5;
		orb.x += orb.vx * dt; orb.y += orb.vy * dt;
		var fr = power(0.92, dt * 60); orb.vx *= fr; orb.vy *= fr;
		var collected = false;
		for (var k = 0; k < array_length(ag); k++) { var a = ag[k];
			if (a.respawnTimer > 0 || a.cargo >= a.maxCargo) continue;
			var d = dist(a.x, a.y, orb.x, orb.y);
			var magnetR = a.radius + (a.role == "harvester" ? 105 : 54) * a.magnetMult;
			if (d < magnetR && d > 1) { var pull = (1 - d / magnetR) * 380; orb.x += ((a.x - orb.x) / d) * pull * dt; orb.y += ((a.y - orb.y) / d) * pull * dt; }
			if (d <= a.radius + orb.radius + 4) {
				var lg = (a.isPlayer && ST.run != undefined) ? run_gather(ST.run.level) : 1;
				var gain = min(a.maxCargo - a.cargo, max(1, round(orb.value * lg * (1 + 0.08 * runLv(a, "hv_rich")))));
				a.cargo += gain;
				gainXp(a, gain * global.RUN_TUNING.xp.harvester.orb, "harvester");
				if (a.isPlayer) for (var bp = 0; bp < array_length(ST.battlePets); bp++) matchPetXp(ST.battlePets[bp], gain * 0.25);
				if (a.isPlayer) { sfx_play("pickup"); addFloatingText(orb.x, orb.y - 10, "+" + string(gain), "#4ddb8f"); }
				collected = true; break;
			} }
		if (collected) array_delete(ST.biomassOrbs, i, 1);
	}
	var W = global.WORLD_SIZE;
	for (var bi = array_length(ST.bullets) - 1; bi >= 0; bi--) {
		var b = ST.bullets[bi];
		b.x += b.vx * dt; b.y += b.vy * dt; b.life -= dt;
		var hit = b.life <= 0 || b.x < 10 || b.y < 10 || b.x > W - 10 || b.y > W - 10;
		if (!hit) for (var q = 0; q < array_length(ag); q++) { var t = ag[q];
			if (t.team != b.team && t.respawnTimer <= 0 && dist(b.x, b.y, t.x, t.y) <= t.radius + b.radius) {
				var att = agent_by_id(b.ownerId);
				damageAgent(t, b.dmg, att);
				if (att != undefined && att.role == "hunter") t.markTimer = global.ROLE_TUNING.hunter.markTime + 0.6 * runLv(att, "hn_prey");
				else if (runLv(att, "sc_mark") > 0) t.markTimer = max(t.markTimer, 1 + 0.5 * runLv(att, "sc_mark"));
				t.vx += b.vx * 0.09 / t.mass; t.vy += b.vy * 0.09 / t.mass;
				spawnParticles(b.x, b.y, b.color, 5, 90);
				hit = true; break;
			} }
		if (!hit && b.team != "ally") for (var p = 0; p < array_length(ST.battlePets); p++) { var pet = ST.battlePets[p];
			if (pet.hp > 0 && dist(b.x, b.y, pet.x, pet.y) <= pet.size + b.radius + 2) { damageBattlePet(pet, b.dmg); spawnParticles(b.x, b.y, "#ff576d", 5, 90); hit = true; break; } }
		if (!hit && (b.team != "neutral_mob" || b.siege)) hit = hitEnemyStructure(b);
		if (!hit && b.siege) { var moms = [ST.allyMother, ST.enemyMother];
			for (var mi = 0; mi < 2; mi++) { var mom = moms[mi]; if (dist(b.x, b.y, mom.x, mom.y) <= mom.radius + b.radius) { damageMotherByInvader(mom, b.dmg); mom.hitFlash = 0.25; hit = true; break; } } }
		if (!hit && b.team != "neutral_mob") for (var mq = 0; mq < array_length(ST.mobs); mq++) { var m = ST.mobs[mq];
			if (m.hp > 0 && dist(b.x, b.y, m.x, m.y) <= m.radius + b.radius) {
				var att2 = agent_by_id(b.ownerId);
				if (b.isInfector) {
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
			if (dist(b.x, b.y, tmom.x, tmom.y) <= tmom.radius + b.radius) { tmom.hp -= b.dmg; tmom.hitFlash = 0.25; spawnParticles(b.x, b.y, b.color, 6, 95); hit = true; }
		}
		if (hit) array_delete(ST.bullets, bi, 1);
	}
	for (var s = array_length(ST.sporeClouds) - 1; s >= 0; s--) {
		var sc = ST.sporeClouds[s];
		sc.life -= dt;
		for (var g = 0; g < array_length(ag); g++) { var aa = ag[g];
			if (aa.respawnTimer > 0) continue;
			if (dist(sc.x, sc.y, aa.x, aa.y) < sc.radius) { if (aa.team == sc.team) aa.hp = min(aa.maxHp, aa.hp + 12 * dt); else damageAgent(aa, 18 * dt, undefined); } }
		if (sc.life <= 0) array_delete(ST.sporeClouds, s, 1);
	}
	fx_tick(ST.particles, dt, true);
	for (var w = array_length(ST.shockwaves) - 1; w >= 0; w--) { var sw = ST.shockwaves[w]; sw.life -= dt; sw.r = sw.maxR * (1 - sw.life / sw.maxLife); if (sw.life <= 0) array_delete(ST.shockwaves, w, 1); }
	fx_tick(ST.trailParticles, dt, false);
	fx_tick(ST.dashGhosts, dt, false);
	for (var f = array_length(ST.floatingTexts) - 1; f >= 0; f--) { var ft = ST.floatingTexts[f]; ft.y -= 34 * dt; ft.life -= dt; if (ft.life <= 0) array_delete(ST.floatingTexts, f, 1); }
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
	var dnaReward, gemReward;
	if (draw) {
		var fullDna = 180 + floor(ST.stats.bioDeposited * 0.25) + ST.stats.kills * 20;
		dnaReward = floor(fullDna / 2); gemReward = 6;
	} else {
		dnaReward = (victory ? 180 : 75) + floor(ST.stats.bioDeposited * 0.25) + ST.stats.kills * 20;
		gemReward = victory ? 12 : 3;
	}
	PF.dna += dnaReward; PF.gems += gemReward;
	var chestMsg = "";
	if (victory && !draw) chestMsg = grantEarnedChest("play", randomCategory(), 0);
	saveProfile();
	ST.endInfo = { title: title, subtitle: subtitle, victory: victory, draw: draw, chest: chestMsg,
		stats: "Nivel: " + string(ST.run != undefined ? ST.run.level : 1) + " | Biomasa: " + string(ST.stats.bioDeposited) + " | Bajas: " + string(ST.stats.kills) + " | +" + string(dnaReward) + " ADN, +" + string(gemReward) + " Núcleos",
		color: draw ? "#4fc1ee" : (victory ? "#f3c349" : "#ff576d"), t: 0 };
	global.aud.sup = false;
	if (victory || draw) sfx_play("victory"); else sfx_play("defeat");
}
