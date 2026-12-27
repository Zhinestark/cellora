/// scr_cupula — Cúpula de burbujas (cupula.js): las torres se abren y juntan el agua en una bolsa sobre la Madre.
/// Se daña por zonas (12), se entra por los huecos, se repara y, con media cúpula rota, se derrumba.
/// Aquí van también el ojo defensor, la ampliación de la Colonia y cómo las usan los bots.
#macro CUP_N 12
#macro CUP_HP 900
#macro CUP_PX 3
#macro CUP_POP .85
#macro CUP_FIN 1.9
#macro CUP_ANDAR 2.4

global.cup = { ally: undefined, enemy: undefined };
global.cup_ia_t = { ally: 0, enemy: 0 };
global.CUP_T = { ojo: 49, cupula: 96, ampliar: 45, zona: 12, min: 3, radio: 420, abre: 1.5, guardia: .25, roce: 30, rehace: 30, alcanceRep: 90 };
global.CUP_COL = { abismo: [170, 235, 255], cienaga: [205, 255, 120], fumarolas: [255, 215, 170] };

function cup_reset() { cup_soltar(global.cup.ally); cup_soltar(global.cup.enemy); global.cup = { ally: undefined, enemy: undefined }; global.cup_ia_t = { ally: 0, enemy: 0 }; }
function cup_soltar(D) { if (D != undefined) for (var i = 0; i < 2; i++) if (surface_exists(D.sf[i])) surface_free(D.sf[i]); }

