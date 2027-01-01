/// scr_partida — Inicio de partida, agentes, mobs, mejoras de partida (RUN) y efectos básicos.
/// Traducción directa de las funciones del original con los mismos nombres.

#macro ST global.state
#macro PF global.profile

// ---------- utilidades de combate ----------
function getCargoRatio(agent) { return clamp(agent.cargo / max(1, agent.maxCargo), 0, 1); }
function getSpeedMult(agent) {
	var weightPenalty = agent.role == "harvester" ? 0.18 : 0.36;
	var m = 1 - getCargoRatio(agent) * weightPenalty;
	if (agent.role == "hunter" && hasMarkedPreyNear(agent)) m *= global.ROLE_TUNING.hunter.chaseSpeed;
	if (agent.warCry > 0) m *= global.ROLE_TUNING.hunter.crySpeed;
	return m;
}
function hasMarkedPreyNear(hunter) {
	var R = global.ROLE_TUNING.hunter.chaseRange, ag = ST.agents;
	for (var i = 0; i < array_length(ag); i++) { var o = ag[i];
		if (o.team != hunter.team && o.respawnTimer <= 0 && o.markTimer > 0 && dist(hunter.x, hunter.y, o.x, o.y) < R) return true; }
	return false;
}
function getGuardReduction(agent) {
	var T = global.ROLE_TUNING.hunter, ag = ST.agents;
	for (var i = 0; i < array_length(ag); i++) { var h = ag[i];
		if (h != agent && h.team == agent.team && h.role == "hunter" && h.respawnTimer <= 0 && dist(h.x, h.y, agent.x, agent.y) <= T.guardRadius) return T.guardReduction; }
	return 0;
}
function addFloatingText(xx, yy, text, color = "#4ddb8f") {
	var flife = global.IS_TOUCH ? 0.85 : 1.15;
	array_push(ST.floatingTexts, { x: xx, y: yy, text: text, color: color, life: flife, maxLife: flife });
}
function spawnShockwave(xx, yy, maxR, color) {
	array_push(ST.shockwaves, { x: xx, y: yy, r: 8, maxR: maxR, color: color, life: 0.45, maxLife: 0.45 });
}
function spawnParticles(xx, yy, color, count = 8, spd = 110) {
	for (var i = 0; i < count; i++) {
		var a = random(TAU), sp = spd * (0.4 + random(0.8));
		array_push(ST.particles, { x: xx, y: yy, vx: cos(a) * sp, vy: sin(a) * sp, size: 4 + irandom(3), color: color, life: 0.45 + random(0.3), maxLife: 0.75 });
	}
}
function spawnBiomassOrb(xx, yy, value = 12, vx = 0, vy = 0) {
	array_push(ST.biomassOrbs, { x: clamp(xx, 60, global.WORLD_SIZE - 60), y: clamp(yy, 60, global.WORLD_SIZE - 60),
		vx: vx, vy: vy, value: value, radius: value >= 25 ? 11 : 7, pulse: random(TAU) });
}

// ---------- agentes ----------
function createAgent(opts) {
	var r = global.RACES[$ opts.race] ?? global.RACES.amoeba;
	var roleDef = global.ROLES[$ opts.role] ?? global.ROLES.hunter;
	var lv = sget(opts, "isPlayer", false) ? raceLevel(r.id) : 1;   // solo el jugador tiene nivel de personaje
	var syn = raceSynergy(r.id, roleDef.id);                          // 1.5.42: sinergia personaje + rol
	var maxHp = round(r.baseHp * raceLvMult(r.id, "hp", lv) * syn_get(syn, "hp"));
	var maxCargo = round(r.baseCap * roleDef.cargoMult * raceLvMult(r.id, "cargo", lv) * syn_get(syn, "cargo"));
	var spd = r.baseSpeed * roleDef.speedMult * syn_get(syn, "spd");
	var dmg = round(r.bulletDmg * roleDef.dmgMult * raceLvMult(r.id, "dmg", lv) * syn_get(syn, "dmg"));
	var fireRate = r.fireRate * (roleDef[$ "fireMult"] ?? 1) * syn_get(syn, "rate");
	var cdMult = (lv >= 5 ? 0.9 : 1) * syn_get(syn, "cd");             // nivel 5: la habilidad racial recarga −10%
	var vis = round(330 * roleDef.visionMult * syn_get(syn, "vis"));
	return {
		id: opts.id, name: opts.name, team: opts.team, isPlayer: sget(opts, "isPlayer", false),
		race: r.id, role: roleDef.id, raceLvl: lv,
		base: { maxHp: maxHp, baseSpeed: spd, bulletDmg: dmg, fireRate: fireRate, maxCargo: maxCargo, skillMaxCd: r.cooldown * cdMult, visionRadius: vis },
		regen: 0, magnetMult: 1, cdMult: 1,
		visionRadius: vis, beaconTimer: 3.0, healAuraTimer: 1.2,
		toolCd: 2.0, warCry: 0, markTimer: 0, nodeCargo: 0,
		custom: opts[$ "custom"] ?? { race: r.id, skin: "classic", trail: "none", colorId: "race" },
		x: opts.x, y: opts.y, vx: 0, vy: 0,
		radius: kitOf(r.id) == "leukocyte" ? 28 : 24, mass: r.mass,
		hp: maxHp, maxHp: maxHp, cargo: 0, maxCargo: maxCargo,
		baseSpeed: spd, bulletDmg: dmg, fireRate: fireRate, fireTimer: 0,
		stealth: r.stealth,
		angle: opts.team == "ally" ? -pi / 4 : (3 * pi) / 4,
		skillCooldown: 0, skillMaxCd: r.cooldown * cdMult, skillActive: 0,
		dashCooldown: 0, dashTimer: 0, respawnTimer: 0,
		carriedEggs: [], anim: createCellAnimState(),
		aiTimer: 0, aiGoal: { x: global.WORLD_SIZE / 2, y: global.WORLD_SIZE / 2 },
		// campos que el original añade sobre la marcha
		manualAngle: undefined,
		botStage: 0, shield: 0, pingCd: 0,
		ramCd: 0,
		// 1.5.41-1.9.x
		spawnGrace: 0, hurtT: -99, foeId: undefined, foeT: 0, markedUntil: 0, slowUntil: 0, abTick: 0, fly: undefined, _fly: false, _air: false, _z: 0,
		plan: undefined, supportGoal: undefined, supportGoalWhy: "", _lvToast: -9999, _planT: -9, _th: 1, _ix: 0, _iy: 0, _if: false
	};
}

