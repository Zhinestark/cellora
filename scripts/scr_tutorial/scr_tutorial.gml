/// scr_tutorial — tutorial de partida: se aprende jugando, una orden de pocas palabras por paso y avance solo.
/// Modo seguro: sin rival, sin oleadas y sin derrota. Los controles aparecen cuando toca aprenderlos.

global.tut = { active: false, i: 0, ev: { shots: 0, dash: 0, skill: 0 }, base: {}, gates: {}, steps: [], win: -1, last_f: -1, quiet: 0, mobs: [], inv: [], foes: [], saved: undefined };
global.hud_rects = {};   // dónde se dibujó cada control de la interfaz, para señalarlo

/// ¿Se ve ya este control? Fuera del tutorial, siempre.
function tut_ok(gate) { return !global.tut.active || (global.tut.gates[$ gate] ?? false); }
function tut_nearest(L) {
	var p = runPlayer(), b = undefined, bd = infinity;
	if (p == undefined) return undefined;
	for (var i = 0; i < array_length(L); i++) { var d = dist(L[i].x, L[i].y, p.x, p.y); if (d < bd) { bd = d; b = L[i]; } }
	return b;
}
function tut_vivos(ids) { var o = []; for (var i = 0, _q1 = ST.mobs; i < array_length(_q1); i++) if (_q1[i].hp > 0 && arr_includes(ids, _q1[i].id)) array_push(o, _q1[i]); return o; }
function tut_obras(type) { var n = 0; for (var i = 0, _q2 = ST.organs; i < array_length(_q2); i++) if (_q2[i].team == "ally" && _q2[i].type == type) n++; return n; }
function tut_mias(L, p) { var n = 0; for (var i = 0; i < array_length(L); i++) if (L[i].ownerId == p.id) n++; return n; }

