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
/// Las dos Madres al máximo, ojos, cúpulas y Colonias ampliadas en los dos equipos, con golpes, derrumbes y reparaciones
function estres_cupula(p, f) {
	var TM = ["ally", "enemy"], al, i, k;
	for (k = 0; k < 2; k++) { var m = org_mother(TM[k]);
		if (f < 100) while (m.stage < 4) { m.stage++; var ms = global.MOTHER_STAGES[m.stage - 1]; m.radius = ms.radius; m.maxHp = ms.maxHp; m.hp = m.maxHp; }
		al = org_alive(TM[k]);
		if (array_length(cup_torres(TM[k])) < 4) createStructure("turret", TM[k], m.x + random_range(-300, 300), m.y + random_range(-300, 300), undefined);
		for (i = 0; i < array_length(al); i++) { if (al[i].type == "turret" && !sget(al[i], "guardian", false)) ojo_liberar(al[i], undefined); if (al[i].type == "colony" && !sget(al[i], "expanded", false)) colonia_ampliar(al[i]); }
		if (cup_error(TM[k]) == undefined) cup_crear(TM[k], 1);
		var D = cup_activa(TM[k]);
		if (D != undefined) { var q = cup_punto(D.forma, random(TAU), 0); cup_golpe(D, q[0], q[1], 60); if (f mod 24 == 0) { var z = cup_rep_zona(D, D.forma.x, D.forma.y, 5000); if (z >= 0) cup_reparar(D, z); } }
	}
	al = org_alive("ally");
	if (array_length(al) > 0) { global.org_sel = al[f mod array_length(al)]; var A = obra_acciones(); for (i = 0; i < array_length(A); i++) obra_accion(A[i][0]); }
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
			if (p.role == "engineer") { var T = ["turret", "heal", "turret", "colony", "turret", "turret", "warehouse"]; createStructure(T[(f div 11) mod 7], "ally", am.x + random_range(-400, 400), am.y + random_range(-400, 400), p); } }
		if (f >= 50 && f mod 6 == 0) estres_cupula(p, f);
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
/// Mediana, 95 % y peor de los milisegundos de trabajo, y diferencia media entre un fotograma y el siguiente
function ritmo_reparto(A) {
	var n = array_length(A), d = 0; for (var i = 1; i < n; i++) d += abs(A[i] - A[i - 1]);
	var S = array_concat([], A); array_sort(S, true);
	return " trabajo: mediana=" + string(S[n div 2]) + " p95=" + string(S[floor(n * .95)]) + " max=" + string(S[n - 1]) + " salto=" + string(d / n);
}
/// Anota lo que ha costado el fotograma; los que pasan de 18 ms se escriben con lo que más pesó en ellos
function ritmo_cuadro() {
	var R = global.ritmo, M = global.perf_m, cpu = (get_timer() - global.t_ini) / 1000, ks = struct_get_names(M), i, L = [];
	draw_flush();
	array_push(R.ms, cpu);
	if (cpu > 18) {
		for (i = 0; i < array_length(ks); i++) if (string_char_at(ks[i], 1) != "=") array_push(L, [ks[i], (M[$ ks[i]] - (R.ant[$ ks[i]] ?? 0)) / 1000]);
		array_sort(L, function(p, q) { return sign(q[1] - p[1]); });
		var tx = "ESTRES pico f=" + string(R.f) + " cpu=" + string(cpu) + " estampas=" + string(global.PIXEL_BUDGET) + ":";
		for (i = 0; i < min(5, array_length(L)); i++) tx += " " + L[i][0] + "=" + string(L[i][1]);
		show_debug_message(tx);
	}
	for (i = 0; i < array_length(ks); i++) R.ant[$ ks[i]] = M[$ ks[i]];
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
	if (f mod 200 == 0) { ST.allyMother.biomass += 400; createStructure(choose("turret", "heal", "turret"), "ally", p.x + 90, p.y, p); }
	if (f == 100) global.bench = true;
	if (f == 120) { global.perf_m = {}; R.fr = 0; R.t1 = current_time; }
	if (f > 120) { R.fr++; R.fps = (R[$ "fps"] ?? 0) + 1000 / max(1, fps_real); if (delta_time > 20000) R.lentos = (R[$ "lentos"] ?? 0) + 1; }
	if (f == 900) {
		var ks = struct_get_names(global.perf_m), txt = "";
		array_sort(ks, function(x1, x2) { return sign(global.perf_m[$ x2] - global.perf_m[$ x1]); });
		for (var i = 0; i < array_length(ks); i++) txt += "\n   " + ks[i] + " " + string(global.perf_m[$ ks[i]] / R.fr / 1000);
		show_debug_message("ESTRES ritmo mapa=" + ST.mapTheme + " ms_real=" + string(R.fps / R.fr) + ritmo_reparto(R.ms) + " lentos=" + string(R[$ "lentos"] ?? 0) + "/" + string(R.fr) + " fps=" + string(R.fr * 1000 / (current_time - R.t1)) + txt + "\nESTRES ---");
		screen_save("estres_ritmo.png");
		game_end();
	}
}

