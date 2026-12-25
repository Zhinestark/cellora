/// scr_prueba — Pruebas automáticas (solo con -estres en la línea de comandos; no tocan la partida guardada).
/// Juega partidas aceleradas con todos los personajes, roles, mapas y dificultades y anota cualquier error.
function estres_iniciar() {
	global.estres = { n: 0, f: 0, plan: [], dib: 0, sim: 0, t0: current_time };
	var races = struct_get_names(global.RACES), roles = ["engineer", "scout", "harvester", "hunter"], diffs = ["extinction", "nightmare", "hard", "normal"];
	array_sort(races, true);
	var total = 12;
	for (var a = 1; a <= parameter_count(); a++) if (string_pos("-partidas=", parameter_string(a)) == 1) total = real(string_replace(parameter_string(a), "-partidas=", ""));
	for (var i = 0; i < total; i++) array_push(global.estres.plan, { race: races[i mod array_length(races)], role: roles[i mod 4], diff: diffs[(i div 4 + i) mod 4] });
	for (var r = 0; r < array_length(races); r++) PF.raceLv[$ races[r]] = 5;
}
function estres_paso() {
	var E = global.estres;
	if (E.n >= array_length(E.plan)) { show_debug_message("ESTRES FIN " + string(current_time - E.t0) + " ms"); game_end(); return; }
	var P = E.plan[E.n], f = E.f++;
	if (f == 0) {
		ST.custom.race = P.race; ST.custom.role = P.role; ST.difficulty = P.diff; ST.inspectRace = P.race;
		ST.endInfo = undefined;
		startMatch(); ST.autoFire = true;
		show_debug_message("ESTRES " + string(E.n) + " " + json_stringify(P) + " mapa=" + ST.mapTheme);
		return;
	}
	var p = runPlayer(), am = ST.allyMother, em = ST.enemyMother;
	if (p != undefined && ST.mode == "playing") {
		if (ST.runPick != undefined) ST.runPick = undefined;
		p.hp = max(p.hp, p.maxHp * 0.5);
		if (f mod 5 == 0) { p.skillCooldown = 0; p.toolCd = 0; p.dashCd = 0; activateRacialSkill(p); triggerDash(p); }
		if (f mod 9 == 0) { p.cargo = p.maxCargo; passMassToAlly(p); }
		if (f mod 7 == 0) pressRoleToolButton(p);
		if (f mod 7 == 3 && ST.placingRoleTool != undefined) placeRoleToolAt(p);
		if (f mod 11 == 0) { am.biomass += 400; em.biomass += 300;
			if (p.role == "engineer") { var T = ["turret", "heal", "nest", "colony", "heavy", "wall", "warehouse"]; createStructure(T[(f div 11) mod 7], "ally", am.x + random_range(-400, 400), am.y + random_range(-400, 400), p); } }
		if (f mod 13 == 0) { ST.mouse.x = random(view_w()); ST.mouse.y = random(view_h()); }
		if (f == 40 && ST.run != undefined) { ST.run.skillPoints = 5; for (var s = 0; s < array_length(global.RUN_STATS); s++) runBuySkill(global.RUN_STATS[s].id); }
		if (f == 60) for (var m = 0; m < array_length(ST.minions); m++) if (ST.minions[m].team == "ally") { recruitMinion(ST.minions[m], p, (m mod 2) ? "hunter" : "harvester"); if (m > 3) break; }
		// recorre el mapa: base, centro, base rival
		if (f == 50) { p.x = global.WORLD_SIZE / 2; p.y = global.WORLD_SIZE / 2; }
		if (f == 80) { p.x = em.x - 350; p.y = em.y + 350; }
		if (f == 110) { if (E.n mod 2) am.hp = -99999; else em.hp = -99999; }
	}
	repeat (16) { ST.timeElapsed += 0.05; if (ST.mode != "playing") break; var tS = get_timer(); juego_mundo_paso(0.05); E.sim += get_timer() - tS; if (ST.runPick != undefined) ST.runPick = undefined; }
	ST.screenShake = 0;
	if (f == 1) show_debug_message("ESTRES mapa armado en " + string(global.esc_ms) + " ms, piezas " + string(array_length(global.esc.items)) + " lomas " + string(array_length(global.esc.relief)));
	if (f == 30 || f == 58 || f == 90 || f == 118) screen_save("estres_" + string(E.n) + "_" + string(f) + ".png");
	if (f >= 150) {
		show_debug_message("ESTRES fin " + string(E.n) + " modo=" + ST.mode + " mobs=" + string(array_length(ST.mobs)) + " sub=" + string(array_length(ST.minions)) + " cont=" + string(array_length(ST.contaminados)) + " org=" + string(array_length(ST.organs)) + " dibujo=" + string(E.dib / f / 1000) + "ms paso=" + string(E.sim / f / 16000) + "ms etapas=" + string(am.stage) + "/" + string(em.stage));
		E.n++; E.f = 0; E.dib = 0; E.sim = 0;
	}
}