function tut_pasos() {
	var K = !global.IS_TOUCH;
	return [
		{ t: "MUÉVETE", hint: K ? "Usa W A S D" : "Arrastra en la mitad izquierda", keys: ["W", "A", "S", "D"],
			start: function(T, p) { T.base.x = p.x; T.base.y = p.y; T.base.mov = 0; },
			prog: function(T, p) { T.base.mov = max(T.base.mov, dist(p.x, p.y, T.base.x, T.base.y)); return T.base.mov / 200; } },
		{ t: "COME", hint: "Sigue la flecha",
			target: function(T, p) { return tut_nearest(ST.biomassOrbs); },
			start: function(T, p) { for (var i = 0; i < 7; i++) { var a = i / 7 * TAU; spawnBiomassOrb(p.x + cos(a) * 220 + 80, p.y + sin(a) * 220 - 60, 12); } },
			prog: function(T, p) { return p.cargo / 24; } },
		{ t: "LLÉVALO A TU MADRE", hint: "Sigue la flecha",
			target: function(T, p) { return ST.allyMother; },
			start: function(T, p) { T.base.dep = ST.stats.bioDeposited; },
			prog: function(T, p) { return ST.stats.bioDeposited > T.base.dep ? 1 : 0; } },
		{ t: "¡DISPARA!", hint: K ? "Haz clic sobre la criatura" : "Toca el botón de disparo", keys: ["CLIC"],
			target: function(T, p) { return tut_nearest(tut_vivos(T.mobs)); },
			start: function(T, p) {
				var O = []; for (var i = 0, _q3 = ST.mobs; i < array_length(_q3); i++) if (dist(_q3[i].x, _q3[i].y, p.x, p.y) > 1400) array_push(O, _q3[i]);
				ST.mobs = O; spawnMob("bacteria", p.x + 380, p.y - 260); spawnMob("bacteria", p.x + 460, p.y - 120);
				var n = array_length(ST.mobs); T.mobs = [ST.mobs[n - 1].id, ST.mobs[n - 2].id]; },
			prog: function(T, p) { return array_length(tut_vivos(T.mobs)) < 2 ? 1 : 0; } },
		{ t: "ACELERA", hint: "Toca el botón que brilla", keys: ["SHIFT"], gate: "dash", hl: "act:dash",
			start: function(T, p) { T.base.dash = T.ev.dash; }, prog: function(T, p) { return T.ev.dash - T.base.dash; } },
		{ t: "TU PODER", hint: "Toca el botón que brilla", keys: ["ESPACIO"], gate: "skill", hl: "act:skill",
			start: function(T, p) { T.base.skill = T.ev.skill; }, prog: function(T, p) { return T.ev.skill > T.base.skill ? 1 : 0; } },
		{ t: "MEJÓRATE", hint: "Toca la mejora que brilla", keys: ["B"], gate: "lvl", hl: "skl",
			start: function(T, p) { if (ST.run.skillPoints <= 0) { ST.run.xp = max(ST.run.xp, ST.run.need - 1); gainXp(p, 1, p.role); } T.base.sp = ST.run.skillPoints; },
			prog: function(T, p) { return ST.run.skillPoints < T.base.sp ? 1 : 0; } },
		// el paso propio de cada rol: cada uno aprende su trabajo
		{ t: "ALMACÉN", only: "engineer", hint: K ? "Pulsa el botón que brilla y haz clic en el suelo, cerca de ti" : "Toca OBRAS, elige ALMACÉN y toca el suelo cerca de ti", keys: ["CLIC"], gate: "build", hl: "build:warehouse",
			target: function(T, p) { return ST.allyMother; },
			start: function(T, p) { global.build_open = true; ST.allyMother.biomass = max(ST.allyMother.biomass, global.MOTHER_STAGES[1].reqBio); T.base.wh = tut_obras("warehouse"); },
			prog: function(T, p) { return tut_obras("warehouse") > T.base.wh ? 1 : 0; } },
		{ t: "TORRE", only: "engineer", hint: "Elige la torre y ponla junto a tu Madre", keys: ["CLIC"], gate: "build", hl: "build:turret",
			target: function(T, p) { return ST.allyMother; },
			start: function(T, p) { global.build_open = true; var w = getEngineerWarehouse(p); if (w != undefined) w.storedBiomass = max(w.storedBiomass, 200); T.base.tw = tut_obras("turret"); },
			prog: function(T, p) { return tut_obras("turret") > T.base.tw ? 1 : 0; } },
		{ t: "BALIZA", only: "scout", hint: K ? "Pulsa R y haz clic en el mapa" : "Toca HABILIDAD y luego el mapa", keys: ["R", "CLIC"], gate: "role", hl: "act:role",
			start: function(T, p) { p.toolCd = 0; T.base.bc = tut_mias(ST.beacons, p); },
			prog: function(T, p) { return tut_mias(ST.beacons, p) > T.base.bc ? 1 : 0; } },
		{ t: "NODO", only: "harvester", hint: K ? "Pulsa R y haz clic en el mapa" : "Toca HABILIDAD y luego el mapa", keys: ["R", "CLIC"], gate: "role", hl: "act:role",
			start: function(T, p) { p.toolCd = 0; p.cargo = min(p.maxCargo, max(p.cargo, global.ROLE_TUNING.harvester.nodeCost + 10)); T.base.nc = tut_mias(ST.collectors, p); },
			prog: function(T, p) { var d = tut_mias(ST.collectors, p) > T.base.nc, c = global.ROLE_TUNING.harvester.nodeCost; if (!d && p.cargo < c) p.cargo = min(p.maxCargo, c + 10); return d ? 1 : 0; } },
		{ t: "GRITO", only: "hunter", hint: K ? "Pulsa R" : "Toca el botón que brilla", keys: ["R"], gate: "role", hl: "act:role",
			start: function(T, p) { p.toolCd = 0; }, prog: function(T, p) { return p.toolCd > 0 ? 1 : 0; } },
		{ t: "¡UN INVASOR!", hint: K ? "Haz clic sobre él" : "Toca el botón de disparo", keys: ["CLIC"],
			target: function(T, p) { return tut_nearest(tut_vivos(T.inv)); },
			start: function(T, p) { var m = spawnMatchInvader(ST.allyMother, "larva", 2, false, { place: { x: p.x + 460, y: p.y - 200 } }); T.inv = [m.id]; },
			prog: function(T, p) { return array_length(tut_vivos(T.inv)) == 0 ? 1 : 0; } },
		{ t: "¡TU MADRE SE VUELVE HOSTIL!", hint: K ? "Dispara a tu antigua Madre y a sus células" : "Toca el botón de disparo cerca de ellas", keys: ["CLIC"],
			target: function(T, p) { var L = []; for (var i = 0, _q4 = ST.agents; i < array_length(_q4); i++) if (_q4[i].team == "enemy" && _q4[i].respawnTimer <= 0) array_push(L, _q4[i]); return tut_nearest(L) ?? ST.enemyMother; },
			start: tut_madre_hostil,
			prog: function(T, p) {
				var O = [], left = 0; for (var i = 0, _q5 = ST.agents; i < array_length(_q5); i++) { var a = _q5[i], g = arr_includes(T.foes, a.id); if (g && a.respawnTimer > 0) continue; if (g) left++; array_push(O, a); }   // no reaparecen
				ST.agents = O;
				var em = ST.enemyMother; if (em.hp <= 0 && left == 0) return 1;
				return min(0.99, (min(1, 1 - em.hp / 600) + (2 - left) / 2) / 2); } }
	];
}
/// Tu Madre pasa al bando rival: la rival ocupa su sitio, la aliada se aparta lejos y salen dos guardias flojos
function tut_madre_hostil(T, p) {
	var own = ST.allyMother, em = ST.enemyMother, fx = em.x, fy = em.y;
	em.x = own.x; em.y = own.y; own.x = fx; own.y = fy;
	em.hp = 600; em.maxHp = 600; ST.bullets = [];
	var c = global.WORLD_SIZE / 2, d = arctan2(c - em.y, c - em.x);
	T.foes = [];
	for (var i = 0; i < 2; i++) {
		var race = i == 1 ? "parasite" : "virus", off = i == 1 ? 0.7 : -0.7;
		var f = createAgent({ id: "tut_foe_" + string(i), name: "Guardia-0" + string(i + 1), team: "enemy", race: race, role: "hunter", custom: { race: race, skin: "classic", trail: "none", colorId: "race" },
			x: em.x + cos(d + off) * (em.radius + 70), y: em.y + sin(d + off) * (em.radius + 70) });
		f.base.maxHp = 70; f.base.bulletDmg = f.bulletDmg * 0.3; f.base.fireRate = f.fireRate * 2.5; f.base.baseSpeed = f.baseSpeed * 0.65;
		f.maxHp = 70; f.hp = 70; f.bulletDmg = f.base.bulletDmg; f.fireRate = f.base.fireRate; f.baseSpeed = f.base.baseSpeed;
		array_push(ST.agents, f); array_push(T.foes, f.id);
	}
	spawnShockwave(em.x, em.y, em.radius + 120, "#ff576d"); addFloatingText(p.x, p.y - 60, "¡TU MADRE TE ATACA!", "#ff576d");
}
function tutorial_start() {
	var T = global.tut;
	if (T.active) return;
	T.saved = { bots: ST.squadBots, inf: PF.inventory.infectors, eggs: array_concat([], PF.inventory.eggs), pity: PF.eggPity };
	ST.squadBots = [];
	T.ev = { shots: 0, dash: 0, skill: 0 }; T.i = 0; T.gates = {}; T.base = {}; T.active = true;
	startMatch();
	var p = runPlayer(), S = tut_pasos(), A = [], M = [], i;
	T.steps = [];
	for (i = 0; i < array_length(S); i++) if (S[i][$ "only"] == undefined || S[i].only == p.role) array_push(T.steps, S[i]);
	for (i = 0; i < array_length(ST.agents); i++) if (ST.agents[i].team != "enemy") array_push(A, ST.agents[i]);
	for (i = 0; i < array_length(ST.mobs); i++) if (dist(ST.mobs[i].x, ST.mobs[i].y, global.ALLY_BASE.x, global.ALLY_BASE.y) > 1500) array_push(M, ST.mobs[i]);
	ST.agents = A; ST.mobs = M;
	tut_mostrar();
}
function tut_mostrar() {
	var T = global.tut, s = T.steps[T.i], p = runPlayer();
	global.sq_open = false;
	T.win = -1; T.last_f = -1; T.quiet = 0; T.t_in = current_time;
	if (s[$ "gate"] != undefined) T.gates[$ s.gate] = true;
	s.start(T, p);
}
function tut_siguiente() {
	var T = global.tut;
	if (T.i >= array_length(T.steps) - 1) { tut_fin(true, true); return; }
	T.i++; tut_mostrar();
}
function tut_fin(toLab, finished = false) {
	var T = global.tut;
	if (!T.active) return;
	T.active = false; global.sq_open = false; global.build_open = false;
	if (T.saved != undefined) {
		ST.squadBots = T.saved.bots; PF.inventory.infectors = T.saved.inf; PF.inventory.eggs = T.saved.eggs; PF.eggPity = T.saved.pity; T.saved = undefined;
		saveProfile();
	}
	ayuda_guardar("tutorial");
	if (toLab && ST.mode == "playing") { ST.timeElapsed = 0; returnToLab(); pushToast(finished ? "¡Tutorial completado! Ya puedes jugar una partida de verdad." : "Tutorial cerrado. Puedes repetirlo cuando quieras."); }
}
function tut_paso(dt) {
	var T = global.tut;
	if (!T.active) return;
	if (ST.mode != "playing") { tut_fin(false); return; }
	var p = runPlayer();
	if (p == undefined) return;
	if (p.hp < p.maxHp * 0.5) p.hp = p.maxHp * 0.5;
	if (p.respawnTimer > 0) p.respawnTimer = 0.01;
	ST.allyMother.hp = ST.allyMother.maxHp;
	if (T.win >= 0) { T.win += dt; if (T.win >= 1.1) tut_siguiente(); return; }
	var f = T.steps[T.i].prog(T, p);
	if (f != T.last_f) { T.last_f = f; T.quiet = 0; } else T.quiet += dt;
	if (f >= 1) { T.win = 0; sfx_play("levelUp"); addFloatingText(p.x, p.y - p.radius - 30, "¡BIEN!", "#4ddb8f"); spawnParticles(p.x, p.y, "#4ddb8f", 14, 160); }
}
function tut_action(k) { if (k == "exit") tut_fin(true); else if (k == "skip") tut_siguiente(); }

