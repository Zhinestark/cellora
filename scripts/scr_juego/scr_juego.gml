/// scr_juego — arranque, bucle y dibujo principal
function juego_iniciar() {
	cv_init();
	gpu_set_texfilter(false);
	global.selftest = -1;
	for (var i = 1; i <= parameter_count(); i++) if (parameter_string(i) == "-selftest") global.selftest = 90;
}
function juego_paso() {
	if (global.selftest > 0) {
		global.selftest--;
		if (global.selftest == 0) { screen_save("selftest.png"); game_end(); }
	}
}
function juego_dibujar() {
	cv_reset_transform();
	cv_fill_style("#0b0f14");
	cv_fill_rect(0, 0, display_get_gui_width(), display_get_gui_height());
	cv_fill_style("#4ddb8f");
	cv_circle(200, 200, 40);
	var g = cv_radial(380, 190, 4, 400, 200, 60);
	g.add(0, "#ffffff"); g.add(0.4, "#8be9ff"); g.add(1, "rgba(20,60,120,0.2)");
	cv_fill_style(g);
	cv_circle(400, 200, 60);
	cv_begin();
	for (var i = 0; i < 10; i++) { var a = i / 10 * TAU, r = (i mod 2) ? 20 : 50; cv_line(600 + cos(a) * r, 200 + sin(a) * r); }
	cv_close();
	cv_fill_style("#ffd45e"); cv_fill();
	cv_stroke_style("#080c10"); cv_line_width(3); cv_stroke();
	cv_font("ps2p", 16);
	cv_text_align("center");
	cv_fill_style("#ffffff");
	cv_fill_text("CELLORA ñá", 400, 320);
	draw_sprite_ext(spr_ico_st_speed, 0, 100, 400, 4, 4, 0, c_white, 1);
}