/// Crea al empezar las letras que usa la partida: abrir una fuente a mitad de juego paraba la imagen unos 10 ms
function fuentes_partida() {
	var F = [["ps2p", [6, 7, 8, 9, 10, 11, 12, 14]], ["silkb", [8, 10, 11, 12]], ["silk", [10]], ["lilita", [9, 11, 12, 13, 26]]], T = "", t = get_timer();
	for (var c = 32; c < 127; c++) T += chr(c);
	T += "ÁÉÍÓÚÑÜáéíóúñü¡¿·×";
	for (var i = 0; i < array_length(F); i++) for (var j = 0; j < array_length(F[i][1]); j++) { draw_set_font(cv_get_font(F[i][0], F[i][1][j])); string_width(T); }
	if (global.selftest >= 0) show_debug_message("FUENTES ms=" + string((get_timer() - t) / 1000));
}
function startMatch() {
	pul_limpia(); membrana("#7dffc4", 750);
	rollMinionLooks();
	if (ST.habitatMode) habitat_toggle(false);
	hab_flush();
	tex_soltar("Habitat");
	tex_cargar("Partida"); tex_cargar("Fauna");
	fau_texturas(fau_especies(PF.habitat.fauna, "deployed")); fau_texturas([], true); global.fau_muertes = [];
	fuentes_partida();
	global.aud.starting = true;
	ST.mode = "playing";
	ST.timeElapsed = 0; ST.evoCountdown = 75;
	ST.placingOrganType = undefined; ST.placingRoleTool = undefined;
	ST.run = undefined; ST.runPick = undefined;
	ST.stats = { bioDeposited: 0, kills: 0, organsBuilt: 0, bounty: 0 };
	ST.bullets = []; ST.biomassOrbs = []; ST.sporeClouds = []; ST.particles = []; ST.shockwaves = [];
	ST.trailParticles = []; ST.dashGhosts = []; ST.floatingTexts = []; ST.organs = []; ST.minions = [];
	ST.minionSeq = 0; ST.tacticalMarkers = []; ping_cerrar(); global.sen.mas = false; global.mob.pag = 0; global.rival.u = undefined; global.rival.visto = undefined;
	org_reset();
	ST.virusFx = []; ST.prog = undefined; ST.motherAlertAt = -99; ST.nexus = undefined; ST.rivalRaid = undefined;
	ST.contaminados = []; ST.contamKey = undefined; ST.roamToastDone = false;
	ST.battlePets = []; ST.battleEggs = []; ST.mobs = [];
	ST.invTimer = 0; ST.invLevel = 1;
	ST.threat = 1; ST.waveNum = 0; ST.nextBossThreat = 4; ST.guardTimer = 40;
	ST.beacons = []; ST.collectors = []; ST.mobSpawnTimer = 3.0;
	ST.toasts = []; ST.endInfo = undefined; ST.lockTarget = undefined;
	ST.squadPending = undefined; ST.squadNearby = undefined;
	var themeId = pickMapTheme();
	applyDifficultyWorld(themeId);
	applyMapTheme(themeId);
	resetFogOfWar();
	var ms0 = global.MOTHER_STAGES[0];
	ST.allyMother = { team: "ally", x: global.ALLY_BASE.x, y: global.ALLY_BASE.y, stage: 1, biomass: 0, hp: ms0.maxHp, maxHp: ms0.maxHp,
		radius: ms0.radius, spawnTimer: 3, turretTimer: 1.5, breathePhase: 0, depositPulse: 0, hitFlash: 0, eyeAngle: -pi / 4, orbitAngle: 0,
		shield: 0, diedByInvader: false, aiDecisionTimer: 0, squadRecruitTimer: 0, invRelief: 0, burst: false, burstAt: 0, stageAtFall: 0 };
	ST.enemyMother = { team: "enemy", x: global.ENEMY_BASE.x, y: global.ENEMY_BASE.y, stage: 1, biomass: 0, hp: ms0.maxHp, maxHp: ms0.maxHp,
		radius: ms0.radius, spawnTimer: 3, turretTimer: 1.5, aiDecisionTimer: 2.0, breathePhase: 1.5, depositPulse: 0, hitFlash: 0, eyeAngle: (3 * pi) / 4, orbitAngle: 0,
		shield: 0, diedByInvader: false, squadRecruitTimer: 0, invRelief: 0, burst: false, burstAt: 0, stageAtFall: 0 };
	ST.agents = [];
	var player = createAgent({ id: "player", name: PF.name, team: "ally", isPlayer: true, race: ST.custom.race, role: ST.custom.role,
		custom: struct_copy(ST.custom), x: global.ALLY_BASE.x + 120, y: global.ALLY_BASE.y - 120 });
	array_push(ST.agents, player);
	for (var idx = 0, _q1 = ST.squadBots; idx < array_length(_q1); idx++) {
		var b = _q1[idx];
		array_push(ST.agents, createAgent({ id: "ally_bot_" + string(idx), name: b.name, team: "ally", race: b.race, role: b[$ "role"] ?? "scout",
			custom: { race: b.race, skin: "classic", trail: "bubbles", colorId: "race" }, x: global.ALLY_BASE.x + 90 + idx * 45, y: global.ALLY_BASE.y - 60 - idx * 45 }));
	}
	var diff = global.DIFFICULTIES[$ ST.difficulty] ?? global.DIFFICULTIES.normal;
	var enemyRaces = ["virus", "parasite", "leukocyte", "amoeba", "fungus"];
	var enemyRoles = ["hunter", "harvester", "scout", "engineer"];
	for (var i = 0; i < diff.waveSize; i++) {
		var er = enemyRaces[i mod 5];
		array_push(ST.agents, createAgent({ id: "enemy_bot_" + string(i), name: "Cazador-0" + string(i + 1), team: "enemy", race: er, role: enemyRoles[i mod 4],
			custom: { race: er, skin: "classic", trail: "none", colorId: "race" }, x: global.ENEMY_BASE.x - 110 - i * 40, y: global.ENEMY_BASE.y + 110 + i * 40 }));
	}
	spawnInitialMobs();
	spawnDeployedBattlePets();
	updateFogOfWar(0.016);
	runInit(player);
	ST.camera.x = player.x; ST.camera.y = player.y;
	global.aud.starting = false;
	sfx_play("skill");
}