/// Tarjeta, flecha hacia el objetivo, teclas sobre el jugador y aro del control que toca
function tut_draw(vw, vh) {
	var T = global.tut, p = runPlayer();
	if (!T.active || p == undefined) return;
	var s = T.steps[T.i], ok = T.win >= 0, z = ST.camera.zoom, lost = !ok && T.quiet > 12, col = "#7dffc4";
	// aro del control resaltado
	var R = (!ok && s[$ "hl"] != undefined) ? global.hud_rects[$ s.hl] : undefined;
	if (R != undefined && current_time - R[4] < 150) { var c = (current_time div 300) mod 3 == 1 ? "#fff6c8" : "#ffd45e";
		cv_stroke_style(c); cv_line_width(3); cv_stroke_rect(R[0] - 4.5, R[1] - 4.5, R[2] + 9, R[3] + 9); }
	// objetivo: anillo si está en pantalla, flecha si no
	var tg = (!ok && s[$ "target"] != undefined) ? s.target(T, p) : undefined;
	if (tg != undefined) {
		var sx = (tg.x - ST.camera.x) * z + vw / 2, sy = (tg.y - ST.camera.y) * z + vh / 2;
		if (sx > 50 && sx < vw - 50 && sy > 50 && sy < vh - 50) { var f = 1 - sqr(1 - frac(current_time / 1000)); cv_alpha(1 - 0.65 * f); ring_stroke(sx, sy, 25 * (0.7 + 0.65 * f), "#ffd45e", 4); cv_alpha(1); }
		else { var a = arctan2(sy - vh / 2, sx - vw / 2), r = min(vw, vh) / 2 - 90;
			cv_save(); cv_translate(vw / 2 + cos(a) * r, vh / 2 + sin(a) * r); cv_rotate(a); cv_begin(); cv_move(15, 0); cv_line(-15, -16); cv_line(-15, 16); cv_close(); cv_fill_style("#ffd45e"); cv_fill(); cv_stroke_style("rgba(255,212,94,.35)"); cv_line_width(5); cv_stroke(); cv_restore(); cv_apply_matrix(); }
	}
	// teclas sobre el jugador
	if (!ok && !global.IS_TOUCH && s[$ "keys"] != undefined) {
		var KS = s.keys, n = array_length(KS), W = -5, ws = [];
		cv_font("ps2p", 9.6); for (var i = 0; i < n; i++) { ws[i] = max(34, cv_measure_text(KS[i]) + 22); W += ws[i] + 5; }
		var kx = round((p.x - ST.camera.x) * z + vw / 2 - W / 2), ky = round((p.y - ST.camera.y) * z + vh / 2 - p.radius * z - 14 - 38);
		for (var k = 0; k < n; k++) { var ph = frac((current_time - k * 220) / 900), dn = ph > 0.12 && ph < 0.45, oy = dn ? 4 : 0;
			fill_r(kx - 2, ky + oy - 2, ws[k] + 4, 42 - oy, "#ffd45e"); fill_r(kx, ky + oy, ws[k], 38 - oy, "#0a0611"); fill_r(kx + 3, ky + oy + 3, ws[k] - 6, 28, dn ? "#ffd45e" : "#321b55");
			ui_text(KS[k], kx + ws[k] / 2, ky + oy + 18, dn ? "#281b04" : "#ffffff", 9.6, "center", "ps2p", "middle"); kx += ws[k] + 5; }
	}
	// tarjeta mínima
	var CW = min(360, floor(vw * 0.36)), X = global.IS_TOUCH ? round(vw / 2 - CW / 2) : vw - 12 - CW, Y = global.IS_TOUCH ? 100 : 150, L = ui_wrap(s.t, "ps2p", 12.8, CW - 26), nl = array_length(L), HL = lost ? ui_wrap(s.hint, "ps2p", 7.4, CW - 46) : [], nh = array_length(HL);
	var H = 22 + nl * 19 + 6 + 20 + (nh > 0 ? nh * 12.5 + 22 : 0);
	fill_r(X, Y + 4, CW, H, "rgba(0,0,0,.5)"); fill_r(X, Y, CW, H, col); fill_r(X + 3, Y + 3, CW - 6, H - 6, "#1a0b2e");
	if (current_time - (T[$ "t_in"] ?? 0) < 200) fill_r(X + 3, Y + 3, CW - 6, H - 6, "rgba(255,255,255,.18)");
	ui_btn(X, Y, CW, H, "tut:none", false);
	var yy = Y + 11;
	for (var j = 0; j < nl; j++) { ui_text(L[j], X + CW / 2, yy + 3, col, 12.8, "center"); yy += 19; }
	yy += 6;
	if (nh > 0) { cv_stroke_style("#532991"); cv_line_width(2); fill_r(X + 13, yy, CW - 26, nh * 12.5 + 14, "#0a1424"); cv_line_dash([5, 4]); cv_stroke_rect(X + 14, yy + 1, CW - 28, nh * 12.5 + 12); cv_line_dash([]);
		for (var h = 0; h < nh; h++) ui_text(HL[h], X + CW / 2, yy + 9 + h * 12.5, "#8cd9f8", 7.4, "center"); yy += nh * 12.5 + 20; }
	var b1 = 90, b2 = 90, tot = lost ? b1 + 8 + b2 : b1, bx = X + CW / 2 - tot / 2;
	tut_btn(bx, yy, b1, "SALTAR TODO", "tut:exit"); if (lost) tut_btn(bx + b1 + 8, yy, b2, "SALTAR PASO", "tut:skip");
}
function tut_btn(X, Y, W, t, act) {
	var hv = ui_btn(X, Y, W, 20, act);
	fill_r(X, Y, W, 20, "#0a0611"); fill_r(X + 2, Y + 2, W - 4, 16, hv ? "#43247d" : "#2a1748"); ui_text(t, X + W / 2, Y + 10, hv ? "#ffffff" : "#b3a1cf", 6.1, "center", "ps2p", "middle");
}

