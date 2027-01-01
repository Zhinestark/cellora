/// scr_organismo — Organismo del Ingeniero (modules/organism.js): perímetro de torres, red de conductos
/// y mejoras por partes (Núcleo, Membrana, Filamentos). Más las reglas de sitio del centinela (1.9.64).

global.ORG_T = { zone: 420, cover: 230, coverFil: 40, coverStage: 20, link: 260, linkFil: 50, guard: 0.2, guardLv: 0.08, max: 3, cost: 40, colonyEvery: 14, colonyCost: 15 };
global.ORG_PARTS = [["core", "Núcleo"], ["mem", "Membrana"], ["fil", "Filamentos"]];
global.ORG_STAGES = ["INICIAL", "DESARROLLO", "EXPANSIÓN", "MADUREZ"];
global.org_stage = { ally: 1, enemy: 1 };
global.org_cache = { ally: undefined, enemy: undefined };
global.org_sel = undefined;
global.org_rep = -1;      // zona de la Cúpula que el Ingeniero puede reparar desde donde está

function org_reset() { cup_reset(); suelo_reset(); global.org_rep = -1; global.org_stage = { ally: 1, enemy: 1 }; global.org_cache = { ally: undefined, enemy: undefined }; global.org_sel = undefined; }
function org_lv(o, p) { var ps = sget(o, "parts", undefined); return ps != undefined ? sget(ps, p, 0) : 0; }
function org_tower(o) { return o.type == "turret"; }
function org_alive(team) { var out = []; for (var i = 0, _q1 = ST.organs; i < array_length(_q1); i++) { var o = _q1[i]; if (o.team == team && o.hp > 0) array_push(out, o); } return out; }
function org_radius(o) { var T = global.ORG_T; return (T.cover + T.coverFil * org_lv(o, "fil") + T.coverStage * (global.org_stage[$ o.team] - 1)) * ((o[$ "_en"] ?? false) ? global.CUP_T.abre : 1); }
function org_mother(team) { return team == "enemy" ? ST.enemyMother : ST.allyMother; }
/// Con la Cúpula en pie las torres se abren y el área crece con ellas
function org_zone(team) { return (global.ORG_T.zone + 20 * (global.org_stage[$ team] - 1)) * (cup_activa(team) != undefined ? global.CUP_T.abre : 1); }
function org_home(team, xx, yy) { var m = org_mother(team); return dist(m.x, m.y, xx, yy) <= org_zone(team); }
function org_perimeter(o) { return org_tower(o) && org_home(o.team, o.x, o.y); }
function org_covered(team, xx, yy) {
	if (!org_home(team, xx, yy)) return false;
	var al = org_alive(team);
	for (var i = 0; i < array_length(al); i++) if (org_perimeter(al[i]) && dist(al[i].x, al[i].y, xx, yy) <= org_radius(al[i])) return true;
	return false;
}
/// El organismo crece alrededor de la Madre; el Almacén es la semilla y no necesita torre.
function org_place_error(type, xx, yy) {
	if (sget(global.tut, "active", false) || org_tower({ type: type })) return undefined;
	if (!org_home("ally", xx, yy)) return "Tu organismo crece alrededor de la Madre: construye más cerca de ella.";
	return (type == "warehouse" || org_covered("ally", xx, yy)) ? undefined : "Fuera del área protegida: rodéala primero con una torre.";
}
/// Red: las torres son la base; cada órgano protegido se une al nodo conectado más cercano (primero la Madre).
function org_network(team) {
	var alls = org_alive(team), m = org_mother(team), T = global.ORG_T;
	var net = [m], rest = [];
	for (var i = 0; i < array_length(alls); i++) { var o = alls[i]; o._from = undefined; o._linked = org_perimeter(o); if (o._linked) array_push(net, o); }
	for (var j = 0; j < array_length(alls); j++) if (!org_tower(alls[j]) && org_covered(team, alls[j].x, alls[j].y)) array_push(rest, alls[j]);
	var grew = true;
	while (grew) {
		grew = false;
		for (var k = 0; k < array_length(rest); k++) { var o2 = rest[k];
			if (o2._linked) continue;
			var from = undefined, bd = 1000000000;
			if (dist(m.x, m.y, o2.x, o2.y) <= T.link) from = m;
			else for (var q = 0; q < array_length(net); q++) { var n = net[q];
				var reach = T.link + T.linkFil * max(org_lv(n, "fil"), org_lv(o2, "fil")), dd = dist(n.x, n.y, o2.x, o2.y);
				if (dd <= reach && dd < bd) { bd = dd; from = n; } }
			if (from != undefined) { o2._from = from; o2._linked = true; array_push(net, o2); grew = true; }
		}
	}
	array_delete(net, 0, 1);
	return net;
}
function org_cached(team) {
	var c = global.org_cache[$ team], t = ST.timeElapsed;
	if (c == undefined || c.list != ST.organs || c.n != array_length(ST.organs) || abs(t - c.t) >= 0.25) {
		var net = org_network(team), alls = org_alive(team);
		for (var i = 0; i < array_length(alls); i++) alls[i]._cov = org_covered(team, alls[i].x, alls[i].y);
		c = { list: ST.organs, n: array_length(ST.organs), t: t, net: net, alls: alls };
		global.org_cache[$ team] = c;
	}
	return c;
}
function org_tick(dt) {
	var teams = ["ally", "enemy"], T = global.ORG_T;
	cup_tick();
	for (var ti = 0; ti < 2; ti++) {
		var team = teams[ti], c0 = org_cached(team), net = [], organs = [], mine = c0.alls;
		for (var i = 0; i < array_length(c0.net); i++) if (c0.net[i].hp > 0) { array_push(net, c0.net[i]); if (!org_tower(c0.net[i])) array_push(organs, c0.net[i]); }
		var levels = 0;
		for (var j = 0; j < array_length(net); j++) levels += org_lv(net[j], "core") + org_lv(net[j], "mem") + org_lv(net[j], "fil");
		var no = array_length(organs);
		var s = (no >= 3 && levels >= 10) ? 4 : ((no >= 2 && levels >= 4) ? 3 : (no > 0 ? 2 : 1));
		if (team == "ally" && s > global.org_stage[$ team]) pushToast("Tu organismo alcanza la fase " + global.ORG_STAGES[s - 1] + ".");
		global.org_stage[$ team] = s;
		for (var k = 0; k < array_length(mine); k++) { var o = mine[k];
			// protección del perímetro + membrana: devuelve parte del daño recibido desde el último paso
			var guard = sget(o, "_cov", false) ? T.guard + T.guardLv * org_lv(o, "mem") : 0;
			if ((o[$ "_en"] ?? false) && cup_activa(team) != undefined) guard += global.CUP_T.guardia;
			if (o[$ "_hp"] != undefined && o.hp < o._hp) o.hp += (o._hp - o.hp) * guard;
		}
		var store = undefined, heals = [], cols = [];
		for (var q = 0; q < no; q++) { var og = organs[q]; if (og.type == "warehouse" && store == undefined) store = og; if (og.type == "heal") array_push(heals, og); if (og.type == "colony") array_push(cols, og); }
		for (var k2 = 0; k2 < array_length(mine); k2++) { var o3 = mine[k2];
			if (o3.hp < o3.maxHp) {   // el órgano curativo conectado también regenera estructuras a su alcance
				for (var h = 0; h < array_length(heals); h++) if (heals[h] != o3 && dist(heals[h].x, heals[h].y, o3.x, o3.y) < org_reach(heals[h])) { o3.hp = min(o3.maxHp, o3.hp + 4 * dt); break; }
			}
			o3._hp = o3.hp;
		}
		for (var ci = 0; ci < array_length(cols); ci++) { var c = cols[ci];
			c._prod = sget(c, "_prod", 0) + dt * (1 + 0.25 * org_lv(c, "core"));
			var fromStore = store != undefined && store.storedBiomass >= T.colonyCost;
			if (c._prod < T.colonyEvery || !(fromStore || (team == "enemy" && org_mother(team).biomass >= T.colonyCost))) continue;
			var free = 0;
			for (var mm = 0, _q2 = ST.minions; mm < array_length(_q2); mm++) if (_q2[mm].team == team && _q2[mm].squadOwnerId == undefined) free++;
			if (free >= 16) continue;
			c._prod = 0;
			if (fromStore) store.storedBiomass -= T.colonyCost; else org_mother(team).biomass -= T.colonyCost;
			spawnAuxMinion(c);
		}
		if (store == undefined) continue;
		// Recolector: sus nodos cercanos a la red aportan lo que ya tienen guardado
		for (var ni = 0, _q3 = ST.collectors; ni < array_length(_q3); ni++) { var nd = _q3[ni];
			if (nd.team != team || !(nd.stock > 0)) continue;
			var near = false;
			for (var z = 0; z < array_length(net) && !near; z++) if (dist(net[z].x, net[z].y, nd.x, nd.y) <= T.link) near = true;
			if (!near) continue;
			var mv = min(nd.stock, 1.5 * dt, store.capacity - store.storedBiomass);
			if (mv > 0) { nd.stock -= mv; store.storedBiomass += mv; }
		}
	}
	org_panel_update();
}
function org_power(o) { return 1 + 0.15 * org_lv(o, "core"); }
function org_reach(o) { return 190 + 35 * org_lv(o, "fil"); }
/// Explorador: una baliza aliada dentro del perímetro da a las torres más alcance
function org_range(o) {
	for (var i = 0, _q4 = ST.beacons; i < array_length(_q4); i++) { var b = _q4[i]; if (sget(b, "team", "ally") == o.team && org_covered(o.team, b.x, b.y)) return 1.15; }
	return 1;
}
function org_draw() {
	cv_save();
	for (var i = 0, _q5 = ST.organs; i < array_length(_q5); i++) { var o = _q5[i];
		if (o.hp <= 0 || (o.team == "enemy" && !isPointVisibleToAlly(o.x, o.y))) continue;
		var rgb = o.team == "enemy" ? "255,87,109" : "77,219,190", r = org_radius(o);
		if (org_tower(o) && inViewPad(o.x, o.y, r)) {
			cv_fill_style("rgba(" + rgb + ",.045)"); cv_stroke_style("rgba(" + rgb + ",.3)"); cv_line_width(2); cv_line_dash([3, 9]);
			cv_begin(); cv_arc(o.x, o.y, r, 0, TAU); cv_fill(); cv_stroke(); cv_line_dash([]);
		}
	}
	cv_restore();
}
// ---------- panel de mejoras: aparece junto a una obra propia ----------
function org_store() { var al = org_alive("ally"); for (var i = 0; i < array_length(al); i++) if (al[i].type == "warehouse") return al[i]; return undefined; }
function org_panel_update() {
	var a = (ST.mode == "playing" && ST.runPick == undefined) ? runPlayer() : undefined;
	global.org_sel = undefined; global.org_rep = -1;
	if (a == undefined || a.role != "engineer" || a.respawnTimer > 0) return;
	var al = org_alive("ally"), bd = 90;
	for (var i = 0; i < array_length(al); i++) { var d = dist(al[i].x, al[i].y, a.x, a.y); if (d < bd) { bd = d; global.org_sel = al[i]; } }
	global.org_rep = cup_rep_zona(global.cup.ally, a.x, a.y, global.CUP_T.alcanceRep);
}
function org_upgrade(p) {
	if (p != "core" && p != "mem" && p != "fil") { obra_accion(p); return; }
	var o = global.org_sel, w = org_store();
	if (o == undefined || o.hp <= 0) return;
	var n = org_lv(o, p), cost = global.ORG_T.cost * (n + 1);
	if (n >= global.ORG_T.max) return;
	if (w == undefined || w.storedBiomass < cost) { pushToast("El Almacén necesita " + string(cost) + " de biomasa."); return; }
	w.storedBiomass -= cost;
	if (o[$ "parts"] == undefined) o.parts = {};
	o.parts[$ p] = n + 1;
	if (o.type == "warehouse" && p == "core") o.capacity += 150;
	spawnShockwave(o.x, o.y, 60, "#4ddbbe"); sfx_play("built");
}
/// Dibuja el panel (HUD, coordenadas de pantalla): fase · conectada/aislada + 3 mejoras y, debajo, lo que se puede hacer con esa obra.
function org_panel_boton(bx, by, bw, bh, l1, l2, act, fuerte) {
	cv_fill_style(fuerte ? "#1d4a63" : "#123a40"); cv_fill_rect(bx, by, bw, bh);
	cv_stroke_style(fuerte ? "#8cd9f8" : "#6bd3c7"); cv_line_width(1); cv_stroke_rect(bx + 0.5, by + 0.5, bw - 1, bh - 1);
	cv_fill_style("#e7ffef"); cv_text_align("center"); cv_text_baseline("middle");
	cv_fill_text(l1, bx + bw / 2, by + 13);
	cv_fill_text(l2, bx + bw / 2, by + 28);
	ui_btn(bx, by, bw, bh, "orgup:" + act);
}
/// Arriba del panel en táctil: bajo el engranaje, la tarjeta del rival y el texto de objetivo
function org_panel_y() {
	var p = runPlayer(), y0 = round(98 * hud_k());
	return p != undefined && hud_pill_visible(p) ? max(y0, max(hud_techo(), rival_hueco()) + 25) : y0;
}
function org_panel_draw() {
	var o = global.org_sel, A = (o != undefined || global.org_rep >= 0) ? obra_acciones() : [], na = array_length(A);
	if (o == undefined && na == 0) return;
	var T = global.ORG_T, bw = 118, bh = 40, gap = 6, y0 = round(view_h() * 0.18), tc = global.IS_TOUCH, izq = tc ? 176 * hud_k() : 0;   // en táctil: el nombre encima y el panel entre el minimapa y los mandos
	if (tc) y0 = org_panel_y();
	cv_font("silkb", tc ? 9 : 11); if (tc) bw = 90;
	for (var j = 0; j < 3; j++) bw = max(bw, ceil(cv_measure_text(global.ORG_PARTS[j][1] + " 0/" + string(T.max))) + (tc ? 8 : 14));   // que quepa el nombre más largo
	for (var j2 = 0; j2 < na; j2++) bw = max(bw, ceil(cv_measure_text(A[j2][1])) + (tc ? 8 : 14));
	if (o != undefined) {
		var label = global.ORG_STAGES[global.org_stage.ally - 1] + " · " + (sget(o, "_linked", false) ? "conectada" : "aislada");
		var lw = cv_measure_text(label) + 12, sup = tc ? 18 : 0; if (tc) lw = 0;
		var W = lw + 3 * (bw + gap) + 6, H = bh + 12 + sup, x0 = round(max(izq, view_w() / 2 - W / 2));
		cv_fill_style("rgba(9,24,28,.9)"); cv_fill_rect(x0, y0, W, H);
		cv_stroke_style("#4ddbbe"); cv_line_width(2); cv_stroke_rect(x0 + 1, y0 + 1, W - 2, H - 2);
		cv_fill_style("#e7ffef"); cv_text_align("left"); cv_text_baseline("middle");
		cv_fill_text(label, x0 + 8, tc ? y0 + 14 : y0 + H / 2);
		for (var i = 0; i < 3; i++) { var p = global.ORG_PARTS[i], n = org_lv(o, p[0]);
			org_panel_boton(x0 + lw + 6 + i * (bw + gap), y0 + 6 + sup, bw, bh, p[1] + " " + string(n) + "/" + string(T.max), n < T.max ? string(T.cost * (n + 1)) + " bio" : "máx.", p[0], false); }
		y0 += H + 6;
	}
	if (na == 0) return;
	var W2 = na * (bw + gap) + 6, x2 = round(max(izq, view_w() / 2 - W2 / 2));
	cv_fill_style("rgba(9,24,38,.92)"); cv_fill_rect(x2, y0, W2, bh + 12);
	cv_stroke_style("#4fc1ee"); cv_line_width(2); cv_stroke_rect(x2 + 1, y0 + 1, W2 - 2, bh + 10);
	for (var k = 0; k < na; k++) org_panel_boton(x2 + 6 + k * (bw + gap), y0 + 6, bw, bh, A[k][1], string(A[k][2]) + " bio", A[k][0], true);
}