// ---------- forma y zonas ----------
/// Forma de la gota que cubre esos puntos (también es la de la colisión), o undefined con menos de 3
function cup_forma(P, mom) {
	var n = array_length(P), rx = 0, ry = 0, k = 1, i;
	if (n < global.CUP_T.min) return undefined;
	for (i = 0; i < n; i++) { rx = max(rx, abs(P[i][0] - mom.x)); ry = max(ry, abs(P[i][1] - mom.y)); }
	rx += 30; ry += 22;
	for (i = 0; i < n; i++) k = max(k, point_distance(0, 0, (P[i][0] - mom.x) / rx, (P[i][1] - mom.y) / ry) + .06);
	rx *= k; ry *= k;
	var top = max(ry * 1.35, 200);              // cubre la punta de cada torre
	for (i = 0; i < n; i++) { var u = (P[i][0] - mom.x) / rx, h = 92 - (P[i][1] - mom.y); if (h > 0) top = max(top, h / sqrt(1 - u * u) + 8); }
	return { x: mom.x, y: mom.y, rx: rx, up: ry, down: ry + 20, top: top };
}
/// Inflado al colocarla: k va de 0 a 1
function cup_crece(F, k) { var e = 1 - power(1 - clamp(k, .05, 1), 3); return { x: F.x, y: F.y, rx: F.rx * e, up: F.up * e, down: F.down * e, top: F.top * e }; }
function cup_dentro(F, xx, yy, extra = 0) { return sqr((xx - F.x) / (F.rx + extra)) + sqr((yy - F.y) / ((yy < F.y ? F.up : F.down) + extra)) < 1; }
function cup_zona(F, xx, yy) { var a = arctan2((yy - F.y) / F.up, (xx - F.x) / F.rx); if (a < 0) a += TAU; return floor(a / TAU * CUP_N) mod CUP_N; }
/// Punto de la superficie: a = giro, e = altura (0 suelo, pi/2 cima)
function cup_punto(F, a, e) { return [F.x + cos(a) * F.rx * cos(e), F.y + sin(a) * (sin(a) < 0 ? F.up : F.down) * cos(e) - cup_alto(F) * sin(e)]; }
function cup_alto(F) { return sqrt(max(1, F.top * F.top - F.up * F.up)); }
function cup_dir(a, e) { return [cos(e) * cos(a), cos(e) * sin(a), sin(e)]; }
/// Píxel -> punto de la cara delantera
function cup_superf(F, xx, yy) {
	var u = clamp((xx - F.x) / F.rx, -1, 1), h = cup_alto(F), dy = yy - F.y, v = 0;
	for (var i = 0; i < 2; i++) { var d = i == 0 ? F.down : F.up, q = d * d + h * h; v = (d * dy + h * sqrt(max(0, q * (1 - u * u) - dy * dy))) / q; if (v >= 0) break; }
	return [u, v, sqrt(max(0, 1 - u * u - v * v))];
}
function cup_vida(D) { var s = 0; for (var i = 0; i < CUP_N; i++) s += D.sec[i].hp; return s / CUP_N; }
/// La cúpula en pie de un equipo (undefined si no tiene o está caída)
function cup_activa(team) { var D = global.cup[$ team]; return (D != undefined && D.caida == undefined) ? D : undefined; }
/// Golpe rival: daña solo su zona; con media cúpula rota revienta desde ahí. roce: quien empuja, no un disparo.
function cup_golpe(D, xx, yy, dmg, roce = false) {
	if (D.caida != undefined) return;
	var q = D.sec[cup_zona(D.forma, xx, yy)], t = ST.timeElapsed, rotas = 0;
	if (!roce || t - q.ht > .4) { q.ht = t; q.hx = xx; q.hy = yy; }
	q.mend = undefined;
	if (q.hp > 0) { q.hp = max(0, q.hp - dmg / (CUP_HP / CUP_N)); if (q.hp == 0) q.broke = t; }
	for (var i = 0; i < CUP_N; i++) if (D.sec[i].hp <= 0) rotas++;
	if (rotas < CUP_N / 2) return;
	for (var j = 0; j < CUP_N; j++) D.sec[j].hp = 0;
	D.caida = { t: t, o: cup_superf(D.forma, xx, yy) };
	if (D.team == "ally") { pushToast("¡Tu Cúpula ha caído! Se rehace en " + string(global.CUP_T.rehace) + " s si quedan 3 torres."); sfx_play("lose"); }
	else if (cup_se_ve(D)) pushToast("¡La Cúpula rival ha caído! Sus torres están expuestas.");
}
/// Solo detiene a quien cruza de fuera hacia dentro por una zona entera. Devuelve el punto de choque o undefined.
function cup_para(D, x0, y0, x1, y1, extra = 0) {
	var F = D.forma;
	if (!cup_dentro(F, x1, y1, extra) || cup_dentro(F, x0, y0, extra)) return undefined;
	var a = 0, b = 1;
	repeat (10) { var m = (a + b) / 2; if (cup_dentro(F, x0 + (x1 - x0) * m, y0 + (y1 - y0) * m, extra)) b = m; else a = m; }
	var xx = x0 + (x1 - x0) * a, yy = y0 + (y1 - y0) * a;
	return D.sec[cup_zona(F, xx, yy)].hp > 0 ? [xx, yy] : undefined;
}
/// Un disparo que ha avanzado de (x0, y0) a (b.x, b.y): true si lo para la cúpula contraria
function cup_bala(b, x0, y0) {
	static TM = ["ally", "enemy"];
	for (var i = 0; i < 2; i++) { var D = cup_activa(TM[i]);
		if (D == undefined || b.team == TM[i]) continue;
		var p = cup_para(D, x0, y0, b.x, b.y, b.radius);
		if (p != undefined) { b.x = p[0]; b.y = p[1]; cup_golpe(D, p[0], p[1], b.dmg); return true; } }
	return false;
}
/// Cuerpos contra las cúpulas. who: [cuerpo, radio, bot, bando]
function cup_solidos(who, dt) {
	static TM = ["ally", "enemy"];
	var A = [cup_activa("ally"), cup_activa("enemy")];
	for (var q = 0, n = array_length(who); q < n; q++) {
		var a = who[q][0], r = who[q][1], bando = who[q][3], pv = a[$ "_wp"];
		if (pv == undefined) { a._wp = [a.x, a.y]; continue; }
		for (var i = 0; i < 2; i++) { var D = A[i];
			if (D == undefined || D.caida != undefined || bando == TM[i]) continue;
			if (bando == "mob" && a.type != "invader" && a.behavior == "neutral") continue;
			if (abs(a.x - pv[0]) + abs(a.y - pv[1]) > 160) continue;            // reaparición o teletransporte
			var p = cup_para(D, pv[0], pv[1], a.x, a.y, r * .6);
			if (p == undefined) continue;
			var F = D.forma, nx = (p[0] - F.x) / sqr(F.rx), ny = (p[1] - F.y) / sqr(p[1] < F.y ? F.up : F.down), nn = max(.0000001, point_distance(0, 0, nx, ny));
			nx /= nn; ny /= nn;
			if (!who[q][2]) {                       // el jugador resbala por la pared
				var s = -(a.x - p[0]) * ny + (a.y - p[1]) * nx, sx = p[0] - ny * s + nx, sy = p[1] + nx * s + ny;
				if (!cup_dentro(F, sx, sy, r * .6)) { p[0] = sx; p[1] = sy; }
			}
			a.x = p[0]; a.y = p[1];
			var vn = (a[$ "vx"] ?? 0) * nx + (a[$ "vy"] ?? 0) * ny;
			if (vn < 0) { a.vx -= vn * nx; a.vy -= vn * ny; }
			cup_golpe(D, a.x, a.y, global.CUP_T.roce * dt, true);
		}
		pv[@ 0] = a.x; pv[@ 1] = a.y;
	}
}
/// ¿Una cúpula en pie separa a esa criatura de esa obra?
function cerca_colonia(team, xx, yy) { for (var i = 0; i < array_length(ST.organs); i++) { var o = ST.organs[i]; if (o.hp > 0 && o.team == team && o.type == "colony" && point_distance(o.x, o.y, xx, yy) < 116) return true; } return false; }   // los bots dejan sitio para ampliarla
function cup_cubre(o, xx, yy) { var D = cup_activa(o.team); return D != undefined && cup_dentro(D.forma, o.x, o.y) && !cup_dentro(D.forma, xx, yy); }
/// Caída la cúpula, la torre más cercana es el siguiente objetivo
function cup_expuesta(team, xx, yy) {
	var D = global.cup[$ team], best = undefined, bd = 1000000;
	if (D == undefined || D.caida == undefined) return undefined;
	for (var i = 0; i < array_length(D.T); i++) { var o = D.T[i], d = point_distance(xx, yy, o.x, o.y); if (o.hp > 0 && d < bd) { bd = d; best = o; } }
	return best;
}

