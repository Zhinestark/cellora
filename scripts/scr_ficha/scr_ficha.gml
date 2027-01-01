// =====================================================================================
// FICHA DE PERSONAJE Y BUILDS: resumen, estadísticas, habilidades y builds (19 puntos, 5 por mejora, 3 habilidades)
// =====================================================================================
#macro BUILD_MAX 19
global.FIC_ROLES = ["hunter", "harvester", "scout", "engineer"];
global.FIC_NOM = { hunter: "Cazador", harvester: "Recolector", scout: "Explorador", engineer: "Ingeniero", stats: "Atributos" };
global.FIC_COL = { hunter: "#bd7a84", harvester: "#7aab91", scout: "#7d9fba", engineer: "#9b8dbd" };
global.FIC_BALA = { amoeba: "#ff8fa9", virus: "#4ddb8f", fungus: "#b092f7", parasite: "#f3c349", leukocyte: "#8cd9f8" };

function org_nombre(sid) { var o = global.ORGANOS[$ sid]; return o != undefined ? o.n : sid; }
function org_efecto(sid, l) { var o = global.ORGANOS[$ sid]; return (o != undefined && l > 0) ? o.l + ": " + o.v[clamp(l, 1, 5) - 1] : ""; }
function build_es_hab(sid) { return string_copy(sid, 1, 3) != "st_"; }

// ---------- builds guardadas: { eq: { rol: id }, mine: { rol: [{ id, n, lv: [[mejora, nivel]] }] } } ----------
function build_datos() {
	var B = PF[$ "builds"];
	if (!is_struct(B)) { B = { eq: {}, mine: {} }; PF.builds = B; }
	if (!is_struct(B[$ "eq"])) B.eq = {};
	if (!is_struct(B[$ "mine"])) B.mine = {};
	return B;
}
/// Deja la build dentro de las reglas aunque el archivo guardado venga tocado
function build_limpia(lv) {
	var out = [], tot = 0, hab = 0, ya = {};
	if (!is_array(lv)) return out;
	for (var i = 0; i < array_length(lv); i++) { var e = lv[i];
		if (!is_array(e) || array_length(e) < 2 || !is_string(e[0]) || !is_numeric(e[1]) || global.ORGANOS[$ e[0]] == undefined || ya[$ e[0]] != undefined) continue;
		var n = min(5, floor(e[1]), BUILD_MAX - tot);
		if (n < 1 || (build_es_hab(e[0]) && hab >= 3)) continue;
		if (build_es_hab(e[0])) hab++;
		ya[$ e[0]] = true; tot += n; array_push(out, [e[0], n]); }
	return out;
}
function build_mias(rol) {
	var M = build_datos().mine, L = M[$ rol];
	if (!is_array(L)) { L = []; M[$ rol] = L; }
	for (var i = array_length(L) - 1; i >= 0; i--) if (!is_struct(L[i]) || !is_string(L[i][$ "id"]) || !is_string(L[i][$ "n"]) || array_length(build_limpia(L[i][$ "lv"])) == 0) array_delete(L, i, 1);
	return L;
}
function build_todas(rol) { return array_concat(global.BUILDS_LISTAS[$ rol] ?? global.BUILDS_LISTAS.hunter, build_mias(rol)); }
function build_busca(rol, bid) { var L = build_todas(rol); for (var i = 0; i < array_length(L); i++) if (L[i].id == bid) return L[i]; return undefined; }
function build_equipada(rol) { var b = build_busca(rol, build_datos().eq[$ rol] ?? "s0"); if (b == undefined) b = (global.BUILDS_LISTAS[$ rol] ?? global.BUILDS_LISTAS.hunter)[0]; return b; }
function build_nivel(lv, sid) { for (var i = 0; i < array_length(lv); i++) if (lv[i][0] == sid) return lv[i][1]; return 0; }
function build_gasto(lv) { var s = 0; for (var i = 0; i < array_length(lv); i++) s += lv[i][1]; return s; }
function build_habs(lv) { var s = 0; for (var i = 0; i < array_length(lv); i++) if (build_es_hab(lv[i][0])) s++; return s; }

