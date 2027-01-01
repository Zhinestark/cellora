/// scr_input — Teclado, ratón y táctil (bindMouseAndKeyboard del original).
/// WASD/flechas mueven, clic izquierdo dispara/coloca, clic derecho o Shift = impulso, Espacio = habilidad,
/// Q = inyector, E = auto-disparo, R = herramienta de rol, F = pasar masa, 1-7 construir, V = pestaña de mejora, Esc cancela.

function input_paso() {
	var M = ST.mouse;
	M.x = device_mouse_x_to_gui(0);
	M.y = device_mouse_y_to_gui(0);
	var K = ST.keys;
	K.up = keyboard_check(ord("W")) || keyboard_check(vk_up);
	K.down = keyboard_check(ord("S")) || keyboard_check(vk_down);
	K.left = keyboard_check(ord("A")) || keyboard_check(vk_left);
	K.right = keyboard_check(ord("D")) || keyboard_check(vk_right);
	if (!window_has_focus()) { M.down = false; }
	var typing = ST.mode == "lobby" && global.lab.editName;
	if (!typing && keyboard_check_pressed(ord("M"))) audio_toggle_mute();
	if (ST.mode == "lobby" && !typing && !lab_modal_open() && !sget(ST, "habitatMode", false) && keyboard_check_pressed(vk_enter)) { lobby_action(["lob", "play"]); return; }
	if (ST.mode == "lobby" && !typing && !lab_modal_open()) { var wasHab = ST.habitatMode; habitat_input(); if (ST.habitatMode != wasHab) return; }
	if (ST.mode == "lobby" && !ST.habitatMode && keyboard_check_pressed(vk_escape) && !typing) { if (global.reveal != undefined) reveal_action("esc"); else if (global.lab.modal != undefined) lab_modal_close(); }

	ping_vigila();
	if (global.IS_TOUCH) { tac_paso(M); return; }
	// clic: primero los botones del HUD
	if (mouse_check_button_pressed(mb_left) && !ping_toca(0, M.x, M.y)) input_clic(M);
	if (global.sen.dedo >= 0) { if (mouse_check_button(mb_left)) ping_mueve(M.x, M.y); else ping_suelta(M.x, M.y); }
	if (mouse_check_button_released(mb_left)) M.down = false;
	if (ST.mode != "playing" || ST.endInfo != undefined) { M.down = false; return; }
	var p2 = runPlayer();
	if (p2 == undefined) return;
	if (mouse_check_button_pressed(mb_right)) triggerDash(p2);

	if ((global.sen.mapa || global.sen.rueda != undefined) && keyboard_check_pressed(vk_escape)) { ping_cerrar(); return; }
	if (keyboard_check_pressed(ord("V"))) { mob_abre(); return; }
	if (global.mob.open && keyboard_check_pressed(vk_escape)) { global.mob.open = false; return; }
	if (mob_teclas()) return;
	if (keyboard_check_pressed(vk_space)) activateRacialSkill(p2);
	else if (keyboard_check_pressed(vk_shift)) triggerDash(p2);
	else if (keyboard_check_pressed(ord("Q"))) fireInfectorDart(p2);
	else if (keyboard_check_pressed(ord("E"))) toggleAutoFire();
	else if (keyboard_check_pressed(ord("R"))) pressRoleToolButton(p2);
	else if (keyboard_check_pressed(ord("F"))) passMassToAlly(p2);
	else if (keyboard_check_pressed(vk_escape)) { ST.placingOrganType = undefined; ST.placingRoleTool = undefined; }
	else {
		var T = ["turret", "heal", "", "colony", "", "", "warehouse"];
		for (var i = 0; i < 7; i++) if (T[i] != "" && keyboard_check_pressed(ord(string(i + 1)))) { selectOrganToPlace(T[i]); break; }
	}
}
/// Un clic en (M.x, M.y): primero los botones y, si no hay ninguno, el mundo
function input_clic(M) {
	var b = ui_hit(M.x, M.y), pre = b != undefined ? string_split(b.act, ":")[0] : "";
	if (ST.mode == "playing") {   // un clic fuera pliega el escuadrón y cierra los ajustes de la interfaz
		if (global.sq_open && pre != "sq") global.sq_open = false;
		if (global.hud_cfg_open && pre != "hcfg" && pre != "hud") global.hud_cfg_open = false;
	}
	if (b != undefined) { if (b.en) { sfx_play("click"); ui_action(b.act); } }
	else if (ST.mode == "lobby" && ST.habitatMode) habitat_click(M.x, M.y);
	else if (ST.mode == "lobby") { lab_name_end(); global.lab.diffOpen = false; global.lab.rolOpen = false; }
	else if (ST.mode == "playing" && ST.endInfo == undefined) {
		var p = runPlayer();
		if (p != undefined) {
			if (ST.placingOrganType != undefined) placeOrganAt(p);
			else if (ST.placingRoleTool != undefined) placeRoleToolAt(p);
			else M.down = true;
		}
	}
}

