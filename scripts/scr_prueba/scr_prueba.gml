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