/// -mapas: cada mapa en normal y en extinción. Capturas en la base, la ruta, una zona, el centro y un peligro, tiempo de armado,
/// y cuántas veces se atascan los bots en unos tres minutos de partida acelerada
function mapas_paso() {
	var M = global.prueba_map, TM = ["abismo", "cienaga", "fumarolas"], DF = ["normal", "extinction"];
	if (M.n >= 6) { show_debug_message("MAPAS FIN"); game_end(); return; }
	var f = M.f++, tid = TM[M.n div 2], nom = tid + "_" + DF[M.n mod 2];
	if (f == 0) { global.prueba_tema = tid; ST.difficulty = DF[M.n mod 2]; ST.custom.race = "amoeba"; ST.custom.role = "scout"; ST.endInfo = undefined; M.sim = 0; M.atas = 0; M.muestras = 0; startMatch(); return; }
	var p = runPlayer(), P = global.plano, i;
	ST.runPick = undefined;
	if (p != undefined && ST.mode == "playing") {
		p.hp = p.maxHp; ST.allyMother.hp = ST.allyMother.maxHp; ST.enemyMother.hp = ST.enemyMother.maxHp;
		p.spawnGrace = 5;   // en extinción moría antes de la captura
		if (f == 2) show_debug_message("MAPAS " + nom + " armado=" + string(global.esc_ms) + "ms piezas=" + string(array_length(global.esc.items)) + " nodos=" + string(array_length(P.nodos)) + " giro=" + string(P.giro) + " espejo=" + string(P.espejo) + " peligros=" + string(array_length(ST.hazards)));
		var V = P.vias[P.carriles[0]].p, S = [[P.a[0] + 260, P.a[1] - 200], V[array_length(V) div 2], [P.zonas[1].x, P.zonas[1].y], [P.zonas[0].x, P.zonas[0].y], array_length(P.haz) > 0 ? [P.haz[0][0] + 260, P.haz[0][1]] : [P.zonas[3].x, P.zonas[3].y]], k = f div 60;
		if (array_length(P.vias[0].p) == 2) S[1] = [lerp(V[0][0], V[1][0], .3), lerp(V[0][1], V[1][1], .3)];
		if (k < 5) { if (f mod 60 < 50) { p.x = S[k][0]; p.y = S[k][1]; p.vx = 0; p.vy = 0; } if (f mod 60 == 45) screen_save("mapas_" + nom + "_" + string(k) + ".png"); }
		else repeat (12) { if (ST.mode != "playing") break; ST.timeElapsed += .05; var t = get_timer(); juego_mundo_paso(.05); M.sim += get_timer() - t; ST.runPick = undefined; M.muestras++;
			for (i = 0; i < array_length(ST.agents); i++) { var q = ST.agents[i][$ "_atas"]; if (q != undefined && q.huye > 0) M.atas++; } }
	}
	if (f >= 600) { show_debug_message("MAPAS " + nom + " paso=" + string(M.sim / max(1, M.muestras) / 1000) + "ms atascados=" + string(100 * M.atas / max(1, M.muestras * array_length(ST.agents))) + "% del tiempo, mobs=" + string(array_length(ST.mobs)) + " sub=" + string(array_length(ST.minions)) + " modo=" + ST.mode); M.n++; M.f = 0; }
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
	t = get_timer(); repeat (24) { p.angle += TAU / 24; global.PIXEL_BUDGET = 0; stampPixel("prueba", round(random_range(17, 25)), p.angle, 0, cell_body_draw, p._ops.rasgos.d); } out += " estampa=" + string((get_timer() - t) / 24);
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
		inv.crops = { glucose: 4, protein: 2, solar: 1 }; inv.decors = { algae: 2, crystal: 2, coral: 2, anemone: 1, vent: 1, stone: 3, moss: 1, geode: 1, adn: 1, molino: 1, farol: 1, golgi: 1, sauce: 1, lily: 1, shroom: 1 };
		inv.crops.lipid = 1; inv.crops.jalea = 2; inv.crops.dorado = 1; h.blocks = { soil: 40, lake: 30, magma: 20, bio: 20 }; h.despensa = { glucose: 9, micro: 9, liquen: 9, ribocol: 9, agar: 9, silice: 9, clorofila: 20, berry: 12, humus: 9, memb: 9, enzi: 3, dorado: 1, calma: 1, gen: 1 };
		h.soil = []; h.water = []; h.almacen = []; h.nidoLv = 2; h.nido = { x: -640, y: -60, slots: [] }; h.confianza = {}; h.nidadas = {}; PF.habitatLockUntil = 0;
		for (i = 0; i < 56; i++) array_push(h.water, { x: -240 + (i mod 14) * 40, y: 0 + (i div 14) * 40 - 0, v: ["lake", "lake", "magma", "bio", "nectar", "abyss", "lake"][(i mod 14) div 2] });
		inv.enclosures = 1; inv.treeSeeds = 2; inv.eggs = [{ id: "e1", species: "euglena", name: "Huevo de Euglena", isWild: true }, { id: "e2", species: "rotifer", name: "Huevo de Rotífero" }];
		for (i = 0; i < 18; i++) array_push(h.crops, { id: "c" + string(i), type: global.HABITAT_CROPS_CATALOG[(i * 5) mod 32].id, x: -280 + (i mod 6) * 40, y: 200 + (i div 6) * 40, growth: [10, 60, 100][(i + i div 6) mod 3], hp: 50, maxHp: 50 });
		for (i = 0; i < 9; i++) array_push(h.walls, { x: 200 + min(i, 5) * 40, y: -120 + max(0, i - 5) * 40, hp: [120, 60, 30][i mod 3] });
		var D = ["algae", "crystal", "coral", "anemone", "vent", "stone"];
		for (i = 0; i < 6; i++) array_push(h.decors, { id: "d" + string(i), type: D[i], x: -440 + i * 120, y: -160 });
		array_push(h.trees, { x: 0, y: -520, growth: 100 }, { x: 760, y: 200, growth: 50 }, { x: -760, y: 300, growth: 10 });
		array_push(h.enclosures, { id: "en", x: 360, y: 180, radius: 105 });
		var S = [["tardigrade", 5, 0], ["diatom", 3, 0], ["volvox", 12, 1], ["wild_macrophage", 15, 1], ["inv_worm", 8, 1], ["rotifer", 10, 0], ["volvox", 14, 1], ["wild_macrophage", 14, 1]];
		for (i = 0; i < 8; i++) { var df = getFaunaDef(S[i][0]); array_push(h.fauna, { id: "p" + string(i), type: df.id, name: df.name, role: df.role, isWild: S[i][2] == 1, level: S[i][1], xp: 20, deployed: i == 1, x: -240 + i * 100, y: 40 }); }
		array_push(h.fauna, { id: "w", type: "ameba", name: "Ameba", role: "hunter", isWild: true, untamed: true, level: 1, x: 360, y: 180 });
		ST.habitatTrayOpen = false; perfil_normalizar(PF); habitat_open();
	}
	ST.habitatRaidTimer = max(ST.habitatRaidTimer, 5);
	if (f == 60) global.perf_m = {};
	if (f == 1155) { var K = struct_get_names(global.perf_m); for (i = 0; i < array_length(K); i++) show_debug_message("PERF " + K[i] + " " + string(global.perf_m[$ K[i]] / 1095000) + " ms"); global.perf_m = undefined; }
	if (f == 120) foto("mundo");
	var C = ["crops", "fauna", "eggs", "enclosure", "decor", "theme"];
	for (i = 0; i < 6; i++) { if (f == 130 + i * 20) ui_action("hab:cat:" + C[i]); if (f == 145 + i * 20) foto(C[i]); }
	if (f == 260) { ui_action("hab:close"); hab_ctx_open(-280 + 40, 200); }
	if (f == 270) foto("menu");
	if (f == 271) { var w0 = hab_live("p2"); hab_ctx_open(w0.x, w0.y); }
	if (f == 275) { foto("menu_mascota"); ST.petSel = "p2"; ui_action("hab:ctx:ficha"); }
	if (f == 277) { hab_adapt(hab_live("p2"), "memb"); }
	if (f == 279) foto("ficha");
	if (f == 280) { ui_action("hab:close"); hab_ctx_open(-280 + 40, 200); ui_action("hab:ctx:del"); ST.habitatPlayer.x = 60; ST.habitatPlayer.y = -760; ST.habitatCam.x = 60; ST.habitatCam.y = -600; }
	if (f == 340) foto("arbol");
	if (f == 350) { ST.habitatPlayer.x = 0; ST.habitatPlayer.y = 0; ui_action("hab:raid"); hab_drop_food(); ST.habitatSelectedCrop = "solar"; ST.habitatTool = "plant"; hab_paint(vw / 2, vh / 2 - 90); ST.habitatTool = "wall"; hab_paint(vw / 2, vh / 2 - 130); ST.habitatTool = "erase"; hab_erase(200, -120); ST.habitatTool = "interact"; habitat_click(vw / 2 + 200, vh / 2); }
	if (f > 360 && f < 900 && f mod 20 == 0 && array_length(ST.habitatParasites) > 0) hab_shoot(arctan2(ST.habitatParasites[0].y - ST.habitatPlayer.y, ST.habitatParasites[0].x - ST.habitatPlayer.x));
	if (f == 700) foto("oleada");
	if (f > 360 && f < 900) ST.habitatPlayer.life = HAB_LIFE;
	if (f == 901) { ST.habitatParasites = []; ui_action("hab:cat:fauna"); ui_action("hab:pet:0"); ui_action("hab:ptab:skill"); }
	if (f == 903) { foto("ficha_hab"); ui_action("hab:ptab:adapt"); }
	if (f == 905) { foto("ficha_adapt"); ST.petSel = "w"; ui_action("hab:ptab:sum"); }
	if (f == 907) { foto("ficha_salvaje"); ui_action("hab:wfeed"); ui_action("hab:calm"); ui_action("hab:wgold"); show_debug_message("HAB prob=" + string(hab_tame_chance(hab_live("w")))); ui_action("hab:close"); }
	if (f == 909) foto("doma");
	if (f == 910) for (i = 0; i < 5; i++) hab_tame();
	if (f == 912) { ui_action("hab:nest"); ui_action("hab:nestsel:p2"); ui_action("hab:nestsel:p6"); }
	if (f == 914) { foto("cria"); ui_action("hab:nestgo"); }
	if (f == 916) { foto("cria2"); ui_action("hab:winclose"); ui_action("hab:store"); ui_action("hab:winpick:p5"); }
	if (f == 918) { foto("almacen"); ui_action("hab:wingo"); ui_action("hab:wintab:box"); ui_action("hab:winpick:p5"); ui_action("hab:wingo"); ui_action("hab:winclose"); }
	if (f == 920) { hab_hatch(1); hab_hatch(0); ST.petSel = "p0"; ui_action("hab:boom"); ui_action("hab:boom"); hab_tree_boost(h.trees[1]); hab_open_sow("grass"); hab_grass_select(3); hab_grass_tap(-60, 300); h.theme = "amber"; ST.habitatPlayer.x = -500; ST.habitatPlayer.y = 60; ui_action("hab:block:soil"); for (i = 0; i < 4; i++) hab_paint(vw / 2 - 80 + i * 40, vh / 2 + 160); ui_action("hab:crop:jalea"); for (i = 0; i < 4; i++) hab_paint(vw / 2 - 80 + i * 40, vh / 2 + 160); ui_action("hab:close"); }
	if (f == 1005 && is_struct(h.nido.slots[0]) && h.nido.slots[0][$ "pair"] != undefined) h.nido.slots[0].pair.fin = 0;
	if (f == 1008) { foto("nido"); if (is_struct(h.nido.slots[0])) nido_recoge(0); show_debug_message("HAB huevos=" + string(array_length(inv.eggs))); hab_hatch(array_length(inv.eggs) - 1); }
	if (f == 1000) foto("crias");
	if (f == 1010) { ST.habitatPlayer.x = -global.HABITAT_RADIUS; ST.habitatPlayer.y = global.HABITAT_RADIUS; ui_action("hab:close"); }
	if (f == 1150) foto("borde");
	if (f == 1155) { ST.habitatPlayer.inv = 0; ST.habitatPlayer.life = 5; hab_hurt(20, { x: 0, y: 0 }); }
	if (f == 1160) { show_debug_message("HAB cerrado=" + string(!ST.habitatMode) + " espera=" + hab_lock_text(hab_lock_left())); habitat_toggle(false); show_debug_message("HAB fauna=" + string(array_length(h.fauna)) + " cultivos=" + string(array_length(h.crops)) + " muros=" + string(array_length(h.walls))); }
	if (f == 1180) game_end();
}