// ---------- táctil: palanca flotante, botones con varios dedos y deslizar listas (bindJoystick y bindTouchButtons del original) ----------
#macro TAC_DEDOS 5
#macro TAC_R 46
global.tac = { emu: false, falso: undefined, ant: array_create(TAC_DEDOS, false), px: array_create(TAC_DEDOS, 0), py: array_create(TAC_DEDOS, 0),
	joy: -1, ox: 0, oy: 0, dx: 0, dy: 0, t0: 0, mov: 0, fuego: -1, mundo: -1, lib: -1, hab: false, ddx: 0, ddy: 0, ux: 0, uy: 0,
	k: 1, ktope: 1, lienzo: undefined, w: 0, h: 0, ft: 0, fn: 0, mal: 0, bien: 0, bajas: 0 };
/// Medidas de la interfaz como en el navegador: por densidad y no por píxeles, con al menos 480 de lado corto.
/// También vigila los fps: por debajo de 40 baja la resolución del mundo y la recupera si vuelve a ir fluido.
function tac_pantalla() {
	var T = global.tac, W = max(1, window_get_width()), H = max(1, window_get_height());
	if (W != T.w || H != T.h) {
		T.w = W; T.h = H;
		if (T.emu) surface_resize(application_surface, W, H);
		var dpi = T.emu ? 240 : display_get_dpi_x(), den = dpi > 60 ? dpi / 160 : 2, corto = min(W, H), g = clamp(corto / den, 480, 800), K = corto / g;
		if (K != global.GUI_K) {
			var ks = ds_map_keys_to_array(global.cv_fonts);
			for (var i = 0; i < array_length(ks); i++) if (font_exists(global.cv_fonts[? ks[i]])) font_delete(global.cv_fonts[? ks[i]]);
			ds_map_clear(global.cv_fonts); ds_map_clear(global.txt_lineas); global.cv.font = -1;
			global.GUI_K = K;
		}
		display_set_gui_maximise(K, K, 0, 0);   // toda la pantalla, sin franjas negras
		T.ktope = min(1, 2 / den, sqrt(1700000 / (W * H)));
		T.k = T.ktope;
	}
	if (ST.mode != "playing" || ST.runPick != undefined) { T.ft = 0; T.fn = 0; return; }
	T.ft += delta_time / 1000; T.fn++;
	if (T.ft < 3000) return;
	var f = T.fn * 1000 / T.ft; T.ft = 0; T.fn = 0;
	T.mal = f < 40 ? T.mal + 1 : 0; T.bien = f > 52 ? T.bien + 1 : 0;
	if (T.mal >= 2 && T.k > 0.4) { T.mal = 0; T.bajas++; T.k = max(0.4, T.k - 0.15); }
	else if (T.bien >= 3 && T.k < T.ktope && T.bajas < 3) { T.bien = 0; T.k = min(T.ktope, T.k + 0.15); }
}
function tac_soltar() { var T = global.tac; T.joy = -1; T.dx = 0; T.dy = 0; T.hab = false; ST.touch.active = false; ST.touch.dx = 0; ST.touch.dy = 0; }
function tac_palanca(xx, yy) {
	var T = global.tac, dx = (xx - T.ox) / TAC_R, dy = (yy - T.oy) / TAC_R, len = point_distance(0, 0, dx, dy);
	T.mov = max(T.mov, len * TAC_R);
	if (len > 1) { dx /= len; dy /= len; }
	T.dx = dx; T.dy = dy;
	return len;
}
function tac_paso(M) {
	var T = global.tac, juega = ST.mode == "playing" && ST.endInfo == undefined, habi = ST.mode == "lobby" && ST.habitatMode, p = juega ? runPlayer() : undefined, d;
	T.ddx = 0; T.ddy = 0;
	if (!juega) { T.fuego = -1; T.mundo = -1; }
	if (ST.touch.active && !juega) tac_soltar();
	for (d = 0; d < TAC_DEDOS; d++) {
		var F = T.falso, on = F != undefined ? F[d][0] : device_mouse_check_button(d, mb_left), was = T.ant[d];
		if (!on && !was) continue;
		var xx = T.px[d], yy = T.py[d];
		if (on) { xx = F != undefined ? F[d][1] : device_mouse_x_to_gui(d); yy = F != undefined ? F[d][2] : device_mouse_y_to_gui(d); T.px[d] = xx; T.py[d] = yy; }
		T.ant[d] = on;
		if (on && !was) {   // dedo nuevo
			if (!juega || p == undefined) {
				if (T.lib < 0) { T.lib = d; T.ox = xx; T.oy = yy; T.ux = xx; T.uy = yy; T.mov = 0; M.x = xx; M.y = yy; }
				continue;
			}
			if (ping_toca(d, xx, yy)) continue;
			var b = ui_hit(xx, yy);
			if (b != undefined && b.act == "tac:fuego") { T.fuego = d; continue; }
			if (b == undefined && T.joy < 0 && xx < view_w() * 0.46 && yy > view_h() * 0.12) {
				T.joy = d; T.ox = xx; T.oy = yy; T.t0 = current_time; T.mov = 0; T.dx = 0; T.dy = 0;
				ST.touch.active = true; ST.touch.dx = 0; ST.touch.dy = 0;
				continue;
			}
			M.x = xx; M.y = yy;
			var coloca = ST.placingOrganType != undefined || ST.placingRoleTool != undefined;
			input_clic(M);
			if (b == undefined && !coloca) T.mundo = d;
			if (ST.mode != "playing") return;
		} else if (on) {   // dedo que se mueve
			if (d == global.sen.dedo) ping_mueve(xx, yy);
			else if (d == T.joy) {
				var len = tac_palanca(xx, yy);
				ST.touch.dx = T.dx; ST.touch.dy = T.dy;
				if (p != undefined && len > 0.15) { p.angle = arctan2(T.dy, T.dx); p.manualAngle = p.angle; }
			} else if (d == T.mundo) { M.x = xx; M.y = yy; }
			else if (d == T.lib) {
				M.x = xx; M.y = yy;
				var l2 = point_distance(T.ox, T.oy, xx, yy);
				if (l2 > T.mov) T.mov = l2;
				if (habi && ui_hit(T.ox, T.oy) == undefined) { if (T.hab || l2 >= 22) { T.hab = true; tac_palanca(xx, yy); } }
				else if (T.mov >= 10) { T.ddx = xx - T.ux; T.ddy = yy - T.uy; }
				T.ux = xx; T.uy = yy;
			}
		} else {   // dedo que se levanta
			if (d == global.sen.dedo) ping_suelta(xx, yy);
			else if (d == T.joy) {
				var corto = T.mov < 14 && current_time - T.t0 < 350;
				tac_soltar();
				if (corto && p != undefined && (ST.placingOrganType != undefined || ST.placingRoleTool != undefined)) {   // la zona de la palanca también sirve para colocar
					M.x = xx; M.y = yy;
					if (ST.placingOrganType != undefined) placeOrganAt(p); else placeRoleToolAt(p);
				}
			} else if (d == T.fuego) T.fuego = -1;
			else if (d == T.mundo) T.mundo = -1;
			else if (d == T.lib) {
				T.lib = -1; T.hab = false;
				if (T.mov < (habi ? 22 : 10)) input_clic(M);   // tocar sin arrastrar es un clic
				T.mov = 0;
				if (!habi) { M.x = -999; M.y = -999; }
			}
		}
	}
	M.down = juega && (T.fuego >= 0 || T.mundo >= 0);
}
/// Palanca y botón FUEGO, encima de la interfaz y al ritmo de la partida
function tac_draw(vw, vh) {
	if (ST.mode != "playing" || ST.endInfo != undefined) return;
	var T = global.tac, cx = vw - 72, cy = vh - 72, on = T.fuego >= 0;
	ui_btn(cx - 56, cy - 56, 112, 112, "tac:fuego");
	cv_alpha(0.9);
	cv_fill_style("#05030a"); cv_circle(cx, cy + 3, 56); cv_fill_style("#5fd9a6"); cv_circle(cx, cy, 56); cv_fill_style(on ? "#17503d" : "#0c241f"); cv_circle(cx, cy, 52);
	ring_stroke(cx, cy, 20, on ? "#ffffff" : "#7dffc4", 4);   // mira
	fill_r(cx - 2, cy - 34, 4, 20, on ? "#ffffff" : "#7dffc4"); fill_r(cx - 2, cy + 14, 4, 20, on ? "#ffffff" : "#7dffc4"); fill_r(cx - 34, cy - 2, 20, 4, on ? "#ffffff" : "#7dffc4"); fill_r(cx + 14, cy - 2, 20, 4, on ? "#ffffff" : "#7dffc4");
	cv_alpha(1);
	if (T.joy >= 0) tac_draw_palanca();
}
function tac_draw_palanca() {
	var T = global.tac;
	cv_fill_style("rgba(255,255,255,.07)"); cv_circle(T.ox, T.oy, 55);
	cv_stroke_style("rgba(255,255,255,.22)"); cv_line_width(3); cv_begin(); cv_arc(T.ox, T.oy, 53, 0, TAU); cv_stroke();
	cv_fill_style("rgba(125,255,196,.55)"); cv_circle(T.ox + T.dx * 32, T.oy + T.dy * 32, 22);
}