/// Medidor de tiempos por sección (solo activo con -ritmo): perf("") arranca, perf("nombre") anota lo gastado desde el último
global.perf_t = 0;
global.perf_m = undefined;
function perf(n) {
	if (global.perf_m == undefined) return;
	var t = get_timer();
	if (n != "") global.perf_m[$ n] = (global.perf_m[$ n] ?? 0) + t - global.perf_t;
	global.perf_t = get_timer();
}
/// -ritmo: partida a velocidad normal durante 25 s por mapa, con la cámara siguiendo a un jugador que pasea
function ritmo_paso() {
	var R = global.ritmo, f = R.f++;
	if (f == 0) { ST.custom.race = "amoeba"; ST.custom.role = "engineer"; ST.difficulty = "hard"; ST.endInfo = undefined; random_set_seed(7); startMatch(); ST.autoFire = true; return; }
	var p = runPlayer();
	ST.runPick = undefined;
	if (p == undefined || ST.mode != "playing") return;
	p.hp = p.maxHp;
	ST.allyMother.hp = ST.allyMother.maxHp; ST.enemyMother.hp = ST.enemyMother.maxHp;
	if (f == 1) R.t0 = current_time;
	var a = f / 400;
	p.vx = cos(a) * 260; p.vy = sin(a) * 260;
	if (f mod 200 == 0) { ST.allyMother.biomass += 400; createStructure(choose("turret", "heal", "nest"), "ally", p.x + 90, p.y, p); }
	if (f == 100) global.bench = true;
	if (f == 120) { global.perf_m = {}; R.fr = 0; R.t1 = current_time; }
	if (f > 120) { R.fr++; R.fps = (R[$ "fps"] ?? 0) + 1000 / max(1, fps_real); if (delta_time > 20000) R.lentos = (R[$ "lentos"] ?? 0) + 1; }
	if (f == 900) {
		var ks = struct_get_names(global.perf_m), txt = "";
		array_sort(ks, function(x1, x2) { return sign(global.perf_m[$ x2] - global.perf_m[$ x1]); });
		for (var i = 0; i < array_length(ks); i++) txt += "\n   " + ks[i] + " " + string(global.perf_m[$ ks[i]] / R.fr / 1000);
		show_debug_message("ESTRES ritmo mapa=" + ST.mapTheme + " ms_real=" + string(R.fps / R.fr) + " lentos=" + string(R[$ "lentos"] ?? 0) + "/" + string(R.fr) + " fps=" + string(R.fr * 1000 / (current_time - R.t1)) + txt + "\nESTRES ---");
		screen_save("estres_ritmo.png");
		game_end();
	}
}