function spawnMob(typeKey, xx, yy) {
	var df = global.MOB_TYPES[$ typeKey] ?? global.MOB_TYPES.bacteria;
	var px = clamp(xx, 180, global.WORLD_SIZE - 180), py = clamp(yy, 180, global.WORLD_SIZE - 180);
	var fd = sget(currentDifficulty(), "faunaPower", 1);
	var mob = {
		id: "mob_" + string(irandom(999999999)), type: df.id, name: df.name, behavior: df.behavior,
		x: px, y: py, homeX: px, homeY: py, vx: 0, vy: 0,
		hp: round(df.maxHp * fd), maxHp: round(df.maxHp * fd), radius: df.radius, speed: df.speed,
		aggroRange: sget(df, "aggroRange", 0), bulletDmg: round(sget(df, "bulletDmg", 0) * fd),
		fireRate: (sget(df, "fireRate", 0) != 0) ? df.fireRate : 1.4, fireTimer: random(1.2),
		biomassDrop: df.biomassDrop, orbs: df.orbs, palette: df.palette,
		infected: false, infectTimer: 0, eggLaid: false,
		angle: random(TAU), wanderTimer: 0.5 + random(2.0), fleeTimer: 0, aggroTargetId: undefined, anim: createCellAnimState(),
		// claves extra (MOB_EXTRA_KEYS) y estado que el original añade sobre la marcha
		art: undefined, base: undefined, skittish: 0, spreadN: 0, spreadArc: 0, bulletSpeed: 0, bulletLife: 0, bulletColor: undefined, bulletRadius: 0,
		ringN: 0, ringEvery: 0, charge: undefined, contact: 0, tagColor: undefined, special: undefined, impactBurst: undefined,
		specialCd: undefined, specialState: 0, specialT: 0, specialX: 0, specialY: 0, volley: 0,
		chState: 0, chT: 0, chCd: undefined, chAng: 0, contactCd: 0,
		kind: undefined, boss: false, species: undefined, color: undefined, mother: undefined, reward: 0,
		evo: 0, evoBase: undefined, evoMass: 0, evoNeed: [], evoCd: 0, evoStrength: 1, baseName: "", berserk: false,
		guard: false, post: undefined, postIdx: -1, centerRaid: undefined, entering: false, entryTarget: undefined,
		pLvl: -1, b0: undefined, dmgK: 1,
		targetRef: undefined, forage: undefined,
		// 1.5.20-1.9.x: asedio, antiencierro, agresión, guerra entre mobs, ápice
		siegeClock: undefined, retreatT: 0, retreating: false, ignoreId: undefined, ignoreT: 0, scatterT: 0, chaseId: undefined,
		threat: undefined, aggroT: 0, provoked: false, warCd: 0, warT: 0, warWith: undefined, duelCd: 0, roamer: false,
		apex: false, genericElite: false, markedUntil: 0, slowUntil: 0, _aggro: 0, contaminated: false, _ac: 0, _lej: false, _quieto: false
	};
	var ks = global.MOB_EXTRA_KEYS;
	for (var i = 0; i < array_length(ks); i++) { var v = df[$ ks[i]]; if (v != undefined) mob[$ ks[i]] = v; }
	array_push(ST.mobs, mob);
	return mob;
}

// Tamaño del mapa y posiciones de las Madres según la dificultad.
function applyDifficultyWorld(themeId) {
	var cfg = global.DIFFICULTIES[$ ST.difficulty] ?? global.DIFFICULTIES.normal;
	global.MAP_SCALE = sget(cfg, "mapScale", 1);
	global.WORLD_SIZE = round(global.WORLD_BASE * global.MAP_SCALE);
	global.FOG_CELL_SIZE = global.WORLD_SIZE / global.FOG_GRID;
	var W = global.WORLD_SIZE, M = 650, FAR = 1150;
	var avoid = mapAvoidSpots(themeId);
	var corners = { SW: [M, W - M], NE: [W - M, M], NW: [M, M], SE: [W - M, W - M] };
	var ally = undefined, enemy = undefined;
	if (!(sget(cfg, "baseInset", 0) > 0)) {
		var pairs = [["SW", "NE"], ["NE", "SW"], ["NW", "SE"], ["SE", "NW"]];
		array_shuffle_ext(pairs);
		for (var i = 0; i < 4; i++) {
			var ca = corners[$ pairs[i][0]], ce = corners[$ pairs[i][1]];
			if (spot_ok(ca, avoid, FAR) && spot_ok(ce, avoid, FAR)) { ally = ca; enemy = ce; break; }
		}
	} else {
		for (var k = 0; k < 600 && ally == undefined; k++) {
			var a = rnd_edge_spot(W, M, cfg.baseInset), e = rnd_edge_spot(W, M, cfg.baseInset);
			if (point_distance(a[0], a[1], e[0], e[1]) >= W * 0.62 && spot_ok(a, avoid, FAR) && spot_ok(e, avoid, FAR)) { ally = a; enemy = e; }
		}
	}
	if (ally == undefined) { ally = corners.SW; enemy = corners.NE; }
	global.ALLY_BASE.x = round(ally[0]); global.ALLY_BASE.y = round(ally[1]);
	global.ENEMY_BASE.x = round(enemy[0]); global.ENEMY_BASE.y = round(enemy[1]);
	ST.camera.x = global.ALLY_BASE.x; ST.camera.y = global.ALLY_BASE.y;
}
function spot_ok(p, avoid, far) {
	for (var i = 0; i < array_length(avoid); i++) if (point_distance(p[0], p[1], avoid[i][0], avoid[i][1]) < far) return false;
	return true;
}
function rnd_edge_spot(W, M, inset) {
	var s = irandom(3), t = M + random(W - 2 * M), ins = M + random(inset);
	return s == 0 ? [t, ins] : (s == 1 ? [W - ins, t] : (s == 2 ? [t, W - ins] : [ins, t]));
}
function spawnInitialMobs() {
	apex_reset();
	ST.apexTimer = global.APEX_RESPAWN;
	mapSpawnInitial(); spawnGuardInvaders(true);
	if (apexActive()) spawnApex();
}
function currentDifficulty() { return global.DIFFICULTIES[$ ST.difficulty] ?? global.DIFFICULTIES.normal; }

