/// scr_crianza_ui — Ficha de cada mascota (resumen, habilidades y adaptación), Almacén y Corral de Apareamiento con sus cunas.
#macro NIDO_MAX 3
#macro NIDO_PASO 50     // hueco que deja alrededor para que tu célula pase
#macro NIDO_R 225      // radio del corral de apareamiento
global.HAB_SK = { voraz: ["VORAZ", "+15% ataque"], coraza: ["CORAZA", "+20% vida"], agil: ["ÁGIL", "+15% velocidad"] };

// =====================================================================================
// Reglas
// =====================================================================================
function hab_near(p, kind) { var D = PF.habitat.decors; for (var i = 0; i < array_length(D); i++) if (D[i].type == kind && point_distance(D[i].x, D[i].y, p.x, p.y) < 160) return true; return false; }
function hab_live(k) { return arr_find_by(ST.habitatFauna, "id", k); }
function hab_adult(p) { return !p.untamed && petStage(p.level, p.maxLevel).id == "adult"; }
function hab_learn(p, k, chance) {
	if (!is_array(p[$ "skills"])) p.skills = [];
	if (!adapt_aprende(p.type, k) || array_length(p.skills) >= 2 || arr_includes(p.skills, k) || random(1) > chance * (hab_near(p, "anemone") ? 2 : 1)) return;
	array_push(p.skills, k); pushToast(p.name + " desarrolló " + global.HAB_SK[$ k][0] + ": " + global.HAB_SK[$ k][1] + " en batalla."); syncHabitatFaunaToProfile();
}
/// Una ración de su comida favorita: +40 XP (no cuenta como caza)
function hab_give(p) {
	if (p == undefined || p.untamed || !despensa_paga(comida_de(p), comida_racion(p))) return;
	hab_grant_xp(p, 40); hab_learn(p, "coraza", .15); syncHabitatFaunaToProfile(); sfx_play("pickup");
	hab_heart(p.x, p.y - 24, "♥ ÑAM", "#ff8fa9", 1.4);
}
function hab_adapt(p, k) {
	static last = 0;
	if (p == undefined || current_time - last < 350) return;   // un doble toque no gasta dos veces
	var why = adapt_bloqueo(p, k), P = adapt_partes(), i = 0;
	if (why != "") { pushToast(why); sfx_play("lose"); return; }
	if (!despensa_paga(k, adapt_coste(comida_racion(p)))) return;
	last = current_time;
	while (P[i][0] != k) i++;
	p.adapt = adapt_limpia(p.adapt); p.adapt[$ k]++;
	hab_pet_stats(p, getFaunaDef(p.type)); syncHabitatFaunaToProfile(); sfx_play("win");
	hab_heart(p.x, p.y - 26, string_upper(P[i][2]), "#7dffc4", 1.4);
	pushToast(p.name + (k == "memb" ? " adaptó su membrana: +3% de vida." : (k == "enzi" ? " adaptó sus lisosomas: +3% de ataque." : " adaptó sus flagelos: +3% de velocidad.")));
}
/// Efectos de las decoraciones cercanas: algas (ánimo), roca (cura) y cristal (cultivos)
function decor_efectos(dt) {
	static acc = 0; acc += dt; if (acc < .5) return;
	var t = acc, F = ST.habitatFauna, K = PF.habitat.crops, D = PF.habitat.decors, i, j; acc = 0;
	for (i = 0; i < array_length(F); i++) { if (hab_near(F[i], "algae")) F[i].happiness = min(100, F[i].happiness + t); if (hab_near(F[i], "stone")) F[i].hp = min(F[i].maxHp, F[i].hp + 3 * t); }
	for (j = 0; j < array_length(D); j++) if (D[j].type == "crystal") {
		for (i = 0; i < array_length(K); i++) if (K[i].growth < 100 && K[i][$ "_cr"] != ST.timeElapsed && point_distance(D[j].x, D[j].y, K[i].x, K[i].y) < 160) {
			K[i]._cr = ST.timeElapsed; var df = habDef(global.HABITAT_CROPS_CATALOG, K[i].type); if (df != undefined) K[i].growth = min(100, K[i].growth + 25 / df.growSec * t); } }
}
/// La mascota con el menú o la ficha abiertos se queda quieta
function hab_quieta() {
	var C = global.hab.ctx; if (C != undefined && C.kind == "pet") return C.o;
	if (ST.habitatTrayOpen && ST.habitatCat == "fauna") return arr_find_by(ST.habitatFauna, "id", ST.petSel);
	return undefined;
}

// ---------- Almacén ----------
function almacen_guarda(p, avisa = true) {
	if (nido_ocupada(p.id)) { pushToast("Está apareándose. Espera un momento."); return; }
	p.deployed = false; syncHabitatFaunaToProfile();
	var raw = arr_find_by(PF.habitat.fauna, "id", p.id); if (raw == undefined) return;
	array_push(PF.habitat.almacen, raw);
	array_delete(ST.habitatFauna, array_get_index(ST.habitatFauna, p), 1);
	if (ST.petSel == p.id) ST.petSel = undefined;
	hab_ctx_close(); syncHabitatFaunaToProfile();
	if (avisa) pushToast(p.name + " quedó guardado en el Almacén.");
}
function almacen_saca(raw) {
	if (hab_count() >= HABITAT_MAX) { pushToast("Hábitat lleno: guarda otra primero."); return; }
	var df = getFaunaDef(raw.type); if (df == undefined) { pushToast("No se reconoce esta especie. Sigue guardada."); return; }
	var f = hab_entity(normalizeFaunaEntry(raw), df, 85); f.x = ST.habitatPlayer.x + random(120) - 60; f.y = ST.habitatPlayer.y + random(120) - 60;
	array_delete(PF.habitat.almacen, array_get_index(PF.habitat.almacen, raw), 1);
	array_push(ST.habitatFauna, f); syncHabitatFaunaToProfile(); pushToast(f.name + " volvió al hábitat.");
}

