/// scr_rival — Tarjeta del rival en combate (1.9.184): retrato, nivel, vida y datos de la última unidad con la que pelea el jugador.
/// Mientras se ve, la barra de Madres se corre a la derecha; si no cabe, la tarjeta baja debajo de ella.

#macro RIVAL_DURA 3
#macro RIVAL_FIJO 0.8
global.rival = { u: undefined, tipo: "", at: -9, cola: 1, visto: undefined, barra: undefined, bajo: 0, t: 0, izq: 0, lim: 9999 };

/// El jugador golpea a u o u golpea al jugador. tipo: agent, mob, contam, minion, mother
function rival_golpe(tipo, u) {
	var R = global.rival, now = ST.timeElapsed;
	if (u == undefined) return;
	if (R.u != undefined && u != R.u && R.u.hp > 0 && now >= R.at && now - R.at < RIVAL_FIJO) return;   // no saltar de uno a otro
	R.u = u; R.tipo = tipo; R.at = now;
}
function rival_activo() {
	var R = global.rival, u = R.u, p = runPlayer(), t = ST.timeElapsed;
	if (u == undefined) return false;
	if (ST.mode != "playing" || t < R.at || t - R.at > (u.hp > 0 ? RIVAL_DURA : 0.7) || p == undefined || p.respawnTimer > 0 || dist(u.x, u.y, p.x, p.y) > 900
		|| (u.hp > 0 && R.tipo != "mother" && sget(u, "team", "") != "ally" && !isPointVisibleToAlly(u.x, u.y))) { R.u = undefined; return false; }
	return true;
}
function rival_datos() {
	var u = global.rival.u;
	switch (global.rival.tipo) {
		case "agent": return { n: u.name, lv: sget(u, "raceLvl", 1), atk: u.bulletDmg, def: 0, vel: u.baseSpeed };
		case "mother": return { n: "CÉLULA MADRE ENEMIGA", lv: u.stage, atk: 0, def: 0, vel: 0 };
		case "minion": return { n: "VIRUS", lv: 0, atk: 0, def: 0, vel: 0 };
		case "contam": return { n: "Contaminado", lv: 0, atk: u.atk, def: 0, vel: 0 };
	}
	var at = sget(u, "bulletDmg", 0) ?? 0;
	return { n: u.name, lv: 0, atk: at > 0 ? at : (sget(u, "contact", 0) ?? 0), def: mobArmor(u), vel: u.speed };
}
/// Retrato de radio r centrado en (X, Y): el mismo arte que en el mundo
function rival_retrato(X, Y, r) {
	var R = global.rival, u = R.u, t = ST.timeElapsed, k = r / max(1, u.radius);
	cv_save(); cv_translate(X, Y);
	switch (R.tipo) {
		case "agent":
			if (u.team == "enemy") drawUnitLook(u[$ "_look"] ?? global.VIRUS_LOOK_IDS[unitNumber(u.id) mod array_length(global.VIRUS_LOOK_IDS)], 0, 0, r, t, u.anim);
			else drawPolishedPixelCell(0, 0, r, u.custom, 0, t, { anim: u.anim, isEnemy: false });
			break;
		case "mother":
			drawPolishedPixelCell(0, 2, r, { race: "amoeba", skin: u.stage >= 4 ? "crown" : "classic", colorId: "race" }, 0, t, { anim: { bobPhase: u.breathePhase * 0.45, hitFlash: u.hitFlash, isBlinking: false }, isEnemy: true,
				paletteOverride: { main: "#ff576d", shade: "#9f122e", highlight: "#faa7af", halo: "#ff576d", cheek: "#e11d38" } });
			break;
		case "minion": drawUnitLook(u[$ "stats"] != undefined ? u.stats.look : minionLook(u), 0, 0, r, t); break;
		case "contam":
			var sp = global.cont_species[$ u.type];
			if (sp != undefined) cont_art(0, { ref: sp.ref, r: r, name: "idle", i: 0, n: global.CONT_ANIM.idle.frames, q: 0, side: 1, boss: false });
			break;
		default:
			if (u.type == "invader") drawHabitatParasite({ x: 0, y: 0, angle: 0, kind: u.kind, size: r, color: u.color, anim: u.anim, boss: sget(u, "boss", false), noBar: true }, t);
			else if (u[$ "apex"] ?? false) { cv_scale(k * 0.75, k * 0.75); cv_translate(-u.x, -u.y); apex_draw(u, t); }
			else if (fau_de_mob(u) != "") fau_dibujar(fau_de_mob(u), "libre", r, 0, t, u.anim.hitFlash > 0);
			else drawWildBeast(u.art ?? (u.type == "macrophage" ? "wild_macrophage" : (u.type == "protozoa" ? "wild_protozoa" : "wild_bacteria")), r, u.palette.main, u.anim.hitFlash > 0, t);
	}
	cv_restore();
}
/// Sitio de la barra de Madres (ancho tw) en una pantalla de ancho W: [x, escala]. izq = borde derecho de las caras del equipo; lim = borde izquierdo de los botones de arriba
function rival_barra(W, tw, lim, izq) {
	var R = global.rival, e0 = clamp((lim - izq) / tw, 0.6, 1), x0 = round(max(izq, min(W / 2 - tw / 2, lim - tw * e0))), meta = [x0, e0];
	R.bajo = 0; R.izq = izq; R.lim = lim;
	if (rival_activo()) {
		var left = W / 2 + 125 + 12, s = min(1, (lim - left) / tw);
		if (s >= 0.6 && W / 2 - 125 >= izq) meta = [left, s]; else R.bajo = 34;
	}
	if (R.barra == undefined) R.barra = [x0, e0];
	for (var i = 0; i < 2; i++) { R.barra[i] += (meta[i] - R.barra[i]) * 0.4; if (abs(R.barra[i] - meta[i]) < (i == 0 ? 1 : 0.01)) R.barra[i] = meta[i]; }
	return R.barra;
}
/// Alto que ocupa la tarjeta desde arriba (0 si no se ve): lo demás de arriba al centro baja para no taparla
function rival_hueco() { return global.rival.u == undefined ? 0 : (global.rival.bajo + 60) * hud_k(); }
function rival_draw(W) {
	var R = global.rival, dt = clamp((current_time - R.t) / 1000, 0, 0.1);
	R.t = current_time;
	if (!rival_activo()) { R.visto = undefined; return; }
	if (!hud_prefs().versus) R.bajo = 0;
	var u = R.u, I = rival_datos(), tope = max(1, u.maxHp), hp = max(0, u.hp), f = clamp(hp / tope, 0, 1);
	var X = R.bajo > 0 ? round(max(R.izq, min(W / 2 - 125, R.lim - 250))) : round(W / 2 - 125), Y = 4 + R.bajo;
	if (R.visto != u) { R.visto = u; R.cola = f; }
	R.cola = R.cola > f ? max(f, R.cola - dt * max(0.25, (R.cola - f) * 3)) : f;
	// datos
	fill_r(X + 42, Y + 1, 208, 50, "#0a0706"); fill_r(X + 42, Y + 3, 206, 46, "#c29a4b"); fill_r(X + 42, Y + 5, 204, 42, "#120d0a");
	cr_plain(I.n, X + 56, Y + 13, "#ffc9c5", 12, "left", "middle", "lilita", 186);
	fill_r(X + 54, Y + 20, 188, 15, "#0a0706"); fill_r(X + 55, Y + 21, 186, 13, "#2a0d0d");
	if (R.cola > f) fill_r(X + 55, Y + 21, 186 * R.cola, 13, "#ffe0a0");
	if (f > 0) { fill_r(X + 55, Y + 21, 186 * f, 13, "#c8302a"); fill_r(X + 55, Y + 21, 186 * f, 5, "#ee5a4c"); fill_r(X + 55, Y + 31, 186 * f, 3, "#8f1f1c"); }
	ui_text_sh(string(ceil(hp)) + "/" + string(round(tope)), X + 148, Y + 24, "#ffffff", 7.4, "center");
	var s = "";
	if (I.atk > 0) s += tr("ATAQUE") + " " + string(round(I.atk)) + "   ";
	if (I.def > 0) s += tr("DEFENSA") + " " + string(round(I.def)) + "   ";
	if (I.vel > 0) s += tr("VELOCIDAD") + " " + string(round(I.vel));
	cr_crudo(s, X + 56, Y + 41, "#e9dcc0", 10, "left", "middle", "lilita", 186);
	// retrato
	var cx = X + 26, cy = Y + 26;
	cv_fill_style("#0a0706"); cv_circle(cx, cy, 27); cv_fill_style("#c29a4b"); cv_circle(cx, cy, 25); cv_fill_style("#3a0b0e"); cv_circle(cx, cy, 23); cv_fill_style("#7a1d1c"); cv_circle(cx, cy, 15);
	rival_retrato(cx, cy, 13);
	if (I.lv > 0) { fill_r(cx - 9, cy + 17, 18, 13, "#c29a4b"); fill_r(cx - 8, cy + 18, 16, 11, "#120d0a"); ui_text(string(I.lv), cx, cy + 24, "#ffffff", 7, "center", "ps2p", "middle"); }
}