// ---------- MEJORAS DE PARTIDA (RUN) ----------
function runLv(agent, sid) { if (agent == undefined || !agent.isPlayer || ST.run == undefined) return 0; return ST.run.cards[$ sid] ?? 0; }
function runTeamLv(sid) { if (ST.run == undefined) return 0; return ST.run.cards[$ sid] ?? 0; }
function toolCdFor(a, base) { return max(1.2, base * a.cdMult); }
function colonyDepositEff(team) { return min(1, global.ROLE_TUNING.engineer.colonyDepositEff + (team == "ally" ? 0.05 * runTeamLv("en_colony") : 0)); }
function runInit(player) {
	ST.run = { level: 1, xp: 0, need: run_need_at(1, 1), pending: 0, skillPoints: 0, cards: {}, rerolls: 0, radarT: 6, totalXp: 0, hpOwed: 0, build: build_partida(player.role) };
	global.mob.open = false;
	ST.runPick = undefined;
	applyRunStats(player);
}
function applyRunStats(a) {
	if (a == undefined) return;
	var C = ST.run != undefined ? ST.run.cards : {};
	var oldMax = a.maxHp, B = global.BAL;
	a.maxHp = a.base.maxHp + 22 * (C[$ "st_hp"] ?? 0) + (ST.run != undefined ? B.levelHp * (ST.run.level - 1) : 0);
	if (a.maxHp > oldMax) a.hp += a.maxHp - oldMax;
	a.baseSpeed = a.base.baseSpeed * (1 + 0.06 * (C[$ "st_speed"] ?? 0));
	a.bulletDmg = a.base.bulletDmg * (1 + B.dmgBonus[min(5, C[$ "st_dmg"] ?? 0)]);
	a.fireRate = a.base.fireRate / (1 + B.rateBonus[min(5, C[$ "st_rate"] ?? 0)]);
	a.maxCargo = round(a.base.maxCargo * (1 + 0.15 * (C[$ "st_cargo"] ?? 0)));
	a.cdMult = 1 - 0.07 * (C[$ "st_cd"] ?? 0);
	a.skillMaxCd = a.base.skillMaxCd * a.cdMult;
	a.regen = 0.8 * (C[$ "st_regen"] ?? 0);
	a.magnetMult = (1 + 0.20 * (C[$ "st_magnet"] ?? 0)) * (ST.run != undefined ? run_magnet(ST.run.level) : 1);
	a.visionRadius = round(a.base.visionRadius * (1 + 0.08 * (C[$ "st_vision"] ?? 0)));
}
function gainXp(agent, amt, role = undefined) {
	var run = ST.run;
	if (run == undefined || agent == undefined || !agent.isPlayer || ST.mode != "playing" || !(amt > 0)) return;
	if (role != undefined && agent.role != role) return;
	if (run.level >= global.RUN_TUNING.maxLevel) return;
	run.totalXp += amt; run.xp += amt;
	runCheckLevelUps(agent);
}
function runCheckLevelUps(p) {
	var run = ST.run;
	if (run == undefined || p == undefined) return;
	var ups = 0, mx = global.RUN_TUNING.maxLevel;
	while (run.level < mx && run.xp >= run.need) { run.xp -= run.need; run.level++; run.skillPoints++; run.need = runNeedFor(run.level); ups++; }
	if (run.level >= mx) run.xp = 0;
	if (ups == 0) return;
	applyRunStats(p);
	p.hp = min(p.maxHp, p.hp + p.maxHp * global.RUN_TUNING.healOnLevel);
	pushToast(ups > 1 ? "NIVEL " + string(run.level) + ": +" + string(ups) + " PUNTOS DE HABILIDAD" : "NIVEL " + string(run.level) + ": +1 PUNTO DE HABILIDAD");
	addFloatingText(p.x, p.y - 42, "NIVEL " + string(run.level) + " · +" + string(ups) + " PUNTO" + (ups > 1 ? "S" : ""), "#b092f7");
	spawnShockwave(p.x, p.y, 110, "#b092f7");
	sfx_play("levelUp");
}
function runNeedFor(level) { return run_need_at(level, ST.allyMother != undefined ? ST.allyMother.stage : 1); }
function runSyncMass() {
	var run = ST.run, p = runPlayer();
	if (run == undefined || p == undefined) return;
	var needNow = runNeedFor(run.level);
	if (needNow != run.need) { run.need = needNow; runCheckLevelUps(p); }
}
function runOnKill(attacker, kind, victim) {
	if (attacker == undefined || !sget(attacker, "isPlayer", false) || ST.run == undefined) return;
	if (attacker.role == "hunter") {
		var X = global.RUN_TUNING.xp.hunter, xp;
		if (kind == "agent") xp = X.agent;
		else if (victim != undefined && victim.behavior == "boss") xp = X.boss;
		else xp = X.mob + min(120, X.perBio * (victim != undefined ? victim.biomassDrop : 0));
		gainXp(attacker, xp, "hunter");
	}
	var L = runLv(attacker, "hn_thirst");
	if (L > 0 && attacker.hp > 0) {
		var h = attacker.maxHp * 0.05 * L;
		attacker.hp = min(attacker.maxHp, attacker.hp + h);
		addFloatingText(attacker.x, attacker.y - 30, "+" + string(round(h)) + " VIDA", "#ff576d");
	}
}
function runFogXp(n) { if (!(n > 0)) return; var p = runPlayer(); if (p != undefined && p.role == "scout") gainXp(p, n * global.RUN_TUNING.xp.scout.fog, "scout"); }
function runTickAgent(a, dt) {
	if (!a.isPlayer || ST.run == undefined) return;
	if (a.regen > 0 && a.hp < a.maxHp) a.hp = min(a.maxHp, a.hp + a.regen * dt);
	var rl = runLv(a, "sc_radar");
	if (rl > 0) {
		ST.run.radarT -= dt;
		if (ST.run.radarT <= 0) {
			ST.run.radarT = max(3.5, 10 - 1.2 * rl);
			var R = 360 + 50 * rl, n = 0;
			for (var i = 0, _q2 = ST.agents; i < array_length(_q2); i++) { var o = _q2[i];
				if (o.team != a.team && o.respawnTimer <= 0 && dist(a.x, a.y, o.x, o.y) <= R) { o.markTimer = max(o.markTimer, 2.5 + 0.5 * rl); n++; } }
			spawnShockwave(a.x, a.y, R, "#4fc1ee");
			if (n > 0) addFloatingText(a.x, a.y - 34, "RADAR: " + string(n) + " MARCADO" + (n > 1 ? "S" : ""), "#4fc1ee");
		}
	}
}
function runFireExtras(a) {
	var L = runLv(a, "hn_burst");
	if (L == 0) return;
	var pairs = ceil(L / 2), f = global.BAL.burstBudget[min(5, L)] / (2 * pairs);
	for (var k = 1; k <= pairs; k++) { fireBullet(a, a.angle - 0.18 * k, a.bulletDmg * f); fireBullet(a, a.angle + 0.18 * k, a.bulletDmg * f); }
}
/// Texto de la descripción (los desc(l) del original se guardaron como lista por nivel)
function skill_desc(df, l) { var d = df.desc; if (is_array(d)) return d[clamp(l, 0, array_length(d) - 1)]; return string(d); }
function run_def(sid) {
	for (var i = 0; i < array_length(global.RUN_STATS); i++) if (global.RUN_STATS[i].id == sid) return global.RUN_STATS[i];
	for (var r = 0; r < 4; r++) { var ab = global.RUN_ABILITIES[$ global.FIC_ROLES[r]]; for (var j = 0; j < array_length(ab); j++) if (ab[j].id == sid) return ab[j]; }
	return undefined;
}
function runBuySkill(sid) {
	var run = ST.run, p = runPlayer();
	if (run == undefined || p == undefined || run.skillPoints <= 0) return;
	var df = run_def(sid);
	if (df == undefined) return;
	var current = run.cards[$ sid] ?? 0;
	if (current >= df.max) return;
	if (current >= plan_tope(sid)) { pushToast(build_nivel(plan_lv(), sid) > 0 ? "YA LLEGASTE AL NIVEL DE TU BUILD" : "NO ESTÁ EN TU BUILD"); return; }
	if (build_es_hab(sid) && current == 0 && plan_habs_usadas() >= global.RUN_TUNING.slots) { pushToast("LÍMITE: " + string(global.RUN_TUNING.slots) + " HABILIDADES EN TOTAL"); return; }
	run.cards[$ sid] = current + 1;
	run.skillPoints--;
	applyRunStats(p);
	var level = run.cards[$ sid], B = global.BAL, fb;
	switch (sid) {
		case "st_speed": fb = "+6% velocidad"; break;
		case "st_hp": fb = "+22 vida máxima"; break;
		case "st_dmg": fb = "+" + string(round((B.dmgBonus[level] - B.dmgBonus[level - 1]) * 100)) + "% daño"; break;
		case "st_rate": fb = "+" + string(round((B.rateBonus[level] - B.rateBonus[level - 1]) * 100)) + "% cadencia"; break;
		case "st_cargo": fb = "+15% capacidad de masa"; break;
		case "st_cd": fb = "−7% enfriamiento"; break;
		case "st_regen": fb = "+0,8 vida/s"; break;
		case "st_magnet": fb = "+20% atracción de masa"; break;
		case "st_vision": fb = "+8% visión"; break;
		default: fb = skill_desc(df, level);
	}
	var ic = sget(df, "icon", "✦");
	pushToast(ic + " " + fb);
	addFloatingText(p.x, p.y - 30, ic + " " + df.name + " +1", sget(df, "color", "#68d9aa"));
	sfx_play("upgrade");
	if (run.cards[$ sid] >= df.max) sfx_play("maxRank");
}
function toggleAutoFire() { ST.autoFire = !ST.autoFire; pushToast("Auto-Disparo: " + (ST.autoFire ? "ON" : "OFF")); }