// ---------- abrir y acciones ----------
function ficha_abrir(tab = 0) {
	var r = ST.inspectRace ?? ST.custom.race;
	if (global.RACES[$ r] == undefined) r = "amoeba";
	global.ficha = { c: r, o: ST.custom.role, a: 0, tab: tab, t: 0, play: true, wb: false, draft: undefined, armed: "", dtab: ST.custom.role, edit: false, ms: current_time };
	if (!variable_global_exists("ui_scroll")) global.ui_scroll = {};
	global.ui_scroll[$ "ficha"] = 0;
	lab_modal("ficha");
}
function ficha_edita_fin() {
	var F = global.ficha;
	if (!F.edit) return;
	F.edit = false;
	if (os_type == os_android || os_type == os_ios) keyboard_virtual_hide();
	if (F.draft != undefined && string_trim(F.draft.n) == "") F.draft.n = "Mi build";
}
function ficha_borrador(b, conservar) {
	var F = global.ficha, L = [];
	if (b != undefined) for (var i = 0; i < array_length(b.lv); i++) array_push(L, [b.lv[i][0], b.lv[i][1]]);
	F.draft = { rol: F.o, id: conservar ? b.id : "", n: b == undefined ? "Mi build" : string_copy(conservar ? b.n : b.n + " (mía)", 1, 20), lv: L };
	F.dtab = F.o; global.ui_scroll[$ "ficha"] = 0;
}
global.ficha = undefined;
function ficha_action(P) {
	var F = global.ficha, v = array_length(P) > 2 ? P[2] : "", reinicia = true;
	if (P[1] == "abrir") { ficha_abrir(); return; }
	if (!variable_global_exists("ficha") || F == undefined) return;
	if (P[1] != "nombre") ficha_edita_fin();
	var D = F.draft, B = build_datos();
	switch (P[1]) {
		case "x": lab_modal_close(); return;
		case "c": F.c = v; break;
		case "o": F.o = v; F.draft = undefined; break;
		case "t": F.tab = real(v); global.ui_scroll[$ "ficha"] = 0; break;
		case "a": F.a = real(v); break;
		case "play": F.play = !F.play; reinicia = false; break;
		case "wb": F.wb = !F.wb; reinicia = false; break;
		default: reinicia = false;
			switch (P[1]) {
				case "eq": B.eq[$ F.o] = v; pushToast("Build equipada"); saveProfile(); break;
				case "new": ficha_borrador(undefined, false); break;
				case "copy": ficha_borrador(build_busca(F.o, v), false); break;
				case "edit": ficha_borrador(build_busca(F.o, v), true); break;
				case "del":
					if (F.armed != v) { F.armed = v; pushToast("Toca Borrar otra vez para confirmar"); break; }
					F.armed = "";
					var L = build_mias(F.o); for (var i = array_length(L) - 1; i >= 0; i--) if (L[i].id == v) array_delete(L, i, 1);
					if ((B.eq[$ F.o] ?? "") == v) variable_struct_remove(B.eq, F.o);
					saveProfile(); break;
				case "dtab": F.dtab = v; break;
				case "nombre": if (D != undefined && !F.edit) { F.edit = true; keyboard_string = D.n; if (os_type == os_android || os_type == os_ios) keyboard_virtual_show(kbv_type_default, kbv_returnkey_done, kbv_autocapitalize_none, false); } break;
				case "plus": if (D != undefined) { var l = build_nivel(D.lv, v);
					if (l < 5 && build_gasto(D.lv) < BUILD_MAX && (l > 0 || !build_es_hab(v) || build_habs(D.lv) < 3)) { if (l == 0) array_push(D.lv, [v, 1]); else for (var p = 0; p < array_length(D.lv); p++) if (D.lv[p][0] == v) D.lv[p][1]++; } } break;
				case "minus": if (D != undefined) for (var m = array_length(D.lv) - 1; m >= 0; m--) if (D.lv[m][0] == v) { D.lv[m][1]--; if (D.lv[m][1] < 1) array_delete(D.lv, m, 1); } break;
				case "reset": if (D != undefined) D.lv = []; break;
				case "cancel": F.draft = undefined; global.ui_scroll[$ "ficha"] = 0; break;
				case "save":
					if (D == undefined || array_length(D.lv) == 0) break;
					var nm = string_trim(D.n), M = build_mias(F.o), nb = { id: D.id != "" ? D.id : "m" + string(floor(date_current_datetime() * 86400)) + string(irandom(999)), n: nm == "" ? "Mi build" : nm, lv: build_limpia(D.lv) }, ix = -1;
					for (var q = 0; q < array_length(M); q++) if (M[q].id == nb.id) ix = q;
					if (ix < 0) array_push(M, nb); else M[ix] = nb;
					B.eq[$ F.o] = nb.id; F.draft = undefined; global.ui_scroll[$ "ficha"] = 0; pushToast("Build equipada"); saveProfile(); break;
			}
	}
	if (reinicia) { F.t = 0; F.play = true; }
	sfx_play("tab");
}

