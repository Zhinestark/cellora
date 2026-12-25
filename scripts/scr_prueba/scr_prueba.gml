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