// ---------- daño ----------
function damageAgent(agent, amount, attacker) {
	if (agent != undefined && sget(agent, "contaminated", false)) { damageContaminado(agent, amount, attacker); return; }
	if (agent != undefined && sget(agent, "markedUntil", 0) > current_time) amount *= 1.3;
	if (agent == undefined || agent.respawnTimer > 0 || agent.spawnGrace > 0) return;   // 1.5.41: protección al reaparecer
	agent.hurtT = ST.timeElapsed;                                                      // el escuadrón reacciona si hieren a su dueño
	var dmg = amount;
	if (kitOf(agent.race) == "leukocyte" && agent.skillActive > 0) dmg *= 0.35;
	if (agent.markTimer > 0) dmg *= global.ROLE_TUNING.hunter.markAmp * (1 + 0.05 * (runLv(attacker, "hn_prey") + runLv(attacker, "sc_mark")));
	dmg *= (1 - getGuardReduction(agent));
	agent.hp -= dmg;
	agent.anim.hitFlash = 0.25;
	if (agent.isPlayer && attacker != undefined && attacker != agent) { attacker._alJug = ST.timeElapsed + 2; flecha_ataca(attacker); }   // quien te hiere sigue a la vista un momento
	if (attacker != undefined && attacker != agent) { if (sget(attacker, "isPlayer", false)) rival_golpe("agent", agent); else if (agent.isPlayer && attacker[$ "baseSpeed"] != undefined) rival_golpe("agent", attacker); }
	if (attacker != undefined && attacker[$ "id"] != undefined && sget(attacker, "team", "") != agent.team) { agent.foeId = attacker.id; agent.foeT = 4; }
	if (agent.isPlayer) { ST.screenShake = min(12, ST.screenShake + 4); sfx_play("hurt"); }
	if (agent.hp <= 0) {
		agent.hp = 0; agent.respawnTimer = 4.5;
		agent.fly = undefined; agent._fly = false;
		var col = agent.team == "ally" ? "#4fc1ee" : "#ff576d";
		spawnParticles(agent.x, agent.y, col, 16, 150);
		spawnShockwave(agent.x, agent.y, 70, col);
		if (agent.cargo > 0) {
			var dropOrbs = min(6, max(2, floor(agent.cargo / 18))), perOrb = ceil(agent.cargo / dropOrbs);
			for (var i = 0; i < dropOrbs; i++) { var a = (i / dropOrbs) * TAU; spawnBiomassOrb(agent.x, agent.y, perOrb, cos(a) * 90, sin(a) * 90); }
			agent.cargo = 0; agent.nodeCargo = 0;
		}
		if (array_length(agent.carriedEggs) > 0) {
			for (var e = 0; e < array_length(agent.carriedEggs); e++) {
				var egg = agent.carriedEggs[e], df = getFaunaDef(egg.species);
				array_push(ST.battleEggs, { id: egg.id, species: egg.species, name: egg.name, color: df != undefined ? df.color : "#f3c349", accent: df != undefined ? df.accent : "#ffffff",
					x: clamp(agent.x + (random(1) - 0.5) * 30, 80, global.WORLD_SIZE - 80), y: clamp(agent.y + (random(1) - 0.5) * 30, 80, global.WORLD_SIZE - 80), pulse: 0, isWild: sget(egg, "isWild", false) });
			}
			agent.carriedEggs = [];
		}
		if (attacker != undefined && sget(attacker, "isPlayer", false) && agent.team == "enemy") {
			runOnKill(attacker, "agent", agent);
			ST.stats.kills++;
			trackProgressEvent("kill", 1);
			updateQuestProgress("q_kills", 1);
			trackProgressEvent("pvpKill", 1);
			trackDefenseKill(attacker, agent);
			addFloatingText(agent.x, agent.y - 26, "¡ELIMINADO!", "#f3c349");
			sfx_play("win");
		} else if (agent.isPlayer) sfx_play("lose");
	}
}
function mobArmor(m) {
	var B = global.BAL;
	if (m.apex) return B.armorInvaderBoss;
	if (m.type == "invader") {
		var evoArr = [B.armorInvader, B.armorElite, B.armorInvaderBoss, B.armorInvaderBoss + 1];
		var byEvo = evoArr[m.evo];
		return max(m.boss ? B.armorInvaderBoss : B.armorInvader, byEvo);
	}
	if (isBiomeBoss(m)) return B.armorElite + floor(pressureLevel() / B.bossArmorStep);
	return m.behavior == "boss" ? B.armorElite : 0;
}
function isBiomeBoss(m) { return m != undefined && m.behavior == "boss" && m.type != "invader" && m.type != "macrophage"; }
function applyMobPressure(m) {
	if (m.behavior == "neutral" || m.type == "invader" || m.apex) return;
	var lv = pressureLevel(), B = global.BAL;
	if (m.pLvl == lv) return;
	if (m.b0 == undefined) m.b0 = { dmg: m.bulletDmg, contact: m.contact, fire: (m.fireRate != 0 ? m.fireRate : 1.4), aggro: m.aggroRange, maxHp: m.maxHp };
	var hpf = m.maxHp > 0 ? m.hp / m.maxHp : 1;
	m.pLvl = lv;
	var boss = isBiomeBoss(m);
	var dmgK = boss ? B.bossBaseDmg * (1 + B.bossPressureDmg * lv) : (1 + B.pressureDmg * lv);
	m.dmgK = dmgK;
	m.bulletDmg = round(m.b0.dmg * dmgK);
	if (m.b0.contact != 0) m.contact = round(m.b0.contact * dmgK);
	m.fireRate = max(0.5, m.b0.fire * (1 - (boss ? B.bossPressureFire : B.pressureFire) * lv));
	m.aggroRange = round(m.b0.aggro * (1 + B.pressureAggro * lv));
	m.maxHp = round(m.b0.maxHp * (1 + (boss ? B.bossPressureHp : B.pressureHp) * lv));
	m.hp = max(1, round(m.maxHp * hpf));
}
function damageMob(mob, amount, attacker) {
	if (mob != undefined && sget(mob, "contaminated", false)) { damageContaminado(mob, amount, attacker); return; }
	if (mob != undefined && sget(mob, "markedUntil", 0) > current_time) amount *= 1.3;
	if (mob == undefined || mob.hp <= 0) return;
	var armor = mobArmor(mob);
	if (armor > 0) amount = max(amount * global.BAL.armorMinFrac, amount - armor);
	mob.hp -= amount;
	mob.anim.hitFlash = 0.25;
	if (attacker != undefined && sget(attacker, "isPlayer", false)) rival_golpe("mob", mob);
	pul_golpe(mob, mob.color ?? "#c78bff");
	if (mob.behavior == "neutral") {
		mob.fleeTimer = 2.6;
		if (attacker != undefined) mob.angle = arctan2(mob.y - attacker.y, mob.x - attacker.x);
	} else if (attacker != undefined && attacker[$ "id"] != undefined) {
		// 1.9.67: se queda con quien atacó primero; el daño reciente de cada uno decide si cambia (updateAggro)
		if (mob.threat == undefined) mob.threat = {};
		mob.threat[$ attacker.id] = sget(mob.threat, attacker.id, 0) + amount;
		if (mob.aggroTargetId == undefined) mob.aggroTargetId = attacker.id;
		mob.aggroT = 1; mob.provoked = true;
		if (mob.ignoreId == attacker.id) mob.ignoreT = 0;   // 1.5.33: si lo atacas, deja de ignorarte
	}
	if (mob.hp <= 0) {
		if (mob.apex) apex_die(mob, ST.timeElapsed);
		else fau_muere(mob.type == "invader" ? fau_de_invasor(mob.kind, mob.boss) : fau_de_mob(mob), "libre", mob, mob.radius, ST.timeElapsed);
		var isHunter = attacker != undefined && sget(attacker, "role", "") == "hunter";
		var HT = global.ROLE_TUNING.hunter, kL = runLv(attacker, "hn_loot");
		var totalOrbs = mob.orbs + (isHunter ? HT.lootOrbs + (kL >= 3 ? 1 : 0) + (kL >= 5 ? 1 : 0) : 0);
		var basePerOrb = ceil(mob.biomassDrop / mob.orbs);
		var perOrb = isHunter ? ceil(basePerOrb * (1 + HT.lootBonus + 0.08 * kL)) : basePerOrb;
		for (var i = 0; i < totalOrbs; i++) { var a = (i / totalOrbs) * TAU + random(0.4), spd = 75 + random(85); spawnBiomassOrb(mob.x, mob.y, perOrb, cos(a) * spd, sin(a) * spd); }
		spawnParticles(mob.x, mob.y, mob.palette.main, mob.behavior == "boss" ? 22 : 12, 160);
		spawnShockwave(mob.x, mob.y, mob.radius * 2.6, mob.palette.halo);
		runOnKill(attacker, "mob", mob);
		if (attacker != undefined && sget(attacker, "isPlayer", false)) {
			ST.stats.kills++;
			trackProgressEvent("kill", 1);
			updateQuestProgress("q_kills", 1);
			trackDefenseKill(attacker, mob);
			if (mob.reward > 0) { ST.stats.bounty += mob.reward; pushToast("☠ Invasor derribado: botín de " + string(mob.reward) + " ADN (se cobra al terminar)"); }
			addFloatingText(mob.x, mob.y - mob.radius - 12, "+" + string(perOrb * totalOrbs) + " BOTÍN", "#f3c349");
			sfx_play("win");
		}
	}
}

