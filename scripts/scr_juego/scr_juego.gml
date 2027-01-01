/// scr_juego — arranque, bucle y dibujo principal
function juego_iniciar() {
	randomize();
	surface_depth_disable(true);             // el juego es 2D: sin búfer de profundidad cada superficie ocupa la mitad
	cv_init();
	gpu_set_texfilter(false);
	datos_cargar();
	for (var j = 1; j <= parameter_count(); j++) if (parameter_string(j) == "-movil") { global.IS_TOUCH = true; global.tac.emu = true; window_set_size(1200, 540); }
	if (global.IS_TOUCH && !global.tac.emu) application_surface_enable(false);   // todo se dibuja en la capa GUI: esa copia de pantalla entera sobraba
	else application_surface_draw_enable(false);
	estado_crear();
	global.profile = loadProfile();
	pixel_init();
	audio_iniciar();
	fog_init();
	global.selftest = -1; global.muestrario = undefined; global.prueba_tac = undefined; global.prueba_cup = undefined; global.prueba_fic = undefined; global.cup_prueba = {}; global.estres = undefined; global.botones = undefined; global.ritmo = undefined; global.prueba_map = undefined; global.prueba_hab = false; global.prueba_tut = false; global.prueba_rec = false; global.prueba_po = false; global.prueba_idi = false; var idi = "";
	for (var i = 1; i <= parameter_count(); i++) {
		if (parameter_string(i) == "-selftest") global.selftest = 0;
		if (parameter_string(i) == "-muestrario") { global.selftest = 0; global.muestrario = 0; }
		if (parameter_string(i) == "-ritmo") { global.selftest = 0; global.ritmo = { ant: {}, ms: [], f: 0, fr: 0, t0: 0, t1: 0 }; }
		if (parameter_string(i) == "-mapas") { global.selftest = 0; global.prueba_map = { n: 0, f: 0, sim: 0, atas: 0, muestras: 0 }; }
		if (parameter_string(i) == "-habitat") { global.selftest = 0; global.prueba_hab = true; }
		if (parameter_string(i) == "-tutorial") { global.selftest = 0; global.prueba_tut = true; }
		if (parameter_string(i) == "-recorrido") { global.selftest = 0; global.prueba_rec = true; }
		if (parameter_string(i) == "-portada") { global.selftest = 0; global.prueba_po = true; }
		if (parameter_string(i) == "-idiomas") { global.selftest = 0; global.prueba_idi = true; }
		if (string_copy(parameter_string(i), 1, 8) == "-idioma=") idi = string_delete(parameter_string(i), 1, 8);
		if (parameter_string(i) == "-tactil") { global.selftest = 0; global.prueba_tac = 0; }
		if (parameter_string(i) == "-cupula") { global.selftest = 0; global.prueba_cup = 0; }
		if (parameter_string(i) == "-ficha") { global.selftest = 0; global.prueba_fic = 0; }
		if (parameter_string(i) == "-guardado") { global.selftest = 0; guard_prueba(); game_end(); }
		if (parameter_string(i) == "-botones") { global.selftest = 0; botones_iniciar(); }
		if (parameter_string(i) == "-estres") { global.selftest = 0; estres_iniciar(); }
	}
	if (global.selftest >= 0) exception_unhandled_handler(function(e) { show_debug_message("ERROR " + e.longMessage); return 1; });   // en las pruebas, el fallo sale por la consola
	else { exception_unhandled_handler(guard_fallo); guard_arranque(); }
	if (idi != "") idioma_poner(idi, false); else if (global.selftest < 0) idioma_iniciar();   // las pruebas van en español salvo -idioma=xx
	if (global.selftest < 0 || global.prueba_po) portada_iniciar();
}
function runPlayer() {
	var ag = global.state.agents;
	for (var i = 0; i < array_length(ag); i++) if (ag[i].isPlayer) return ag[i];
	return undefined;
}
function juego_mundo_paso(dt) {
	perf("");
	updateAgents(dt);
	perf("s:updateAgents");
	updateMothersAndOrgans(dt);
	perf("s:updateMothersAndOrgans");
	updateEnemyAI(dt);
	perf("s:updateEnemyAI");
	updateMobsAndMinions(dt);
	perf("s:updateMobsAndMinions");
	updateContaminados(dt);
	perf("s:updateContaminados");
	updateCreatureVoices(dt);
	perf("s:updateCreatureVoices");
	updateCollectors(dt);
	perf("s:updateCollectors");
	updateBattlePetsAndEggs(dt);
	perf("s:updateBattlePetsAndEggs");
	updateEntities(dt);
	perf("s:updateEntities");
	updateFogOfWar(dt);
	perf("s:updateFogOfWar");
	updateProgressTracking(dt);
	perf("s:updateProgressTracking");
	updateNexus(dt);
	perf("s:updateNexus");
}
function juego_paso() {
	gpu_set_texfilter(false);   // Android vuelve a suavizar al recuperar la pantalla; quien quiere suavizado lo activa y lo quita
	global.t_ini = get_timer();
	global.PIXEL_BUDGET = 0;
	if (global.IS_TOUCH) tac_pantalla();
	atlas_revisar();
	var dt = clamp(delta_time / 1000000, 0, 0.05);
	global.ui_prev = global.ui_btns;
	portada_paso();
	if (!portada_bloquea()) input_paso();
	if (!(ST.mode == "playing" && ST.runPick != undefined) && ST.mode != "gameover") ST.timeElapsed += dt;
	if (ST.mode == "playing") {
		if (global.IS_TOUCH) ST.camera.zoom = clamp(min(view_w(), view_h()) / 480, 0.8, 1);
		if (ST.runPick == undefined) {
			var tQ = get_timer(); juego_mundo_paso(dt); if (global.perf_m != undefined) global.perf_m[$ "== simulacion"] = (global.perf_m[$ "== simulacion"] ?? 0) + get_timer() - tQ;
		}
		var p = runPlayer();
		if (p != undefined) updateSquadRecruitContext(p);
	} else { updateCellAnim(ST.scopeAnim, dt); habitat_paso(dt); }
	tut_paso(dt);
	tour_paso(dt);
	starter_guard();
	hud_tick(dt);
	audio_paso();
	if (global.selftest < 0) guard_paso();
	if (global.prueba_tac != undefined) tac_prueba_paso();
	else if (global.prueba_cup != undefined) cupula_prueba_paso();
	else if (global.prueba_fic != undefined) ficha_prueba_paso();
	else if (global.ritmo != undefined) ritmo_paso();
	else if (global.prueba_map != undefined) mapas_paso();
	else if (global.estres != undefined) estres_paso();
	else if (global.botones != undefined) botones_paso();
	else if (global.prueba_hab) habitat_prueba_paso();
	else if (global.prueba_tut) tut_prueba_paso();
	else if (global.prueba_rec) rec_prueba_paso();
	else if (global.prueba_po) po_prueba_paso();
	else if (global.prueba_idi) idi_prueba_paso();
	else if (global.selftest >= 0 && global.muestrario == undefined) selftest_paso();
}
/// Prueba automática (-selftest): recorre el laboratorio, abre un cofre y juega unos segundos guardando capturas.
function selftest_paso() {
	var f = global.selftest++;
	if (f == 0) { global.lab_ini0 = PF[$ "starter"]; PF.starter = undefined; }
	if (f == 8) { screen_save("selftest_inicio.png"); PF.starter = global.lab_ini0 ?? "amoeba"; PF.raceCards[$ PF.starter] = 14; ST.inspectRace = ST.custom.race; }
	if (f == 186) guide_open();
	if (f == 194) { screen_save("selftest_guia.png"); lab_modal_close(); }
	var shots = [[30, "play"], [60, "shop"], [90, "locker"], [150, "squad"], [180, "quests"], [40, "races"], [50, "bank"], [70, "pets"], [80, "coll"], [100, "craft"], [110, "deco"]];
	for (var i = 0; i < array_length(shots); i++) {
		if (f == shots[i][0] - 10) { global.lab.tab = shots[i][1]; if (shots[i][1] == "locker") global.lab.editorCat = "eyes"; }
		if (f == shots[i][0]) screen_save("selftest_lab_" + shots[i][1] + ".png");
	}
	if (f == 200) { PF.dna += 2000; PF.gems += 400; global.lab.tab = "shop"; openChest("cosmetic", 2, "buy"); }
	if (f == 255) screen_save("selftest_chest_open.png");
	if (f == 260) reveal_action("abrir");
	if (f == 340) { if (global.reveal.p == "charge") reveal_action("bg"); }
	if (f == 350) screen_save("selftest_chest_burst.png");
	if (f == 405) screen_save("selftest_chest_item.png");
	if (f == 408) reveal_action("skip");
	if (f == 428) screen_save("selftest_chest_cards.png");
	if (f == 430) { reveal_action("done"); shop_action(["shop", "info", "habitat", "3"]); }
	if (f == 450) screen_save("selftest_modal.png");
	if (f == 452) { lab_modal_close(); lab_modal("more"); }
	if (f == 455) { screen_save("selftest_mas.png"); ui_action("lab:creditos"); ui_action("lab:privacidad"); }
	if (f == 459) screen_save("selftest_creditos.png");
	if (f == 460) { lab_modal_close(); global.lab.tab = "play"; }
	if (f == 465) ui_action("lab:rol");
	if (f == 480) screen_save("selftest_rol.png");
	if (f == 490) { lab_modal_close(); global.lab.tab = "play"; ST.custom.role = "engineer"; ST.inspectRace = ST.custom.race; startMatch(); ST.autoFire = true; }
	if (f == 1000 && ST.run != undefined) { ST.run.skillPoints = 3; ST.allyMother.stage = 3; global.build_open = true; }
	if (f == 1100) { var pp = runPlayer(); if (pp != undefined) { pp.x += 900; pp.y -= 700; } }
	if (f == 1160) {   // segundo repaso de los marcadores: mascotas, compañero, etiqueta plegada y ajustes
		screen_save("selftest.png");
		var pq = runPlayer(), T = ["paramecium", "rotifer", "tardigrade"];
		for (var q = 0; q < 3; q++) { var fd = getFaunaDef(T[q]); if (fd != undefined) array_push(ST.battlePets, { profileId: "st" + string(q), type: fd.id, name: fd.name, role: "def", domesticVariant: true, level: 4 + q, maxLevel: 10, color: fd.color, accent: fd.accent, size: 16, mLvl: q, mXp: 12 * q, baseHp: 120, baseAtk: 20,
			x: pq.x + 60 * q, y: pq.y + 80, vx: 0, vy: 0, angle: 0, hp: 120 - 45 * q, maxHp: 120, atk: 20, speed: 120, cargo: 0, maxCargo: 60, fireTimer: 0.5, healTimer: 2.5, anim: createCellAnimState() }); }
		for (var w = 0, _q1 = ST.minions; w < array_length(_q1); w++) if (_q1[w].team == "ally") { recruitMinion(_q1[w], pq, "harvester"); break; }
		global.sq_open = true;
	}
	if (f == 1190) { screen_save("selftest_hud_escuadron.png"); global.sq_open = false; global.hud_cfg_open = true; pq = runPlayer(); pq.role = "scout"; global.build_open = false; global.mob.open = false; }
	if (f == 1220) { screen_save("selftest_hud_ajustes.png"); game_end(); }
}
function juego_dibujar() {
	gpu_set_texfilter(false);
	global.ui_btns = [];
	cv_reset_transform();
	if (global.muestrario != undefined) { muestrario_dibujar(); cv_reset_transform(); return; }
	if (global.portada.on) { portada_draw(view_w(), view_h()); cv_reset_transform(); return; }
	if (ST.mode == "playing" || ST.mode == "gameover") {
		var tR = get_timer();
		if (global.IS_TOUCH && global.tac.k < 1) {   // el mundo con menos píxeles y estirado; la interfaz sigue nítida
			var kk = global.GUI_K * global.tac.k, MC = global.tac.lienzo, mw = ceil(view_w() * kk), mh = ceil(view_h() * kk);
			if (MC != undefined && (MC.w != mw || MC.h != mh)) { if (surface_exists(MC.surf)) surface_free(MC.surf); MC = undefined; }
			if (MC == undefined) { MC = cv_canvas_k(view_w(), view_h(), kk); global.tac.lienzo = MC; }
			cv_target_push(MC, true); renderGameplay(); cv_target_pop();
			gpu_set_blendenable(false); gpu_set_texfilter(true);
			draw_surface_stretched(MC.surf, 0, 0, MC.w / kk, MC.h / kk);
			gpu_set_texfilter(false); gpu_set_blendenable(true);
		} else renderGameplay();
		if (global.estres != undefined) global.estres.dib += get_timer() - tR;
		if (global.perf_m != undefined) global.perf_m[$ "== dibujo"] = (global.perf_m[$ "== dibujo"] ?? 0) + get_timer() - tR;
		hud_draw();
		tut_draw(view_w(), view_h());
		if (ST.mode == "gameover") end_modal_draw();
	} else lobby_draw();
	cv_reset_transform();
	membrana_draw(view_w(), view_h());
	portada_velo(view_w(), view_h());
	if (global.ritmo != undefined && global.perf_m != undefined) ritmo_cuadro();
}
