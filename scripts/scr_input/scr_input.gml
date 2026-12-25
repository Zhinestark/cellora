/// scr_input — Teclado, ratón y táctil (bindMouseAndKeyboard del original).
/// WASD/flechas mueven, clic izquierdo dispara/coloca, clic derecho o Shift = impulso, Espacio = habilidad,
/// Q = inyector, E = auto-disparo, R = herramienta de rol, F = pasar masa, 1-7 construir, V = MEJORAS, Esc cancela.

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
	if (ST.mode == "lobby" && !ST.habitatMode && keyboard_check_pressed(vk_escape) && !typing) { if (global.reveal != undefined) reveal_action("bg"); else if (global.lab.modal != undefined) lab_modal_close(); }

	// clic: primero los botones del HUD
	if (mouse_check_button_pressed(mb_left)) {
		var b = ui_hit(M.x, M.y);
		if (b != undefined) { if (b.en) { sfx_play("click"); ui_action(b.act); } }
		else if (ST.mode == "lobby" && ST.habitatMode) habitat_click(M.x, M.y);
		else if (ST.mode == "lobby") { lab_name_end(); global.lab.diffOpen = false; }
		else if (ST.mode == "playing" && ST.endInfo == undefined) {
			var p = runPlayer();
			if (p != undefined) {
				if (ST.placingOrganType != undefined) placeOrganAt(p);
				else if (ST.placingRoleTool != undefined) placeRoleToolAt(p);
				else M.down = true;
			}
		}
	}
	if (mouse_check_button_released(mb_left)) M.down = false;
	if (ST.mode != "playing" || ST.endInfo != undefined) { M.down = false; return; }
	var p2 = runPlayer();
	if (p2 == undefined) return;
	if (mouse_check_button_pressed(mb_right)) triggerDash(p2);

	if (keyboard_check_pressed(ord("V"))) { statDockToggle(); return; }
	// MEJORAS: 1-9 compran atributos (el Ingeniero usa el teclado numérico porque 1-7 construyen)
	if (global.sd.open && ST.run != undefined && ST.run.skillPoints > 0) {
		for (var n = 1; n <= 9; n++) {
			var hit = p2.role == "engineer" ? keyboard_check_pressed(vk_numpad0 + n) : keyboard_check_pressed(ord(string(n)));
			if (hit && n <= array_length(global.RUN_STATS)) { statDockBuy(global.RUN_STATS[n - 1].id); return; }
		}
	}
	if (keyboard_check_pressed(vk_space)) activateRacialSkill(p2);
	else if (keyboard_check_pressed(vk_shift)) triggerDash(p2);
	else if (keyboard_check_pressed(ord("Q"))) fireInfectorDart(p2);
	else if (keyboard_check_pressed(ord("E"))) toggleAutoFire();
	else if (keyboard_check_pressed(ord("R"))) pressRoleToolButton(p2);
	else if (keyboard_check_pressed(ord("F"))) passMassToAlly(p2);
	else if (keyboard_check_pressed(vk_escape)) { ST.placingOrganType = undefined; ST.placingRoleTool = undefined; }
	else if (!(global.sd.open && ST.run != undefined && ST.run.skillPoints > 0 && p2.role != "engineer")) {
		var T = ["turret", "heal", "nest", "colony", "heavy", "wall", "warehouse"];
		for (var i = 0; i < 7; i++) if (keyboard_check_pressed(ord(string(i + 1)))) { selectOrganToPlace(T[i]); break; }
	}
}