// ---------- reglas de sitio: obras, centinela y sus ojos ----------
function overlapsStructure(type, xx, yy) {
	var r = global.STRUCT_RADIUS[$ type] ?? 18;
	for (var i = 0, _q6 = ST.organs; i < array_length(_q6); i++) { var o = _q6[i];
		if (o.hp > 0 && dist(o.x, o.y, xx, yy) < r + obra_radio(o) + 16) return true; }
	return false;
}
function beaconEyes(xx, yy, radius) {
	var n = max(6, round(TAU * radius / 140)), out = array_create(n);
	for (var i = 0; i < n; i++) out[i] = { x: xx + cos(i / n * TAU) * radius, y: yy + sin(i / n * TAU) * radius };
	return out;
}
function onBeaconEye(xx, yy, r) {
	for (var i = 0, _q7 = ST.beacons; i < array_length(_q7); i++) { var b = _q7[i], E = beaconEyes(b.x, b.y, b.radius);
		for (var j = 0; j < array_length(E); j++) if (dist(xx, yy, E[j].x, E[j].y) < r + 10) return true; }
	return false;
}
/// Construcciones, órganos, Madres y otros centinelas
function spotTaken(xx, yy, r) {
	for (var i = 0, _q8 = ST.organs; i < array_length(_q8); i++) { var o = _q8[i];
		if (o.hp > 0 && dist(xx, yy, o.x, o.y) < max(obra_radio(o), 44) + r) return true; }
	for (var j = 0, _q9 = ST.collectors; j < array_length(_q9); j++) if (dist(xx, yy, _q9[j].x, _q9[j].y) < 40 + r) return true;
	var moms = [ST.allyMother, ST.enemyMother];
	for (var k = 0; k < 2; k++) { var m = moms[k]; if (m != undefined && !sget(m, "burst", false) && dist(xx, yy, m.x, m.y) < m.radius + r) return true; }
	for (var q = 0, _q10 = ST.beacons; q < array_length(_q10); q++) if (dist(xx, yy, _q10[q].x, _q10[q].y) < 46 + r) return true;
	return false;
}
function beaconSpot(xx, yy, radius) {
	var L = ST.beacons, inside = false;
	for (var i = 0; i < array_length(L); i++) if (dist(xx, yy, L[i].x, L[i].y) < max(L[i].radius, radius)) inside = true;
	var E = beaconEyes(xx, yy, radius), anyBad = false;
	for (var e = 0; e < array_length(E); e++) {
		var bad = spotTaken(E[e].x, E[e].y, 3) || solids_blocked(E[e].x, E[e].y, 3, false);
		for (var b = 0; b < array_length(L) && !bad; b++) { var OE = beaconEyes(L[b].x, L[b].y, L[b].radius);
			for (var oe = 0; oe < array_length(OE); oe++) if (dist(E[e].x, E[e].y, OE[oe].x, OE[oe].y) < 24) { bad = true; break; } }
		E[e].bad = bad;
		if (bad) anyBad = true;
	}
	var body = spotTaken(xx, yy, 46);
	return { eyes: E, error: inside ? "No puedes poner un centinela dentro del área de otro." : (body ? "Ahí ya hay algo construido." : (anyBad ? "Un ojo del centinela choca con algo: elige otro sitio." : "")) };
}
/// El centinela patrulla dentro de su área (px, py = dónde se ve); se cierra al recibir daño.
function patrolBeacon(bc, dt) {
	if (bc[$ "px"] == undefined) { bc.px = bc.x; bc.tx = bc.x; bc.py = bc.y; bc.ty = bc.y; bc.wait = 1; bc.idle = 0; bc.moving = false; bc.dir = "S"; }
	bc.moving = false;
	if (sget(bc, "closed", false)) return;
	var dx = bc.tx - bc.px, dy = bc.ty - bc.py, d = point_distance(0, 0, dx, dy);
	if (d < 2) {
		bc.wait -= dt;
		if (bc.wait > 0) return;
		var a = random(TAU), r = sqrt(random(1)) * bc.radius * 0.6;
		bc.tx = bc.x + cos(a) * r; bc.ty = bc.y + sin(a) * r;
		bc.wait = 1 + random(2); bc.idle = irandom(2);
		return;
	}
	var stp = min(d, 40 * dt);
	var nx = bc.px + dx / d * stp, ny = bc.py + dy / d * stp, crowd = false;
	for (var i = 0, _q11 = ST.beacons; i < array_length(_q11); i++) { var o = _q11[i];
		if (o == bc) continue;
		var ox = o[$ "px"] ?? o.x, oy = o[$ "py"] ?? o.y;
		if (dist(nx, ny, ox, oy) < 150 && dist(nx, ny, ox, oy) < dist(bc.px, bc.py, ox, oy)) { crowd = true; break; } }
	if (crowd || (solids_blocked(nx, ny, 30, true) && !solids_blocked(bc.px, bc.py, 30, true))) { bc.tx = bc.px; bc.ty = bc.py; bc.wait = 0.2; return; }
	bc.px = nx; bc.py = ny; bc.moving = true;
	bc.dir = abs(dx) > abs(dy) ? (dx > 0 ? "E" : "O") : (dy > 0 ? "S" : "N");
}
function spawnAuxMinion(org) {
	ST.minionSeq++;
	var p = colonia_salida(org);
	array_push(ST.minions, minion_new(p[0], p[1], org.team));
}
