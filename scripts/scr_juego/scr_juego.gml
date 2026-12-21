/// scr_juego — arranque, bucle y dibujo principal
function juego_iniciar() {
	randomize();
	cv_init();
	gpu_set_texfilter(false);
	datos_cargar();
	estado_crear();
	global.profile = loadProfile();
	pixel_init();
	audio_iniciar();
	fog_init();
	global.tut = { active: false, ev: { shots: 0, dash: 0, skill: 0 } };
	global.hudTick = 0;
	global.selftest = -1;
	for (var i = 1; i <= parameter_count(); i++) if (parameter_string(i) == "-selftest") global.selftest = 720;
}
function runPlayer() {
	var ag = global.state.agents;
	for (var i = 0; i < array_length(ag); i++) if (ag[i].isPlayer) return ag[i];
	return undefined;
}
function juego_paso() {
	global.PIXEL_BUDGET = 0;
	var dt = clamp(delta_time / 1000000, 0, 0.05);
	global.ui_prev = global.ui_btns;
	input_paso();
	if (!(ST.mode == "playing" && ST.runPick != undefined) && ST.mode != "gameover") ST.timeElapsed += dt;
	if (ST.mode == "playing") {
		if (global.IS_TOUCH) ST.camera.zoom = clamp(min(view_w(), view_h()) / 480, 0.8, 1);
		if (ST.runPick == undefined) {
			updateAgents(dt);
			updateMothersAndOrgans(dt);
			updateEnemyAI(dt);
			updateMobsAndMinions(dt);
			updateCollectors(dt);
			updateBattlePetsAndEggs(dt);
			updateEntities(dt);
			updateFogOfWar(dt);
		}
		var p = runPlayer();
		if (p != undefined) updateSquadRecruitContext(p);
	} else updateCellAnim(ST.scopeAnim, dt);
	hud_tick(dt);
	audio_paso();
	if (global.selftest > 0) {
		global.selftest--;
		if (global.selftest == 700) screen_save("selftest_lobby.png");
		if (global.selftest == 690 && ST.mode == "lobby") { ST.custom.role = "engineer"; startMatch(); ST.autoFire = true; }
		if (global.selftest == 200 && ST.run != undefined) { ST.run.skillPoints = 3; statDockOnLevelUp(); ST.allyMother.stage = 2; }
		if (global.selftest == 100) { var pp = runPlayer(); if (pp != undefined) { pp.x += 900; pp.y -= 700; } }
		if (global.selftest == 50) show_debug_message("SELFTEST sd=" + json_stringify({ open: global.sd.open, pinned: global.sd.pinned, pts: ST.run != undefined ? ST.run.skillPoints : -1 }));
		if (global.selftest == 0) { screen_save("selftest.png"); game_end(); }
	}
}
function juego_dibujar() {
	global.ui_btns = [];
	cv_reset_transform();
	if (ST.mode == "playing" || ST.mode == "gameover") {
		renderGameplay();
		hud_draw();
		if (ST.mode == "gameover") end_modal_draw();
	} else lobby_draw();
	cv_reset_transform();
}