// ---------- pantalla ----------
function ficha_draw(vw, vh) {
	var F = global.ficha, dt = clamp((current_time - F.ms) / 1000, 0, .05), i;
	F.ms = current_time;
	if (F.play) { F.t += dt; if (F.t >= ficha_dura()) F.t = 0; }
	if (F.edit && F.draft != undefined) {
		var s = keyboard_string; if (string_length(s) > 20) { s = string_copy(s, 1, 20); keyboard_string = s; }
		F.draft.n = s; if (keyboard_check_pressed(vk_enter)) ficha_edita_fin();
	}
	ui_btn(0, 0, vw, vh, "mod:none");
	fill_r(0, 0, vw, vh, "#08161a");
	var g = cv_radial(vw * .7, 0, 10, vw * .7, 0, max(vw, vh)).add(0, "#1f5a60").add(.45, "#0c2026").add(1, "#08161a"); cv_fill_style(g); cv_fill_rect(0, 0, vw, vh);
	var R = global.RACES[$ F.c], sy = raceSynergy(F.c, F.o), col = global.FIC_COL[$ F.o];
	cr_text(R.name, 16, 20, "#ffffff", 24, "left", "middle");
	cr_plain(R.species + " · " + tr(global.FIC_NOM[$ F.o]) + (ficha_sin(sy) ? " · ★ sinergia" : ""), 16, 42, col, 13, "left", "middle", "lilita");
	cr_btn(vw - 126, 9, 110, 36, "VOLVER ×", "dark", "fic:x", 15);
	var Y = 58, H = vh - Y - 10, K = lab_race_all(), n = array_length(K), ch = 70;
	// personajes
	ui_clip_begin(12, Y, 82, H);
	var y0 = Y - ui_scroll_get("fic_razas");
	for (i = 0; i < n; i++) { var yy = y0 + i * (ch + 6), on = K[i] == F.c;
		if (yy > Y + H || yy < Y - ch) continue;
		ui_btn(12, yy, 74, ch, "fic:c:" + K[i]);
		cr_rrect(12, yy, 74, ch, 8, on ? "#ffab5e" : "#2f626a"); cr_rrect(14, yy + 2, 70, ch - 4, 6, "#143139");
		drawPolishedPixelCell(49, yy + 28, 15, lookOf(K[i]), 0, current_time / 1000 + i * .37, {});
		cr_plain(global.RACES[$ K[i]].name, 49, yy + ch - 11, "#ffffff", 11, "center", "middle", "lilita", 68); }
	ui_clip_end();
	ui_scroll_update("fic_razas", 12, Y, 82, H, n * (ch + 6), true);
	// centro: vista animada y roles
	var cx = 104, cw = floor((vw - cx - 14) * .53), rh = vh < 520 ? 34 : 44, pw = min(cw, floor((H - rh * 2 - 24) * 16 / 9)), ph = floor(pw * 9 / 16), px = cx + floor((cw - pw) / 2), py = Y + floor((H - ph - rh * 2 - 22) / 2);
	fill_r(px - 1, py - 1, pw + 2, ph + 2, "#3b5a60");
	ui_btn(px, py, pw, ph, "fic:play");
	ficha_escena(F, px, py, pw / 480);
	fill_r(px, py + ph + 4, pw, 4, "#143139"); if (F.tab == 2) fill_r(px, py + ph + 4, pw * F.t / ficha_dura(), 4, "#ffab5e");
	for (i = 0; i < 4; i++) { var ro = global.FIC_ROLES[i], bw = floor((pw - 8) / 2);
		cr_btn(px + (i mod 2) * (bw + 8), py + ph + 14 + (i div 2) * (rh + 6), bw, rh, (ficha_sin(raceSynergy(F.c, ro)) ? "★ " : "") + tr(global.FIC_NOM[$ ro]), F.o == ro ? "mint" : "dark", "fic:o:" + ro, 15); }
	// panel derecho
	var X = cx + cw + 14, W = vw - X - 14, TB = ["Resumen", "Estadísticas", "Habilidades", "Builds"], tw = (W - 18) / 4;
	for (i = 0; i < 4; i++) cr_btn(X + i * (tw + 6), Y, tw, 36, TB[i], F.tab == i ? "gold" : "dark", "fic:t:" + string(i), min(13, tw / 7));
	var by = Y + 44, bh = H - 44;
	cr_rrect(X, by, W, bh, 10, "#2f626a"); cr_rrect(X + 2, by + 2, W - 4, bh - 4, 8, "#0d2329");
	ui_clip_begin(X + 4, by + 4, W - 8, bh - 8);
	var iy = by + 12 - ui_scroll_get("ficha"), fin = ficha_panel(F, X + 14, iy, W - 32);
	ui_clip_end();
	ui_scroll_update("ficha", X + 4, by + 4, W - 8, bh - 8, fin - iy + 24, true);
}
function ficha_dura() { return (global.ficha.tab == 2 && global.ficha.a == 1 && global.ficha.o == "engineer") ? 12 : 5; }
function ficha_sin(sy) { return sy != undefined && variable_struct_names_count(sy) > 0; }
function ficha_t(X, yy, s, W) { cr_plain(s, X, yy, "#ffab5e", 15, "left", "top", "lilita", W); return yy + 24; }
function ficha_p(X, yy, s, W, col = "#ffffff") { return yy + cr_para(s, X, yy, col, 13, W, "lilita", 17) + 6; }
function ficha_fila(X, yy, W, nom, b, v, mx, bajo = false, d = 0, u = "") {
	var p = round((v / b - 1) * 100), lw = min(100, W * .3), vwz = min(108, W * .34), bw = W - lw - vwz, bien = bajo ? p < 0 : p > 0, a = min(1, min(v, b) / mx), z = min(1, max(v, b) / mx), tx = d == 0 ? string(round(v)) : (d == 1 ? fmt1(v) : fmt2(v));
	cr_plain(nom, X, yy + 9, "#cfe6e8", 13, "left", "middle", "lilita", lw - 4);
	fill_r(X + lw, yy + 4, bw, 10, "#08161a"); fill_r(X + lw, yy + 4, bw * a, 10, "#5fa8b0");
	if (p != 0) fill_r(X + lw + bw * a, yy + 4, bw * (z - a), 10, bien ? "#4ddb8f" : "#ff576d");
	cr_plain(tx + u, X + lw + bw + 8, yy + 9, "#ffffff", 13, "left", "middle", "lilita");
	if (p != 0) cr_plain((p > 0 ? "+" : "") + string(p) + "%", X + W, yy + 9, bien ? "#4ddb8f" : "#ff8795", 12, "right", "middle", "lilita");
	return yy + 23;
}
function ficha_stats(F, X, yy, W, conBuild) {
	var R = global.RACES[$ F.c], Q = global.ROLES[$ F.o], s = raceSynergy(F.c, F.o), lv = conBuild ? build_equipada(F.o).lv : [], B = global.BAL, k = function(q) { return q; };
	var hp = R.baseHp * syn_get(s, "hp") + 22 * build_nivel(lv, "st_hp"), dm = R.bulletDmg * Q.dmgMult * syn_get(s, "dmg") * (1 + B.dmgBonus[build_nivel(lv, "st_dmg")]);
	var sp = R.baseSpeed * Q.speedMult * syn_get(s, "spd") * (1 + .06 * build_nivel(lv, "st_speed")), ra = R.fireRate * (Q[$ "fireMult"] ?? 1) * syn_get(s, "rate") / (1 + B.rateBonus[build_nivel(lv, "st_rate")]);
	var vi = 100 * Q.visionMult * syn_get(s, "vis") * (1 + .08 * build_nivel(lv, "st_vision")), ca = R.baseCap * Q.cargoMult * syn_get(s, "cargo") * (1 + .15 * build_nivel(lv, "st_cargo")), cd = R.cooldown * syn_get(s, "cd") * (1 - .07 * build_nivel(lv, "st_cd")), si = (R[$ "stealth"] ?? 1) * 100;
	yy = ficha_t(X, yy, "Combate", W);
	yy = ficha_fila(X, yy, W, "Vida", R.baseHp, hp, 320); yy = ficha_fila(X, yy, W, "Daño", R.bulletDmg, dm, 34, false, 1); yy = ficha_fila(X, yy, W, "Cada disparo", R.fireRate, ra, .5, true, 2, " s"); yy = ficha_fila(X, yy, W, "DAÑO / SEG.", R.bulletDmg / R.fireRate, dm / ra, 110, false, 1) + 6;
	yy = ficha_t(X, yy, "Movimiento y sigilo", W);
	yy = ficha_fila(X, yy, W, "Velocidad", R.baseSpeed, sp, 430); yy = ficha_fila(X, yy, W, "Visión", 100, vi, 260, false, 0, "%"); yy = ficha_fila(X, yy, W, "Detección", si, si, 130, true, 0, "%") + 6;
	yy = ficha_t(X, yy, "Economía y habilidad", W);
	yy = ficha_fila(X, yy, W, "Carga", R.baseCap, ca, 420); return ficha_fila(X, yy, W, "Recarga", R.cooldown, cd, 14, true, 1, " s") + 6;
}
function ficha_chip(X, yy, s) { cv_font("lilita", 13); var w = cv_measure_text(tr(s)) + 18; cr_rrect(X, yy, w, 24, 8, "#1d4249"); cr_plain(s, X + w / 2, yy + 12, "#ffffff", 13, "center", "middle", "lilita"); return X + w + 8; }
function ficha_panel(F, X, yy, W) {
	var R = global.RACES[$ F.c], Q = global.ROLES[$ F.o], b = build_equipada(F.o), i;
	if (F.tab == 0) {
		var x2 = ficha_chip(X, yy, "Rol " + tr(global.FIC_NOM[$ F.o])); var ct = tr("Build") + " " + tr(b.n); global.tr_off++; ficha_chip(x2, yy, ct); global.tr_off--;
		yy = ficha_stats(F, X, yy + 34, W, true);
		var TR = global.RACE_TRAITS[$ F.c] ?? { pros: [], cons: [] }, syt = raceSynergyText(F.c, F.o);
		yy = ficha_p(X, ficha_t(X, yy, "FORTALEZAS", W), string_join_ext(" · ", TR.pros), W);
		yy = ficha_p(X, ficha_t(X, yy, "DEFECTOS", W), string_join_ext(" · ", TR.cons), W);
		return syt == "" ? yy : ficha_p(X, yy, "★ " + syt, W, "#7dffc4");
	}
	if (F.tab == 1) {
		yy = ficha_stats(F, X, yy, W, F.wb);
		ui_btn(X, yy, W, 38, "fic:wb"); cr_rrect(X, yy, W, 38, 9, "#2f626a"); cr_rrect(X + 2, yy + 2, W - 4, 34, 7, "#143139");
		cr_crudo(tr("Aplicar build") + " " + tr(b.n), X + 12, yy + 19, "#ffffff", 14, "left", "middle", "lilita", W - 76);
		cr_rrect(X + W - 56, yy + 8, 44, 22, 11, F.wb ? "#4ddb8f" : "#08161a"); cr_rrect(X + W - (F.wb ? 32 : 54), yy + 10, 18, 18, 9, "#ffffff");
		return yy + 46;
	}
	if (F.tab == 3) return F.draft != undefined ? ficha_editor(F, X, yy, W) : ficha_builds(F, X, yy, W);
	var T = global.FICHA_ROL[$ F.o], hw = (W - 8) / 2;
	cr_btn(X, yy, hw, 40, R.skillName, F.a == 0 ? "violet" : "dark", "fic:a:0", 14); cr_btn(X + hw + 8, yy, hw, 40, T[0], F.a == 1 ? "violet" : "dark", "fic:a:1", 14);
	cr_plain("Del personaje", X + hw / 2, yy + 52, "#8fb6ba", 12, "center", "middle", "lilita"); cr_plain("Del rol", X + hw * 1.5 + 8, yy + 52, "#8fb6ba", 12, "center", "middle", "lilita");
	yy += 68;
	if (F.a == 0) {
		var E = global.FICHA_RAZA[$ F.c], cd = R.cooldown * syn_get(raceSynergy(F.c, F.o), "cd");
		ficha_chip(ficha_chip(X, yy, "Recarga " + fmt1(cd) + " s"), yy, "Duración base " + fmt1(R.duration) + " s"); yy += 34;
		yy = ficha_p(X, yy, E[0], W); yy = ficha_p(X, yy, "Nivel 2: se desbloquea", W, "#7dffc4"); yy = ficha_p(X, yy, "Nivel 5: " + tr(E[1]), W, "#7dffc4");
	} else {
		yy = ficha_p(X, yy, T[1], W);
		if (F.o == "engineer") { var O = global.FICHA_OBRAS; for (i = 0; i < array_length(O); i++) { ficha_obra(O[i][0], X + 26, yy + 40, .33);
			cr_plain(O[i][1], X + 60, yy + 4, "#ffffff", 14, "left", "top", "lilita"); cr_plain(O[i][2], X + W, yy + 5, "#ffd45e", 12, "right", "top", "lilita"); yy += max(52, 24 + cr_para(O[i][3], X + 60, yy + 22, "#b9d3d6", 12, W - 60, "lilita", 15)) + 8; } }
		yy = ficha_p(X, yy, T[2], W, "#b9d3d6");
	}
	return ficha_p(X, yy, "Demo animada. Tócala para pausar.", W, "#8fb6ba");
}
/// Lista de mejoras de una build: primero habilidades, luego atributos
function ficha_lista(lv, X, yy, W, solo = undefined) {
	for (var g = 0; g < 2; g++) { var hay = false;
		for (var l = 5; l > 0; l--) for (var i = 0; i < array_length(lv); i++) { var e = lv[i];
			if (e[1] != l || build_es_hab(e[0]) != (g == 0)) continue;
			if (!hay) { hay = true; cr_plain(g == 0 ? "Habilidades" : "Estadísticas", X, yy, "#8fb6ba", 12, "left", "top", "lilita"); yy += 18; }
			draw_ico(e[0], X, yy, 28); cr_plain(org_nombre(e[0]), X + 36, yy, "#ffffff", 14, "left", "top", "lilita"); cr_plain("Nv" + string(l), X + W, yy, "#ffd45e", 13, "right", "top", "lilita");
			cr_plain(org_efecto(e[0], l), X + 36, yy + 16, "#7dffc4", 12, "left", "top", "lilita", W - 40); yy += 36; } }
	return yy;
}
function ficha_builds(F, X, yy, W) {
	var M = build_mias(F.o), L = global.BUILDS_LISTAS[$ F.o], eq = build_equipada(F.o).id, i;
	yy = ficha_t(X, yy, "Mis builds", W);
	if (array_length(M) == 0) yy = ficha_p(X, yy, "Todavía no has creado ninguna.", W, "#8fb6ba");
	for (i = 0; i < array_length(M); i++) yy = ficha_carta_build(F, M[i], true, M[i].id == eq, X, yy, W);
	cr_btn(X, yy, W, 38, "+ CREAR LA MÍA", "mint", "fic:new", 15); yy += 50;
	yy = ficha_t(X, yy, "Builds listas", W);
	for (i = 0; i < array_length(L); i++) yy = ficha_carta_build(F, L[i], false, L[i].id == eq, X, yy, W);
	return yy;
}
function ficha_carta_build(F, b, mia, on, X, yy, W) {
	var sec = 0, gr = 0; if (build_habs(b.lv) > 0) gr++; if (build_habs(b.lv) < array_length(b.lv)) gr++;
	var D = b[$ "d"] != undefined ? ui_wrap(b.d, "lilita", 12, W - 24) : [], H = 34 + array_length(D) * 15 + gr * 18 + array_length(b.lv) * 36 + 50;
	cr_rrect(X, yy, W, H, 10, on ? "#ffab5e" : "#2f626a"); cr_rrect(X + 2, yy + 2, W - 4, H - 4, 8, "#143139");
	if (mia) global.tr_off++; cr_plain(b.n, X + 12, yy + 10, "#ffffff", 16, "left", "top", "lilita", W - 24); if (mia) global.tr_off--;
	for (var i = 0; i < array_length(D); i++) cr_plain(D[i], X + 12, yy + 31 + i * 15, "#8fb6ba", 12, "left", "top", "lilita");
	ficha_lista(b.lv, X + 12, yy + 34 + array_length(D) * 15, W - 24);
	var by = yy + H - 44, bw = mia ? (W - 36) / 3 : (W - 30) / 2;
	cr_btn(X + 12, by, bw, 34, on ? "EQUIPADA" : "EQUIPAR", on ? "gold" : "mint", "fic:eq:" + b.id, 13, !on);
	if (mia) { cr_btn(X + 18 + bw, by, bw, 34, "EDITAR", "violet", "fic:edit:" + b.id, 13); cr_btn(X + 24 + bw * 2, by, bw, 34, F.armed == b.id ? "¿SEGURO?" : "BORRAR", "red", "fic:del:" + b.id, 13); }
	else cr_btn(X + 18 + bw, by, bw, 34, "COPIAR Y EDITAR", "violet", "fic:copy:" + b.id, 13);
	return yy + H + 10;
}
function ficha_editor(F, X, yy, W) {
	var D = F.draft, left = BUILD_MAX - build_gasto(D.lv), nh = build_habs(D.lv), i;
	yy = ficha_t(X, yy, "Nombre", W);
	ui_btn(X, yy, W, 34, "fic:nombre"); cr_rrect(X, yy, W, 34, 8, F.edit ? "#ffab5e" : "#2f626a"); cr_rrect(X + 2, yy + 2, W - 4, 30, 6, "#08161a");
	global.tr_off++; cr_plain(D.n + ((F.edit && (current_time div 400) mod 2 == 0) ? "|" : ""), X + 12, yy + 17, "#ffffff", 15, "left", "middle", "lilita", W - 20); global.tr_off--; yy += 44;
	cr_plain("Puntos libres: " + string(left) + " de " + string(BUILD_MAX), X, yy, left > 0 ? "#ffd45e" : "#7dffc4", 15, "left", "top", "lilita"); yy += 26;
	yy = ficha_t(X, yy, "Habilidades (" + string(nh) + "/3)", W); yy = ficha_p(X, yy, "Puedes mezclar roles. Baja una a 0 para cambiarla.", W, "#8fb6ba");
	var tw = (W - 18) / 4; for (i = 0; i < 4; i++) cr_btn(X + i * (tw + 6), yy, tw, 32, global.FIC_NOM[$ global.FIC_ROLES[i]], F.dtab == global.FIC_ROLES[i] ? "mint" : "dark", "fic:dtab:" + global.FIC_ROLES[i], min(13, tw / 7)); yy += 42;
	var A = global.RUN_ABILITIES[$ F.dtab], S = global.RUN_STATS;
	for (i = 0; i < array_length(A); i++) yy = ficha_punto(D, A[i].id, left, nh, X, yy, W);
	yy = ficha_t(X, yy + 6, "Estadísticas", W);
	for (i = 0; i < array_length(S); i++) yy = ficha_punto(D, S[i].id, left, nh, X, yy, W);
	yy = ficha_t(X, yy + 6, "Tu build", W);
	yy = array_length(D.lv) > 0 ? ficha_lista(D.lv, X, yy, W) + 6 : ficha_p(X, yy, "Reparte puntos para verla aquí.", W, "#8fb6ba");
	cr_btn(X, yy, W, 40, "GUARDAR Y EQUIPAR", "mint", "fic:save", 15, array_length(D.lv) > 0); yy += 48;
	cr_btn(X, yy, (W - 8) / 2, 34, "REINICIAR PUNTOS", "dark", "fic:reset", 13); cr_btn(X + (W + 8) / 2, yy, (W - 8) / 2, 34, "CANCELAR", "dark", "fic:cancel", 13);
	return yy + 42;
}
function ficha_punto(D, sid, left, nh, X, yy, W) {
	var O = global.ORGANOS[$ sid], l = build_nivel(D.lv, sid), lleno = build_es_hab(sid) && l == 0 && nh >= 3, T = ui_wrap(O.i, "lilita", 12, W - 134), H = max(60, 50 + array_length(T) * 15);
	cr_rrect(X, yy, W, H, 8, l > 0 ? "#4ddb8f" : "#2f626a"); cr_rrect(X + 2, yy + 2, W - 4, H - 4, 6, "#143139");
	draw_ico(sid, X + 8, yy + 10, 32);
	cr_plain(O.n, X + 48, yy + 8, "#ffffff", 14, "left", "top", "lilita"); cr_plain("Nv" + string(l) + "/5", X + W - 88, yy + 9, "#ffd45e", 12, "right", "top", "lilita");
	for (var i = 0; i < array_length(T); i++) cr_plain(T[i], X + 48, yy + 25 + i * 15, "#b9d3d6", 12, "left", "top", "lilita");
	cr_plain(l > 0 ? org_efecto(sid, l) + (l < 5 ? " → " + O.v[l] : "") : org_efecto(sid, 1), X + 48, yy + H - 18, "#7dffc4", 12, "left", "top", "lilita", W - 134);
	cr_btn(X + W - 80, yy + H / 2 - 17, 34, 34, "-", "dark", "fic:minus:" + sid, 18, l > 0); cr_btn(X + W - 42, yy + H / 2 - 17, 34, 34, "+", "mint", "fic:plus:" + sid, 18, l < 5 && left > 0 && !lleno);
	return yy + H + 6;
}