/// -botones: pulsa como un jugador lo que se ve en pantalla (siempre lo menos pulsado) en el laboratorio, la tienda, el hábitat,
/// el tutorial y las partidas, con las compras incluidas. No toca la partida guardada. -clics=N y -semilla=N opcionales.
function botones_iniciar() {
	global.botones = { n: 0, total: 6000, cuenta: {}, fallos: {}, nf: 0, enPartida: 0, partidas: 0, reinicios: 0, modo: "", solo: false };
	for (var a = 1; a <= parameter_count(); a++) { var s = parameter_string(a);
		if (string_pos("-clics=", s) == 1) global.botones.total = real(string_delete(s, 1, 7));
		if (s == "-solopartida") global.botones.solo = true;   // encadena partidas y tutoriales con cada rol, dificultad y personaje
		if (string_pos("-semilla=", s) == 1) random_set_seed(real(string_delete(s, 1, 9))); }
}
function botones_fallo(donde, e) {
	var B = global.botones, k = e.message + (array_length(e.stacktrace) > 0 ? " " + e.stacktrace[0] : "");
	B.nf++;
	if (B.fallos[$ k] != undefined) { B.fallos[$ k]++; return; }
	B.fallos[$ k] = 1;
	show_debug_message("ERROR [" + donde + "] rol=" + ST.custom.role + " dif=" + ST.difficulty + " mapa=" + ST.mapTheme + " tutorial=" + string(global.tut.active) + "\n" + e.longMessage);
}
function botones_fondos() {   // recursos para poder comprarlo todo
	PF.dna = 60000; PF.gems = 9000; PF.cosmeticShards = 900; PF.techComponents = 60;
	var R = lab_race_all(), I = PF.inventory, i;
	for (i = 0; i < array_length(R); i++) { PF.raceCards[$ R[i]] = 40; if (random(1) < 0.4 && !arr_includes(PF.unlockedRaces, R[i])) array_push(PF.unlockedRaces, R[i]); }
	I.infectors = 5; I.enclosures = 2; I.treeSeeds = 3;
	if (array_length(I.eggs) < 3) array_push(I.eggs, { id: "eb" + string(irandom(99999)), species: choose("rotifer", "tardigrade", "diatom"), name: "Huevo" }, { id: "ew" + string(irandom(99999)), species: choose("euglena", "volvox", "wild_macrophage"), name: "Huevo", isWild: true });
	var Q = PF.quests; for (i = 0; i < array_length(Q); i++) if (random(1) < 0.5) Q[i].progress = Q[i].target;
	var RQ = PF.roleQuests, rk = struct_get_names(RQ);
	for (i = 0; i < array_length(rk); i++) if (random(1) < 0.4) { var rq = RQ[$ rk[i]]; if (!is_struct(rq)) continue; rq.progress = 99999; if (is_struct(rq[$ "extra"])) { var xk = struct_get_names(rq.extra); for (var j = 0; j < array_length(xk); j++) if (is_struct(rq.extra[$ xk[j]])) rq.extra[$ xk[j]].progress = 99999; } }
	if (random(1) < 0.3) shopState().freeAt = 0;
	if (random(1) < 0.3) shopState().dealsBought = [];
}
function botones_revisa(act) {   // cuentas que nunca pueden salir mal
	var V = [["dna", PF.dna], ["gems", PF.gems], ["xp", PF.xp], ["level", PF.level], ["shards", sget(PF, "cosmeticShards", 0)], ["tech", sget(PF, "techComponents", 0)], ["infectors", PF.inventory.infectors], ["enclosures", PF.inventory.enclosures]];
	for (var i = 0; i < array_length(V); i++) { var q = V[i]; if (!is_numeric(q[1]) || is_nan(q[1]) || q[1] < 0) botones_fallo(act, { message: "saldo malo " + q[0], longMessage: q[0] + "=" + string(q[1]), stacktrace: [] }); }
}
function botones_clave(act) {   // agrupa los que llevan un número final para contar
	var P = string_split(act, ":"), n = array_length(P);
	return (n > 2 && string_digits(P[n - 1]) == P[n - 1]) ? P[0] + ":" + P[1] + ":#" : act;
}
function botones_paso() {
	var B = global.botones, i, act = "", M = ST.mouse;
	global.selftest = 0;
	if (B.n >= B.total || (B.n > 0 && B.n mod 3000 == 0)) {
		var K = struct_get_names(B.cuenta), txt = ""; array_sort(K, true);
		for (i = 0; i < array_length(K); i++) txt += K[i] + "=" + string(B.cuenta[$ K[i]]) + "  ";
		show_debug_message("BOTONES " + txt);
		if (B.n < B.total) { B.n++; return; }
		show_debug_message("BOTONES FIN clics=" + string(B.n) + " botones=" + string(array_length(K)) + " partidas=" + string(B.partidas) + " reinicios=" + string(B.reinicios) + " escuadron=" + string(sget(B, "esq", 0)) + " fallos=" + string(B.nf) + " distintos=" + string(struct_names_count(B.fallos)));
		game_end(); return;
	}
	if (B.n mod 1500 == 0) window_set_size(choose(1280, 1024, 1600, 900), choose(720, 640, 900));   // el jugador cambia la ventana
	var md = global.tut.active ? "tutorial" : (ST.mode == "lobby" ? (ST.habitatMode ? "habitat" : "lab:" + global.lab.tab) : ST.mode);
	try {
		if (ST.mode == "lobby") {
			B.enPartida = 0;
			if (B.n mod 60 == 0) botones_fondos();
			if (B.n mod 400 == 399) { act = "recarga"; syncHabitatFaunaToProfile(); global.profile = perfil_normalizar(json_parse(json_stringify(PF))); }   // como cerrar y volver a abrir
			if (B.solo) {
				var RL = ["engineer", "scout", "harvester", "hunter"], DF = ["extinction", "normal", "nightmare", "hard"], RZ = lab_race_all(), np = B.partidas;
				act = "empezar"; global.reveal = undefined; global.lab.modal = undefined; ST.habitatMode = false; PF.starter = true;
				ST.custom.race = RZ[np mod 11]; ST.custom.role = RL[np mod 4]; ST.difficulty = DF[(np div 4 + np) mod 4];
				if (np mod 5 == 4) tutorial_start(); else startMatch();
				B.n++; return;   // los botones en pantalla aún son los del laboratorio
			}
			if (random(1) < 0.1) { var S = struct_get_names(global.ui_scroll); for (i = 0; i < array_length(S); i++) global.ui_scroll[$ S[i]] = random(1) * 900; }
		} else {
			var p = runPlayer(), am = ST.allyMother, em = ST.enemyMother;
			if (B.enPartida++ == 0) { B.partidas++; show_debug_message("BOTONES partida " + ST.custom.race + "/" + ST.custom.role + "/" + ST.difficulty + "/" + ST.mapTheme + (global.tut.active ? "/tutorial" : "")); }
			if (p != undefined && ST.mode == "playing") {
				p.hp = max(p.hp, p.maxHp * 0.6); p.skillCooldown = 0; p.toolCd = 0;
				if (B.enPartida mod 20 == 0) { p.cargo = p.maxCargo; am.biomass += 300; if (ST.run != undefined) ST.run.skillPoints += 2; }
				if (B.enPartida mod 45 == 0) { p.x = clamp(random_range(0, 1) < 0.4 ? em.x - 300 : random(global.WORLD_SIZE), 200, global.WORLD_SIZE - 200); p.y = clamp(random_range(0, 1) < 0.4 ? em.y + 300 : random(global.WORLD_SIZE), 200, global.WORLD_SIZE - 200); }
				if (B.enPartida == 5 && !global.tut.active) am.biomass += 2500;
				var esc = (B.enPartida div 25) mod 3;   // por ratos: junto a una unidad aliada, junto a una obra propia o suelto
				if (esc == 0) { var mn = nearestRecruitableMinion(p); if (mn == undefined) for (i = 0; i < array_length(ST.minions); i++) if (ST.minions[i].team == "ally" && sget(ST.minions[i], "squadOwnerId", undefined) == undefined) mn = ST.minions[i]; if (mn != undefined) { p.x = mn.x + 30; p.y = mn.y; } }
				if (esc == 1 && p.role == "engineer") { var OA = org_alive("ally"); if (array_length(OA) > 0) { var oa = OA[(B.enPartida div 75) mod array_length(OA)]; p.x = oa.x + 40; p.y = oa.y; for (i = 0; i < array_length(OA); i++) if (OA[i].type == "warehouse") OA[i].storedBiomass = 300; } else { p.x = am.x + 200; p.y = am.y; } }
				p.vx = random_range(-300, 300); p.vy = random_range(-300, 300);
				if (B.enPartida mod 40 == 12) array_push(ST.minions, minion_new(p.x + 50, p.y, "ally"), minion_new(p.x - 50, p.y, "ally"), minion_new(p.x, p.y + 60, "ally"));
				if (B.enPartida mod 80 == 12) for (i = 0; i < array_length(ST.minions); i++) if (ST.minions[i].team == "ally" && array_length(squadMinionsFor(p)) < 2) recruitMinion(ST.minions[i], p, choose("hunter", "harvester"));
				if (B.enPartida == 500 && !global.tut.active) { act = "final"; if (random(1) < 0.5) am.hp = -9999; else em.hp = -9999; }
				repeat (4) if (ST.mode == "playing") { act = "mundo"; ST.timeElapsed += 0.05; juego_mundo_paso(0.05); }
			}
		}
		if (global.lab.editName && random(1) < 0.2) { act = "nombre"; keyboard_string = choose("", "Ñandú 7", "ABCDEFGHIJKLMNOPQRSTUVWXYZ"); lab_name_end(); }
		// el botón visible menos pulsado
		var L = global.ui_prev, best = undefined, bv = 999999;
		for (i = 0; i < array_length(L); i++) { var b = L[i];
			if (!b.en || b.w < 2 || b.act == "lab:copy" || string_pos("lab:idioma:", b.act) == 1) continue;   // ni portapapeles ni idioma
			var cx = b.x + b.w * random_range(0.1, 0.9), cy = b.y + b.h * random_range(0.1, 0.9), hit = ui_hit(cx, cy);
			if (hit != b || cx < 0 || cy < 0 || cx > view_w() || cy > view_h()) continue;
			var v = sget(B.cuenta, botones_clave(b.act), 0) + random(1.5);
			if (b.act == "lab:reset") v = v * 60 + 40;
			else if (string_pos("ini:train", b.act) == 1 || b.act == "lab:tutorial") v = v * 25 + 15;
			else if (arr_includes(["hab:exit", "hud:lab", "tut:exit", "tour:exit", "tour:skip", "end:lab"], b.act)) v = v * 12 + 6;
			else if (b.act == "lob:play") v = v * 4;
			if (v < bv) { bv = v; best = { act: b.act, x: cx, y: cy }; } }
		if (best != undefined && random(1) < 0.8) { M.x = best.x; M.y = best.y; act = best.act; }
		else { M.x = random(view_w()); M.y = random(view_h()); var o = ui_hit(M.x, M.y); act = o != undefined ? (o.en ? o.act : "apagado") : "fondo:" + md; }
		if (act != "lab:copy" && string_pos("lab:idioma:", act) != 1) {
			var k = botones_clave(act); B.cuenta[$ k] = sget(B.cuenta, k, 0) + 1;
			var res = global.reset_t;
			input_clic(M); M.down = false;
			if (act == "lab:reset") { if (res < 0) { input_clic(M); } B.reinicios++; global.lab.tab = "play"; }
		}
		if (ST.mode == "lobby" && ST.habitatMode && random(1) < 0.1) { act = "teclas del hábitat"; switch (irandom(3)) { case 0: hab_drop_food(); break; case 1: hab_tame(); break; case 2: hab_paint(M.x, M.y); break; case 3: var ho = array_concat(PF.habitat.crops, PF.habitat.trees), hq = array_length(ho) > 0 ? ho[irandom(array_length(ho) - 1)] : { x: 0, y: 0 }; ST.habitatTool = "interact"; hab_ctx_open(hq.x, hq.y); } }
		if (ST.mode == "playing" && random(1) < 0.1) { var p3 = runPlayer(); act = "teclas de partida"; if (p3 != undefined) switch (irandom(4)) { case 0: skl_toggle(); break; case 1: fireInfectorDart(p3); break; case 2: triggerDash(p3); break; case 3: passMassToAlly(p3); break; case 4: pressRoleToolButton(p3); } }
		if (ST.mode == "playing" && random(1) < 0.1) { var p4 = runPlayer(); if (array_length(squadMinionsFor(p4)) > 0) { global.sq_open = true; B.esq = sget(B, "esq", 0) + 1; } }   // después del clic, que pliega el panel
		botones_revisa(act);
	} catch (e) { botones_fallo(act, e); }
	B.n++;
	if (md != B.modo) { B.modo = md; B.foto = B.n + 25; }
	if (B.n == sget(B, "foto", -1) && sget(B, "nfotos", 0) < 40) { B.nfotos = sget(B, "nfotos", 0) + 1; screen_save("botones_" + string(B.nfotos) + "_" + string_replace_all(md, ":", "_") + ".png"); }
}