// ---------- misiones y logros ----------
function claimRoleQuest(role) {
	var df = global.ROLE_QUESTS[$ role], q = PF.roleQuests[$ role];
	if (df == undefined || q == undefined || q.claimed || q.progress < df.target) return false;
	q.claimed = true; PF.cosmeticShards += 3;
	saveProfile(); sfx_play("win"); pushToast("¡Misión de rol completada! +3 fragmentos cosméticos");
	return true;
}
function claimAchievement(aid) {
	var df = arr_find_by(global.PERMANENT_ACHIEVEMENTS, "id", aid);
	if (df == undefined || arr_includes(PF.achievements.claimed, aid) || (PF.achievements.progress[$ df.key] ?? 0) < df.target) return false;
	array_push(PF.achievements.claimed, aid);
	if (sget(df, "race", "") != "") {
		if (!arr_includes(PF.unlockedRaces, df.race)) array_push(PF.unlockedRaces, df.race);
		saveProfile(); sfx_play("win"); pushToast("Logro: " + df.title + " · desbloqueas " + global.RACES[$ df.race].name); return true;
	}
	PF.cosmeticShards += df.shards;
	saveProfile(); sfx_play("win"); pushToast("Logro: " + df.title + " · +" + string(df.shards) + " fragmentos");
	return true;
}
function updateQuestProgress(qid, delta) {
	refreshDailyQuests();
	var q = arr_find_by(PF.quests, "id", qid);
	if (q != undefined && !q.claimed) { q.progress = min(q.target, q.progress + delta); saveProfile(); }
}

// ---------- disparos ----------
function fireBullet(agent, angle, dmg = 0) {
	if (agent.isPlayer && sget(global.tut, "active", false)) global.tut.ev.shots++;
	var pal = getEffectivePalette(agent.custom), md = agent.radius + 8;
	array_push(ST.bullets, { x: agent.x + cos(angle) * md, y: agent.y + sin(angle) * md,
		vx: cos(angle) * 520 + agent.vx * 0.2, vy: sin(angle) * 520 + agent.vy * 0.2,
		team: agent.team, ownerId: agent.id, dmg: (dmg != 0 ? dmg : agent.bulletDmg) * (agent.warCry > 0 ? global.ROLE_TUNING.hunter.cryDmg : 1),
		radius: 6, color: agent.team == "ally" ? pal.main : "#ff576d", life: 1.05, siege: false, isInfector: false });
	agent.vx -= cos(angle) * 18; agent.vy -= sin(angle) * 18;
	if (agent.isPlayer) sfx_play("shoot");
}
function fireInfectorDart(player) {
	if (player == undefined || player.respawnTimer > 0) return;
	if (PF.inventory.infectors <= 0) { pushToast("Sin Inyectores Mutágenos. Compra más en la Tienda."); sfx_play("lose"); return; }
	PF.inventory.infectors -= 1; saveProfile();
	var ang = player.angle;
	if (global.IS_TOUCH) {
		var it = findInfectorTarget(player, 520);
		if (it != undefined) ang = arctan2(it.y - player.y, it.x - player.x);
		else if (player.manualAngle != undefined) ang = player.manualAngle;
	}
	var md = player.radius + 10;
	array_push(ST.bullets, { x: player.x + cos(ang) * md, y: player.y + sin(ang) * md, vx: cos(ang) * 560, vy: sin(ang) * 560,
		team: "ally", ownerId: player.id, dmg: 8, isInfector: true, radius: 8, color: "#b092f7", life: 1.2, siege: false });
	spawnShockwave(player.x, player.y, 44, "#b092f7");
	sfx_play("skill");
}

