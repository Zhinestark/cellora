/// scr_senales — Señales tácticas (1.9.184): iconos, envío, respuesta de los compañeros, rueda de señales y mapa grande.
/// Las señales viven en ST.tacticalMarkers, como las órdenes de siempre; la niebla les descuenta la vida.

global.PINGS = {
	attack: { name: "ATACAR", color: "#f3c349", life: 12, tone: [520, 1040], art: ["oo.........oo","owwo.....owwo","owwwo...owwwo",".owwwo.owwwo.","..owwwowwwo..","...owwwwwo...","....owwwo....","...owwwwwo...",".ccowwowwwcc.","..cccw.wccc..","..occ...cco..",".cco.....occ.",".oo.......oo."] },
	danger: { name: "PELIGRO", color: "#ff576d", life: 10, tone: [880, 330], art: ["....ooooo....","....owcco....","....owcco....","....owcco....","....owcco....","....occco....",".....oco.....",".....oco.....","......o......","....ooooo....","....owcco....","....occco....","....ooooo...."] },
	support: { name: "APOYO", color: "#4fc1ee", life: 20, tone: [660, 990], art: ["....ooooo....","....owcco....","....owcco....","....owcco....","ooooowccooooo","owwwwwccccccc","occcccccccccc","ooooocccooooo","....occco....","....occco....","....occco....","....ooooo....","............."] },
	rally: { name: "REUNIRSE", color: "#c9f36b", life: 20, tone: [440, 880], art: ["..oo.........","..owoooo.....","..owwwwwooo..","..owcccccccco","..owcccccco..","..owcccoooo..","..owooo......","..owo........","..owo........","..owo........","..owo........",".ooooo.......","............."] },
	defend: { name: "DEFENDER", color: "#b092f7", life: 20, tone: [330, 495], art: [".ooooooooooo.",".owwwwwccccco",".owcccccccco.",".owcccwcccco.",".owccwwwccco.",".owcccwcccco.",".owccccccco..","..owcccccco..","...owcccco...","....owcco....",".....oco.....","......o......","............."] },
	collect: { name: "BIOMASA", color: "#4ddb8f", life: 20, tone: [700, 940], art: [".............","....ooooo....","..oocccccoo..","..ocwwcccco..",".ocwwccccccco",".ocwcccccccco",".occcccccccco",".occcccccccco","..occcccccco.","..ooccccco...","....ooooo....",".............","............."] }
};
global.PING_IDS = ["attack", "danger", "support", "rally", "defend", "collect"];
#macro PING_ESPERA 900
#macro PING_MAPA 336
/// mas: botones extra a la vista · mapa: mapa grande abierto · dedo: el que está marcando · modo: "btn", "mini" o "mapa"
/// rueda: { x, y, wx, wy } con el punto del mundo elegido · sel: señal bajo el dedo
global.sen = { ult: -PING_ESPERA, mas: false, mapa: false, dedo: -1, modo: "", kind: "", x0: 0, y0: 0, px: 0, py: 0, t0: 0, drag: false, rueda: undefined, sel: "", cv: undefined, pinta: 0, mr: [0, 0, PING_MAPA] };

/// Icono 13x13 de una señal, pintado una vez y guardado como sprite
function ping_sprite(kind) {
	if (!variable_global_exists("PING_SPR")) global.PING_SPR = {};
	var s = global.PING_SPR[$ kind];
	if (s != undefined) return s;
	var cvs = cv_canvas(13, 13), d = global.PINGS[$ kind];
	cv_target_push(cvs, true);
	draw_char_rows(d.art, 0, 0, 1, { o: "#160d24", w: "#ffffff", c: d.color });
	cv_target_pop();
	s = sprite_create_from_surface(cvs.surf, 0, 0, 13, 13, false, false, 0, 0);
	surface_free(cvs.surf);
	global.PING_SPR[$ kind] = s;
	return s;
}
function ping_def(kind) { return global.PINGS[$ kind] ?? global.PINGS.support; }