// ---------- las torres caminan ----------
function cup_mover(o, xx, yy) { o._an = { x0: o.x, y0: o.y, x1: xx, y1: yy, t: ST.timeElapsed }; }
function cup_andar(o) {
	var a = o[$ "_an"];
	if (a == undefined) return;
	var p = (ST.timeElapsed - a.t) / CUP_ANDAR * 8;         // ocho tirones
	if (p >= 8) { o.x = a.x1; o.y = a.y1; o._an = undefined; return; }
	var f = min(1, frac(p) * 1.7), k = (floor(p) + f * f * (3 - 2 * f)) / 8;
	o.x = lerp(a.x0, a.x1, k); o.y = lerp(a.y0, a.y1, k);
}
/// Adónde va una torre al abrirse: 1,5 veces más lejos, sin caer sobre una roca ni otra obra
function cup_sitio(o, mom, T, puestos) {
	static KF = [1.5, 1.4, 1.6, 1.3];
	static KA = [0, .12, -.12, .24, -.24, .4, -.4];
	var a0 = arctan2(o.y - mom.y, o.x - mom.x), d = point_distance(mom.x, mom.y, o.x, o.y), W = global.WORLD_SIZE, i, j, k;
	for (i = 0; i < 4; i++) for (j = 0; j < 7; j++) {
		var xx = mom.x + cos(a0 + KA[j]) * d * KF[i], yy = mom.y + sin(a0 + KA[j]) * d * KF[i], ok = xx > 100 && yy > 100 && xx < W - 100 && yy < W - 100 && !solids_blocked(xx, yy, 24, true) && !onBeaconEye(xx, yy, 30);
		for (k = 0; k < array_length(puestos) && ok; k++) if (point_distance(xx, yy, puestos[k][0], puestos[k][1]) < 60) ok = false;
		for (k = 0; k < array_length(ST.organs) && ok; k++) { var q = ST.organs[k]; if (q.hp > 0 && !array_contains(T, q) && point_distance(xx, yy, q.x, q.y) < obra_radio(q) + 34) ok = false; }
		if (ok) return [xx, yy];
	}
	var fr = solids_free(clamp(mom.x + (o.x - mom.x) * 1.5, 100, W - 100), clamp(mom.y + (o.y - mom.y) * 1.5, 100, W - 100), 24);
	return [fr.x, fr.y];
}