global.bench = false;
function bench_draw() {
	if (!global.bench) return;
	global.bench = false;
	var p = runPlayer(), t, N = 300, out = "ESTRES bench us:";
	t = get_timer(); repeat (N) { cv_save(); cv_restore(); } out += " save=" + string((get_timer() - t) / N);
	t = get_timer(); repeat (N) { cv_translate(1, 1); } out += " translate=" + string((get_timer() - t) / N);
	t = get_timer(); repeat (N) { cv_translate(-1, -1); }
	t = get_timer(); repeat (N) { px_text("[ING] Alfa", p.x, p.y, "#ffffff", 8, 1); } out += " px_text=" + string((get_timer() - t) / N);
	t = get_timer(); repeat (N) { fill_r(p.x, p.y, 4, 4, "#ffffff"); } out += " fill_r=" + string((get_timer() - t) / N);
	t = get_timer(); repeat (N) { ring_stroke(p.x, p.y, 40, "#ffffff", 2, undefined); } out += " ring=" + string((get_timer() - t) / N);
	t = get_timer(); repeat (N) { ring_stroke(p.x, p.y, 120, "#ffffff", 2, [6, 6]); } out += " ring_dash120=" + string((get_timer() - t) / N);
	t = get_timer(); repeat (N) { ring_stroke(p.x, p.y, 420, "#ffffff", 2, [10, 10]); } out += " ring_dash420=" + string((get_timer() - t) / N);
	t = get_timer(); repeat (N) { floorShadow(p.x, p.y, 40); } out += " floorShadow=" + string((get_timer() - t) / N);
	t = get_timer(); repeat (N) { cv_circle(p.x, p.y, 40); } out += " circle=" + string((get_timer() - t) / N);
	t = get_timer(); repeat (N) { global.PIXEL_BUDGET = 0; drawPolishedPixelCell(p.x, p.y, p.radius, p.custom, p.angle, ST.timeElapsed, { anim: p.anim, isEnemy: false }); } out += " cell=" + string((get_timer() - t) / N);
	t = get_timer(); repeat (N) { drawUnitLook(global.VIRUS_LOOK_IDS[0], p.x, p.y, 20, ST.timeElapsed, p.anim); } out += " unit=" + string((get_timer() - t) / N);
	t = get_timer(); repeat (N) { hopOf(p); } out += " hop0=" + string((get_timer() - t) / N);
	t = get_timer(); repeat (N) { p._hj.t -= 0.01; hopOf(p); } out += " hop=" + string((get_timer() - t) / N);
	t = get_timer(); repeat (N) { scenery_behind(p); } out += " behind=" + string((get_timer() - t) / N);
	t = get_timer(); repeat (N) { liftAt(p.x, p.y); } out += " lift=" + string((get_timer() - t) / N);
	if (array_length(ST.mobs) > 0) { t = get_timer(); repeat (N) { draw_mob(ST.mobs[0]); } out += " mob=" + string((get_timer() - t) / N) + ST.mobs[0].name; }
	show_debug_message(out);
}
/// Prueba automática del hábitat (-habitat): monta una placa de ejemplo, usa cada herramienta y guarda capturas.
function habitat_prueba_paso() {
	var f = global.selftest++, h = PF.habitat, inv = PF.inventory, t = epoch_ms(), i, vw = view_w(), vh = view_h();
	var foto = function(n) { screen_save("selftest_hab_" + n + ".png"); show_debug_message("HAB " + n + " fps_real=" + string(round(fps_real)) + " fps=" + string(fps)); };
	if (f == 5) {
		PF.dna = 5175; PF.gems = 200; PF.level = 5;
		h.crops = []; h.walls = []; h.decors = []; h.enclosures = []; h.trees = []; h.fauna = []; h.tilePool = {}; h.theme = "abyss"; h.unlockedThemes = ["abyss", "amber"];
		h.grass = { v: 2, owned: [0, 3], seeds: [{ x: -420, y: 120, c: 0, t: t - 3000000 }, { x: 420, y: -330, c: 3, t: t - 1200000 }] };
		inv.crops = { glucose: 4, protein: 2, solar: 1 }; inv.decors = { algae: 2, crystal: 2, coral: 2, anemone: 1, vent: 1, stone: 3 };
		inv.enclosures = 1; inv.treeSeeds = 2; inv.eggs = [{ id: "e1", species: "euglena", name: "Huevo de Euglena", isWild: true }, { id: "e2", species: "rotifer", name: "Huevo de Rotífero" }];
		for (i = 0; i < 18; i++) array_push(h.crops, { id: "c" + string(i), type: ["glucose", "protein", "solar"][i div 6], x: -280 + (i mod 6) * 40, y: 160 + (i div 6) * 40, growth: [10, 60, 100][(i + i div 6) mod 3], hp: 50, maxHp: 50 });
		for (i = 0; i < 9; i++) array_push(h.walls, { x: 200 + min(i, 5) * 40, y: -120 + max(0, i - 5) * 40, hp: [120, 60, 30][i mod 3] });
		var D = ["algae", "crystal", "coral", "anemone", "vent", "stone"];
		for (i = 0; i < 6; i++) array_push(h.decors, { id: "d" + string(i), type: D[i], x: -440 + i * 120, y: -160 });
		array_push(h.trees, { x: 0, y: -520, growth: 100 }, { x: 760, y: 200, growth: 50 }, { x: -760, y: 300, growth: 10 });
		array_push(h.enclosures, { id: "en", x: 360, y: 180, radius: 105 });
		var S = [["tardigrade", 5, 0], ["diatom", 3, 0], ["volvox", 12, 1], ["wild_macrophage", 15, 1], ["inv_worm", 8, 1], ["rotifer", 10, 0]];
		for (i = 0; i < 6; i++) { var df = getFaunaDef(S[i][0]); array_push(h.fauna, { id: "p" + string(i), type: df.id, name: df.name, role: df.role, isWild: S[i][2] == 1, level: S[i][1], xp: 20, deployed: i == 1, x: -240 + i * 100, y: 40 }); }
		array_push(h.fauna, { id: "w", type: "ameba", name: "Ameba", role: "hunter", isWild: true, untamed: true, level: 1, x: 360, y: 180 });
		ST.habitatTrayOpen = false; perfil_normalizar(PF); habitat_open();
	}
	ST.habitatRaidTimer = max(ST.habitatRaidTimer, 5);
	if (f == 60) global.perf_m = {};
	if (f == 1155) { var K = struct_get_names(global.perf_m); for (i = 0; i < array_length(K); i++) show_debug_message("PERF " + K[i] + " " + string(global.perf_m[$ K[i]] / 1095000) + " ms"); global.perf_m = undefined; }
	if (f == 120) foto("mundo");
	var C = ["crops", "fauna", "eggs", "enclosure", "decor", "theme"];
	for (i = 0; i < 6; i++) { if (f == 130 + i * 20) ui_action("hab:cat:" + C[i]); if (f == 145 + i * 20) foto(C[i]); }
	if (f == 260) { ui_action("hab:close"); hab_ctx_open(-280 + 40, 160); }
	if (f == 270) foto("menu");
	if (f == 280) { ui_action("hab:ctx:del"); ST.habitatPlayer.x = 60; ST.habitatPlayer.y = -760; ST.habitatCam.x = 60; ST.habitatCam.y = -600; }
	if (f == 340) foto("arbol");
	if (f == 350) { ST.habitatPlayer.x = 0; ST.habitatPlayer.y = 0; ui_action("hab:raid"); hab_drop_food(); ST.habitatSelectedCrop = "solar"; ST.habitatTool = "plant"; hab_paint(vw / 2, vh / 2 - 90); ST.habitatTool = "wall"; hab_paint(vw / 2, vh / 2 - 130); ST.habitatTool = "erase"; hab_erase(200, -120); ST.habitatTool = "interact"; habitat_click(vw / 2 + 200, vh / 2); }
	if (f > 360 && f < 900 && f mod 20 == 0 && array_length(ST.habitatParasites) > 0) hab_shoot(arctan2(ST.habitatParasites[0].y - ST.habitatPlayer.y, ST.habitatParasites[0].x - ST.habitatPlayer.x));
	if (f == 700) foto("oleada");
	if (f == 910) for (i = 0; i < 5; i++) hab_tame();
	if (f == 920) { hab_hatch(1); hab_hatch(0); ST.petSel = "p0"; ui_action("hab:boom"); ui_action("hab:boom"); hab_tree_boost(h.trees[1]); hab_open_sow("grass"); hab_grass_select(3); hab_grass_tap(-60, 300); h.theme = "amber"; }
	if (f == 1000) foto("crias");
	if (f == 1010) { ST.habitatPlayer.x = -global.HABITAT_RADIUS; ST.habitatPlayer.y = global.HABITAT_RADIUS; ui_action("hab:close"); }
	if (f == 1150) foto("borde");
	if (f == 1160) { habitat_toggle(false); show_debug_message("HAB fauna=" + string(array_length(h.fauna)) + " cultivos=" + string(array_length(h.crops)) + " muros=" + string(array_length(h.walls))); }
	if (f == 1180) game_end();
}