// ---------- Corral de Apareamiento ----------
function nido_nivel() { return clamp(PF.habitat[$ "nidoLv"] ?? 1, 1, NIDO_MAX); }
function nido_puntos() { static S = [[[0, 12]], [[0, -69], [0, 84]], [[0, -114], [0, -3], [0, 105]]]; return S[nido_nivel() - 1]; }
function nido_normalizar(h) {
	var n = h[$ "nido"];
	if (!is_struct(n) || !is_numeric(n[$ "x"]) || !is_numeric(n[$ "y"])) { if (n != undefined) variable_struct_remove(h, "nido"); return; }
	n.radius = NIDO_R;
	if (!is_array(n[$ "slots"])) n.slots = [];
	var lv = clamp(h[$ "nidoLv"] ?? 1, 1, NIDO_MAX), i;
	for (i = 0; i < lv; i++) if (i >= array_length(n.slots) || !is_struct(n.slots[i]) || (!is_struct(n.slots[i][$ "pair"]) && !is_struct(n.slots[i][$ "egg"]))) n.slots[i] = 0;
}
/// El corral de antes era la mitad de ancho. Al abrir el hábitat, uno ya colocado se queda donde está si cabe; si pisa otro corral, el borde de la
/// placa o algo plantado, pasa al sitio libre más cercano
function nido_acomoda() {
	var h = PF.habitat, n = h[$ "nido"]; if (n == undefined) return;
	syncHabitatSize();
	var L = global.HABITAT_RADIUS - NIDO_R - NIDO_PASO, E = h.enclosures, nuevo = n[$ "amplio"] != true, O = nuevo ? array_concat(h.trees, h.crops, h.decors, h.walls) : [], i, j;
	n.amplio = true;
	var coste = function(xx, yy, tope, n, E, O) {
		var c = point_distance(xx, yy, n.x, n.y), i;
		for (i = 0; i < array_length(E) && c < tope; i++) if (point_distance(xx, yy, E[i].x, E[i].y) < E[i].radius + NIDO_R + NIDO_PASO) c += 1000000;
		for (i = 0; i < array_length(O) && c < tope; i++) if (point_distance(xx, yy, O[i].x, O[i].y) < NIDO_R + 20) c += 10000;
		return c;
	};
	var bx = clamp(n.x, -L, L), by = clamp(n.y, -L, L), mejor = coste(bx, by, infinity, n, E, O), m = ceil(L / 60);
	if (mejor >= 10000) for (i = -m; i <= m; i++) for (j = -m; j <= m; j++) {
		var xx = clamp(i * 60, -L, L), yy = clamp(j * 60, -L, L), c = coste(xx, yy, mejor, n, E, O);
		if (c < mejor) { mejor = c; bx = xx; by = yy; } }
	if (bx == n.x && by == n.y) { if (nuevo) hab_save_soon(); return; }
	n.x = round(bx); n.y = round(by); hab_save_soon(); hab_changed();
	pushToast("El Corral de Apareamiento creció y se movió a un sitio donde cabe.");
}
/// Tamaño de una mascota mientras se aparea: el suyo, salvo que no quepa en su cuna. Devuelve [radio, separación del centro]
function nido_medida(p) {
	static LARGO = [200, 165, 130], ANCHO = [440, 350, 310];   // por nivel: lo más que mide una mascota y lo que ocupa la pareja
	var lv = nido_nivel() - 1, r = min(petVisualSize(getFaunaDef(p.type), p.kin, p.level, p.maxLevel, p.domesticVariant), LARGO[lv] / 3.12);
	return [r, clamp(ANCHO[lv] / 2 - r * 1.56, r * 1.25, r * 1.56 + 20)];
}
function nido_punto(i) { var n = PF.habitat.nido, S = nido_puntos(); return [n.x + S[i][0], n.y + S[i][1]]; }
function nido_ocupada(k) {
	var n = PF.habitat[$ "nido"]; if (n == undefined) return false;
	for (var i = 0; i < array_length(n.slots); i++) { var s = n.slots[i]; if (is_struct(s) && s[$ "pair"] != undefined && (s.pair.a == k || s.pair.b == k)) return true; }
	return false;
}
function nido_libre() { var S = PF.habitat.nido.slots; for (var i = 0; i < array_length(S); i++) if (!is_struct(S[i])) return i; return -1; }
function nido_mejora() {
	var c = nido_nivel() == 1 ? 600 : 1500; if (nido_nivel() >= NIDO_MAX) return;
	if (PF.dna < c) { pushToast("Necesitas " + string(c) + " ADN para mejorar el corral."); sfx_play("lose"); return; }
	ecoSpend("dna", c, "habitat-nest"); PF.habitat.nidoLv = nido_nivel() + 1; nido_normalizar(PF.habitat); saveProfile(); sfx_play("win");
}
function nido_coste(p) { return comida_racion(p) + (hab_near(p, "vent") ? 1 : 2); }
function nido_aparea(a, b) {
	var i = nido_libre(), k = comida_de(a), d = despensa(), j; if (i < 0) return;
	if (!despensa_paga(k, nido_coste(a))) return;
	var gene = (d[$ "gen"] ?? 0) > 0, odds = gene ? .8 : .5; if (gene) d.gen--;
	var inn = raza_hereda(a.type, a[$ "innate"], b[$ "innate"], gene), wild = global.RACIAL_POOL[$ a.type] != undefined && !a.domesticVariant && !b.domesticVariant;
	if (wild) { var esp = (d[$ "linaje"] ?? 0) > 0; if (esp) d.linaje--; wild = random(1) >= raza_degrada(getFaunaDef(a.type), esp); }
	var sk = [], L = array_concat(a.skills ?? [], b.skills ?? []);
	for (j = 0; j < array_length(L) && array_length(sk) < 2; j++) if (!arr_includes(sk, L[j]) && adapt_aprende(a.type, L[j]) && random(1) < odds) array_push(sk, L[j]);
	PF.habitat.nido.slots[i] = { pair: { a: a.id, b: b.id, type: a.type, skills: sk, innate: inn, wild: wild, fin: epoch_ms() + 8000 } };
	sfx_play("pickup"); syncHabitatFaunaToProfile();
}
function nido_recoge(i) {
	var S = PF.habitat.nido.slots, e = S[i].egg, df = getFaunaDef(e.species);
	array_push(PF.inventory.eggs, { id: e.id, species: e.species, name: "Cría de " + df.name, isWild: e.wild, domesticVariant: !e.wild && global.RACIAL_POOL[$ e.species] != undefined, bred: true, innate: e.innate });
	PF.habitat.nidadas[$ e.id] = e.skills; S[i] = 0; saveProfile(); sfx_play("pickup"); pushToast("Huevo recogido. Ábrelo en la pestaña HUEVOS.");
}
/// Nadie ajeno entra en un corral. mascota = true: sale andando, sin saltos, y si el corral está junto al borde lo rodea sin salirse de la placa
function corral_fuera(o, mascota = false, dt = 0) {
	var E = PF.habitat.enclosures, n = PF.habitat[$ "nido"], m = array_length(E);
	for (var i = 0; i <= m; i++) { var e = i < m ? E[i] : n; if (e == undefined) continue;
		var d = point_distance(e.x, e.y, o.x, o.y), r = e.radius + o.size; if (d >= r) continue;
		var a = d > .1 ? arctan2(o.y - e.y, o.x - e.x) : random(TAU);
		var xx = e.x + cos(a) * r, yy = e.y + sin(a) * r, paso = 1;
		if (mascota) {
			var L = global.HABITAT_RADIUS - o.size - 16, k = 1;
			while (habDist(xx, yy) > L + .5 && k <= 48) { var b = a + ((k & 1) ? 1 : -1) * ceil(k / 2) * TAU / 48; xx = e.x + cos(b) * r; yy = e.y + sin(b) * r; k++; }
			paso = min(1, 520 * dt / max(.01, point_distance(o.x, o.y, xx, yy)));
		}
		o.x += (xx - o.x) * paso; o.y += (yy - o.y) * paso; o.vx = 0; o.vy = 0; }
}
/// Tu célula rodea los corrales: la huella es la del dibujo entero
function corral_choca(P) {
	var E = PF.habitat.enclosures, n = PF.habitat[$ "nido"], dy = P.radius * FEET_DY;
	for (var i = 0; i < array_length(E); i++) solid_out(P, P.radius, { x: E[i].x, y: E[i].y + dy, rx: E[i].radius, ry: E[i].radius }, false);
	if (n != undefined) solid_out(P, P.radius, { x: n.x, y: n.y + 6 + dy, rx: 206, ry: 200 }, false);
	hab_limit(P, P.radius + 12);
}
/// ¿Cabe tu célula en (xx, yy)? mirada = true: además, que nada la tape y que no haya una mascota encima
function hab_cabe(xx, yy, mirada) {
	var P = ST.habitatPlayer, h = PF.habitat, n = h[$ "nido"], r = P.radius, yp = yy + r * FEET_DY, E = h.enclosures, T = h.trees, F = ST.habitatFauna, i;
	if (habDist(xx, yy) > global.HABITAT_RADIUS - r - 12) return false;
	if (n != undefined && point_distance(0, 0, (xx - n.x) / (206 + r), (yy - n.y - 6) / (200 + r)) < 1) return false;
	for (i = 0; i < array_length(E); i++) if (point_distance(xx, yy, E[i].x, E[i].y) < E[i].radius + r * FEET_R) return false;
	for (i = 0; i < array_length(T); i++) if (T[i].growth >= 33.3) {
		var k = hab_tree_px(T[i]) / 3, dx = xx - T[i].x, ft = hab_tree_pie(T[i]);
		if (point_distance(0, 0, (xx - ft.x) / (ft.rx + r * FEET_R), (yp - ft.y) / (ft.ry + r * FEET_R * .6)) < 1) return false;
		if (mirada && abs(dx) < 110 * k && yy < T[i].y && yy > T[i].y - 260 * k) return false; }
	if (mirada && hab_behind_adult({ x: xx, y: yy })) return false;
	if (mirada) for (i = 0; i < array_length(F); i++) if (point_distance(xx, yy, F[i].x, F[i].y) < F[i].size * 1.3 + r) return false;
	return true;
}
/// ¿Se puede salir andando de (xx, yy)? Recorre los alrededores a pasos de 40: un rincón cerrado se acaba enseguida
function hab_sale(xx, yy) {
	var Q = [[0, 0]], V = {}, q = 0; V[$ "0_0"] = true;
	while (q < array_length(Q) && q < 160) {
		var c = Q[q++];
		for (var i = 0; i < 4; i++) {
			var a = c[0] + (i == 0) - (i == 1), b = c[1] + (i == 2) - (i == 3), k = string(a) + "_" + string(b);
			if (V[$ k] != undefined) continue;
			V[$ k] = true;
			if (hab_cabe(xx + a * 40, yy + b * 40, false)) array_push(Q, [a, b]);
		}
	}
	return q >= 160;
}
/// Al entrar al hábitat: si tu célula quedaría dentro de algo, tapada o encerrada, pasa al sitio libre más cercano
function hab_jugador_libre() {
	var P = ST.habitatPlayer, x0 = P.x, y0 = P.y;
	for (var v = 1; v >= 0; v--) for (var R = 0; R <= global.HABITAT_RADIUS * 2; R += 50) {
		var m = R == 0 ? 1 : 16;
		for (var i = 0; i < m; i++) {
			var a = pi / 2 + ((i & 1) ? 1 : -1) * ceil(i / 2) * TAU / 16, xx = x0 + cos(a) * R, yy = y0 + sin(a) * R;
			if (!hab_cabe(xx, yy, v == 1) || !hab_sale(xx, yy)) continue;
			if (R > 0) { P.x = xx; P.y = yy; P.vx = 0; P.vy = 0; ST.habitatCam.x = xx; ST.habitatCam.y = yy; }
			return;
		}
	}
}
function corral_apretado(xx, yy, R = global.HABITAT_ENCLOSURE_DEF.radius) {
	var E = PF.habitat.enclosures, n = PF.habitat[$ "nido"];
	for (var i = 0; i < array_length(E); i++) if (point_distance(xx, yy, E[i].x, E[i].y) < E[i].radius + R + (R == NIDO_R ? NIDO_PASO : 8)) return true;
	return n != undefined && point_distance(xx, yy, n.x, n.y) < n.radius + R + NIDO_PASO;
}
function nido_paso(dt) {
	static beat = 0;
	var F = ST.habitatFauna, i, j, n = PF.habitat[$ "nido"], s, p, at, at2, kk;
	for (i = 0; i < array_length(F); i++) { p = F[i]; if (p.untamed || nido_ocupada(p.id)) continue;
		if (p[$ "_nido"] == true) {   // acabó de aparearse: recupera su tamaño
			var full = petVisualSize(getFaunaDef(p.type), p.kin, p.level, p.maxLevel, p.domesticVariant);
			p.size += (full - p.size) * min(1, dt * 5); if (abs(full - p.size) < .5) { p.size = full; p._nido = false; } }
		corral_fuera(p, true, dt); hab_limit(p, p.size + 16); }
	for (i = 0; i < array_length(ST.habitatParasites); i++) corral_fuera(ST.habitatParasites[i]);
	if (n == undefined) return;
	beat -= dt; var late = beat <= 0; if (late) beat = .6;
	for (i = 0; i < array_length(n.slots); i++) { s = n.slots[i]; if (!is_struct(s) || s[$ "pair"] == undefined || i >= array_length(nido_puntos())) continue;
		at = nido_punto(i);
		for (j = 0; j < 2; j++) { p = hab_live(j == 0 ? s.pair.a : s.pair.b); if (p == undefined) continue; at2 = nido_medida(p); p._nido = true; kk = min(1, dt * 6);
			p.size += (at2[0] - p.size) * kk; p.x += (at[0] + (j ? at2[1] : -at2[1]) - p.x) * kk; p.y += (at[1] - p.y) * kk; p.vx = 0; p.vy = 0; p.angle = j ? pi : 0; }
		if (late) hab_heart(at[0], at[1] - 26, "♥", "#ff8fa9", 1);
		if (epoch_ms() >= s.pair.fin) { n.slots[i] = { egg: { id: "egg_h" + string(epoch_ms()) + "_" + string(i), species: s.pair.type, skills: s.pair.skills, innate: s.pair.innate, wild: s.pair.wild } };
			saveProfile(); sfx_play("win"); pushToast("¡Hay un huevo en el Corral de Apareamiento! Tócalo para recogerlo."); } }
}
/// Clic sobre corrales: cría salvaje encerrada, colocar o abrir el de apareamiento. true = ya está atendido
function nido_click(wx, wy, tool) {
	var h = PF.habitat, n = h[$ "nido"], i, R = NIDO_R;
	if (tool == "interact" && array_length(ST.habitatParasites) > 0) return false;   // con invasores se dispara
	if (tool == "interact") { var pen = hab_enclosure_at(wx, wy);
		for (i = 0; i < array_length(ST.habitatFauna); i++) { var f = ST.habitatFauna[i]; if (!f.untamed) continue;
			if (dist(wx, wy, f.x, f.y) < f.size + 18 || (pen != undefined && f[$ "penId"] == pen.id)) { ST.tameOff = ""; ST.tameSel = f.id; hab_ctx_close(); sfx_play("tab"); return true; } } }
	if (tool == "place_nest") {
		if (corral_apretado(wx, wy, R)) { pushToast("Los corrales no pueden encimarse. Elige otro sitio."); return true; }
		if (habDist(wx, wy) > global.HABITAT_RADIUS - R - NIDO_PASO) { pushToast("Coloca el corral completamente dentro de la Placa de Petri."); return true; }
		h.nido = { x: round(wx), y: round(wy), radius: R, amplio: true, slots: [] }; nido_normalizar(h); ST.habitatTool = "interact"; saveProfile(); hab_changed(); sfx_play("deposit"); return true;
	}
	if (n == undefined || dist(wx, wy, n.x, n.y) >= n.radius) return false;
	if (tool == "erase") {
		for (i = 0; i < array_length(n.slots); i++) if (is_struct(n.slots[i])) { pushToast("No puedes guardar el corral con parejas o huevos dentro."); return true; }
		variable_struct_remove(h, "nido"); saveProfile(); hab_changed(); sfx_play("bounce"); return true;
	}
	if (tool != "interact") return false;
	for (i = 0; i < array_length(nido_puntos()); i++) { var at = nido_punto(i); if (is_struct(n.slots[i]) && n.slots[i][$ "egg"] != undefined && dist(wx, wy, at[0], at[1]) < 46) { nido_recoge(i); return true; } }
	hab_ctx_close(); hab_win("breed"); return true;
}
function nido_sq(xx, yy, s, col) { fill_r(round(xx / 3) * 3, round(yy / 3) * 3, s, s, col); }
function nido_dibujar(n) {
	var lv = nido_nivel(), tm = ST.timeElapsed, i, k, S = nido_puntos();
	if (lv >= 3) for (i = 0; i < 64; i++) { var a = i / 64 * TAU;   // cilios que ondean
		for (k = 0; k < 4; k++) { var b = a + sin(tm * 3 + i * .8) * .02 * k, r = 224 + k * 5; nido_sq(n.x + cos(b) * r, n.y + sin(b) * r * .92, 4, k == 3 ? "#ffd45e" : "#bd6fd6"); } }
	cv_draw_sprite(spr_hab_corral_amor, lv - 1, n.x - 252, n.y - 252, 504, 504);
	for (i = 0; i < array_length(S); i++) { var s = n.slots[i]; if (!is_struct(s)) continue;
		var ax = n.x + S[i][0], ay = n.y + S[i][1], egg = s[$ "egg"];
		for (k = 1; k < 9; k++) { var t = k / 9, lit = egg == undefined && ((floor(tm * 10) - k) mod 9) == 0;   // huso mitótico: del núcleo a la vesícula
			nido_sq(n.x + sin(t * pi) * ((i & 1) ? -30 - i * 14 : 30 + i * 14), n.y - 170 + (ay - n.y + 170) * t, lit ? 6 : 3, lit ? "#ffffff" : "#8fe9c6"); }
		if (egg == undefined) continue;
		var ey = ay - 8 + round(sin(tm * 3 + i) * 2), df = getFaunaDef(egg.species);
		huevo_dibujar(egg.species, !egg.wild, ax, ey, 48, df.color, df.accent);
		nido_sq(ax + 21, ey - 24 + sin(tm * 6) * 3, 3, "#fff6c4"); nido_sq(ax - 27, ey - 9, 3, "#fff6c4"); }
	ui_text_sh("APAREAMIENTO NV." + string(lv), n.x, n.y - 246, "#f4c9fb", 8, "center");
}