// ---------- envío ----------
function ping_tono(hz, g) { sfx_raw(global.SFX.note, { gain: g, rate: clamp(hz / 660, 0.5, 1.6), cd: 0, jit: 0, prio: 1, key: "ping" + string(hz) }); }
function sendPing(kind, wx, wy) {
	var S = global.sen, d = global.PINGS[$ kind], W = global.WORLD_SIZE, i;
	if (d == undefined || ST.mode != "playing" || current_time - S.ult < PING_ESPERA) return false;
	S.ult = current_time;
	var L = [];   // una por tipo y cinco como mucho
	for (i = 0; i < array_length(ST.tacticalMarkers); i++) { var m = ST.tacticalMarkers[i]; if (m.team != "ally" || m.kind != kind) array_push(L, m); }
	array_push(L, { id: "tm_" + string(current_time), kind: kind, x: clamp(wx, 0, W), y: clamp(wy, 0, W), life: d.life, maxLife: d.life, team: "ally" });
	if (array_length(L) > 5) array_delete(L, 0, 1);
	ST.tacticalMarkers = L;
	var van = 0;
	for (i = 0; i < array_length(ST.agents); i++) { var a = ST.agents[i];
		if (a.team != "ally" || a.isPlayer) continue;
		a.aiTimer = 0;
		if (a.respawnTimer <= 0 && allyPingGoal(a) != undefined) van++; }
	ping_tono(d.tone[0], 0.5); ping_tono(d.tone[1], 0.35);
	trackProgressEvent("marker", 1);
	pushToast("Señal: " + d.name + (van > 0 && kind != "danger" ? " · " + string(van) + " en camino" : ""));
	return true;
}
function ping_cerca(L, p, tope) {
	var best = undefined, bd = tope;
	for (var i = 0; i < array_length(L); i++) { var o = L[i];
		if (o == undefined || !isPointVisibleToAlly(o.x, o.y)) continue;
		var d = dist(p.x, p.y, o.x, o.y);
		if (d < bd) { bd = d; best = o; } }
	return best;
}
/// Toque corto: la señal elige sola el punto más útil
function smartPingPoint(kind) {
	var p = runPlayer(), L = [], i;
	if (p == undefined) return undefined;
	if (kind == "attack") {
		for (i = 0; i < array_length(ST.agents); i++) if (ST.agents[i].team == "enemy" && ST.agents[i].respawnTimer <= 0) array_push(L, ST.agents[i]);
		var r = ping_cerca(L, p, 900);
		if (r != undefined) return r;
		L = [ST.enemyMother];
		for (i = 0; i < array_length(ST.organs); i++) if (ST.organs[i].team == "enemy") array_push(L, ST.organs[i]);
		return ping_cerca(array_concat(L, ST.mobs), p, 900) ?? p;
	}
	if (kind == "collect") {
		for (i = 0; i < array_length(ST.biomassOrbs); i++) if (ST.biomassOrbs[i].value > 0) array_push(L, ST.biomassOrbs[i]);
		return ping_cerca(L, p, 700) ?? p;
	}
	return p;
}
/// Los compañeros de la IA acuden a la señal más reciente. Devuelve la señal o undefined
function allyPingGoal(a) {
	if (a.team != "ally" || a.isPlayer || getCargoRatio(a) >= 0.8) return undefined;
	var L = ST.tacticalMarkers;
	for (var i = array_length(L) - 1; i >= 0; i--) { var m = L[i];
		if (m.team != "ally" || m.life <= 0 || m.kind == "danger" || (m.kind == "collect" && a.role != "harvester")) continue;
		if (dist(a.x, a.y, m.x, m.y) < 3200) return m; }
	return undefined;
}