// ---------- vida de la cúpula ----------
function cup_torres(team) {
	var m = org_mother(team), out = [], al = org_alive(team);
	for (var i = 0; i < array_length(al); i++) { var o = al[i], c = o[$ "_casa"] ?? [o.x, o.y]; if (org_tower(o) && point_distance(m.x, m.y, c[0], c[1]) <= global.CUP_T.radio) array_push(out, o); }
	return out;
}
function cup_crear(team, hp) {
	var mom = org_mother(team), T = cup_torres(team), P = [], sec = array_create(CUP_N);
	if (array_length(T) < global.CUP_T.min) return undefined;
	cup_soltar(global.cup[$ team]);
	for (var i = 0; i < array_length(T); i++) { var o = T[i];
		if (o[$ "_casa"] == undefined) o._casa = [o.x, o.y];
		var h = { x: o._casa[0], y: o._casa[1] }, p = cup_sitio(h, mom, T, P);
		array_push(P, p); o._en = true; cup_mover(o, p[0], p[1]); }
	for (var j = 0; j < CUP_N; j++) sec[j] = { hp: hp, broke: undefined, mend: undefined, ht: -9, hx: 0, hy: 0 };
	var D = { team: team, T: T, forma: cup_forma(P, mom), sec: sec, t0: ST.timeElapsed, caida: undefined, vuelta: false, sf: [-1, -1], box: [undefined, undefined], n: 0 };
	global.cup[$ team] = D;
	sfx_play("built");
	return D;
}
function cup_volver(D) {
	for (var i = 0; i < array_length(D.T); i++) { var o = D.T[i]; o._en = false; if (o[$ "_casa"] != undefined) { cup_mover(o, o._casa[0], o._casa[1]); o._casa = undefined; } }
	D.vuelta = true;
}
function cup_quitar(team) { var D = global.cup[$ team]; if (!D.vuelta) cup_volver(D); cup_soltar(D); global.cup[$ team] = undefined; }
function cup_tick() {
	static TM = ["ally", "enemy"];
	var t = ST.timeElapsed, i, k;
	for (i = 0; i < array_length(ST.organs); i++) cup_andar(ST.organs[i]);
	for (k = 0; k < 2; k++) { var D = global.cup[$ TM[k]];
		if (D == undefined) continue;
		if (sget(org_mother(TM[k]), "burst", false)) { cup_quitar(TM[k]); continue; }
		if (D.caida != undefined) {
			if (!D.vuelta && t - D.caida.t > CUP_FIN) cup_volver(D);
			if (t - D.caida.t < global.CUP_T.rehace) continue;
			if (cup_crear(TM[k], .5) == undefined) cup_quitar(TM[k]);
			else if (k == 0) pushToast("Tu Cúpula se ha rehecho con media vida.");
			continue;
		}
		var V = [];
		for (i = 0; i < array_length(D.T); i++) if (D.T[i].hp > 0) array_push(V, D.T[i]);
		if (array_length(V) == array_length(D.T)) continue;
		D.T = V;
		if (array_length(V) < global.CUP_T.min) { if (k == 0) pushToast("Tu Cúpula ha desaparecido: necesita 3 torres."); cup_quitar(TM[k]); continue; }
		var P = [];
		for (i = 0; i < array_length(V); i++) { var a = V[i][$ "_an"]; array_push(P, a != undefined ? [a.x1, a.y1] : [V[i].x, V[i].y]); }
		D.forma = cup_forma(P, org_mother(TM[k]));
	}
}

// ---------- reparar ----------
function cup_coste(q) { return ceil((1 - q.hp) * global.CUP_T.zona); }
/// Zona dañada más cercana (primero las rotas); -1 si no hay ninguna al alcance
function cup_rep_zona(D, xx, yy, alcance) {
	var best = -1, sc = 1000000;
	if (D == undefined || D.caida != undefined) return -1;
	for (var i = 0; i < CUP_N; i++) { var q = D.sec[i];
		if (q.hp >= 1) continue;
		var p = cup_punto(D.forma, (i + .5) / CUP_N * TAU, 0), d = point_distance(p[0], p[1], xx, yy), v = d + (q.hp > 0 ? 10000 : 0);
		if (d <= alcance && v < sc) { sc = v; best = i; } }
	return best;
}
function cup_reparar(D, i) { var q = D.sec[i]; if (q.hp <= 0) q.mend = ST.timeElapsed; q.hp = 1; q.broke = undefined; }