/// -muestrario: lámina fija con todas las criaturas, razas, obras y Madres, para comparar el aspecto entre versiones
function muestrario_dibujar() {
	var f = global.muestrario++, t = 1.3, cx = 40, cy = 40, paso = 78, W = view_w() - 40, i;
	if (f > 160) { muestrario_criaturas(f - 160); return; }
	fill_r(0, 0, view_w(), view_h(), "#24404a");
	var C = global.HABITAT_FAUNA_CATALOG;
	for (i = 0; i < array_length(C); i++) {
		var d = C[i];
		drawHabitatFauna({ type: d.id, x: cx, y: cy, size: 20, angle: 0.5, color: d[$ "color"] ?? "#7dffc4", accent: d[$ "accent"] ?? "#ffd23d" }, t);
		cx += paso; if (cx > W) { cx = 40; cy += 74; }
	}
	var R = struct_get_names(global.UNIT_LOOK_PAL); array_sort(R, true);
	for (i = 0; i < array_length(R); i++) {
		drawPolishedPixelCell(cx, cy, 24, { race: R[i], skin: "classic", colorId: "race", eyeStyle: "classic", mouthStyle: "smile", brows: false }, 0.6, t, {});
		cx += paso; if (cx > W) { cx = 40; cy += 74; }
	}
	var K = ["larva", "worm", "tick", "spiky", "berserk"];
	for (i = 0; i < 5; i++) { drawHabitatParasite({ x: cx, y: cy, size: 18, color: "#ff576d", kind: K[i], angle: 0.5, anim: undefined, hp: 60, maxHp: 100 }, t); cx += paso; if (cx > W) { cx = 40; cy += 74; } }
	var E = ["turret", "heal", "colony", "warehouse"];
	for (i = 0; i < 4; i++) { drawEngStruct(E[i], cx, cy, false, 0, t); cx += paso; if (cx > W) { cx = 40; cy += 74; } }
	if (f == 160) screen_save("selftest_muestrario.png");
}
/// Láminas selftest_criaturas_1 a 3: cada domesticable en larva, joven, adulta mal criada, adulta bien criada, salvaje libre y las tres
/// degradadas, todas a la misma escala dentro de cada lámina
function muestrario_criaturas(f) {
	fill_r(0, 0, view_w(), view_h(), "#24404a");
	var C = global.HABITAT_FAUNA_CATALOG, N = array_length(C), pag = min(2, (f - 1) div 30), por = ceil(N / 3), a = pag * por, b = min(N, a + por), an = view_w() / 8, suma = 0, mayor = 0, i, j, R = [];
	for (i = a; i < b; i++) { R[i] = (global.WILD_FULL[$ C[i].id] ?? C[i].size) * 3.6; suma += R[i]; mayor = max(mayor, R[i]); }
	var s = min(an / mayor, view_h() / suma), yy = (view_h() - suma * s) / 2;
	for (i = a; i < b; i++) {
		var d = C[i], wild = sget(d, "wild", false), mx = petMax(d, wild);
		yy += R[i] * s / 2;
		for (j = 0; j < 8; j++) {
			if (!wild && j >= 3) break;
			var dom = j >= 5, m = dom ? petMax(d, false, true) : mx, e = dom ? j - 5 : min(j, 2), lv = e == 0 ? 1 : (e == 1 ? floor(m / 2) : m), kin = (j == 3 || j == 4) ? 1 : 0;
			cv_save(); cv_translate((j + .5) * an, yy); cv_scale(s, s);
			drawHabitatFauna({ type: d.id, x: 0, y: 0, angle: 0, size: petVisualSize(d, kin, lv, m, dom), color: d.color, accent: d.accent, domesticVariant: dom, untamed: j == 4, level: lv, maxLevel: m }, f / 60);
			cv_restore();
		}
		yy += R[i] * s / 2;
	}
	if (f mod 30 == 0) screen_save("selftest_criaturas_" + string(f div 30) + ".png");
	if (f >= 90) game_end();
}
/// -movil -tactil: dedos simulados que mueven, disparan, usan botones a la vez, deslizan listas y pasean por el hábitat
function tac_prueba_paso() {
	var f = global.prueba_tac++, T = global.tac, p = runPlayer(), F = [], i, h = view_h(), w = view_w();
	for (i = 0; i < TAC_DEDOS; i++) array_push(F, [false, 0, 0]);
	var dedo = function(F, n, xx, yy) { F[@ n] = [true, xx, yy]; };
	var bus = function(act) { var B = global.ui_btns; for (var j = 0; j < array_length(B); j++) if (B[j].act == act) return [B[j].x + B[j].w / 2, B[j].y + B[j].h / 2]; return undefined; };
	if (f == 20) show_debug_message("TACTIL gui=" + string(w) + "x" + string(h) + " ventana=" + string(window_get_width()) + "x" + string(window_get_height()) + " region=" + string(application_get_position()) + " K=" + string(global.GUI_K) + " k=" + string(T.k));
	if (f == 22) show_debug_message("TACTIL raton=" + string(window_mouse_get_x() / global.GUI_K) + "," + string(window_mouse_get_y() / global.GUI_K) + " gui=" + string(device_mouse_x_to_gui(0)) + "," + string(device_mouse_y_to_gui(0)));
	if (f == 371) { p.x = ST.allyMother.x + 260; p.y = ST.allyMother.y; }
	if (f == 21) { PF.starter = "amoeba"; ST.mode = "lobby"; }
	if (f == 25) screen_save("selftest_tac_lab.png");
	if (f == 30) { global.lab.tab = "races"; }
	if (f == 40) screen_save("selftest_tac_char.png");
	if (f >= 45 && f < 65) dedo(F, 0, w * 0.5, h * 0.8 - (f - 45) * 8);
	if (f == 66) { show_debug_message("TACTIL deslizar=" + string(ui_scroll_get("g_races"))); screen_save("selftest_tac_char2.png"); }
	if (f == 70) { global.lab.tab = "shop"; }
	if (f == 80) screen_save("selftest_tac_tienda.png");
	if (f == 85) habitat_toggle(true);
	if (f == 100) global.tac_a = [ST.habitatPlayer.x, ST.habitatPlayer.y];
	if (f >= 100 && f < 150) dedo(F, 0, w * 0.4 + min(60, (f - 100) * 4), h * 0.5);
	if (f == 149) { show_debug_message("TACTIL habitat dx=" + string(ST.habitatPlayer.x - global.tac_a[0])); screen_save("selftest_tac_habitat.png"); }
	if (f == 155) habitat_toggle(false);
	if (f == 160) { ST.custom.race = "amoeba"; ST.custom.role = "engineer"; ST.endInfo = undefined; startMatch(); ST.autoAim = false; }
	if (f < 170 || p == undefined) { T.falso = F; return; }
	p.hp = p.maxHp;
	if (f == 200) { global.tac_a = [p.x, p.y]; global.tac_b = 0; }
	if (f > 200 && f < 330) {   // tres dedos: palanca, FUEGO e IMPULSO
		dedo(F, 1, 150 + min(60, (f - 200) * 4), h - 150);
		if (f > 215) dedo(F, 0, w - 50, h - 60);
		var q = bus("act:dash");
		if (f == 240 && q != undefined) dedo(F, 2, q[0], q[1]);
		for (i = 0; i < array_length(ST.bullets); i++) if (ST.bullets[i].ownerId == p.id) global.tac_b = max(global.tac_b, 1);
		if (f == 243) show_debug_message("TACTIL impulso=" + string(p.dashCooldown));
		if (f == 300) screen_save("selftest_tac_partida.png");
	}
	if (f == 325) show_debug_message("TACTIL mueve=" + string(point_distance(p.x, p.y, global.tac_a[0], global.tac_a[1])) + " dispara=" + string(global.tac_b) + " down=" + string(ST.mouse.down));
	if (f == 340) show_debug_message("TACTIL suelto: palanca=" + string(ST.touch.active) + " down=" + string(ST.mouse.down));
	if (f == 345) { var q2 = bus("hud:build"); if (q2 != undefined) dedo(F, 0, q2[0], q2[1]); ST.allyMother.stage = 3; ST.allyMother.biomass = 3000; ST.run.skillPoints = 2; }
	if (f == 370) { show_debug_message("TACTIL obras=" + string(global.build_open)); screen_save("selftest_tac_obras.png"); var q3 = bus("build:warehouse"); if (q3 != undefined) dedo(F, 0, q3[0], q3[1]); }
	if (f == 372) { global.tac_a = array_length(ST.organs); show_debug_message("TACTIL colocando=" + string(ST.placingOrganType)); }
	if (f == 379) ST.camera.x = p.x;
	if (f >= 380 && f < 384) dedo(F, 0, w * 0.45, h * 0.35);
	if (f == 390) show_debug_message("TACTIL obras puestas=" + string(array_length(ST.organs) - global.tac_a));
	if (f == 400) T.k = 0.5;
	if (f == 430) screen_save("selftest_tac_baja.png");
	if (f == 440) game_end();
	T.falso = F;
}
function cupula_prueba_paso() { try { cupula_prueba(); } catch (e) { show_debug_message("ERROR " + e.longMessage); game_end(); } }
/// -cupula: monta una base completa con los botones de verdad y sigue la Cúpula desde que se infla hasta que se rehace
function cupula_prueba() {
	var f = global.prueba_cup++, m = ST.allyMother, p = runPlayer(), i, T = global.cup_prueba;
	var foto = function(n) { screen_save("selftest_cup_" + n + ".png"); };
	var ve = function(n, ok) { show_debug_message("TACTIL " + (ok ? "bien " : "ERROR ") + n); };
	var pulsa = function(q, acc) { var a = runPlayer(); a.x = q[0]; a.y = q[1]; a.vx = 0; a.vy = 0; org_panel_update(); ui_action("orgup:" + acc); };
	if (f == 5) { ST.custom.race = "amoeba"; ST.custom.role = "engineer"; ST.difficulty = "normal"; ST.endInfo = undefined; random_set_seed(11); startMatch(); ST.autoFire = false; return; }

	if (f > 2600) { game_end(); return; }
	if (f < 6 || p == undefined || ST.mode != "playing") return;
	ST.runPick = undefined; p.hp = p.maxHp; m.hp = m.maxHp; ST.mouse.x = view_w() / 2; ST.mouse.y = 20;
	global.mob.open = false;
	if (f < 1350) ST.invTimer = 60;
	if (f == 10) {
		m.stage = 4; m.radius = 112; m.biomass = 900;
		T.torres = [];
		for (i = 0; i < 6; i++) array_push(T.torres, createStructure("turret", "ally", m.x + cos(i * pi / 3 + .5) * 270, m.y + sin(i * pi / 3 + .5) * 230, p));
		T.alm = createStructure("warehouse", "ally", m.x + 160, m.y - 60, p); T.alm.storedBiomass = 800;
		T.cura = createStructure("heal", "ally", m.x + 60, m.y - 190, p);
		T.col = createStructure("colony", "ally", m.x - 235, m.y + 70, p);
		T.fin = [T.col.x, T.col.y];
	}
	if (f == 60) { pulsa([T.col.x, T.col.y - 5], "amp"); ve("ampliar con obstáculos cerca: " + string(sget(T.col, "expanded", false)), true); if (!sget(T.col, "expanded", false)) { array_delete(ST.organs, array_get_index(ST.organs, T.torres[2]), 1); array_delete(ST.organs, array_get_index(ST.organs, T.torres[3]), 1); } }
	if (f == 66) { pulsa([T.col.x, T.col.y - 5], "amp"); ve("colonia ampliada", sget(T.col, "expanded", false)); }
	if (f == 90) { while (array_length(cup_torres("ally")) < 5) { var fr = createStructure("turret", "ally", m.x + (array_length(cup_torres("ally")) == 4 ? 120 : -80), m.y + (array_length(cup_torres("ally")) == 4 ? 300 : -290), p); } }
	if (f == 100) { p.x = m.x - 150; p.y = m.y + 130; }
	if (f == 130) foto("1_colonia");
	if (f == 140) { var al = cup_torres("ally"); for (i = 0; i < array_length(al); i++) { if (i < 2) pulsa([al[i].x, al[i].y], "ojo"); else ojo_liberar(al[i], p); } ve("ojo liberado", al[0].guardian && al[0].maxHp >= 480); }
	if (f == 165) foto("2_salida");
	if (f == 294) { var q0 = cup_torres("ally"); p.x = q0[3].x; p.y = q0[3].y; q0[3].guardian = false; ui_action("hud:build"); }
	if (f == 297) foto("2b_botones");
	if (f == 298) { ui_action("hud:build"); var q3 = cup_torres("ally")[3]; q3.guardian = true; }
	if (f == 300) { var q = cup_torres("ally")[0]; T.masa = T.alm.storedBiomass; T.antes = point_distance(q.x, q.y, m.x, m.y); T.q = q; pulsa([q.x, q.y], "cup"); ve("cúpula levantada y pagada", cup_activa("ally") != undefined && T.masa - T.alm.storedBiomass >= 90); p.x = m.x + 20; p.y = m.y + 170; }
	if (f == 315) foto("3_inflando");
	if (f == 350) foto("4_caminan");
	var D = global.cup.ally;
	if (f == 230 || f == 420) { global.perf_m = {}; T.fps = 0; }
	if ((f > 230 && f <= 290) || (f > 420 && f <= 480)) T.fps += 1000 / max(1, fps_real) / 60;
	if (f == 290 || f == 480) {   // qué cuesta el fotograma sin la Cúpula y con ella a la vista
		var ks = struct_get_names(global.perf_m), tx = ""; array_sort(ks, function(a1, a2) { return sign(global.perf_m[$ a2] - global.perf_m[$ a1]); });
		for (i = 0; i < min(14, array_length(ks)); i++) tx += " | " + ks[i] + " " + string(global.perf_m[$ ks[i]] / 60000);
		show_debug_message("TACTIL ms " + (f == 290 ? "sin" : "con") + " cúpula: " + string(T.fps) + tx); global.perf_m = undefined;
	}
	if (f == 480) { ve("torres abiertas " + string(T.antes) + " -> " + string(point_distance(T.q.x, T.q.y, m.x, m.y)), point_distance(T.q.x, T.q.y, m.x, m.y) > T.antes * 1.25); foto("5_entera"); }
	if (f == 490) {   // un disparo y un cuerpo rivales no pasan; los propios sí
		var F = D.forma, b = { x: F.x + F.rx + 5, y: F.y, radius: 6, dmg: 30, team: "enemy" };
		b.x -= 40; ve("para la bala rival", cup_bala(b, F.x + F.rx + 40, F.y) && b.x > F.x + F.rx - 5);
		b.team = "ally"; b.x = F.x + F.rx - 40; ve("deja pasar la propia", !cup_bala(b, F.x + F.rx + 40, F.y));
		b.team = "enemy"; b.x = F.x + F.rx + 40; ve("deja salir", !cup_bala(b, F.x + F.rx - 40, F.y));
		for (i = 0; i < 5; i++) { ST.minionSeq++; var mn = minion_new(F.x + F.rx + 40, F.y - 60 + i * 30, "enemy"); mn.hp = 4000; mn.maxHp = 4000; array_push(ST.minions, mn); T.mn = mn; }
		p.x = m.x + 230; p.y = m.y + 40;
	}
	if (f == 516) ve("cuerpos detenidos fuera", !cup_dentro(D.forma, T.mn.x, T.mn.y));
	if (f == 520) foto("6_empujan");
	if (f == 700) { var r = 0; for (i = 0; i < CUP_N; i++) if (D.sec[i].hp <= 0) r++; ve("zonas rotas por empuje=" + string(r) + " dentro=" + string(cup_dentro(D.forma, T.mn.x, T.mn.y)), r > 0); foto("7_hueco"); for (i = 0; i < array_length(ST.minions); i++) if (ST.minions[i].team == "enemy") ST.minions[i].hp = 0; }
	if (f == 720) { var z = cup_rep_zona(D, D.forma.x + D.forma.rx, D.forma.y, 200); if (z >= 0) { var h = cup_punto(D.forma, (z + .5) / CUP_N * TAU, 0); pulsa([lerp(m.x, h[0], .93), lerp(m.y, h[1], .93)], "rep"); ve("zona reparada", D.sec[z].hp == 1); } else ve("sin zona que reparar", false); }
	if (f == 722) foto("8_reparar");
	if (f == 760) { p.x = m.x + 20; p.y = m.y + 170; }
	if (f >= 790 && f < 860 && f mod 10 == 0) { var g = cup_punto(D.forma, (f - 790) / 10 / CUP_N * TAU + .1, 0); cup_golpe(D, g[0], g[1], 80); }
	if (f == 842) foto("9_huecos");
	if (f == 875) { ve("derrumbe", D.caida != undefined); foto("10_derrumbe"); }
	if (f == 915) foto("11_gotas");
	if (f == 1150) { ve("torres de vuelta " + string(point_distance(T.q.x, T.q.y, m.x, m.y)), abs(point_distance(T.q.x, T.q.y, m.x, m.y) - T.antes) < 3); foto("12_expuestas"); D.caida.t -= 40; }
	if (f == 1160) ve("rehecha a media vida", D != undefined && D.caida == undefined && abs(cup_vida(D) - .5) < .1);
	if (f == 1330) { foto("13_rehecha"); for (i = 0; i < array_length(D.T); i++) if (i > 1) D.T[i].hp = 0; }
	if (f == 1340) ve("desaparece con menos de 3 torres", global.cup.ally == undefined);
	if (f == 1350) { var e = ST.enemyMother; e.stage = 4; e.radius = 112; e.biomass = 900; for (i = 0; i < array_length(ST.agents); i++) if (ST.agents[i].team == "enemy") T.ing = ST.agents[i]; T.ing.role = "engineer"; for (i = 0; i < 3; i++) createStructure("turret", "enemy", e.x + cos(3.6 + i * 1.6) * 240, e.y + sin(3.6 + i * 1.6) * 240, T.ing); }
	if (f > 1350 && f < 2500) { var e2 = ST.enemyMother; T.ing.x = e2.x + 60; T.ing.y = e2.y + 150; T.ing.hp = T.ing.maxHp; T.ing.respawnTimer = 0; e2.biomass = 900; p.x = e2.x - 40; p.y = e2.y + 190; p.spawnGrace = 5; if (f mod 3 == 0) { ST.camera.x = e2.x; ST.camera.y = e2.y; } }
	if (f == 2490) { foto("14_rival"); var n = 0, x2 = false, al = org_alive("enemy"); for (i = 0; i < array_length(al); i++) { if (sget(al[i], "guardian", false)) n++; if (sget(al[i], "expanded", false)) x2 = true; } ve("rival: ojos=" + string(n) + " colonia ampliada=" + string(x2) + " cúpula=" + string(cup_activa("enemy") != undefined), n > 0 && x2 && cup_activa("enemy") != undefined); }
	if (f == 2500) game_end();
}