// =====================================================================================
// Ventanas
// =====================================================================================
function hab_win(kind) { global.hab.win = { kind: kind, tab: "home", pick: undefined, sel: [] }; global.hab.ctx = undefined; sfx_play("menuOpen");
	if (kind == "breed") { var p = hab_sel_pet(); if (p != undefined && ST.habitatTrayOpen && ST.habitatCat == "fauna" && hab_adult(p) && !nido_ocupada(p.id)) global.hab.win.sel = [p.id]; } }
function hab_win_tile(p, xx, yy, on, act, off = false) {
	var hov = ui_btn(xx, yy, 84, 88, act, !off);
	cv_alpha(off ? .4 : 1);
	cr_rrect(xx, yy, 84, 88, 9, on ? "#ffd45e" : (hov && !off ? "#6b3fb0" : "#12081f")); cr_rrect(xx + 3, yy + 3, 78, 82, 7, on ? "#35205f" : "#0c0616");
	hab_pet_icon(p, xx + 42, yy + 34, 48);
	cr_plain(p.name, xx + 42, yy + 69, "#ffffff", 11, "center", "middle", "lilita", 76); cr_plain(string(p.level), xx + 78, yy + 6, "#8cd9f8", 11, "right", "top", "lilita");
	var st = nido_ocupada(p.id) ? "Apareándose" : (sget(p, "deployed", false) ? "En batalla" : ""); if (st != "") cr_plain(st, xx + 42, yy + 80, "#ffd45e", 9, "center", "middle", "lilita", 76);
	cv_alpha(1);
}
function hab_win_draw(vw, vh) {
	var V = global.hab.win; if (V == undefined) return;
	var W = min(680, vw - 20), H = min(600, vh - 20), X = round(vw / 2 - W / 2), Y = round(vh / 2 - H / 2), IX = X + 14, IW = W - 28, F = ST.habitatFauna, h = PF.habitat, i, p;
	cv_alpha(.78); fill_r(0, 0, vw, vh, "#06030c"); cv_alpha(1);
	ui_btn(0, 0, vw, vh, "hab:winclose"); ui_btn(X, Y, W, H, "hab:none");
	cr_rrect(X - 3, Y - 3, W + 6, H + 6, 18, "#08040f"); cr_rrect(X, Y, W, H, 16, "#6b3fb0"); cr_rrect(X + 4, Y + 4, W - 8, H - 8, 13, "#160d2c");
	cr_rrect(X + 4, Y + 4, W - 8, 46, 13, "#35205f", "#241443");
	cr_text(V.kind == "store" ? "ALMACÉN" : "APAREAMIENTO, NIVEL " + string(nido_nivel()) + " DE 3", X + 20, Y + 27, "#ffffff", 17, "left", "middle");
	hab_close_x(X + W - 42, Y + 14, "hab:winclose");
	var by = Y + 58, fy = Y + H - 66, bh = fy - by - 6, key = "hab_win_" + V.kind, yy = by - ui_scroll_get(key), y0 = yy, L = [], cols = floor((IW + 2) / 92), pad = round((IW - cols * 92 + 8) / 2), a = undefined, b = undefined, porTipo = function(a, b) { return a.type == b.type ? b.level - a.level : (a.type < b.type ? -1 : 1); };
	cr_rrect(X + 4, fy, W - 8, 62, 13, "#241443");
	ui_clip_begin(IX, by, IW, bh);
	if (V.kind == "store") {
		var home = V.tab == "home", n = hab_count();
		cr_btn(IX, yy, IW / 2 - 5, 36, "HÁBITAT " + string(n) + "/" + string(HABITAT_MAX), home ? "violet" : "dark", "hab:wintab:home", 13); cr_btn(IX + IW / 2 + 5, yy, IW / 2 - 5, 36, "GUARDADAS " + string(array_length(h.almacen)), home ? "dark" : "violet", "hab:wintab:box", 13);
		cr_bar(IX, yy + 48, IW, 12, n / HABITAT_MAX, "#5bd6a4"); yy += 70;
		if (home) { for (i = 0; i < array_length(F); i++) if (!F[i].untamed) array_push(L, F[i]); } else for (i = 0; i < array_length(h.almacen); i++) if (getFaunaDef(h.almacen[i].type) != undefined) array_push(L, h.almacen[i]);
		array_sort(L, porTipo);
		if (array_length(L) == 0) cr_para(home ? "No hay mascotas para guardar." : "El almacén está vacío. Guarda mascotas desde la pestaña Hábitat para liberar espacio.", IX, yy + 16, "#c9b6e6", 13, IW, "lilita", 18, "center");
		for (i = 0; i < array_length(L); i++) { hab_win_tile(L[i], IX + pad + (i mod cols) * 92, yy + (i div cols) * 96, L[i].id == V.pick, "hab:winpick:" + string(L[i].id)); if (L[i].id == V.pick) a = L[i]; }
		yy += ceil(array_length(L) / cols) * 96;
	} else {
		var nw = (IW - 16) / 3, S = h.nido.slots, lv = nido_nivel(), s;
		for (i = 0; i < NIDO_MAX; i++) { var nx = IX + i * (nw + 8), cx = nx + nw / 2, lock = i >= lv; s = lock ? 0 : S[i];
			cr_rrect(nx, yy, nw, 128, 14, lock ? "#4c2389" : "#c9568c"); cr_rrect(nx + 3, yy + 3, nw - 6, 122, 11, lock ? "#0c0616" : "#3a1838");
			if (lock) { cr_para("Cuna bloqueada", nx + 8, yy + 26, "#c9b6e6", 12, nw - 16, "lilita", 16, "center"); if (i == lv) cr_btn(nx + 10, yy + 70, nw - 20, 38, "MEJORAR: " + string(i == 1 ? 600 : 1500) + " ADN", "gold", "hab:nestup", 11); }
			else if (!is_struct(s)) cr_para("Cuna libre. Elige una pareja abajo.", nx + 8, yy + 44, "#ffffff", 12, nw - 16, "lilita", 17, "center");
			else if (s[$ "egg"] != undefined) { var de = getFaunaDef(s.egg.species); huevo_dibujar(s.egg.species, !s.egg.wild, cx, yy + 34, 48, de.color, de.accent); cr_plain("Huevo listo", cx, yy + 69, "#ffffff", 12, "center", "middle", "lilita"); cr_btn(nx + 10, yy + 80, nw - 20, 34, "RECOGER", "mint", "hab:nestegg:" + string(i), 12); }
			else { var pa = hab_live(s.pair.a), pb = hab_live(s.pair.b), qd = max(0, s.pair.fin - epoch_ms());
				if (pa != undefined) hab_pet_icon(pa, cx - 28, yy + 42, 46); if (pb != undefined) hab_pet_icon(pb, cx + 28, yy + 42, 46);
				cr_plain("Huevo en " + string(ceil(qd / 1000)) + " s", cx, yy + 86, "#ffffff", 12, "center", "middle", "lilita"); cr_bar(nx + 12, yy + 100, nw - 24, 12, 1 - qd / 8000, "#ff8fbc"); } }
		yy += 140;
		for (i = array_length(V.sel) - 1; i >= 0; i--) { p = hab_live(V.sel[i]); if (p == undefined || !hab_adult(p) || nido_ocupada(p.id)) array_delete(V.sel, i, 1); }
		if (array_length(V.sel) > 0) a = hab_live(V.sel[0]); if (array_length(V.sel) > 1) b = hab_live(V.sel[1]);
		if (nido_libre() < 0) { cr_para("Todas las cunas están ocupadas.", IX, yy + 10, "#c9b6e6", 13, IW, "lilita", 18, "center"); yy += 40; }
		else {
			for (i = 0; i < 2; i++) { p = i == 0 ? a : b; var px = X + W / 2 + (i == 0 ? -126 : 22);
				ui_btn(px, yy, 104, 92, "hab:nestsel:" + (p != undefined ? string(p.id) : ""), p != undefined); cr_rrect(px, yy, 104, 92, 10, "#c9568c"); cr_rrect(px + 3, yy + 3, 98, 86, 8, "#0c0616");
				if (p != undefined) { hab_pet_icon(p, px + 52, yy + 38, 52); cr_plain(p.name, px + 52, yy + 78, "#ffffff", 11, "center", "middle", "lilita", 94); } else cr_plain(i ? "Segunda" : "Primera", px + 52, yy + 46, "#c9b6e6", 12, "center", "middle", "lilita"); }
			cr_text("♥", X + W / 2, yy + 46, "#ff5c93", 24, "center", "middle"); yy += 102;
			for (i = 0; i < array_length(F); i++) if (hab_adult(F[i]) && !nido_ocupada(F[i].id)) array_push(L, F[i]);
			array_sort(L, porTipo);
			yy += cr_para(array_length(L) > 0 ? "Dos adultas de la misma especie. Toca una elegida para quitarla." : "No tienes adultas disponibles. Alimenta tus mascotas en CRIANZA.", IX, yy, "#c9b6e6", 13, IW, "lilita", 18, "center") + 6;
			if (a != undefined && global.RACIAL_POOL[$ a.type] != undefined) yy += cr_para("Cuanto más fuerte la especie, más cuesta mantener pura su sangre.", IX, yy, "#ffd45e", 12, IW, "lilita", 17, "center") + 6;
			for (i = 0; i < array_length(L); i++) { p = L[i]; var on = arr_includes(V.sel, p.id), solo = true, j; for (j = 0; j < array_length(L); j++) if (j != i && L[j].type == p.type) solo = false;
				hab_win_tile(p, IX + pad + (i mod cols) * 92, yy + (i div cols) * 96, on, "hab:nestsel:" + string(p.id), !on && (solo || array_length(V.sel) >= 2 || (a != undefined && a.type != p.type))); }
			yy += ceil(array_length(L) / cols) * 96;
		}
	}
	ui_clip_end();
	ui_scroll_update(key, IX, by, IW + 8, bh, yy - y0, true);
	var bw = 170, tw = IW - bw - 14, l1, l2, ok;
	if (V.kind == "store") {
		var lleno = V.tab != "home" && hab_count() >= HABITAT_MAX; ok = a != undefined && !lleno;
		l1 = a != undefined ? a.name + ", nivel " + string(a.level) : "Toca una mascota";
		l2 = lleno ? "Hábitat lleno: guarda otra primero." : (V.tab == "home" ? "Las guardadas no ocupan cupo." : "Sácala cuando quieras.");
		cr_btn(IX + IW - bw, fy + 10, bw, 38, V.tab == "home" ? "GUARDAR" : "SACAR AL HÁBITAT", "mint", "hab:wingo", 13, ok);
	} else {
		ok = a != undefined && b != undefined && nido_libre() >= 0;
		if (ok) {
			var k = comida_de(a), rz = global.RACIAL_POOL[$ a.type] != undefined, oro = despensa_hay("linaje") > 0;
			l1 = "Cría de " + getFaunaDef(a.type).name; l2 = string(nido_coste(a)) + " " + comida_nombre(k) + " (tienes " + string(despensa_hay(k)) + ")";
			if (rz) l2 += (!a.domesticVariant && !b.domesticVariant) ? " · Riesgo de degradada: " + string(round(raza_degrada(getFaunaDef(a.type), oro) * 100)) + "%" + (oro ? " (usa 1 LINAJE)" : "") : " · Nacerá doméstica: un padre ya lo es";
		} else { l1 = nido_libre() < 0 ? "Sin cunas libres" : "Elige la pareja"; l2 = "El huevo te espera hasta que lo recojas."; }
		cr_btn(IX + IW - bw, fy + 10, bw, 38, "APAREAR", "mint", "hab:nestgo", 14, ok);
	}
	cr_plain(l1, IX, fy + 17, "#ffffff", 14, "left", "middle", "lilita", tw); cr_para(l2, IX, fy + 27, "#c9b6e6", 11, tw, "lilita", 13);
}
function hab_win_action(a, v) {
	var V = global.hab.win, p, i; if (V == undefined) return;
	switch (a) {
		case "winclose": global.hab.win = undefined; sfx_play("menuClose"); break;
		case "wintab": V.tab = v; V.pick = undefined; sfx_play("tab"); break;
		case "winpick": V.pick = undefined; var L = V.tab == "home" ? ST.habitatFauna : PF.habitat.almacen; for (i = 0; i < array_length(L); i++) if (string(L[i].id) == v) V.pick = L[i].id; sfx_play("pickup"); break;
		case "wingo": if (V.pick == undefined) break;
			if (V.tab == "home") { p = hab_live(V.pick); if (p != undefined) almacen_guarda(p); } else { p = arr_find_by(PF.habitat.almacen, "id", V.pick); if (p != undefined) almacen_saca(p); }
			V.pick = undefined; sfx_play("deposit"); break;
		case "nestup": nido_mejora(); break;
		case "nestegg": i = real(v); if (is_struct(PF.habitat.nido.slots[i]) && PF.habitat.nido.slots[i][$ "egg"] != undefined) nido_recoge(i); break;
		case "nestsel": for (i = 0; i < array_length(ST.habitatFauna); i++) if (string(ST.habitatFauna[i].id) == v) { p = ST.habitatFauna[i].id; var q = array_get_index(V.sel, p); if (q >= 0) array_delete(V.sel, q, 1); else if (array_length(V.sel) < 2) array_push(V.sel, p); } sfx_play("pickup"); break;
		case "nestgo": if (array_length(V.sel) == 2) { nido_aparea(hab_live(V.sel[0]), hab_live(V.sel[1])); V.sel = []; } break;
	}
}