// ---------- mejoras de las obras ----------
function obra_radio(o) { return (o[$ "expanded"] ?? false) ? 80 : (global.STRUCT_RADIUS[$ o.type] ?? 18); }
function obra_al_maximo(o) { return o.type == "turret" && org_mother(o.team).stage >= 4; }
function ojo_limite(a) { return global.ROLE_TUNING.engineer.heavyTeamMax + floor(runLv(a, "en_shop") / 2); }
function ojo_error(o, a) {
	var n = 0, al = org_alive(o.team), L = ojo_limite(a);
	for (var i = 0; i < array_length(al); i++) if (al[i][$ "guardian"] ?? false) n++;
	return n >= L ? "Límite de ojos defensores del equipo (" + string(L) + ")." : undefined;
}
function ojo_liberar(o, a) {
	var SB = global.SPECIAL_BUILDS.heavy, k = o.hp / o.maxHp;
	o.guardian = true; o._eye = ST.timeElapsed;
	o.maxHp = max(o.maxHp, round(SB.hp * (1 + global.ROLE_TUNING.engineer.hullPerLv * runLv(a, "en_hull")))); o.hp = o.maxHp * k; o._hp = o.hp;
	o.timer = 2;                                    // mientras sale el ojo
	spawnShockwave(o.x, o.y, 90, o.team == "ally" ? "#4fc1ee" : "#ff8a50");
}
function cup_error(team) {
	if (global.cup[$ team] != undefined) return "Tu equipo ya tiene una Cúpula.";
	return array_length(cup_torres(team)) < global.CUP_T.min ? "La Cúpula necesita 3 torres cerca de la Madre." : undefined;
}
function colonia_error(o) {
	var m = org_mother(o.team), al = ST.organs, E = "No hay sitio para ampliar la Colonia: necesita espacio alrededor.";
	if (point_distance(m.x, m.y, o.x, o.y) < m.radius + 70) return E;
	for (var i = 0; i < array_length(al); i++) if (al[i] != o && al[i].hp > 0 && point_distance(al[i].x, al[i].y, o.x, o.y) < 80 + obra_radio(al[i])) return E;
	return undefined;
}
function colonia_ampliar(o) { o.expanded = true; o.maxHp = round(o.maxHp * 1.2); o.hp *= 1.2; o._hp = o.hp; o.timer = 2; o._boca = 0; spawnShockwave(o.x, o.y, 170, "#f3c349"); }

/// Botones extra del panel del Ingeniero: [acción, nombre, coste]
function obra_acciones() {
	var o = global.org_sel, a = runPlayer(), C = global.CUP_T, out = [];
	if (o != undefined && obra_al_maximo(o)) {
		if (!(o[$ "guardian"] ?? false)) array_push(out, ["ojo", "Liberar ojo", C.ojo]);
		if (global.cup.ally == undefined) array_push(out, ["cup", "Cúpula", C.cupula]);
	}
	if (o != undefined && o.type == "colony" && !(o[$ "expanded"] ?? false)) array_push(out, ["amp", "Ampliar", C.ampliar]);
	if (global.org_rep >= 0 && a != undefined) array_push(out, ["rep", "Reparar", cup_coste(global.cup.ally.sec[global.org_rep])]);
	return out;
}
function obra_accion(p) {
	var o = global.org_sel, a = runPlayer(), w = org_store(), L = obra_acciones(), c = -1, e = undefined;
	for (var i = 0; i < array_length(L); i++) if (L[i][0] == p) c = L[i][2];
	if (c < 0 || a == undefined) return;
	if (p == "ojo") e = ojo_error(o, a); else if (p == "cup") e = cup_error("ally"); else if (p == "amp") e = colonia_error(o);
	if (e == undefined && (w == undefined || w.storedBiomass < c)) e = "El Almacén necesita " + string(c) + " de biomasa.";
	if (e != undefined) { pushToast(e); sfx_play("lose"); return; }
	w.storedBiomass -= c;
	switch (p) {
		case "ojo": ojo_liberar(o, a); addFloatingText(o.x, o.y - 100, "¡OJO LIBERADO!", "#4fc1ee"); break;
		case "cup": cup_crear("ally", 1); addFloatingText(o.x, o.y - 100, "¡CÚPULA LEVANTADA!", "#8cd9f8"); break;
		case "amp": colonia_ampliar(o); addFloatingText(o.x, o.y - 100, "¡COLONIA AMPLIADA!", "#f3c349"); break;
		case "rep": cup_reparar(global.cup.ally, global.org_rep); addFloatingText(a.x, a.y - 40, "¡ZONA REPARADA!", "#4ddb8f"); break;
	}
	gainXp(a, c * global.RUN_TUNING.xp.engineer.buildPerCost, "engineer");
	sfx_play("built");
}