/// Prueba automática (-tutorial): juega el tutorial con cada rol resolviendo los pasos y guarda capturas
function tut_prueba_paso() {
	var f = global.selftest++, T = global.tut, RL = ["engineer", "scout", "harvester", "hunter"];
	if (f == 0) global.tutp = { r: 0, n: 0, last: -1 };
	var P = global.tutp;
	if (!T.active) {
		if (P.r > 0 && P.n == 0) { P.n = 1; return; }
		if (P.r > 0 && P.n++ < 20) return;
		if (P.r > 0) screen_save("selftest_tut_fin.png");
		if (P.r >= 4) { show_debug_message("TUTORIAL FIN"); game_end(); return; }
		show_debug_message("TUTORIAL rol " + RL[P.r]);
		ST.custom.role = RL[P.r]; var DF = ["extinction", "hard", "nightmare", "normal"]; ST.difficulty = DF[P.r]; P.r++; P.n = 0; P.last = -1; tutorial_start(); return;   // en alta salen mascotas contaminadas sin virus dueño
	}
	var p = runPlayer(), s = T.steps[T.i];
	if (T.i != P.last) { P.last = T.i; P.n = 0; show_debug_message("TUTORIAL paso " + string(T.i) + " " + s.t); }
	P.n++;
	if (P.n == 50 && (P.r == 1 || s[$ "only"] != undefined)) screen_save("selftest_tut" + string(P.r) + "_" + string(T.i) + ".png");
	if (P.r == 1 && s.t == "MUÉVETE") { if (P.n == 780) screen_save("selftest_tut_pista.png"); if (P.n < 800) return; }
	if (P.n < 60 || T.win >= 0) return;
	if (P.n > 1500) { show_debug_message("ERROR tutorial atascado en " + s.t + " en " + string(p.x) + "," + string(p.y) + " avisos " + json_stringify(ST.toasts) + " balizas " + string(array_length(ST.beacons))); game_end(); return; }
	var go = function(p, o, d) { var a = arctan2(o.y - p.y, o.x - p.x); if (dist(o.x, o.y, p.x, p.y) > d) { p.x += cos(a) * 6; p.y += sin(a) * 6; } };
	var here = function(p, dx, dy) { ST.mouse.x = (p.x + dx - ST.camera.x) * ST.camera.zoom + view_w() / 2; ST.mouse.y = (p.y + dy - ST.camera.y) * ST.camera.zoom + view_h() / 2; };
	var i, V;
	switch (s.t) {
		case "MUÉVETE": p.x += 5; p.y -= 3; break;
		case "COME": case "LLÉVALO A TU MADRE": var o = s.target(T, p); if (o != undefined) go(p, o, 10); break;
		case "¡DISPARA!": case "¡UN INVASOR!": V = tut_vivos(s.t == "¡DISPARA!" ? T.mobs : T.inv); for (i = 0; i < array_length(V); i++) damageMob(V[i], 40, p); break;
		case "ACELERA": triggerDash(p); break;
		case "TU PODER": activateRacialSkill(p); break;
		case "MEJÓRATE": mob_compra(plan_mejor()); break;
		case "ALMACÉN": case "TORRE": var ty = s.t == "TORRE" ? "turret" : "warehouse";
			if (P.n mod 20 == 0) { if (ST.placingOrganType == undefined) selectOrganToPlace(ty); var an = P.n / 20 * 0.9; here(p, cos(an) * 190, sin(an) * 190); placeOrganAt(p); } break;
		case "BALIZA": case "NODO": if (P.n mod 20 == 0) { if (ST.placingRoleTool == undefined) pressRoleToolButton(p); var ar = P.n / 20 * 2.4; here(p, cos(ar) * 300, sin(ar) * 300); placeRoleToolAt(p); } break;
		case "GRITO": pressRoleToolButton(p); break;
		default: ST.enemyMother.hp = max(0, ST.enemyMother.hp - 20); V = ST.agents; for (i = 0; i < array_length(V); i++) if (V[i].team == "enemy") damageAgent(V[i], 5, p);
	}
}