// =====================================================================================
// Ficha de mascota (CRIANZA)
// =====================================================================================
function ficha_nota(t, X, yy, W, col = "#e7ddf5", ico = undefined) {
	var dx = ico != undefined ? 36 : 0; if (ico != undefined) comida_icono(ico, X + 14, yy + 13, 30);
	return max(ico != undefined ? 32 : 0, cr_para(t, X + dx, yy + (ico != undefined ? 5 : 0), col, 13, W - dx, "lilita", 17)) + 8;
}
function ficha_carta(t, d, X, yy, W, on) {
	var L = ui_wrap(d, "lilita", 12, W - 24), H = 32 + array_length(L) * 16; cv_alpha(on ? 1 : .55);
	cr_rrect(X, yy, W, H, 9, on ? "#6b3fb0" : "#3d2365"); cr_rrect(X + 2, yy + 2, W - 4, H - 4, 7, "#0c0616"); cr_plain(t, X + 12, yy + 8, on ? "#7dffc4" : "#a586d3", 14, "left", "top", "lilita", W - 24);
	cr_para(d, X + 12, yy + 26, "#e7ddf5", 12, W - 24, "lilita", 16); cv_alpha(1); return H + 6;
}
/// Cajón lateral: el hábitat queda a la vista
function hab_tray_pets(vw, vh) {
	var F = ST.habitatFauna, p = hab_sel_pet(), n = array_length(F), W = round(clamp(vw * .44, 290, 390)), Y = 78, H = vh - Y, X = vw - W, i, k, L = X + 11, IW = W - 20;
	ui_btn(X, Y, W, H, "hab:none"); ui_mark("bandeja", X, Y, W, H);
	fill_r(X - 6, Y, 6, H, "rgba(0,0,0,.35)"); fill_r(X, Y, W, H, "#6b3fb0"); fill_r(X + 3, Y + 3, W - 3, H - 3, "#160d2c");
	cr_plain("CRIANZA", L, Y + 21, "#ffd45e", 17, "left", "middle", "lilita", 96);
	cr_btn(X + W - 206, Y + 6, 160, 28, "ALMACÉN (" + string(array_length(PF.habitat.almacen)) + ")", "mint", "hab:store", 13);
	hab_close_x(X + W - 36, Y + 8, "hab:close");
	ui_clip_begin(L, Y + 42, IW, 52);
	var sx = L - ui_scroll_get("hab_fauna");
	for (i = 0; i < n; i++) { var f = F[i], tx = sx + i * 48;
		if (tx < L - 48 || tx > L + IW) continue;
		var hov = ui_btn(tx, Y + 43, 44, 44, "hab:pet:" + string(i));
		cr_rrect(tx, Y + 43, 44, 44, 8, f == p ? "#ffd45e" : (f.deployed ? "#7dffc4" : "#0a0611")); cr_rrect(tx + 2, Y + 45, 40, 40, 6, (f == p || hov) ? "#35205f" : "#0c0616");
		hab_pet_icon(f, tx + 21, Y + 64, 36);
		cr_text(f.untamed ? "!" : string(f.level), tx + 41, Y + 78, "#8cd9f8", 10, "right", "middle");
		if (f.isWild) cr_glyph("★", tx + 4, Y + 46, 8, "#ffd45e"); }
	ui_clip_end();
	hab_hscroll("hab_fauna", L, Y + 43, IW, 53, n * 48);
	var by = Y + 102, bh = vh - by - 6, mx = p.maxLevel, stg = petStage(p.level, mx), mxd = p.level >= mx, D = adapt_limpia(p[$ "adapt"]), got = adapt_total(D), rx = L, rw = IW - 8;
	ui_clip_begin(L, by, IW, bh);
	var yy = by - ui_scroll_get("hab_ficha"), y0 = yy, libres = p.untamed ? 0 : max(0, adapt_tope(p.level) - got), alto = vh > 520;
	// ---- quién es ----
	var rl = global.PET_ROLES[$ p.role] ?? global.PET_ROLES.defender, kind = p.untamed ? "Salvaje · " : (p.domesticVariant ? "Variante · " : (p.isWild ? "Domesticada · " : "")), R0 = ui_wrap(rl.name + ": " + rl.desc, "lilita", 12, rw - 78), hh = max(64, 42 + array_length(R0) * 15) + 78 + (p.untamed ? 0 : 26);
	cr_rrect(rx, yy, rw, hh, 9, "#3d2365"); cr_rrect(rx + 2, yy + 2, rw - 4, hh - 4, 7, "#150b2a");
	hab_pet_icon(p, rx + 36, yy + 36, 52);
	cr_text(p.name, rx + 68, yy + 16, p.color, 17 * min(1, tr_cabe(p.name, "lilita", 17, rw - 78) / 17), "left", "middle");
	cr_plain(kind + stg.name + " · NV " + string(p.level) + "/" + string(mx), rx + 68, yy + 32, "#8cd9f8", 12, "left", "middle", "lilita", rw - 78);
	for (i = 0; i < array_length(R0); i++) cr_plain(R0[i], rx + 68, yy + 40 + i * 15, "#c9b6e6", 12, "left", "top", "lilita");
	var ay = yy + hh - 34 - (p.untamed ? 0 : 26), A = [["VIDA", string(round(p.hp)) + "/" + string(p.maxHp), "memb"], ["ATAQUE", string(p.atk), "enzi"], ["VEL", string(p.spd), "flag"]], sw = (rw - 26) / 3;
	for (i = 0; i < 3; i++) { k = rx + 8 + i * (sw + 5); cr_rrect(k, ay - 12, sw, 38, 7, "#0c0616"); cr_plain(A[i][0] + (D[$ A[i][2]] > 0 ? " +" + string(D[$ A[i][2]] * 3) + "%" : ""), k + sw / 2, ay - 3, D[$ A[i][2]] > 0 ? "#7dffc4" : "#a586d3", 10, "center", "middle", "lilita", sw - 6); cr_plain(A[i][1], k + sw / 2, ay + 14, "#ffffff", 15, "center", "middle", "lilita", sw - 6); }
	if (!p.untamed) { var cost = p.level * 60; cr_bar(rx + 8, yy + hh - 28, rw - 16, 20, mxd ? 1 : p.xp / cost, "#c78a1c"); cr_text(mxd ? "NIVEL MÁX " + string(mx) : "XP " + string(floor(p.xp)) + "/" + string(cost), rx + rw / 2, yy + hh - 18, "#ffffff", 11, "center", "middle"); }
	yy += hh + 8;
	if (alto) { var de = floor(mx * 2 / 3) + 1, meta = p.untamed ? "Dale su comida favorita hasta llenar los corazones para domesticarla." : (stg.id != "adult" ? "Aliméntala hasta el nivel " + string(de) + " para que sea adulta y pueda aparearse." : "Ya es adulta: envíala a batalla o aparéala con otra de su especie."), M = ui_wrap(meta, "lilita", 13, rw - 20), mh = 10 + array_length(M) * 16;
		fill_r(rx, yy, rw, mh, "#2a1d10"); fill_r(rx, yy, 4, mh, "#ffd45e"); cr_para(meta, rx + 12, yy + 5, "#ffffff", 13, rw - 20, "lilita", 16); yy += mh + 8; }
	var P = adapt_partes(), pr = adapt_coste(comida_racion(p)), listo = 0; for (i = 0; i < 3; i++) if (adapt_bloqueo(p, P[i][0]) == "") listo += min(ADAPT_PARTE - D[$ P[i][0]], floor(despensa_hay(P[i][0]) / pr)); listo = min(libres, listo);
	var TB = [["sum", "RESUMEN"], ["skill", "HABILIDADES"], ["adapt", "ADAPTACIÓN"]], cur = ST.petTab, bw = (rw - 12) / 3;
	for (i = 0; i < 3; i++) cr_btn(rx + i * (bw + 6), yy, bw, 34, TB[i][1], cur == TB[i][0] ? "violet" : "dark", "hab:ptab:" + TB[i][0], 12);
	if (listo > 0) { cr_rrect(rx + rw - 20, yy - 5, 22, 18, 9, "#7dffc4"); cr_plain(string(listo), rx + rw - 9, yy + 4, "#0c2b1e", 12, "center", "middle", "lilita"); }
	yy += 46;
	if (cur == "sum") yy = ficha_resumen(p, rx, yy, rw, mxd);
	else if (cur == "skill") {
		var R = global.RACIAL_POOL[$ p.type], mine = p.skills ?? [], inn = p[$ "innate"], SK = global.HAB_SK, pool = global.ADAPT_POOL[$ p.type] ?? [], tit = false;
		if (R != undefined) {
			yy += ficha_nota("DE SU RAZA " + string(array_length(raza_de(p.type, inn))) + "/" + string(array_length(R)), rx, yy, rw, "#ffd45e");
			for (i = 0; i < array_length(R); i++) { var ya = is_array(inn) && arr_includes(inn, R[i].id); yy += ficha_carta(R[i].name, R[i].desc, rx, yy, rw, ya); }
			yy += ficha_nota(p.untamed ? "Al domesticarla puede traer una o más." : "Las que faltan se consiguen apareando.", rx, yy + 2, rw);
		}
		for (i = 0; i < array_length(mine); i++) yy += ficha_carta(SK[$ mine[i]][0], SK[$ mine[i]][1], rx, yy, rw, true);
		if (array_length(mine) == 0) yy += ficha_nota("Habilidades: ninguna todavía", rx, yy, rw);
		for (i = 0; i < array_length(pool); i++) if (!arr_includes(mine, pool[i])) { if (!tit) { tit = true; yy += ficha_nota("Puede desarrollar:", rx, yy, rw); } yy += ficha_carta(SK[$ pool[i]][0], SK[$ pool[i]][1], rx, yy, rw, false); }
	} else if (p.untamed) yy += ficha_nota("Domestica esta mascota para desbloquear su adaptación.", rx, yy, rw);
	else {
		yy += ficha_nota("ADAPTACIÓN CELULAR " + string(got) + "/" + string(ADAPT_TOTAL), rx, yy, rw, "#ffd45e");
		if (got >= ADAPT_TOTAL) yy += ficha_nota("Adaptación completa", rx, yy, rw, "#7dffc4"); else if (libres == 0) yy += ficha_nota("Sube de nivel para seguir adaptándose.", rx, yy, rw);
		for (i = 0; i < 3; i++) { var q = P[i], v = D[$ q[0]], hay = despensa_hay(q[0]), lleno = v >= ADAPT_PARTE, hh = lleno ? 84 : 118;
			cr_rrect(rx, yy, rw, hh, 9, "#6b3fb0"); cr_rrect(rx + 2, yy + 2, rw - 4, hh - 4, 7, "#0c0616"); comida_icono(q[0], rx + 25, yy + 23, 32);
			cr_plain(q[2], rx + 48, yy + 22, "#ffffff", 16, "left", "middle", "lilita"); cr_plain("+3% de " + q[1], rx + rw - 12, yy + 22, "#8cd9f8", 12, "right", "middle", "lilita");
			for (k = 0; k < ADAPT_PARTE; k++) cr_rrect(rx + 12 + k * 30, yy + 44, 26, 12, 4, k < v ? "#7dffc4" : "#3d2365");
			cr_plain(string(v) + "/" + string(ADAPT_PARTE) + "  +" + string(v * 3) + "%", rx + 170, yy + 50, "#c9b6e6", 12, "left", "middle", "lilita");
			if (lleno) cr_plain("Máximo alcanzado", rx + 12, yy + 69, "#7dffc4", 12, "left", "middle", "lilita");
			else { cr_btn(rx + 12, yy + 66, rw * .56, 34, "ADAPTAR: " + string(pr) + " " + comida_nombre(q[0]), "mint", "hab:adapt:" + q[0], 13, adapt_bloqueo(p, q[0]) == "" && hay >= pr); cr_plain((hay < pr ? "Necesitas " + string(pr) + " · tienes " : "Tienes ") + string(hay), rx + rw * .56 + 18, yy + 84, hay < pr ? "#ff8fa9" : "#c9b6e6", 12, "left", "middle", "lilita", rw * .44 - 32); }
			yy += hh + 8; }
	}
	ui_clip_end(); ui_scroll_update("hab_ficha", L, by, IW, bh, yy - y0 + 6);
}
function ficha_resumen(p, X, yy, W, mxd) {
	var k = comida_de(p), u = comida_racion(p), hay = despensa_hay(k), R = global.RACIAL_POOL[$ p.type] != undefined, i, hf = (W - 8) / 2;
	if (p.untamed) {
		var n = hab_feeds(p), t = hab_trust(p);
		for (i = 0; i < TAME_MAX_FEEDS; i++) cr_glyph("♥", X + i * 28, yy, 22, i < n ? "#ff5c93" : "#3d2365"); yy += 34;
		cr_btn(X, yy, W, 42, "DAR " + string(u) + " " + comida_nombre(k) + " · TIENES " + string(hay), "mint", "hab:wfeed", 15); yy += 54;
		if (despensa_hay("dorado") > 0) { cr_btn(X, yy, W, 38, "DAR FRUTO DORADO · TIENES " + string(despensa_hay("dorado")), "gold", "hab:wgold", 13); yy += 50; }
		if (t.at > epoch_ms()) { cr_btn(X, yy, W, 38, "DAR FLOR DE CALMA (" + string(despensa_hay("calma")) + "): QUITA LA ESPERA", "cyan", "hab:calm", 13); yy += 50; }
		cr_btn(X, yy, W, 42, "DOMESTICAR " + string(hab_tame_chance(p)) + "% (" + string(p.tameAttemptsLeft) + "/5)", "gold", "hab:tame", 15); yy += 54;
		return yy + ficha_nota("Comida favorita: " + comida_nombre(k) + " · " + string(u) + " por ración (tienes " + string(hay) + ")", X, yy, W, "#ffffff", k);
	}
	var par = false; if (hab_adult(p)) for (i = 0; i < array_length(ST.habitatFauna); i++) { var f = ST.habitatFauna[i]; if (f != p && f.type == p.type && hab_adult(f)) par = true; }
	cr_btn(X, yy, W, 44, "DAR " + string(u) + " " + comida_nombre(k) + " (+40 XP, SIN CAZA)", "mint", "hab:give", 15); yy += 54;
	cr_btn(X, yy, par ? hf : W, 38, p.deployed ? "SACAR DE BATALLA" : "ENVIAR A BATALLA", p.deployed ? "gold" : "violet", "hab:deploy", 13);
	if (par) cr_btn(X + hf + 8, yy, hf, 38, "APAREAR (" + string(nido_coste(p)) + " " + comida_nombre(k) + ")", "pink", "hab:breed", 13);
	yy += 48;
	cr_btn(X, yy, hf, 34, p.fasting ? "AYUNO: SÍ" : "AYUNO: NO", p.fasting ? "gold" : "dark", "hab:fast", 12); cr_btn(X + hf + 8, yy, hf, 34, "GUARDAR", "dark", "hab:keep", 12); yy += 44;
	cr_btn(X, yy, W, 32, hab_confirming(p) ? "¿SEGURO? TOCA OTRA VEZ" : "CONVERTIR EN ALIMENTO", "red", "hab:boom", 12); yy += 44;
	yy += ficha_nota("Comida favorita: " + comida_nombre(k) + " · " + string(u) + " por ración (tienes " + string(hay) + ")", X, yy, W, "#ffffff", k);
	if (R && p.domesticVariant) yy += ficha_nota("Sangre degradada: nunca igualará a una pura, pero puede transmitir sus habilidades.", X, yy, W);
	else if (R && p.kinLost) yy += ficha_nota("Creció sin cazar lo suficiente: se quedó pequeña y con la mitad de su fuerza.", X, yy, W, "#ff8fa9");
	else if (R && !mxd) yy += ficha_nota("Que coma a los suyos o perderá fuerza. Caza para este nivel: " + string(min(100, floor(p.preyXp / ceil(p.level * 60 * global.PREY_SHARE) * 100))) + "%", X, yy, W, "#ffd45e");
	else yy += ficha_nota(R ? "Pura sangre en plena forma." : "Puede crecer con comida normal.", X, yy, W);
	if (!par) yy += ficha_nota("Para aparearse: dos adultas de esta especie.", X, yy, W);
	if (p.fasting) yy += ficha_nota("En ayuno no come, no ataca, no cosecha ni gana XP.", X, yy, W, "#ffd45e");
	return yy;
}