/// -ficha: pestañas de la ficha, editor de builds, barra de mejoras y panel de cambio en partida
function ficha_prueba_paso() {
	var f = global.prueba_fic++, i;
	var foto = function(n) { screen_save("selftest_fic_" + n + ".png"); };
	var ve = function(n, ok) { show_debug_message("TACTIL " + (ok ? "bien " : "ERROR ") + n); };
	if (f == 2) { PF.starter = "amoeba"; ST.mode = "lobby"; global.lab.tab = "races"; ST.custom.role = "hunter"; }
	if (f == 10) foto("char");
	if (f == 12) ficha_abrir();
	if (f >= 20 && f < 60) { if ((f - 20) mod 10 == 0) ui_action("fic:t:" + string((f - 20) div 10)); if ((f - 20) mod 10 == 9) foto("t" + string((f - 20) div 10)); }
	if (f == 62) { ui_action("fic:o:engineer"); ui_action("fic:t:2"); ui_action("fic:a:1"); }
	if (f == 150) foto("ing");
	if (f == 151) { var R = struct_get_names(global.RACES); for (i = 0; i < array_length(R); i++) global.fic_razas = R; ui_action("fic:a:0"); }
	if (f >= 160 && f < 160 + 12 * 11) { i = (f - 160) div 12; if ((f - 160) mod 12 == 0 && i < array_length(global.fic_razas)) { ui_action("fic:c:" + global.fic_razas[i]); global.ficha.t = 1.2; } if ((f - 160) mod 12 == 10 && i mod 3 == 1) foto("raza" + string(i)); }
	if (f == 300) { ui_action("fic:o:hunter"); ui_action("fic:t:3"); ui_action("fic:new"); }
	if (f == 305) { repeat (6) ui_action("fic:plus:st_dmg"); ui_action("fic:plus:st_hp"); var S = global.RUN_ABILITIES[$ "hunter"]; if (is_array(S)) for (i = 0; i < min(4, array_length(S)); i++) ui_action("fic:plus:" + S[i].id); }
	if (f == 315) foto("editor");
	if (f == 316) { ve("tope 5 por mejora y 3 habilidades: " + json_stringify(global.ficha.draft.lv), build_nivel(global.ficha.draft.lv, "st_dmg") == 5 && build_habs(global.ficha.draft.lv) <= 3); ui_action("fic:save"); ve("build guardada y puesta", string_char_at(build_equipada("hunter").id, 1) == "m"); }
	if (f == 325) foto("mias");
	if (f == 326) { ui_action("fic:x"); ST.custom.race = "amoeba"; ST.custom.role = "hunter"; ST.endInfo = undefined; startMatch(); }
	var p = runPlayer();
	if (f < 340 || p == undefined) return;
	p.hp = max(p.hp, p.maxHp * .5); ST.runPick = undefined;
	if (f == 340) { ve("la partida lleva mi build", ST.run.build.mia); ST.run.skillPoints = 4; }
	if (f == 360) foto("barra");
	if (f == 361) { var a = ST.run.skillPoints; ui_action("mob:buy:st_dmg"); ve("comprar de la build", ST.run.skillPoints == a - 1 && ST.run.cards[$ "st_dmg"] == 1); a = ST.run.skillPoints; ui_action("mob:buy:st_speed"); ve("fuera de la build no se compra", ST.run.skillPoints == a); ui_action("mob:mas"); ve("panel abierto", global.mob.open); }
	if (f == 375) foto("panel");
	if (f == 376) { ui_action("mob:add:st_speed"); ve("añadir", build_nivel(plan_lv(), "st_speed") == 5 && (ST.run.cards[$ "st_speed"] ?? 0) == 1); ui_action("mob:pick:st_cargo"); }
	if (f == 386) foto("panel2");
	if (f == 387) { ui_action("mob:swap:st_dmg"); ve("cambiar devuelve los puntos", build_nivel(plan_lv(), "st_dmg") == 0 && build_nivel(plan_lv(), "st_cargo") == 5 && ST.run.skillPoints == 3); ui_action("mob:use:s0"); ve("volver a la recomendada", !ST.run.build.mia); }
	if (f == 397) foto("panel3");
	if (f == 398) { ST.run.skillPoints = 40; var g = 0; repeat (60) { var m = plan_mejor(); if (m == undefined || m == "") break; mob_compra(is_struct(m) ? m.id : m); g++; } ve("completar la build: " + string(g) + " compras", plan_hecho()); }
	if (f == 410) { foto("llena"); game_end(); }
}