// ---------- los bots Ingenieros ----------
/// Paga con su Almacén o, si no le llega, con la Madre (que siempre conserva algo para crecer)
function cup_pagar(a, c) {
	var w = getEngineerWarehouse(a), m = org_mother(a.team);
	if (w != undefined && w.storedBiomass >= c) { w.storedBiomass -= c; return true; }
	if (m.biomass >= c + 60) { m.biomass -= c; return true; }
	return false;
}
function cup_ia(a) {
	var team = a.team, m = org_mother(team), D = cup_activa(team), C = global.CUP_T, i;
	if (D != undefined) { var z = cup_rep_zona(D, a.x, a.y, C.alcanceRep); if (z >= 0 && cup_pagar(a, cup_coste(D.sec[z]))) cup_reparar(D, z); }
	if (ST.timeElapsed < global.cup_ia_t[$ team] || m.stage < 2 || dist(a.x, a.y, m.x, m.y) > 620) return;
	global.cup_ia_t[$ team] = ST.timeElapsed + 4;
	var yo = runPlayer();
	if (team == "ally" && yo != undefined && yo.role == "engineer") return;   // las mejoras las decide el jugador; el bot solo repara
	var al = org_alive(team), ojos = 0, libre = undefined;
	for (i = 0; i < array_length(al); i++) { var o = al[i];
		if (o.type == "colony" && !(o[$ "expanded"] ?? false) && colonia_error(o) == undefined && cup_pagar(a, C.ampliar)) { colonia_ampliar(o); rivalSay(a, "RIVAL: COLONIA AMPLIADA", "#f3c349"); return; }
		if (o.type == "turret") { if (o[$ "guardian"] ?? false) ojos++; else if (libre == undefined) libre = o; } }
	if (m.stage < 4) return;
	if (ojos > 0 && cup_error(team) == undefined && cup_pagar(a, C.cupula)) { cup_crear(team, 1); rivalSay(a, "RIVAL: CÚPULA", "#b092f7"); return; }
	if (libre != undefined && ojo_error(libre, a) == undefined && cup_pagar(a, C.ojo)) { ojo_liberar(libre, a); rivalSay(a, "RIVAL: OJO DEFENSOR", "#ff8a50"); }
}
/// Punto (por dentro) de la zona rota más cercana, si el bot puede pagarla
function cup_ia_meta(a) {
	var D = cup_activa(a.team);
	if (D == undefined) return undefined;
	var z = cup_rep_zona(D, a.x, a.y, 1100);
	if (z < 0 || D.sec[z].hp > .4) return undefined;
	var w = getEngineerWarehouse(a), c = cup_coste(D.sec[z]);
	if (!(w != undefined && w.storedBiomass >= c) && org_mother(a.team).biomass < c + 60) return undefined;
	var p = cup_punto(D.forma, (z + .5) / CUP_N * TAU, 0);
	return { x: lerp(D.forma.x, p[0], .88), y: lerp(D.forma.y, p[1], .88) };
}