// ---------- vista animada (480×270) ----------
function ficha_obra(tipo, xx, yy, k) {   // (xx, yy) = base de la obra
	var t = current_time / 1000, c8 = floor(t * 8) mod 8, bl = function(s, sx, sy, w, h, dx, dy, k) { cv_draw_sprite_part(s, sx, sy, w, h, dx, dy, w * 2 * k, h * 2 * k); };
	switch (tipo) {
		case "turret": bl(spr_ing_ts, 144, 0, 72, 72, xx - 72 * k, yy - 96 * k, k); bl(spr_ing_t3a, c8 * 72, 0, 72, 72, xx - 72 * k, yy - 96 * k, k); break;
		case "eye": bl(spr_ing_ts, 144, 0, 72, 72, xx - 72 * k, yy - 96 * k, k); bl(spr_ing_ojo_defensor_a, c8 * 88, 0, 88, 96, xx - 88 * k, yy - 144 * k, k); break;
		case "heal": bl(spr_ing_h3, c8 * 96, 0, 96, 96, xx - 96 * k, yy - 140 * k, k); break;
		case "warehouse": bl(spr_ing_wla, c8 * 64, 512, 64, 64, xx - 64 * k, yy - 80 * k, k); break;
		case "colony": bl(spr_ing_s_abismo, 0, 0, 64, 48, xx - 64 * k, yy - 48 * k, k); bl(spr_ing_cra, c8 * 64, 0, 64, 48, xx - 64 * k, yy - 48 * k, k); bl(spr_ing_cra, c8 * 64, 48, 64, 48, xx - 64 * k, yy - 48 * k, k); break;
		case "colony2": bl(spr_ing_ca_a, c8 * 160, 0, 160, 96, xx - 104 * k, yy - 62 * k, k * .65); break;
		case "dome": var r = 78 * k; cv_fill_style("rgba(170,235,255,.18)"); cv_begin(); cv_arc(xx, yy, r, pi, TAU); cv_fill();
			for (var a = 0; a < 26; a++) { var q = pi + a / 25 * pi; fill_r(xx + cos(q) * r - 1, yy + sin(q) * r - 1, 2, 2, "#aaebff"); }
			for (var b = 0; b < 26; b++) { var z = b / 25 * pi; fill_r(xx + cos(z) * r - 1, yy + sin(z) * r * .3 - 1, 2, 2, "#aaebff"); } break;
	}
}
function fic_bala(xx, yy, col) { fill_r(xx - 7, yy - 7, 14, 14, "#080e10"); fill_r(xx - 5, yy - 5, 10, 10, col); fill_r(xx - 2, yy - 2, 4, 4, "#ffffff"); }
/// Un disparo de p a q lanzado en t0 (520 u/s) con chispas al llegar; devuelve el tiempo desde el impacto (o -1)
function fic_tiro(t, t0, x0, y0, x1, y1, col, libre = false) {
	var h = t - t0, d = point_distance(x0, y0, x1, y1), v = d / 520;
	if (h < 0) return -1;
	if (h < v) { fic_bala(x0 + (x1 - x0) * h / v, y0 + (y1 - y0) * h / v, col); return -1; }
	var z = h - v;
	if (!libre && z < .4) { cv_alpha(1 - z * 2.5); for (var i = 0; i < 8; i++) fill_r(x1 + cos(i * .8) * z * 150, y1 + sin(i * .8) * z * 150, 6, 6, col); cv_alpha(1); }
	return z;
}
function fic_barra(xx, yy, f, col) { fill_r(xx - 26, yy - 48, 52, 7, "#080e10"); fill_r(xx - 25, yy - 47, 50 * clamp(f, 0, 1), 5, col); }
function fic_foe(s) { return [590 + sin(s * 2.3) * 34, 235 + sin(s * 3.4) * 55]; }
function fic_me(s) { return [200 + sin(s * 1.9 + 1) * 22, 240 + cos(s * 2.6) * 30]; }
function ficha_escena(F, X, Y, k) {
	var t = F.t, i;
	ui_clip_begin(X, Y, 480 * k, 270 * k);
	cv_save(); cv_translate(X, Y); cv_scale(k, k);
	fill_r(0, 0, 480, 270, "#0a1c21");
	for (i = 0; i < 60; i++) fill_r((i * 131 + i * i * 17) mod 480, (i * 89 + i * i * 7) mod 270, 2, 2, "#1d4249");
	var L = look_copy(lookOf(F.c)); L.trail = "none";
	if (F.tab != 2) {
		var T = current_time / 1000;
		cv_fill_style("rgba(0,8,12,.53)"); cv_begin(); cv_ellipse(240, 215, 55, 11, 0, 0, TAU); cv_fill();
		drawPolishedPixelCell(240, 135 + sin(T * 2.5) * 6, 62, L, sin(T * 1.5) * .6, T, {});
	} else { cv_save(); ficha_demo(F, t, L); cv_restore();
		cr_plain(string_upper(F.a == 1 ? global.FICHA_ROL[$ F.o][0] : global.RACES[$ F.c].skillName), 240, 18, "#ffffff", 14, "center", "middle", "lilita");
		if (!F.play) cr_plain("PAUSA", 440, 18, "#ffd45e", 12, "center", "middle", "lilita"); }
	cv_restore(); ui_clip_end();
}
function ficha_demo(F, t, L) {
	var kr = F.c, kit = kitOf(kr), R = global.RACES[$ kr], tool = F.a == 1 ? F.o : "", e = t - 1.2, on = e >= 0, col = global.RACE_PALETTES[$ kr].main, i, t0;
	cv_translate(0, -14); cv_scale(.7, .7);
	if (tool == "engineer") { ficha_demo_ing(t, L); return; }
	var me = fic_me(t), fo = fic_foe(t), fhp = 1, mhp = (kr == "plaq" && tool == "") ? .5 : 1, mh = false, fh = false, z, ve = true;
	if (on && tool == "") switch (kr) {
		case "nk": z = 1 - exp(-e * 6); me[0] += z * (fo[0] - me[0] - 70); me[1] += z * (fo[1] - me[1]); fhp -= R.bulletDmg * 1.5 / 120; break;
		case "parasite": me[0] += min(e * 90, 230) * 1.38; break;
		case "leukocyte": fo = [300 + (e < .25 ? 0 : (1 - exp(-e * 7)) * 300), e < .25 ? 240 : fo[1]]; break;
		case "neutro": fo = fic_foe(1.2 + e * .55); fo[0] -= 250; fhp -= R.bulletDmg * 1.2 / 120; break;
		case "anti": fo[0] -= 190; break;
		case "plaq": mhp += .3; break;
		case "fungus": fo = [330 + sin(t * 2) * 20, 240]; fhp -= e * .08; cv_fill_style("rgba(77,219,143,.16)"); cv_begin(); cv_arc(222, 240, 135, 0, TAU); cv_fill(); ring_stroke(222, 240, 135, "#4ddb8f", 2, [8, 8]); break;
	}
	if (tool == "harvester" && on) {
		ve = false; var f = clamp(e / 3, 0, 1), lv = floor(f * 4) * 25;
		rolFrame(spr_rol_ns, 0, 470, 270, 62, false); rolFrame(f >= 1 ? spr_rol_nla : rol_spr("nc" + (lv == 0 ? "000" : "0" + string(lv)) + "a"), floor(t * 9) mod 8, 470, 270, 62, false);
		for (i = 0; i < 14; i++) { z = clamp((e - i * .2) / .9, 0, 1); if (z < 1) { var ox = 470 + cos(i * 2.4) * 180, oy = 270 + sin(i * 2.4) * 110; fill_r(ox + (470 - ox) * z * z - 5, oy + (270 - oy) * z * z - 5, 10, 10, "#4ddb8f"); } }
		cr_plain(string(round(f * 80)) + "/80", 470, 180, "#7dffc4", 18, "center", "middle", "lilita");
	}
	if (tool == "scout") { var rv = on ? clamp(e / .45, 0, 1) * 200 : 0; ve = rv > 60;
		if (on) { cv_fill_style("rgba(79,193,238,.12)"); cv_begin(); cv_arc(500, 275, rv, 0, TAU); cv_fill(); ring_stroke(500, 275, max(1, rv), "#4fc1ee", 2, [10, 10]); rolFrame(spr_rol_bs, 0, 500, 275, 68, false); rolFrame(spr_rol_bfa, floor(t * 10) mod 12, 500, 275, 68, false); } }
	// disparo básico con la cadencia real
	if (tool == "" || tool == "hunter") {
		for (t0 = .15; t0 < t; t0 += R.fireRate) { var cast = t0 >= 1.2 && tool == ""; if (cast && kr == "bcell") continue;
			var p = fic_me(t0), q = fic_foe(t0 + .6); z = fic_tiro(t, t0, p[0] + 32, p[1], q[0], q[1], col); if (z >= 0) { fhp -= R.bulletDmg / 120; if (z < .1) fh = true; }
			if (cast && kr == "amoeba") for (i = -1; i < 2; i += 2) { var an = arctan2(q[1] - p[1], q[0] - p[0] - 32) + .24 * i; fic_tiro(t, t0, p[0] + 32, p[1], p[0] + 32 + cos(an) * 400, p[1] + sin(an) * 400, col, true); } }
		for (t0 = .5; t0 < t; t0 += .8) if (!(kr == "leukocyte" && tool == "" && t0 > 1)) { var q2 = fic_foe(t0); z = fic_tiro(t, t0, q2[0] - 32, q2[1], 232, 240, "#ff576d"); if (z >= 0) { mhp -= .06; if (z < .1) mh = true; } }
	}
	if (on && tool == "") {
		if (kr == "virus") for (i = 0; i < 8; i++) { var c = i * pi / 4; if (fic_tiro(t, 1.2, me[0] + cos(c) * 32, me[1] + sin(c) * 32, me[0] + cos(c) * 520, me[1] + sin(c) * 520, col, true) >= 0 && i == 0) fhp -= .15; }
		if (kr == "tcell") { var q3 = fic_foe(1.75); if (fic_tiro(t, 1.2, me[0] + 32, me[1], q3[0], q3[1], col) >= 0) fhp -= R.bulletDmg * 3.5 / 120; }
		if (kr == "bcell") for (t0 = 1.2; t0 < t; t0 += .45) { var q4 = fic_foe(t0 + .55); if (fic_tiro(t, t0, me[0] + 32, me[1], q4[0], q4[1], col) >= 0) fhp -= R.bulletDmg * .6 / 120; }
	}
	drawPolishedPixelCell(me[0], me[1], 26, L, arctan2(fo[1] - me[1], (ve ? fo[0] : 600) - me[0]), t, { anim: fic_anim(mh) }); fic_barra(me[0], me[1], mhp, "#4ddb8f");
	if (ve) { var V = look_copy(global.LOOK_BASE); V.race = kr == "virus" ? "amoeba" : "virus"; V.trail = "none"; V.colorId = "race";
		drawPolishedPixelCell(fo[0], fo[1], 26, V, pi, t, { anim: fic_anim(fh) }); fic_barra(fo[0], fo[1], max(.1, fhp), "#ff576d"); }
	if (on && tool == "hunter") { ring_stroke(me[0], me[1], 34, "#f9924d", 2); ring_stroke(fo[0], fo[1], 38 + sin(t * 8) * 2, "#ff576d", 3, [5, 4]); }
	if (on && tool == "" && kr == "leukocyte") ring_stroke(me[0], me[1], 42, "#8cd9f8", 3);
	if (!on) return;
	var SW = { amoeba: 75, virus: 130, parasite: 85, leukocyte: 120, anti: 260, neutro: 170, nk: 120, plaq: 160 }, rs = tool == "" ? (SW[$ kr] ?? 0) : (tool == "hunter" ? 320 : 0), cs = tool == "" ? col : "#ff576d";
	if (rs > 0 && e < .45) { cv_alpha(1 - e / .45); ring_stroke(me[0], me[1], 8 + (rs - 8) * e / .45, cs, 3); cv_alpha(1); }
	if ((tool == "" || tool == "hunter") && e < 1.15) { cv_alpha(clamp((1.15 - e) * 1.4, 0, 1)); cr_plain("¡" + (tool == "" ? tr(R.skillName) : tr("GRITO DE GUERRA")) + "!", me[0] + 20, me[1] - 60 - e * 30, cs, 18, "center", "middle", "lilita"); cv_alpha(1); }
}
/// Ingeniero: levanta sus obras una a una y las torres disparan
function ficha_demo_ing(t, L) {
	var P = [["turret", 250, 200, .4], ["heal", 120, 250, 1.4], ["warehouse", 560, 250, 2.4], ["colony", 340, 360, 3.4], ["turret", 440, 200, 1], ["colony2", 340, 360, 5], ["eye", 250, 200, 6.4], ["eye", 440, 200, 6.8]], i;
	for (i = 0; i < array_length(P); i++) { var o = P[i], q = clamp((t - o[3]) / .35, 0, 1);
		if (q <= 0 || (o[0] == "turret" && t > 6.8) || (o[0] == "colony" && t > 5.35)) continue;
		cv_alpha(q); ficha_obra(o[0], o[1], o[2] - (1 - q) * 25, .8); cv_alpha(1); }
	if (t > 8.2) { cv_alpha(clamp((t - 8.2) * 2, 0, 1)); ficha_obra("dome", 345, 290, 3.1); cv_alpha(1); }
	var fx = 640 - 40 * abs(sin(t)), fy = 120 + sin(t * 2) * 50, V = look_copy(global.LOOK_BASE); V.race = "virus"; V.trail = "none"; V.colorId = "race";
	for (var t0 = 2; t0 < t; t0 += 1.1) fic_tiro(t, t0, 440, 140, 640 - 40 * abs(sin(t0 + .4)), 120 + sin((t0 + .4) * 2) * 50, "#4fc1ee");
	drawPolishedPixelCell(345, 275, 26, L, arctan2(fy - 275, fx - 345), t, {});
	drawPolishedPixelCell(fx, fy, 24, V, pi, t, {}); 
	var S = ["1 · LEVANTA TUS OBRAS", "2 · AMPLÍA LA COLONIA", "3 · LIBERA EL OJO", "4 · COLOCA LA CÚPULA"];
	cr_plain(S[t < 5 ? 0 : (t < 6.4 ? 1 : (t < 8.2 ? 2 : 3))], 343, 385, "#ffd45e", 18, "center", "middle", "lilita");
}
/// Estado de animación de las células del ensayo (parpadeo blanco al recibir un golpe)
function fic_anim(golpe) { static A = createCellAnimState(); static B = createCellAnimState(); B.hitFlash = .2; return golpe ? B : A; }
