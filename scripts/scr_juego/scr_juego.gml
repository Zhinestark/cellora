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
	global.selftest = -1;
	for (var i = 1; i <= parameter_count(); i++) if (parameter_string(i) == "-selftest") global.selftest = 120;
}
function runPlayer() {
	var ag = global.state.agents;
	for (var i = 0; i < array_length(ag); i++) if (ag[i].isPlayer) return ag[i];
	return undefined;
}
function juego_paso() {
	global.PIXEL_BUDGET = 0;
	var dt = clamp(delta_time / 1000000, 0, 0.05);
	global.state.timeElapsed += dt;
	updateCellAnim(global.state.scopeAnim, dt);
	audio_paso();
	if (global.selftest > 0) {
		global.selftest--;
		if (global.selftest == 0) { screen_save("selftest.png"); game_end(); }
	}
}
function juego_dibujar() {
	cv_reset_transform();
	cv_fill_style("#0b0f14");
	cv_fill_rect(0, 0, display_get_gui_width(), display_get_gui_height());
	var races = ["amoeba", "virus", "fungus", "parasite", "leukocyte"];
	var t = global.state.timeElapsed;
	for (var i = 0; i < 5; i++) {
		var c = { race: races[i], eyeStyle: ["classic", "angry", "cute", "cyborg", "star"][i], mouthStyle: "smile", hatStyle: ["none", "crown", "leaf", "horns", "halo_ring"][i],
			pattern: ["solid", "spots", "neon", "galaxy", "golden"][i], colorId: "race", morph: { halo: true, spines: i == 2, flagella: i == 1, auraOrbs: i == 3, armor: i == 4 } };
		drawPolishedPixelCell(150 + i * 220, 250, 42, c, t, t, { anim: global.state.scopeAnim });
		drawPolishedPixelCell(150 + i * 220, 480, 24, c, -t, t, { isEnemy: true });
	}
}
