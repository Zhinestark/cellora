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