// ---------- huevos y mascotas de combate ----------
function layWildMobEgg(mob) {
	if (mob == undefined || mob.eggLaid) return;
	if (sget(global.tut, "active", false)) PF.eggPity = 400;
	var chances = { bacteria: 75, protozoa: 60, macrophage: 45, larva: 25, tick: 18, worm: 14, spiky: 10, giant: 6 };
	var kind = mob.kind ?? (mob.base ?? (mob.type == "invader" ? "" : mob.type));
	var chanceBase = mob.boss ? 3 : chances[$ kind];
	if (chanceBase == undefined || chanceBase < 0) return;
	var speciesId = mob.species;
	if (speciesId == undefined) {
		if (mob.type != "invader" && getFaunaDef(mob.type) != undefined) speciesId = mob.type;
		else if (mob.boss) speciesId = (kind == "worm") ? "inv_queen" : "inv_titan";
		else if (string_pos("inv_", kind) == 1) speciesId = kind;
		else { var mp = { bacteria: "wild_bacteria", protozoa: "wild_protozoa", macrophage: "wild_macrophage" }; speciesId = mp[$ kind] ?? ("inv_" + kind); }
	}
	var cd = getFaunaDef(speciesId);
	if (cd == undefined) return;
	PF.eggPity = max(0, PF.eggPity) + 1;
	var chance = min(100, chanceBase + floor((PF.eggPity - 1) / 10));
	saveProfile();
	if (random(100) >= chance) { addFloatingText(mob.x, mob.y - mob.radius - 16, "SIN HUEVO (" + string(chance) + "%)", "#94adb8"); return; }
	mob.eggLaid = true; PF.eggPity = 0; saveProfile();
	array_push(ST.battleEggs, { id: "begg_" + string(current_time) + "_" + string(irandom(998)), species: cd.id, name: "Huevo " + cd.name, isWild: true,
		color: cd.color, accent: cd.accent, x: clamp(mob.x + (random(1) - 0.5) * 28, 80, global.WORLD_SIZE - 80), y: clamp(mob.y + (random(1) - 0.5) * 28, 80, global.WORLD_SIZE - 80), pulse: 0 });
	spawnShockwave(mob.x, mob.y, 65, "#b092f7");
	addFloatingText(mob.x, mob.y - mob.radius - 16, "¡HUEVO SALVAJE!", "#f3c349");
	sfx_play("deposit");
}
function spawnDeployedBattlePets() {
	var list = [], fa = PF.habitat.fauna;
	for (var i = 0; i < array_length(fa); i++) if (sget(fa[i], "deployed", false) && !sget(fa[i], "untamed", false) && array_length(list) < 4) array_push(list, fa[i]);
	for (var idx = 0; idx < array_length(list); idx++) {
		var f = list[idx], df = getFaunaDef(f.type);
		if (df == undefined) continue;
		var ang = (idx / max(1, array_length(list))) * TAU;
		var dv = sget(f, "domesticVariant", false), mxl = sget(f, "maxLevel", 0);
		if (mxl == 0) mxl = petMax(df, sget(f, "isWild", false), dv);
		var pw = petPower(df, f.role, f.level, 0, dv);
		var hp = sget(f, "maxHp", 0) > 0 ? f.maxHp : pw.hp, atk = sget(f, "atk", 0) > 0 ? f.atk : pw.atk, spd = sget(f, "spd", 120), SK = is_array(f[$ "skills"]) ? f.skills : [];
		if (raza_asegura(f)) saveProfile();
		if (arr_includes(SK, "voraz")) atk *= 1.15;
		if (arr_includes(SK, "coraza")) hp *= 1.2;
		if (arr_includes(SK, "agil")) spd *= 1.15;
		array_push(ST.battlePets, { profileId: f.id, type: df.id, name: f.name, role: f.role, domesticVariant: dv, level: f.level, maxLevel: mxl,
			color: df.color, accent: df.accent, size: petVisualSize(df, sget(f, "kin", 0), f.level, mxl, dv), mLvl: 0, mXp: 0, baseHp: hp, baseAtk: atk,
			x: global.ALLY_BASE.x + cos(ang) * 125, y: global.ALLY_BASE.y + sin(ang) * 125, vx: 0, vy: 0, angle: -pi / 4,
			innate: raza_de(df.id, f[$ "innate"]), cds: {}, hp: hp, maxHp: hp, atk: atk, speed: spd, cargo: 0, maxCargo: 45 + f.level * 12, fireTimer: 0.5, healTimer: 2.5, anim: createCellAnimState() });
	}
	if (array_length(ST.battlePets) > 0) pushToast("Desplegadas " + string(array_length(ST.battlePets)) + " criaturas entrenadas en batalla.");
}
function matchPetXp(pet, gain) {
	if (pet == undefined || pet.hp <= 0 || pet.mLvl >= 5 || !(gain > 0)) return;
	pet.mXp = min(200, pet.mXp + gain);
	while (pet.mLvl < 5 && pet.mXp >= 40) { if (!matchPetLevelUp(pet)) break; }
}
function matchPetLevelUp(pet) {
	if (pet == undefined || pet.hp <= 0 || pet.mLvl >= 5 || pet.mXp < 40) return false;
	pet.mXp -= 40; pet.mLvl++;
	var sc = 1 + pet.mLvl * 0.01;
	var nextMaxHp = max(1, round((pet.baseHp != 0 ? pet.baseHp : pet.maxHp) * sc));
	var nextAtk = max(1, round((pet.baseAtk != 0 ? pet.baseAtk : pet.atk) * sc));
	pet.hp = min(nextMaxHp, pet.hp + max(0, nextMaxHp - pet.maxHp));
	pet.maxHp = nextMaxHp; pet.atk = nextAtk;
	addFloatingText(pet.x, pet.y - 24, "▲ " + pet.name + " +" + string(pet.mLvl) + "/5", "#f3c349");
	spawnShockwave(pet.x, pet.y, 34, "#f3c349");
	return true;
}
function damageBattlePet(pet, amount) {
	if (pet == undefined || pet.hp <= 0) return;
	if (raza_tiene(pet, "cor")) amount *= .75;
	pet.hp -= amount; pet.anim.hitFlash = 0.25;
	if (pet.hp <= 0) {
		pet.hp = 0; fau_muere(pet.type, fau_etapa_de(pet), pet, pet.size, ST.timeElapsed);
		spawnParticles(pet.x, pet.y, "#ff576d", 18, 160); spawnShockwave(pet.x, pet.y, 75, "#ff576d");
		addFloatingText(pet.x, pet.y - 20, "☠ " + string_upper(pet.name) + " MURIÓ", "#ff576d");
		pushToast("☠ PERMADEATH: " + pet.name + " (Nv." + string(pet.level) + ") cayó en combate para siempre.");
		sfx_play("lose");
		var fa = PF.habitat.fauna;
		for (var i = array_length(fa) - 1; i >= 0; i--) if (fa[i].id == pet.profileId) array_delete(fa, i, 1);
		saveProfile();
	}
}
function updateBattlePetsAndEggs(dt) {
	var player = runPlayer(), am = ST.allyMother;
	for (var _q3 = ST.battleEggs, i = array_length(_q3) - 1; i >= 0; i--) {
		var egg = _q3[i];
		egg.pulse += dt * 5;
		if (player != undefined && player.respawnTimer <= 0 && dist(player.x, player.y, egg.x, egg.y) <= player.radius + 20) {
			array_push(PF.inventory.eggs, { id: egg.id, species: egg.species, name: egg.name, isWild: true, color: egg.color, accent: sget(egg, "accent", "#ffffff") });
			saveProfile();
			addFloatingText(egg.x, egg.y - 16, "🥚 " + string_upper(egg.name), "#f3c349");
			pushToast("¡Recogiste " + egg.name + "! Ya está guardado: incúbalo desde el lobby.");
			sfx_play("win");
			array_delete(_q3, i, 1);
		}
	}
	for (var _q4 = ST.battlePets, pi2 = array_length(_q4) - 1; pi2 >= 0; pi2--) {
		var pet = _q4[pi2];
		if (pet.hp <= 0) { array_delete(_q4, pi2, 1); continue; }
		updateCellAnim(pet.anim, dt);
		if (pet.fireTimer > 0) pet.fireTimer -= dt;
		if (pet.healTimer > 0) pet.healTimer -= dt;
		raza_batalla(pet, dt);
		revealFogCircle(pet.x, pet.y, 210);
		var gx = am.x + 110, gy = am.y - 110, targetFoe = undefined, bestD;
		if (pet.role == "harvester") {
			if (pet.cargo >= pet.maxCargo * 0.75) { gx = am.x; gy = am.y; }
			else {
				var bestOrb = undefined; bestD = 950;
				for (var o = 0, _q5 = ST.biomassOrbs; o < array_length(_q5); o++) { var orb = _q5[o], d = dist(pet.x, pet.y, orb.x, orb.y); if (d < bestD) { bestD = d; bestOrb = orb; } }
				if (bestOrb != undefined) { gx = bestOrb.x; gy = bestOrb.y; }
				else if (player != undefined && player.respawnTimer <= 0) { gx = player.x; gy = player.y; }
			}
			for (var _q6 = ST.biomassOrbs, oi = array_length(_q6) - 1; oi >= 0; oi--) {
				var orb2 = _q6[oi];
				if (pet.cargo < pet.maxCargo && dist(pet.x, pet.y, orb2.x, orb2.y) <= pet.size + orb2.radius + 14) { pet.cargo = min(pet.maxCargo, pet.cargo + orb2.value); array_delete(_q6, oi, 1); }
			}
			if (pet.cargo > 0 && dist(pet.x, pet.y, am.x, am.y) <= am.radius + pet.size + 30) {
				var dep = floor(pet.cargo);
				pet.cargo = 0; am.biomass += dep; am.depositPulse = 0.7;
				addFloatingText(pet.x, pet.y - 16, "+" + string(dep) + " (" + pet.name + ")", "#4ddb8f");
				matchPetXp(pet, dep * 0.25);
			}
		} else if (pet.role == "farmer") {
			if (player != undefined && player.respawnTimer <= 0) { gx = player.x - 55; gy = player.y + 55; }
			if (pet.healTimer <= 0) {
				pet.healTimer = 3.2;
				if (player != undefined && player.respawnTimer <= 0 && player.hp < player.maxHp && dist(pet.x, pet.y, player.x, player.y) < 220) {
					var healAmt = 10 + pet.level * 4;
					player.hp = min(player.maxHp, player.hp + healAmt);
					addFloatingText(player.x, player.y - 26, "+" + string(healAmt) + " CURA", "#4ddb8f");
				}
				if (am.hp < am.maxHp && dist(pet.x, pet.y, am.x, am.y) < 260) am.hp = min(am.maxHp, am.hp + 20 + pet.level * 5);
			}
		} else {
			var anchor = (pet.role == "defender" && dist(pet.x, pet.y, am.x, am.y) < 600) ? am : ((player != undefined && player.respawnTimer <= 0) ? player : am);
			var orb3 = 110 + max(0, pet.size - 58);   // las más grandes escoltan más lejos, para no chocar con quien acompañan
			gx = anchor.x + cos(ST.timeElapsed + pi2) * orb3; gy = anchor.y + sin(ST.timeElapsed + pi2) * orb3;
			bestD = pet.role == "hunter" ? 560 : 420;
			for (var k = 0, _q7 = ST.agents; k < array_length(_q7); k++) { var a = _q7[k];
				if (a.team == "enemy" && a.respawnTimer <= 0) { var d2 = dist(pet.x, pet.y, a.x, a.y); if (d2 < bestD) { bestD = d2; targetFoe = a; } } }
			if (targetFoe == undefined) for (var mi = 0, _q8 = ST.mobs; mi < array_length(_q8); mi++) { var m = _q8[mi];
				if (m.hp > 0 && (pet.role == "hunter" || m.behavior != "neutral")) { var d3 = dist(pet.x, pet.y, m.x, m.y); if (d3 < bestD) { bestD = d3; targetFoe = m; } } }
			if (targetFoe != undefined) {
				gx = targetFoe.x; gy = targetFoe.y;
				if (pet.fireTimer <= 0 && bestD < 340) {
					pet.fireTimer = 0.85;
					var ang = arctan2(targetFoe.y - pet.y, targetFoe.x - pet.x);
					array_push(ST.bullets, { x: pet.x + cos(ang) * (pet.size + 6), y: pet.y + sin(ang) * (pet.size + 6), vx: cos(ang) * 470, vy: sin(ang) * 470,
						team: "ally", ownerId: "pet_" + string(pet.profileId), dmg: pet.atk, radius: 5, color: pet.color, life: 0.95, siege: false, isInfector: false });
				}
			}
		}
		var dx = gx - pet.x, dy = gy - pet.y, dGoal = point_distance(0, 0, dx, dy);
		if (dGoal > 24) {
			pet.angle = arctan2(dy, dx);
			pet.vx += ((dx / dGoal) * pet.speed - pet.vx) * 6 * dt;
			pet.vy += ((dy / dGoal) * pet.speed - pet.vy) * 6 * dt;
		} else { var pfr = power(0.88, dt * 60); pet.vx *= pfr; pet.vy *= pfr; }
		pet.x = clamp(pet.x + pet.vx * dt, 40, global.WORLD_SIZE - 40);
		pet.y = clamp(pet.y + pet.vy * dt, 40, global.WORLD_SIZE - 40);
	}
}