// ---------- dibujo ----------
function drawPingPin(mk, xx, yy, s) {
	var r = s * 0.78;
	cv_fill_style("rgba(14,10,28,.9)"); cv_circle(xx, yy, r);
	ring_stroke(xx, yy, r, ping_def(mk.kind).color, max(1.5, s / 11));
	cv_draw_sprite(ping_sprite(mk.kind), 0, round(xx - s / 2), round(yy - s / 2), s, s);
}
/// Estallido de píxeles al colocar la señal (0,6 s); al = transparencia de la señal
function pingBurst(mk, xx, yy, k, al) {
	var t = (mk.maxLife - mk.life) / 0.6;
	if (t >= 1 || t < 0) return;
	var col = ping_def(mk.kind).color;
	cv_alpha(al * (1 - t));
	ring_stroke(xx, yy, (6 + t * 34) * k, col, 3 * k);
	for (var i = 0; i < 8; i++) { var a = i * pi / 4, r = (10 + t * 42) * k, q = max(2, 5 * k * (1 - t)); fill_r(xx + cos(a) * r - q / 2, yy + sin(a) * r - q / 2, q, q, col); }
	cv_alpha(al);
}
/// ¿Cae la señal dentro de la pantalla? Devuelve [x, y, dentro] en unidades de la interfaz
function ping_pantalla(mk, vw, vh) {
	var C = ST.camera, xx = vw / 2 + (mk.x - C.x) * C.zoom, yy = vh / 2 + (mk.y - C.y) * C.zoom, m = 56;
	return [xx, yy, xx >= m && xx <= vw - m && yy >= m && yy <= vh - m];
}
function drawAllyReplies() {
	var L = ST.tacticalMarkers, n = array_length(L);
	if (n == 0) return;
	var mk = L[n - 1], edad = mk.maxLife - mk.life;
	if (mk.team != "ally" || edad > 2.4) return;
	for (var i = 0; i < array_length(ST.agents); i++) { var a = ST.agents[i];
		if (a.team != "ally" || a.isPlayer || a.respawnTimer > 0 || !inViewPad(a.x, a.y, 90) || allyPingGoal(a) != mk) continue;
		var yy = a.y - liftAt(a.x, a.y) - 74 - min(1, edad * 5) * 8;
		fill_r(a.x - 28, yy - 10, 56, 20, ping_def(mk.kind).color); fill_r(a.x - 26, yy - 8, 52, 16, "#0e0a1c");
		ui_text("¡VOY!", a.x, yy + 1, "#ffffff", 12, "center", "silkb", "middle"); }
}
/// Señales dentro de la pantalla, en el mundo. Las de fuera las dibuja ping_bordes
function drawTacticalMarkersWorld() {
	var L = ST.tacticalMarkers, T = ST.timeElapsed, vw = view_w(), vh = view_h();
	if (array_length(L) == 0) return;
	cv_save();
	drawAllyReplies();
	for (var i = 0; i < array_length(L); i++) { var mk = L[i];
		if (mk.life <= 0 || !ping_pantalla(mk, vw, vh)[2]) continue;
		var col = ping_def(mk.kind).color, edad = mk.maxLife - mk.life, al = min(1, mk.life / 2), onda = frac(T * 1.4), my = mk.y - liftAt(mk.x, mk.y);
		cv_alpha(al * (1 - onda)); cv_stroke_style(col); cv_line_width(3);
		cv_begin(); cv_ellipse(mk.x, my, 22 + onda * 40, (22 + onda * 40) * 0.5, 0, 0, TAU); cv_stroke();
		cv_alpha(al);
		var yy = my - 46 - max(0, 1 - edad * 4) * 40 + sin(T * 5) * 3;
		cv_fill_style(col); cv_begin(); cv_move(mk.x, my); cv_line(mk.x - 9, yy + 18); cv_line(mk.x + 9, yy + 18); cv_close(); cv_fill();
		pingBurst(mk, mk.x, my, 1.6, al);
		drawPingPin(mk, mk.x, yy, 28); }
	cv_restore();
}
/// Flecha con la distancia en el borde de la pantalla para las señales que quedan fuera
function ping_bordes(vw, vh) {
	var L = ST.tacticalMarkers, me = runPlayer(), R = global.radar_px, m = 56;
	if (ST.mode != "playing" || ST.endInfo != undefined) return;
	for (var i = 0; i < array_length(L); i++) { var mk = L[i], q = ping_pantalla(mk, vw, vh);
		if (mk.life <= 0 || q[2]) continue;
		var xx = clamp(q[0], m, vw - m), yy = clamp(q[1], m, vh - m), col = ping_def(mk.kind).color;
		if (yy > vh - 270) xx = min(xx, vw - 330);   // no quedar bajo los botones
		yy = max(yy, 96);
		if (yy < 170) xx = min(xx, vw - 90);
		if (R[2] > 0 && xx < R[0] + R[2] + m && yy < R[1] + R[2] + m) yy = R[1] + R[2] + m;   // ni bajo el minimapa
		cv_save(); cv_alpha(min(1, mk.life / 2));
		drawPingPin(mk, xx, yy, 26);
		if (me != undefined) ui_text_sh(string(round(dist(me.x, me.y, mk.x, mk.y) / 50)) + " m", xx, yy + 26, "#ffffff", 11, "center", "silkb");
		cv_translate(xx, yy); cv_rotate(arctan2(q[1] - yy, q[0] - xx));
		cv_fill_style(col); cv_begin(); cv_move(32, 0); cv_line(23, -8); cv_line(23, 8); cv_close(); cv_fill();
		cv_restore(); }
}
/// Señales sobre el minimapa o el mapa grande; sc = escala del mundo
function ping_radar(sc) {
	var L = ST.tacticalMarkers, k = global.IS_TOUCH ? 1.6 : 1, w = frac(ST.timeElapsed * 1.4);
	for (var i = 0; i < array_length(L); i++) { var mk = L[i], xx = mk.x * sc, yy = mk.y * sc, al = min(1, mk.life / 2);
		cv_alpha(1 - w); ring_stroke(xx, yy, (8 + w * 12) * k, ping_def(mk.kind).color, 2);
		cv_alpha(al); drawPingPin(mk, xx, yy, 11 * k); pingBurst(mk, xx, yy, k, al); }
	cv_alpha(1);
}
/// Botón redondo de señal. d = diámetro
function ping_boton(cx, cy, d, act, kind) {
	var h = ui_btn(cx - d / 2, cy - d / 2, d, d, act), S = global.sen, mio = S.dedo >= 0 && S.modo == "btn" && S.kind == kind;
	cv_alpha(kind != "" && current_time - S.ult < PING_ESPERA ? 0.45 : 1);
	ring_stroke(cx, cy + 2, d / 2 - 1, "#05030a", 2);
	cv_fill_style("rgba(14,12,28,.82)"); cv_circle(cx, cy, d / 2 - 1);
	ring_stroke(cx, cy, d / 2 - 1, mio || h ? "#ffe39a" : "#8a6d3b", 2);
	if (kind != "") { var s = round(d * 0.65); cv_draw_sprite(ping_sprite(kind), 0, round(cx - s / 2), round(cy - s / 2), s, s); }
	cv_alpha(1);
}
/// Columna de la derecha: Atacar, Peligro y el resto al desplegar
function ping_barra(vw) {
	var S = global.sen, X = vw - 28;
	ping_boton(X, 28, 40, "ping:attack", "attack");
	ping_boton(X, 74, 40, "ping:danger", "danger");
	ping_boton(X, 115, 30, "ping:mas", "");
	cv_stroke_style("#e8d49a"); cv_line_width(2); cv_begin();
	if (S.mas) { cv_move(X - 4, 111); cv_line(X + 4, 119); cv_move(X + 4, 111); cv_line(X - 4, 119); } else { cv_move(X + 2, 111); cv_line(X - 2, 115); cv_line(X + 2, 119); }
	cv_stroke();
	if (!S.mas) return;
	var K = ["support", "rally", "defend", "collect"], x0 = vw - 54 - 20 - 4 * 46;
	for (var i = 0; i < 4; i++) ping_boton(x0 + i * 46, 120, 40, "ping:" + K[i], K[i]);
	ping_boton(x0 + 4 * 46, 120, 40, "ping:borrar", "");
	ui_text("×", x0 + 4 * 46, 120, "#ff8a98", 18, "center", "cifras", "middle");
}
/// Mapa grande, rueda y punto de mira: encima de la interfaz y al ritmo de la partida
function ping_draw(vw, vh) {
	var S = global.sen;
	if (ST.mode != "playing" || ST.endInfo != undefined) return;
	if (S.mapa) {
		var s = min(PING_MAPA, vh - 24, vw - 24), xx = round(vw / 2 - s / 2), yy = round(vh / 2 - s / 2);
		if (S.cv != undefined && S.cv.w != ceil(s * global.GUI_K)) { if (surface_exists(S.cv.surf)) surface_free(S.cv.surf); S.cv = undefined; }
		if (S.cv == undefined) S.cv = cv_canvas_k(s, s, global.GUI_K);
		if (!surface_exists(S.cv.surf) || current_time - S.pinta > 66) { S.pinta = current_time; cv_target_push(S.cv, true); renderPixelRadar(0, 0, s); cv_target_pop(); }
		S.mr = [xx, yy, s];
		cr_rrect(xx - 6, yy - 6, s + 12, s + 12, 8, "#8a6a2c"); cr_rrect(xx - 4, yy - 4, s + 8, s + 8, 6, "#0a0816");
		cv_draw_canvas(S.cv, xx, yy, s, s);
		ui_btn(xx - 6, yy - 6, s + 12, s + 12, "ping:nada", false); ui_btn(xx, yy, s, s, "mapa");
		if (S.rueda == undefined) ui_text_sh("Toca un punto para avisar al equipo", vw / 2, yy + s - 18, "#ffffff", 11, "center", "silk");
		ui_btn(xx + s - 22, yy - 16, 40, 40, "ping:cerrar");
		cv_fill_style("#8a6a2c"); cv_circle(xx + s - 2, yy + 4, 17); cv_fill_style("#150f26"); cv_circle(xx + s - 2, yy + 4, 15);
		ui_text("×", xx + s - 2, yy + 4, "#f3c34a", 16, "center", "silkb", "middle");
	}
	if (S.rueda != undefined) {
		var R = S.rueda, d = S.sel != "" ? ping_def(S.sel) : undefined;
		cv_fill_style("rgba(8,6,18,.78)"); cv_circle(R.x, R.y, 103); ring_stroke(R.x, R.y, 103, "rgba(243,195,74,.45)", 1);
		ring_stroke(R.x + R.dx, R.y + R.dy, 6, "#ffffff", 2);
		for (var i = 0; i < 6; i++) { var k = global.PING_IDS[i], a = -pi / 2 + i * pi / 3, cx = R.x + cos(a) * 76, cy = R.y + sin(a) * 76, on = S.sel == k, r = on ? 29 : 23;
			cv_fill_style(global.PINGS[$ k].color); cv_circle(cx, cy, r); cv_fill_style(on ? "#2b2148" : "#150f26"); cv_circle(cx, cy, r - 2);
			var z = on ? 33 : 26; cv_draw_sprite(ping_sprite(k), 0, round(cx - z / 2), round(cy - z / 2), z, z); }
		ui_text_sh(d != undefined ? d.name : (S.dedo >= 0 ? "Soltar = cancelar" : "Elige señal"), R.x, R.y + 104, d != undefined ? d.color : "#ffffff", 11, "center", "silkb");
	}
	if (S.dedo >= 0 && S.modo == "btn" && S.drag) ring_stroke(S.px, S.py, 16, ping_def(S.kind).color, 3, [6, 5]);
}