// ---------- dibujo ----------
/// La rival se ve si se ve su Madre o alguna parte de su borde
function cup_se_ve(D) {
	if (D.team == "ally" || isPointVisibleToAlly(D.forma.x, D.forma.y)) return true;
	for (var i = 0; i < CUP_N; i++) { var p = cup_punto(D.forma, i / CUP_N * TAU, 0); if (isPointVisibleToAlly(p[0], p[1])) return true; }
	return false;
}
/// Huecos, poros, ondas y desgarro de este instante, listos para el shader
function cup_heridas(D, F, t) {
	var H = array_create(128, 0), W = array_create(16, 9), n = 0, nw = 0, fr = [0, 0, 1, -1], i, k, c, r;
	for (i = 0; i < CUP_N; i++) { var q = D.sec[i], a = (i + .5) / CUP_N * TAU;
		if (q.broke != undefined || (q.mend != undefined && t - q.mend < .9)) {
			r = q.broke != undefined ? .3 * (1 - power(1 - clamp((t - q.broke) / .32, 0, 1), 3)) : .3 * power(1 - (t - q.mend) / .9, 1.4);
			c = cup_dir(a, .13);
			if (n < 32) { H[n * 4] = c[0]; H[n * 4 + 1] = c[1]; H[n * 4 + 2] = c[2]; H[n * 4 + 3] = r; n++; }
		} else if (q.hp > 0 && q.hp < .85) for (k = 0; k < 1 + floor((1 - q.hp) * 4) && n < 32; k++) {     // la membrana se adelgaza antes de ceder
			c = cup_dir(a + (esc_h2(i, k, 21) - .5) * .45, .12 + esc_h2(i, k, 22) * .5);
			H[n * 4] = c[0]; H[n * 4 + 1] = c[1]; H[n * 4 + 2] = c[2];
			H[n * 4 + 3] = (.015 + .03 * (1 - q.hp)) * (.7 + .5 * esc_h2(i, k, 23)) * (1 + .12 * sin(t * 7 + k)); n++; }
		if (t >= q.ht && t - q.ht < .4 && nw < 4) { c = cup_superf(F, q.hx, q.hy); W[nw * 4] = c[0]; W[nw * 4 + 1] = c[1]; W[nw * 4 + 2] = c[2]; W[nw * 4 + 3] = (t - q.ht) / .4; nw++; }
	}
	if (D.caida != undefined) { var g = max(0, t - D.caida.t - .1) / CUP_POP; fr = [D.caida.o[0], D.caida.o[1], D.caida.o[2], g > 0 ? pi * 1.08 * power(g, 1.5) : -1]; }
	return { H: H, n: n, W: W, fr: fr };
}
function cup_u(n) { return shader_get_uniform(sh_cupula, n); }
/// Pinta una capa en su lienzo (un píxel por celda de 3 unidades)
function cup_capa(D, F, delante, t) {
	var bx = floor((F.x - F.rx - 18) / CUP_PX), by = floor((F.y - F.top - 18) / CUP_PX), w = ceil((F.rx * 2 + 42) / CUP_PX), h = ceil((F.top + F.down + 42) / CUP_PX), s = D.sf[delante];
	if (surface_exists(s) && (surface_get_width(s) != w || surface_get_height(s) != h)) surface_free(s);
	if (!surface_exists(s)) { s = surface_create(w, h); D.sf[delante] = s; }
	var c = D.team == "enemy" ? [255, 150, 160] : (global.CUP_COL[$ ST.mapTheme] ?? global.CUP_COL.abismo), k = .4 + .6 * (D.caida != undefined ? .6 : cup_vida(D)), Q = cup_heridas(D, F, t), wm = matrix_get(matrix_world);
	surface_set_target(s);
	matrix_set(matrix_world, matrix_build_identity());
	draw_clear_alpha(c_black, 0);
	gpu_set_blendenable(false);
	shader_set(sh_cupula);
	shader_set_uniform_f(cup_u("u_s"), F.rx, F.up, F.down, F.top);
	shader_set_uniform_f(cup_u("u_o"), bx * CUP_PX - F.x, by * CUP_PX - F.y, delante, t);
	shader_set_uniform_f(cup_u("u_c"), c[0] / 255, c[1] / 255, c[2] / 255, k);
	shader_set_uniform_f_array(cup_u("u_h"), Q.H);
	shader_set_uniform_f(cup_u("u_hn"), Q.n);
	shader_set_uniform_f_array(cup_u("u_w"), Q.W);
	shader_set_uniform_f(cup_u("u_f"), Q.fr[0], Q.fr[1], Q.fr[2], Q.fr[3]);
	draw_sprite_stretched(spr_esc_ruido, 0, 0, 0, w, h);
	shader_reset();
	gpu_set_blendenable(true);
	surface_reset_target();
	matrix_set(matrix_world, wm);
	D.box[delante] = [bx * CUP_PX, by * CUP_PX];
}
function cup_dot(xx, yy, a, col, n = 1) { esc_dot(round(xx / CUP_PX) * CUP_PX, round(yy / CUP_PX) * CUP_PX, n * CUP_PX, n * CUP_PX, col, a); }
/// delante = 0: antes de Madres, obras y criaturas · 1: por encima de todas
function cup_dibujar(delante) {
	static TM = ["ally", "enemy"];
	var t = ST.timeElapsed, cada = global.IS_TOUCH ? 3 : 2;
	for (var i = 0; i < 2; i++) { var D = global.cup[$ TM[i]];
		if (D == undefined || (D.caida != undefined && t - D.caida.t > CUP_FIN)) continue;
		var F = D.forma;
		if (abs(F.x - ST.camera.x) > view_w() / 2 / ST.camera.zoom + F.rx + 40 || abs(F.y - ST.camera.y) > view_h() / 2 / ST.camera.zoom + F.top + 40 || !cup_se_ve(D)) continue;
		if (t - D.t0 < .8) F = cup_crece(F, (t - D.t0) / .8);
		if (delante) D.n++;
		if (!surface_exists(D.sf[delante]) || D.n mod cada == delante) cup_capa(D, F, delante, t);
		var B = D.box[delante], lf = liftAt(D.forma.x, D.forma.y);
		gpu_set_blendmode_ext(bm_one, bm_inv_src_alpha);
		draw_surface_ext(D.sf[delante], B[0], B[1] - lf, CUP_PX, CUP_PX, 0, c_white, 1);
		cv_target_blend();
		if (delante) { cv_save(); cv_translate(0, -lf); cup_adornos(D, F, t); cv_restore(); }
	}
}
/// Burbujas que suben, umbrales de los huecos, gotas y derrumbe
function cup_adornos(D, F, t) {
	var C = D.team == "enemy" ? [255, 150, 160] : (global.CUP_COL[$ ST.mapTheme] ?? global.CUP_COL.abismo), col = esc_rgb(C), rojo = make_color_rgb(255, 110, 90), i, k, p, a, e, xx, yy, alto = cup_alto(F);
	if (D.caida == undefined) {
		var v = .4 + .6 * cup_vida(D);
		cup_dot(F.x - 3, F.y - alto - 3, v, c_white, 2);
		for (i = 0; i < 16; i++) { p = frac(t * .12 + i / 16); a = i * 2.4; e = p * 1.5; k = cup_punto(F, a, e); esc_bubble(esc_q(k[0]), esc_q(k[1]), 1 + i mod 3, col, sin(pi * p) * .8 * v); }
		for (i = 0; i < CUP_N; i++) { var q = D.sec[i];
			if (q.hp > 0) continue;
			for (k = 1; k < 24; k++) if ((k + floor(t * 8)) mod 4 <= 1) { p = cup_punto(F, (i + k / 24) / CUP_N * TAU, 0); cup_dot(p[0] - 1.5, p[1] - 1.5, .95, rojo, 2); }   // por aquí se entra
			for (k = 0; k < 2; k++) { p = cup_punto(F, (i + (k ? .96 : .04)) / CUP_N * TAU, 0); cup_dot(p[0] - 3, p[1] - 3, 1, col, 3); cup_dot(p[0], p[1], 1, c_white); cup_dot(p[0], p[1] - 12 - round(sin(t * 4 + i + k * 3)) * 3, .7, col); }
			var ed = q.broke != undefined ? t - q.broke : 9;
			if (ed > .8) continue;
			p = cup_punto(F, (i + .5) / CUP_N * TAU, .13);
			for (k = 0; k < 16; k++) { a = k / 16 * TAU + esc_h2(i, k, 31); e = 45 + 55 * esc_h2(k, i, 32);
				cup_dot(p[0] + cos(a) * (24 + e * ed), p[1] + sin(a) * (20 + e * ed * .7) + 150 * ed * ed, 1 - ed / .8, k mod 4 ? col : c_white, k mod 3 ? 1 : 2); }
		}
		return;
	}
	// derrumbe: el desgarro suelta gotas que caen, salpican, y algunas burbujas suben
	var O = D.caida.o;
	for (k = 0; k < 190; k++) {
		e = arcsin(esc_h2(k, 1, 33) * .97); a = k * 2.39996;
		var d = cup_dir(a, e), ang = arccos(clamp(d[0] * O[0] + d[1] * O[1] + d[2] * O[2], -1, 1)), edad = t - D.caida.t - .1 - CUP_POP * power(ang / (pi * 1.08), 1 / 1.5);
		if (edad < 0) continue;
		p = cup_punto(F, a, e);
		if (k mod 9 == 0) { if (edad < .8) esc_bubble(esc_q(p[0] + sin(edad * 8 + k) * 5), esc_q(p[1] - 38 * edad), 1 + k mod 3, col, .9 * (1 - edad / .8)); continue; }
		var cae = sqrt(max(4, alto * sin(e)) / 260), dx = cos(a) * 22, suelo = F.y + sin(a) * (sin(a) < 0 ? F.up : F.down) * cos(e) * 1.05;
		if (edad < cae) { cup_dot(p[0] + dx * edad, p[1] + 260 * edad * edad, .95, col, k mod 5 ? 1 : 2); if (edad > .12) cup_dot(p[0] + dx * (edad - .03), p[1] + 260 * edad * edad - 13 * edad, .4, col); }
		else if (edad - cae < .3) { var s = (edad - cae) / .3; xx = p[0] + dx * cae; yy = suelo;
			cup_dot(xx - 3 - 10 * s, yy - 9 * sin(s * pi), 1 - s, col); cup_dot(xx + 3 + 10 * s, yy - 9 * sin(s * pi), 1 - s, col); cup_dot(xx, yy, .6 * (1 - s), col); }
	}
}