// ---------- quién te ataca desde fuera de la pantalla: su cara en el borde y una flecha hacia él ----------
#macro FLECHA_DURA 2.2
#macro FLECHA_MAX 3
global.flechas = [];   // { u, tipo, peso, at, al, x, y, n }
global.flechas_t = 0;
/// u dispara, embiste o hiere al jugador
function flecha_ataca(u) {
	if (u == undefined) return;
	u = u[$ "due"] ?? u;   // las contaminadas disparan con un molde de salvaje
	var L = global.flechas, t = ST.timeElapsed;
	for (var i = 0; i < array_length(L); i++) if (L[i].u == u) { L[i].at = t; return; }
	var tipo = "mob", peso = 2;
	if (u == ST.enemyMother) { tipo = "mother"; peso = 6; }
	else if (arr_includes(ST.agents, u)) { tipo = "agent"; peso = 5; }
	else if (arr_includes(ST.organs, u)) { tipo = "organ"; peso = 4; }
	else if (arr_includes(ST.minions, u)) { tipo = "minion"; peso = 1; }
	else if (is_array(ST.contaminados) && arr_includes(ST.contaminados, u)) { tipo = "contam"; peso = 3; }
	else if (sget(u, "behavior", "") == "boss") peso = 5;
	array_push(L, { u: u, tipo: tipo, peso: peso, at: t, al: 0, x: undefined, y: 0, n: 1 });
}
/// Distancia desde (x0, y0) en la dirección (c, s) hasta el rectángulo o el círculo; 9999 si no lo toca
function flecha_rect(x0, y0, c, s, x1, y1, x2, y2) {
	var a = -9999, b = 9999, d0, d1;
	if (abs(c) < 0.001) { if (x0 < x1 || x0 > x2) return 9999; } else { d0 = (x1 - x0) / c; d1 = (x2 - x0) / c; a = max(a, min(d0, d1)); b = min(b, max(d0, d1)); }
	if (abs(s) < 0.001) { if (y0 < y1 || y0 > y2) return 9999; } else { d0 = (y1 - y0) / s; d1 = (y2 - y0) / s; a = max(a, min(d0, d1)); b = min(b, max(d0, d1)); }
	return (a > b || b < 0) ? 9999 : max(0, a);
}
function flecha_circ(x0, y0, c, s, cx, cy, r) {
	var dx = cx - x0, dy = cy - y0, m = dx * c + dy * s, q = r * r - (dx * dx + dy * dy - m * m);
	return (q <= 0 || m + sqrt(q) < 0) ? 9999 : max(0, m - sqrt(q));
}
/// Lo que no se puede tapar: [0, x1, y1, x2, y2] o [1, cx, cy, r], ya con el margen m
function flecha_estorbos(vw, vh, m) {
	var k = hud_k(), R = global.radar_px, A = hud_sitios(), B = ["skill", "dash", runPlayer().role == "engineer" ? "obras" : "role", "inf", "auto", "paso", "flip", "build", "fuego"], T = global.tac, np = 0, i;
	var O = [[0, -99, -99, vw + 99, max(hud_techo(), rival_hueco()) + m], [0, -99, -99, hud_izq() * k + m, 90 * k + m], [0, vw - 52 * k - m, -99, vw + 99, 134 * k + m]];
	if (R[2] > 0) array_push(O, [0, -99, -99, R[0] + R[2] + 4 * k + m, R[1] + R[2] + 4 * k + m]);
	for (i = 0; i < array_length(ST.battlePets); i++) if (ST.battlePets[i].hp > 0) np++;
	if (np > 0 && hud_prefs().squad) array_push(O, [0, -99, -99, (34 + np * 46) * k + m, R[1] + R[2] + 84 * k + m]);
	if (ST.squadNearby != undefined) array_push(B, "recluta");
	for (i = 0; i < array_length(B); i++) { var q = A[$ B[i]]; array_push(O, [1, vw - q[0] * k, vh - q[1] * k, q[2] / 2 * k + m]); }
	if (global.build_open) array_push(O, [0, vw - 620 * k - m, vh - (global.IS_TOUCH ? 94 : 282) * k - m, vw + 99, vh + 99]);
	if (global.IS_TOUCH && T.joy >= 0) array_push(O, [1, T.ox, T.oy, 60 + m]);
	return O;
}
/// Sitio de la cara: lo más afuera posible hacia el atacante sin tapar nada; si no cabe, se corre hacia un lado. La flecha siempre apunta bien
function flecha_sitio(x0, y0, an, vw, vh, m, O, tope) {
	var mejor = -9999, out = [x0, y0];
	for (var i = 0; i < 17; i++) {
		var g = ((i + 1) div 2) * ((i mod 2) * 2 - 1) * 7, c = cos(an + degtorad(g)), s = sin(an + degtorad(g));
		var d = min(c > 0.001 ? (vw - m - x0) / c : (c < -0.001 ? (m - x0) / c : 9999), s > 0.001 ? (vh - m - y0) / s : (s < -0.001 ? (m - y0) / s : 9999));
		for (var j = 0; j < array_length(O); j++) { var o = O[j]; d = min(d, o[0] == 0 ? flecha_rect(x0, y0, c, s, o[1], o[2], o[3], o[4]) : flecha_circ(x0, y0, c, s, o[1], o[2], o[3])); }
		var v = min(d, tope) - abs(g) * 1.2;
		if (v > mejor) { mejor = v; out = [x0 + c * d, y0 + s * d]; }
		if (d >= tope) break;
	}
	return out;
}
function flecha_viva(e) {
	var u = e.u, t = ST.timeElapsed;
	return t >= e.at && t - e.at < FLECHA_DURA && u.hp > 0 && !(sget(u, "respawnTimer", 0) > 0) && !sget(u, "dead", false);
}
function flechas_draw(vw, vh) {
	var L = global.flechas, p = runPlayer(), C = ST.camera, t = ST.timeElapsed, dt = clamp((current_time - global.flechas_t) / 1000, 0, 0.1), V = [], i, j, e;
	global.flechas_t = current_time;
	if (array_length(L) == 0) return;
	if (ST.mode != "playing" || ST.endInfo != undefined || p == undefined || p.respawnTimer > 0) { global.flechas = []; return; }
	for (i = array_length(L) - 1; i >= 0; i--) { e = L[i];
		var vive = flecha_viva(e), sale = vive && !inViewPad(e.u.x, e.u.y - liftAt(e.u.x, e.u.y), sget(e.u, "radius", 30) * 0.6);   // al asomar medio cuerpo ya no hace falta
		e.al = clamp(e.al + (sale ? dt : -dt) * 6, 0, 1);
		if (e.al <= 0) { e.x = undefined; if (!vive) array_delete(L, i, 1); }
		else array_push(V, e); }
	if (array_length(V) == 0) return;
	array_sort(V, function(a, b) { return a.peso != b.peso ? b.peso - a.peso : (b.x != undefined) - (a.x != undefined); });   // entre iguales, sigue el que ya se veía
	var k = hud_k(), r = round(max(17, 19 * k)), m = r + 17 * k, O = flecha_estorbos(vw, vh, m), P = [], F = [];
	var x0 = clamp(vw / 2 + (p.x - C.x) * C.zoom, vw * 0.3, vw * 0.7), y0 = clamp(vh / 2 + (p.y - C.y) * C.zoom, vh * 0.38, vh * 0.62), sv = 1 - power(0.0001, dt);
	for (i = 0; i < array_length(V); i++) { e = V[i];
		e.sx = vw / 2 + (e.u.x - C.x) * C.zoom; e.sy = vh / 2 + (e.u.y - liftAt(e.u.x, e.u.y) - C.y) * C.zoom;
		var an = arctan2(e.sy - y0, e.sx - x0), q = flecha_sitio(x0, y0, an, vw, vh, m + 3 * k, O, 130 * k), junto = false, pegado = false;
		for (j = 0; j < array_length(P) && !junto; j++) { var lejos = point_distance(P[j].tx, P[j].ty, q[0], q[1]), cerca = lejos < r * 2.6;
			if (cerca) pegado = true;
			if (lejos < r * 7.5 && abs(angle_difference(radtodeg(an), radtodeg(P[j].an))) < (cerca ? 40 : 30)) { P[j].n++; junto = true; } }   // los del mismo lado van en una sola cara: la del más peligroso
		if (pegado && !junto) q = flecha_sitio(x0, y0, an, vw, vh, m + 3 * k, array_concat(O, F), 130 * k);   // viene de otro lado: no encima de la otra cara
		if (junto || array_length(P) >= FLECHA_MAX) { e.x = undefined; continue; }
		e.n = 1; e.tx = q[0]; e.ty = q[1]; e.an = an; array_push(F, [1, q[0], q[1], r * 2.6]);
		if (e.x == undefined) { e.x = q[0]; e.y = q[1]; } else { e.x += (q[0] - e.x) * sv; e.y += (q[1] - e.y) * sv; }
		array_push(P, e); }
	for (i = array_length(P) - 1; i >= 0; i--) { e = P[i];
		var z = 1 + 0.14 * max(0, 1 - (t - e.at) / 0.25), h = r + 3 * k, w = 9 * k;
		cv_save(); cv_alpha(e.al); cv_translate(e.x, e.y); cv_scale(z, z);
		cv_save(); cv_rotate(arctan2(e.sy - e.y, e.sx - e.x));
		cv_fill_style("#0a0611"); cv_begin(); cv_move(h + 14 * k, 0); cv_line(h - 6 * k, -w - 5 * k); cv_line(h - 6 * k, w + 5 * k); cv_close(); cv_fill();
		cv_fill_style("#ff576d"); cv_begin(); cv_move(h + 10 * k, 0); cv_line(h - 4 * k, -w - 1 * k); cv_line(h - 4 * k, w + 1 * k); cv_close(); cv_fill();
		cv_restore();
		cv_fill_style("#0a0611"); cv_circle(0, 0, r + 2); cv_fill_style("#ff576d"); cv_circle(0, 0, r);
		flecha_cara(i, e, r - max(2, 2 * k));
		if (e.n > 1) { cv_fill_style("#0a0611"); cv_circle(r * 0.72, r * 0.72, 8.5 * k); cv_fill_style("#ffd45e"); cv_circle(r * 0.72, r * 0.72, 7 * k); ui_text(string(e.n), r * 0.72, r * 0.72, "#2a1a02", 7 * k, "center", "ps2p", "middle"); }
		cv_restore(); }
}
/// Cara del atacante recortada en redondo, repintada unas 8 veces por segundo (como hud_carita)
function flecha_cara(i, e, rc) {
	var Q = global.hud_caritas, key = "fl" + string(i), c = Q[$ key], S = ceil(rc) * 2 + 2;
	if (c != undefined && (c.k != global.GUI_K || c.S != S)) { if (surface_exists(c.cv.surf)) surface_free(c.cv.surf); c = undefined; }
	if (c == undefined) { c = { cv: cv_canvas_k(S, S, global.GUI_K), t: -999, k: global.GUI_K, S: S, u: undefined }; Q[$ key] = c; }
	if (!surface_exists(c.cv.surf) || c.u != e.u || current_time - c.t > 120) {
		c.t = current_time; c.u = e.u;
		cv_target_push(c.cv, true);
		cv_fill_style("#a04a4c"); cv_circle(S / 2, S / 2, rc + 1); cv_fill_style("#e0a596"); cv_circle(S / 2, S / 2, rc * 0.8);   // fondo claro: muchas criaturas son oscuras
		if (e.tipo == "organ") {   // la torre, en su etapa; o el ojo defensor
			var et = clamp(ST.enemyMother.stage - 1, 1, 3), ojo = sget(e.u, "guardian", false) && et == 3, W = ojo ? 88 : 72, H = ojo ? 96 : 72, z = rc * 2.1;
			cv_draw_sprite_part(ing_spr(ojo ? "ojo_defensor_r" : "t" + string(et) + "r"), 0, H, W, H, S / 2 - z * W / H / 2, S / 2 - z * 0.55, z * W / H, z);
		} else rival_retrato(S / 2, S / 2 + rc * 0.06, rc * 0.62, e.tipo, e.u);
		cv_reset_transform();
		cv_borra_fuera(S / 2, S / 2, rc, S);
		cv_target_pop();
	}
	cv_draw_canvas(c.cv, -S / 2, -S / 2, S, S);
}

// ---------- entrada (ratón = dedo 0) ----------
function ping_suelta_todo() { var S = global.sen; S.dedo = -1; S.modo = ""; S.drag = false; S.rueda = undefined; S.sel = ""; }
function ping_cerrar() { ping_suelta_todo(); global.sen.mapa = false; }
/// Al terminar la partida no puede quedar nada a medias
function ping_vigila() { var S = global.sen; if ((S.dedo >= 0 || S.mapa || S.rueda != undefined) && (ST.mode != "playing" || ST.endInfo != undefined)) ping_cerrar(); }
function ping_rueda_abre(R) {   // R = [x, y, lado] del mapa tocado
	var S = global.sen, W = global.WORLD_SIZE, vw = view_w(), vh = view_h(), cx = clamp(S.px, 108, max(108, vw - 108)), cy = clamp(S.py, 108, max(108, vh - 122));
	S.rueda = { x: cx, y: cy, dx: S.px - cx, dy: S.py - cy, wx: clamp((S.px - R[0]) / R[2], 0, 1) * W, wy: clamp((S.py - R[1]) / R[2], 0, 1) * W };
	S.sel = "";
}
function ping_rueda_elige(xx, yy) {
	var S = global.sen, dx = xx - S.rueda.x, dy = yy - S.rueda.y, d = point_distance(0, 0, dx, dy);
	S.sel = d < 34 || d > 140 ? "" : global.PING_IDS[(round((arctan2(dy, dx) + pi / 2) / (pi / 3)) + 6) mod 6];
}
function ping_rueda_manda() {
	var S = global.sen, R = S.rueda;
	if (S.sel == "" || R == undefined) return false;
	if (sendPing(S.sel, R.wx, R.wy)) ping_cerrar(); else ping_suelta_todo();
	return true;
}
/// Dedo nuevo: true si lo toma una señal, el minimapa o el mapa grande
function ping_toca(d, xx, yy) {
	var S = global.sen;
	if (ST.mode != "playing" || ST.endInfo != undefined || S.dedo >= 0) return false;
	if (S.rueda != undefined) {   // la rueda se quedó abierta: se puede tocar un icono
		ping_rueda_elige(xx, yy);
		if (ping_rueda_manda()) return true;
		ping_suelta_todo();
	}
	var b = ui_hit(xx, yy), P = b != undefined ? string_split(b.act, ":") : [""], modo = "";
	if (P[0] == "ping" && global.PINGS[$ P[1]] != undefined) { modo = "btn"; S.kind = P[1]; }
	else if (P[0] == "radar") modo = "mini";
	else if (P[0] == "mapa") modo = "mapa";
	if (modo == "") return false;
	S.dedo = d; S.modo = modo; S.drag = false; S.x0 = xx; S.y0 = yy; S.px = xx; S.py = yy; S.t0 = current_time;
	if (modo == "mapa") ping_rueda_abre(S.mr);
	return true;
}
function ping_mueve(xx, yy) {
	var S = global.sen, movido = xx != S.px || yy != S.py;
	S.px = xx; S.py = yy;
	if (S.modo == "btn") { if (point_distance(S.x0, S.y0, xx, yy) > 16) S.drag = true; return; }
	if (S.rueda != undefined) { if (movido) { var ant = S.sel; ping_rueda_elige(xx, yy); if (S.sel != "" && S.sel != ant) ping_tono(ping_def(S.sel).tone[0], 0.2); } }
	else if (S.modo == "mini" && current_time - S.t0 >= 260) { S.px = S.x0; S.py = S.y0; ping_rueda_abre(global.radar_px); S.px = xx; S.py = yy; }
}
function ping_suelta(xx, yy) {
	var S = global.sen, modo = S.modo, k = S.kind, arrastre = S.drag;
	S.dedo = -1;
	if (modo != "btn") {
		if (S.rueda != undefined) ping_rueda_manda();   // sin elegir nada, la rueda espera a que se toque un icono
		else if (modo == "mini") S.mapa = true;
		return;
	}
	ping_suelta_todo();
	var pt = undefined;
	if (!arrastre) pt = smartPingPoint(k);
	else {
		var b = ui_hit(xx, yy), R = S.mapa ? S.mr : global.radar_px;
		if (b != undefined && b.act == "ping:" + k) return;   // soltar sobre el botón cancela
		if (b != undefined && (b.act == "radar" || b.act == "mapa")) { var W = global.WORLD_SIZE; if (b.act == "radar") R = global.radar_px; pt = { x: (xx - R[0]) / R[2] * W, y: (yy - R[1]) / R[2] * W }; }
		else { var C = ST.camera; pt = { x: C.x + (xx - view_w() / 2) / C.zoom, y: C.y + (yy - view_h() / 2) / C.zoom }; }
	}
	if (pt != undefined && sendPing(k, pt.x, pt.y)) S.mas = false;
}
/// Botones que no se arrastran (y la prueba de botones, que no pasa por los dedos)
function ping_action(k) {
	var S = global.sen;
	if (k == "mas") S.mas = !S.mas;
	else if (k == "cerrar") ping_cerrar();
	else if (k == "borrar") { ST.tacticalMarkers = []; S.mas = false; }
	else if (global.PINGS[$ k] != undefined) { var pt = smartPingPoint(k); if (pt != undefined) sendPing(k, pt.x, pt.y); }
}
