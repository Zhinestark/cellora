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
		case "x": fic_ing_soltar(); lab_modal_close(); return;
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

// ---------- pantalla (medidas y colores de modules/ficha.js 1.9.184) ----------
/// Texto de la ficha: Silkscreen; neg = negrita
function fic_txt(s, xx, yy, col, px = 13, align = "left", neg = false, maxw = 0) { cr_plain(s, xx, yy, col, px, align, "middle", neg ? "silkb" : "silk", maxw); }
/// Caja plana con borde de 2 px
function fic_caja(xx, yy, w, h, r, borde, fondo) { cr_rrect(xx, yy, w, h, r, borde); cr_rrect(xx + 2, yy + 2, w - 4, h - 4, max(0, r - 2), fondo); }
/// Botón plano; devuelve su ancho (w = 0: el del texto más 28)
function fic_boton(xx, yy, w, h, s, act, sel = false, act_ok = true, px = 13) {
	if (w <= 0) { cv_font("silk", px); w = ceil(cv_measure_text(tr(s))) + 28; }
	var hov = ui_btn(xx, yy, w, h, act, act_ok);
	cv_alpha(act_ok ? 1 : .45);
	fic_caja(xx, yy, w, h, 3, sel ? "#ffab5e" : "#2f626a", hov && act_ok ? "#245560" : "#1b4048");
	fic_txt(s, xx + w / 2, yy + h / 2, sel ? "#ffab5e" : "#ffffff", px, "center", false, w - 10);
	cv_alpha(1);
	return w;
}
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
	var g = cv_radial(vw * .7, 0, 10, vw * .7, 0, vw * .99).add(0, "#1f5a60").add(.45, "#0c2026").add(1, "#08161a"); cv_fill_style(g); cv_fill_rect(0, 0, vw, vh);
	var R = global.RACES[$ F.c], sy = raceSynergy(F.c, F.o), col = global.FIC_COL[$ F.o];
	cr_plain(R.name, 17, 31, "#000000", 24, "left", "middle", "silkb"); cr_plain(R.name, 17, 28, "#ffffff", 24, "left", "middle", "silkb");
	var sub = tr(R.species) + " · " + tr(global.FIC_NOM[$ F.o]) + (ficha_sin(sy) ? " · ★ " + tr("sinergia") : "");
	cr_crudo(sub, 17, 57, "#000000", 12, "left", "middle", "silkb"); cr_crudo(sub, 17, 54, "#ffc08a", 12, "left", "middle", "silkb");
	cv_font("silk", 13); var vt = string_replace(tr("VOLVER ×"), " ×", ""), bw = ceil(cv_measure_text(vt)) + 51, hv = ui_btn(vw - 16 - bw, 17, bw, 40, "fic:x");
	fic_caja(vw - 16 - bw, 17, bw, 40, 3, hv ? "#4b8d96" : "#2f626a", "#143139"); cr_crudo(vt, vw - bw, 37, "#ffffff", 13, "left", "middle", "silk");
	cv_stroke_style("#ffffff"); cv_line_width(1.3); for (i = -1; i < 2; i += 2) { cv_begin(); cv_move(vw - 37.5 - 5, 37 - 5 * i); cv_line(vw - 37.5 + 5, 37 + 5 * i); cv_stroke(); }
	var Y = 74, H = vh - Y - 14, K = lab_race_all(), n = array_length(K), ch = 66;
	// personajes
	ui_clip_begin(14, Y, 84, H);
	var y0 = Y - ui_scroll_get("fic_razas");
	for (i = 0; i < n; i++) { var yy = y0 + i * (ch + 6), on = K[i] == F.c;
		if (yy > Y + H || yy < Y - ch) continue;
		ui_btn(14, yy, 84, ch, "fic:c:" + K[i]);
		if (on) for (var b = 1; b < 7; b++) cr_rrect(14 - b, yy - b, 84 + b * 2, ch + b * 2, 3 + b, "rgba(255,171,94,0.07)");
		fic_caja(14, yy, 84, ch, 3, on ? "#ffab5e" : "#2f626a", "#143139");
		if (on) for (var q = 0; q < 6; q++) cr_rstroke(16 + q, yy + 2 + q, 80 - q * 2, ch - 4 - q * 2, max(1, 3 - q), "rgba(255,171,94," + string_format(.16 - q * .025, 1, 3) + ")", 1);
		ui_clip_begin(34, yy + 3, 44, 44); cv_save(); cv_translate(56, yy + 25); cv_scale(.6875, .6875); drawPolishedPixelCell(0, 0, 20, lookOf(K[i]), 0, current_time / 1000 + i * .37, {}); cv_restore(); ui_clip_end();
		fic_txt(global.RACES[$ K[i]].name, 56, yy + ch - 9, "#ffffff", 8, "center", false, 76); }
	ui_clip_end();
	ui_scroll_update("fic_razas", 14, Y, 88, H, n * (ch + 6) - 6, true);
	// centro: vista animada y roles
	var px = 112, fr = (vw - 140) / 2.15, cw = floor(fr * 1.15), rh = 38, pw = min(cw, floor((H - 57) * 16 / 9)), ph = floor(pw * 9 / 16), py = Y + floor((H - ph - rh - 19) / 2);
	px += floor((cw - pw) / 2);
	for (i = 1; i < 6; i++) cr_rrect(px - i * 4, py + 14 - i * 4, pw + i * 8, ph + i * 8, 4 + i * 4, "rgba(0,0,0,0.10)");
	fill_r(px, py, pw, ph, "#3b4b50");
	ui_btn(px, py, pw, ph, "fic:play");
	ficha_escena(F, px + 1, py + 1, (pw - 2) / 480);
	fill_r(px, py + ph + 6, pw, 3, "rgba(255,255,255,0.11)"); if (F.tab == 2) fill_r(px, py + ph + 6, pw * F.t / ficha_dura(), 3, col);
	var rw = (pw - 18) / 4, ry = py + ph + 19;
	for (i = 0; i < 4; i++) { var ro = global.FIC_ROLES[i], rx = px + i * (rw + 6), ron = F.o == ro, rhv = ui_btn(rx, ry, rw, rh, "fic:o:" + ro);
		cr_rrect(rx, ry, rw, rh, 3, ron ? "#ffab5e" : "#2f4247"); cr_rrect(rx, ry, rw, rh - 3, 3, ron ? "#1f4b52" : (rhv ? "#173842" : "#0f272e"));
		cr_crudo((ficha_sin(raceSynergy(F.c, ro)) ? "★ " : "") + tr(global.FIC_NOM[$ ro]), rx + rw / 2, ry + rh / 2 - 1, "#ffffff", min(11, rw / 9.6), "center", "middle", "silk", rw - 4); }
	// panel derecho, con las pestañas dentro
	var X = 126 + cw, W = vw - X - 14, TB = ["Resumen", "Estadísticas", "Habilidades", "Builds"], tw = (W - 4) / 4;
	for (i = 1; i < 6; i++) cr_rrect(X - i * 4, Y + 14 - i * 4, W + i * 8, H + i * 8, 10 + i * 4, "rgba(0,0,0,0.08)");
	fic_caja(X, Y, W, H, 10, "#2f626a", "#143139");
	for (i = 0; i < 4; i++) { var tx = X + 2 + i * tw, ton = F.tab == i; ui_btn(tx, Y + 2, tw, 43, "fic:t:" + string(i));
		if (ton) { var tg = cv_linear(0, Y + 2, 0, Y + 45).add(0, "rgba(255,171,94,0)").add(1, "rgba(255,171,94,0.14)"); cv_fill_style(tg); cv_fill_rect(tx, Y + 2, tw, 41); }
		var tl = ton ? "#ffab5e" : "rgba(255,255,255,0.10)"; fill_r(tx + 1.5, Y + 43, tw - 3, 2, tl); fill_r(tx, Y + 42, 1.5, 2, tl); fill_r(tx + tw - 1.5, Y + 42, 1.5, 2, tl);   // cada pestaña redondea su borde
		fic_txt(TB[i], tx + tw / 2, Y + 22, ton ? "#ffffff" : "#9cc4c2", min(11, tw / 8.1), "center", false, tw - 2); }
	var by = Y + 45, bh = H - 47;
	ui_clip_begin(X + 2, by, W - 4, bh);
	F.cy = by;
	var iy = by + 14 - ui_scroll_get("ficha"), fin = ficha_panel(F, X + 16, iy, W - 32);
	ui_clip_end();
	ui_scroll_update("ficha", X + 2, by, W - 4, bh, fin - iy + 28, true);
}
function ficha_dura() { return (global.ficha.tab == 2 && global.ficha.a == 1 && global.ficha.o == "engineer") ? 19 : 5; }
function ficha_sin(sy) { return sy != undefined && variable_struct_names_count(sy) > 0; }
function ficha_t(X, yy, s, W) { fic_txt(s, X, yy + 10, "#ffab5e", 13, "left", true, W); return yy + 26; }
function ficha_mu(X, yy, s, W, col = "#9cc4c2") { return yy + cr_para(s, X, yy + 1, col, 11, W, "silk", 16.5); }
function ficha_p(X, yy, s, W, col = "#ffffff") { return yy + cr_para(s, X, yy + 1, col, 13, W, "silk", 19.5); }
/// Nota con filete a la izquierda
function ficha_li(X, yy, s, W, col = "#7dffc4") {
	var n = array_length(ui_wrap(s, "silk", 13, W - 23)), h = 12 + n * 19.5;
	fill_r(X, yy, W, h, "rgba(255,255,255,0.05)"); fill_r(X, yy, 3, h, col); cr_para(s, X + 13, yy + 7, "#ffffff", 13, W - 23, "silk", 19.5);
	return yy + h + 5;
}
/// Tramo de barra inclinado 20 grados
function fic_tramo(xx, yy, w, h, col) {
	if (w <= 0) return;
	var c = css_col(col), d = h * .18, a = c[1] * global.cv.alpha;
	draw_primitive_begin(pr_trianglestrip); draw_vertex_colour(xx + d, yy, c[0], a); draw_vertex_colour(xx + w + d, yy, c[0], a); draw_vertex_colour(xx - d, yy + h, c[0], a); draw_vertex_colour(xx + w - d, yy + h, c[0], a); draw_primitive_end();
}
function ficha_fila(X, yy, W, nom, b, v, mx, bajo = false, d = 0, u = "") {
	var p = round((v / b - 1) * 100), bien = bajo ? p < 0 : p > 0, a = min(1, min(v, b) / mx), z = min(1, max(v, b) / mx), tx = (d == 0 ? string(round(v)) : (d == 2 ? fmt2(v) : string_trim(string_format(v, 1, 1)))) + u, c = bien ? "#3ddc84" : "#ff4d5e", xd = X + W;
	if (p != 0) { var ps = (p > 0 ? "+" : "") + string(p) + "%"; fic_txt(ps, xd, yy + 10, c, 11, "right", true); cv_font("silkb", 11); xd -= cv_measure_text(ps) + 7; }
	fic_txt(tx, xd, yy + 10, "#ffffff", 13, "right", true);
	fic_txt(nom, X, yy + 10, "#ffffff", 13, "left", false, W * .6);
	fic_tramo(X, yy + 22.5, W, 7, "rgba(255,255,255,0.09)"); fic_tramo(X, yy + 22.5, W * a, 7, "#8b9497");
	if (p != 0) fic_tramo(X + W * a, yy + 22.5, W * (z - a), 7, c);
	return yy + 38.5;
}
function ficha_stats(F, X, yy, W, conBuild) {
	var R = global.RACES[$ F.c], Q = global.ROLES[$ F.o], s = raceSynergy(F.c, F.o), lv = conBuild ? build_equipada(F.o).lv : [], B = global.BAL;
	var hp = R.baseHp * syn_get(s, "hp") + 22 * build_nivel(lv, "st_hp"), dm = R.bulletDmg * Q.dmgMult * syn_get(s, "dmg") * (1 + B.dmgBonus[build_nivel(lv, "st_dmg")]);
	var sp = R.baseSpeed * Q.speedMult * syn_get(s, "spd") * (1 + .06 * build_nivel(lv, "st_speed")), ra = R.fireRate * (Q[$ "fireMult"] ?? 1) * syn_get(s, "rate") / (1 + B.rateBonus[build_nivel(lv, "st_rate")]);
	var vi = 100 * Q.visionMult * syn_get(s, "vis") * (1 + .08 * build_nivel(lv, "st_vision")), ca = R.baseCap * Q.cargoMult * syn_get(s, "cargo") * (1 + .15 * build_nivel(lv, "st_cargo")), cd = R.cooldown * syn_get(s, "cd") * (1 - .07 * build_nivel(lv, "st_cd")), si = (R[$ "stealth"] ?? 1) * 100;
	yy = ficha_t(X, yy, "Combate", W) + 3;
	yy = ficha_fila(X, yy, W, "Vida", R.baseHp, hp, 320); yy = ficha_fila(X, yy, W, "Daño", R.bulletDmg, dm, 34, false, 1); yy = ficha_fila(X, yy, W, "Cada disparo", R.fireRate, ra, .5, true, 2, " s"); yy = ficha_fila(X, yy, W, "DAÑO / SEG.", R.bulletDmg / R.fireRate, dm / ra, 110, false, 1) + 5;
	yy = ficha_t(X, yy, "Movimiento y sigilo", W) + 3;
	yy = ficha_fila(X, yy, W, "Velocidad", R.baseSpeed, sp, 430); yy = ficha_fila(X, yy, W, "Visión", 100, vi, 260, false, 0, "%"); yy = ficha_fila(X, yy, W, "Detección", si, si, 130, true, 0, "%") + 5;
	yy = ficha_t(X, yy, "Economía y habilidad", W) + 3;
	yy = ficha_fila(X, yy, W, "Carga", R.baseCap, ca, 420); return ficha_fila(X, yy, W, "Recarga", R.cooldown, cd, 14, true, 1, " s") - 9;
}
/// Etiqueta cuadrada; devuelve dónde empieza la siguiente
function ficha_chip(X, yy, s) { cv_font("silk", 11); var w = ceil(cv_measure_text(tr(s))) + 20; fic_caja(X, yy, w, 26, 0, "#2f626a", "#0f272e"); fic_txt(s, X + w / 2, yy + 13, "#ffffff", 11, "center"); return X + w + 6; }
/// Tarjeta para elegir entre la habilidad del personaje y la del rol
function ficha_ab(X, yy, w, nom, sub, on, act) {
	var hov = ui_btn(X, yy, w, 58, act);
	fic_caja(X, yy, w, 58, 3, on ? "#ffab5e" : "#2f626a", on ? "#1f4b52" : (hov ? "#173842" : "#0f272e"));
	fic_txt(nom, X + 12, yy + 22, "#ffffff", 13, "left", false, w - 20); fic_txt(sub, X + 12, yy + 39, "#9cc4c2", 10, "left", false, w - 20);
}
function ficha_panel(F, X, yy, W) {
	var R = global.RACES[$ F.c], Q = global.ROLES[$ F.o], b = build_equipada(F.o), i;
	if (F.tab == 0) {
		yy += 10;
		var x2 = ficha_chip(X, yy, "Rol " + tr(global.FIC_NOM[$ F.o])), ct = tr("Build") + " " + tr(b.n); global.tr_off++; ficha_chip(x2, yy, ct); global.tr_off--;
		yy = ficha_stats(F, X, yy + 40, W, true) + 14;
		var TR = global.RACE_TRAITS[$ F.c] ?? { pros: [], cons: [] }, syt = raceSynergyText(F.c, F.o);
		yy = ficha_t(X, yy, "FORTALEZAS", W); for (i = 0; i < array_length(TR.pros); i++) yy = ficha_li(X, yy, TR.pros[i], W);
		yy = ficha_t(X, yy + 9, "DEFECTOS", W); for (i = 0; i < array_length(TR.cons); i++) yy = ficha_li(X, yy, TR.cons[i], W, "#ff7ab8");
		return syt == "" ? yy : ficha_li(X, yy + 9, "★ " + syt, W, "#ffab5e");
	}
	if (F.tab == 1) {
		yy = ficha_stats(F, X, yy, W, F.wb) + 14;
		ui_btn(X, yy, W, 40, "fic:wb"); fill_r(X, yy, W, 1, "#2f626a");
		var ta = tr("Aplicar build"); cr_crudo(ta, X, yy + 25, "#ffffff", 13, "left", "middle", "silk"); cv_font("silk", 13); var ax = cv_measure_text(ta) + 8; cr_crudo(tr(b.n), X + ax, yy + 25, "#ffab5e", 13, "left", "middle", "silkb", W - ax - 60);
		if (F.wb) cr_rrect(X + W - 46, yy + 13, 46, 24, 12, "#3ddc84"); else fic_caja(X + W - 46, yy + 13, 46, 24, 12, "#2f626a", "#0b2127");
		cr_rrect(X + W - (F.wb ? 20 : 42), yy + 17, 16, 16, 8, F.wb ? "#ffffff" : "#9cc4c2");
		return yy + 40;
	}
	if (F.tab == 3) return F.draft != undefined ? ficha_editor(F, X, yy, W) : ficha_builds(F, X, yy, W);
	var T = global.FICHA_ROL[$ F.o], hw = (W - 8) / 2;
	ficha_ab(X, yy, hw, R.skillName, "Del personaje", F.a == 0, "fic:a:0"); ficha_ab(X + hw + 8, yy, hw, T[0], "Del rol", F.a == 1, "fic:a:1");
	yy += 68;
	if (F.a == 0) {
		var E = global.FICHA_RAZA[$ F.c], cd = R.cooldown * syn_get(raceSynergy(F.c, F.o), "cd"), c1 = tr("Recarga") + " " + fmt1(cd) + " s", c2 = "Duración base " + fmt1(R.duration) + " s";
		cv_font("silk", 11); var x3 = ficha_chip(X, yy, c1); if (x3 + cv_measure_text(tr(c2)) + 20 > X + W) { x3 = X; yy += 32; }
		ficha_chip(x3, yy, c2); yy += 36;
		yy = ficha_p(X, yy, E[0], W) + 5; yy = ficha_li(X, yy, "Nivel 2: se desbloquea", W); yy = ficha_li(X, yy, "Nivel 5: " + tr(E[1]), W);
	} else {
		ficha_chip(X, yy, "Rol " + tr(global.FIC_NOM[$ F.o])); yy += 36;
		yy = ficha_p(X, yy, T[1], W) + 6;
		if (F.o == "engineer") { var O = global.FICHA_OBRAS; for (i = 0; i < array_length(O); i++) {
			var L = ui_wrap(O[i][3], "silk", 11, W - 120), nl = array_length(L), ct = "· " + tr(O[i][2]), wt = W - 120;
			cv_font("silkb", 13); var nx = cv_measure_text(tr(O[i][1])) + 8; cv_font("silk", 13);
			var P = string_split(ct, " "), c1 = "", np = array_length(P), c = 0; while (c < np && nx + cv_measure_text(c1 + P[c]) <= wt) c1 += P[c++] + " ";   // lo que no cabe junto al nombre baja de línea
			var c2 = ""; while (c < np) c2 += P[c++] + " ";
			var hx = c2 == "" ? 0 : 19.5, h = max(72, 16 + 19.5 * (nl + 1) + hx), ty = yy + h / 2 - (19.5 * (nl + 1) + hx) / 2;
			cr_rrect(X, yy, W, h, 8, "#0f272e");
			ui_clip_begin(X, yy, W, h); ficha_obra(O[i][0], X + 52, yy + h / 2 + (O[i][0] == "dome" ? 0 : 13), .54); ui_clip_end();
			fic_txt(O[i][1], X + 112, ty + 10, "#ffffff", 13, "left", true);
			cr_crudo(c1, X + 112 + nx, ty + 10, "#ffffff", 13, "left", "middle", "silk"); cr_crudo(c2, X + 112, ty + 29.5, "#ffffff", 13, "left", "middle", "silk");
			for (var j = 0; j < nl; j++) fic_txt(L[j], X + 112, ty + 29.5 + hx + j * 19.5, "#9cc4c2", 11);
			yy += h + 6; } }
		yy = ficha_mu(X, yy, T[2], W);
	}
	return ficha_mu(X, yy, "Demo animada. Tócala para pausar.", W);
}
/// Mejoras de una build: primero habilidades, luego atributos. Con pinta = false solo mide.
function ficha_lista(lv, X, yy, W, pinta = true) {
	for (var g = 0; g < 2; g++) { var hay = false;
		for (var l = 5; l > 0; l--) for (var i = 0; i < array_length(lv); i++) { var e = lv[i];
			if (e[1] != l || build_es_hab(e[0]) != (g == 0)) continue;
			if (!hay) { hay = true; if (pinta) fic_txt(g == 0 ? "Habilidades" : "Estadísticas", X, yy + 8, "#9cc4c2", 11); yy += 21.5; }
			var O = global.ORGANOS[$ e[0]], T = ui_wrap(O.i, "silk", 11, W - 44), nt = array_length(T), h = 52 + nt * 16.5;
			if (pinta) {
				cr_rrect(X, yy, W, h, 8, "rgba(0,0,0,0.33)"); draw_ico(e[0], X + 6, yy + 6, 24);
				fic_txt(O.n, X + 38, yy + 16, "#ffffff", 13, "left", true); cv_font("silkb", 13); fic_txt("Nv" + string(l), X + 44 + cv_measure_text(tr(O.n)), yy + 16, "#9cc4c2", 11);
				for (var k = 0; k < nt; k++) fic_txt(T[k], X + 38, yy + 36 + k * 16.5, "#ffffff", 11);
				fic_txt(org_efecto(e[0], l), X + 38, yy + h - 15, "#7dffc4", 11, "left", false, W - 44); }
			yy += h + 5; } }
	return yy;
}
function ficha_builds(F, X, yy, W) {
	var M = build_mias(F.o), L = global.BUILDS_LISTAS[$ F.o], eq = build_equipada(F.o).id, i, tt = tr("Mis builds") + " · " + tr(global.FIC_NOM[$ F.o]);
	global.tr_off++; yy = ficha_t(X, yy, tt, W); global.tr_off--;
	if (array_length(M) == 0) yy = ficha_mu(X, yy, "Todavía no has creado ninguna.", W) + 11;
	for (i = 0; i < array_length(M); i++) yy = ficha_carta_build(F, M[i], true, M[i].id == eq, X, yy, W);
	fic_boton(X, yy, 0, 37, "+ Crear la mía", "fic:new", true); yy += 51;
	yy = ficha_t(X, yy, "Builds listas", W) + 2;
	for (i = 0; i < array_length(L); i++) yy = ficha_carta_build(F, L[i], false, L[i].id == eq, X, yy, W);
	return yy;
}
function ficha_carta_build(F, b, mia, on, X, yy, W) {
	var D = b[$ "d"] != undefined ? ui_wrap(b.d, "silk", 11, W - 24) : [], nd = array_length(D), cab = 32 + (nd > 0 ? nd * 16.5 + 5 : 0), hl = ficha_lista(b.lv, 0, 0, W - 24, false), H = cab + hl + 49, i;
	if (yy < F.cy - H || yy > view_h()) return yy + H + 8;
	fic_caja(X, yy, W, H, 10, on ? "#ffab5e" : "#2f626a", on ? "#1f4b52" : "#0f272e");
	if (mia) global.tr_off++; fic_txt(b.n, X + 12, yy + 22, "#ffffff", 13, "left", true, W - 24); if (mia) global.tr_off--;
	for (i = 0; i < nd; i++) fic_txt(D[i], X + 12, yy + 43 + i * 16.5, "#9cc4c2", 11);
	ficha_lista(b.lv, X + 12, yy + cab, W - 24);
	var by = yy + H - 48, bx = X + 12;
	bx += fic_boton(bx, by, 0, 37, on ? "EQUIPADA" : "Equipar", "fic:eq:" + b.id, true, !on) + 8;
	if (mia) { bx += fic_boton(bx, by, 0, 37, "Editar", "fic:edit:" + b.id) + 8; fic_boton(bx, by, 0, 37, F.armed == b.id ? "¿SEGURO?" : "Borrar", "fic:del:" + b.id); }
	else fic_boton(bx, by, 0, 37, "Copiar y editar", "fic:copy:" + b.id);
	return yy + H + 8;
}
function ficha_editor(F, X, yy, W) {
	var D = F.draft, left = BUILD_MAX - build_gasto(D.lv), nh = build_habs(D.lv), i, px, bw;
	yy = ficha_t(X, yy, "Nombre", W);
	ui_btn(X, yy, W, 40, "fic:nombre"); fic_caja(X, yy, W, 40, 8, F.edit ? "#ffab5e" : "#2f626a", "#0a1c21");
	global.tr_off++; fic_txt(D.n + ((F.edit && (current_time div 400) mod 2 == 0) ? "|" : ""), X + 10, yy + 20, "#ffffff", 13, "left", false, W - 20); global.tr_off--; yy += 48;
	var yp = yy; yy += 53;
	yy = ficha_t(X, yy, "Habilidades (" + string(nh) + "/3)", W); yy = ficha_mu(X, yy, "Puedes mezclar roles. Baja una a 0 para cambiarla.", W) + 6;
	px = X; for (i = 0; i < 4; i++) { var nm = global.FIC_NOM[$ global.FIC_ROLES[i]]; cv_font("silk", 13); bw = ceil(cv_measure_text(tr(nm))) + 28;
		if (px > X && px + bw > X + W) { px = X; yy += 43; }
		fic_boton(px, yy, bw, 37, nm, "fic:dtab:" + global.FIC_ROLES[i], F.dtab == global.FIC_ROLES[i]); px += bw + 6; }
	yy += 43;
	var A = global.RUN_ABILITIES[$ F.dtab], S = global.RUN_STATS;
	for (i = 0; i < array_length(A); i++) yy = ficha_punto(D, A[i].id, left, nh, X, yy, W);
	yy = ficha_t(X, yy + 9, "Estadísticas", W);
	for (i = 0; i < array_length(S); i++) yy = ficha_punto(D, S[i].id, left, nh, X, yy, W);
	yy = ficha_t(X, yy + 9, "Tu build", W);
	yy = (array_length(D.lv) > 0 ? ficha_lista(D.lv, X, yy, W) : ficha_mu(X, yy, "Reparte puntos para verla aquí.", W)) + 8;
	var BT = [["Guardar y equipar", "save"], ["Reiniciar puntos", "reset"], ["Cancelar", "cancel"]]; px = X;
	for (i = 0; i < 3; i++) { cv_font("silk", 13); bw = ceil(cv_measure_text(tr(BT[i][0]))) + 28; if (px > X && px + bw > X + W) { px = X; yy += 43; }
		fic_boton(px, yy, bw, 37, BT[i][0], "fic:" + BT[i][1], i == 0, i > 0 || array_length(D.lv) > 0); px += bw + 8; }
	// los puntos libres se quedan a la vista al bajar
	yp = max(yp, F.cy); ui_btn(X, yp, W, 39, "mod:none"); fic_caja(X, yp, W, 39, 8, "#ffab5e", "#1b4048"); fic_txt("Puntos libres: " + string(left) + " de " + string(BUILD_MAX), X + 10, yp + 20, left > 0 ? "#ffffff" : "#7dffc4", 13);
	return yy + 37;
}
function ficha_punto(D, sid, left, nh, X, yy, W) {
	var O = global.ORGANOS[$ sid], l = build_nivel(D.lv, sid), lleno = build_es_hab(sid) && l == 0 && nh >= 3, T = ui_wrap(O.i, "silk", 11, W - 86), nt = array_length(T);
	var ef = (l > 0 ? tr("Ahora") + ": " + tr(org_efecto(sid, l)) : "") + (l > 0 && l < 5 ? " · " : "") + (l < 5 ? tr("Con") + " " + string(l + 1) + ": " + tr(O.v[l]) : " (" + tr("máximo") + ")");
	global.tr_off++; var E = ui_wrap(ef, "silk", 11, W - 86); global.tr_off--;
	var ne = array_length(E), H = max(83, 35.5 + (nt + ne) * 16.5);
	if (yy < global.ficha.cy - H || yy > view_h()) return yy + H + 5;
	if (l > 0) fic_caja(X - 2, yy - 2, W + 4, H + 4, 10, "#ffab5e", "#143139");
	cr_rrect(X, yy, W, H, 8, "rgba(0,0,0,0.33)");
	draw_ico(sid, X + 6, yy + 6, 24);
	fic_txt(O.n, X + 38, yy + 16, "#ffffff", 13, "left", true); cv_font("silkb", 13); fic_txt("Nv" + string(l) + "/5", X + 44 + cv_measure_text(tr(O.n)), yy + 16, "#9cc4c2", 11);
	for (var i = 0; i < nt; i++) fic_txt(T[i], X + 38, yy + 36 + i * 16.5, "#ffffff", 11);
	for (var j = 0; j < ne; j++) cr_crudo(E[j], X + 38, yy + 38 + (nt + j) * 16.5, "#7dffc4", 11, "left", "middle", "silk");
	fic_boton(X + W - 40, yy + 6, 34, 34, "+", "fic:plus:" + sid, true, l < 5 && left > 0 && !lleno); fic_boton(X + W - 40, yy + 44, 34, 34, "-", "fic:minus:" + sid, false, l > 0);
	return yy + H + 5;
}

// ---------- vista animada (480×270) ----------
function ficha_obra(tipo, xx, yy, k) {   // (xx, yy) = base de la obra
	var t = current_time / 1000, c8 = floor(t * 8) mod 8, bl = function(s, sx, sy, w, h, dx, dy, k) { cv_draw_sprite_part(s, sx, sy, w, h, dx, dy, w * 2 * k, h * 2 * k); };
	switch (tipo) {
		case "turret": bl(spr_ing_ts, 0, 0, 72, 72, xx - 72 * k, yy - 96 * k, k); bl(spr_ing_t1a, c8 * 72, 0, 72, 72, xx - 72 * k, yy - 96 * k, k); break;
		case "eye": bl(spr_ing_ts, 144, 0, 72, 72, xx - 72 * k, yy - 96 * k, k); bl(spr_ing_ojo_defensor_a, c8 * 88, 0, 88, 96, xx - 88 * k, yy - 144 * k, k); break;
		case "heal": bl(spr_ing_h1, c8 * 96, 0, 96, 96, xx - 96 * k, yy - 140 * k, k); break;
		case "warehouse": bl(spr_ing_wla, c8 * 64, 512, 64, 64, xx - 64 * k, yy - 80 * k, k); break;
		case "colony": bl(spr_ing_s_abismo, 0, 0, 64, 48, xx - 64 * k, yy - 48 * k, k); bl(spr_ing_cra, c8 * 64, 0, 64, 48, xx - 64 * k, yy - 48 * k, k); bl(spr_ing_cra, c8 * 64, 48, 64, 48, xx - 64 * k, yy - 48 * k, k); break;
		case "colony2": bl(spr_ing_ca_a, c8 * 160, 0, 160, 96, xx - 104 * k, yy - 76 * k, k * .62); break;
		case "dome": if (global.fic_cup == undefined) { global.fic_cup = { team: "ally", sf: [-1, -1], box: [[0, 0], [0, 0]], n: 0, t0: 0, caida: undefined, sec: [] };   // (xx, yy) = centro; la misma cúpula de la partida, en pequeño
				for (var q = 0; q < CUP_N; q++) array_push(global.fic_cup.sec, { hp: 1, broke: undefined, mend: undefined, ht: -9, hx: 0, hy: 0 }); }
			var D = global.fic_cup, F = { x: 0, y: 0, rx: 168, up: 114, down: 134, top: 200 };
			for (var e = 0; e < 2; e++) if (!surface_exists(D.sf[e])) cup_capa(D, F, e, 0);
			cv_save(); cv_translate(xx, yy + 9 * k); cv_scale(k / CUP_PX, k / CUP_PX);
			gpu_set_blendmode_ext(bm_one, bm_inv_src_alpha); gpu_set_texfilter(true);
			for (e = 0; e < 2; e++) draw_surface_ext(D.sf[e], D.box[e][0], D.box[e][1], CUP_PX, CUP_PX, 0, c_white, 1);
			gpu_set_texfilter(false); cv_target_blend(); cup_adornos(D, F, t); cv_restore();
			break;
	}
}
function fic_bala(xx, yy, col) {
	xx = round(xx - 6); yy = round(yy - 6);
	fill_r(xx - 2, yy - 2, 16, 16, "#080e10"); fill_r(xx + 3, yy, 6, 12, col); fill_r(xx, yy + 3, 12, 6, col); fill_r(xx + 3, yy + 3, 3, 3, "#ffffff");
}
/// Sombra, balanceo y célula, como en la partida
function fic_unidad(xx, yy, r, L, ang, t, golpe, foe = false) {
	cv_fill_style("rgba(0,8,12,.5)"); cv_begin(); cv_arc(xx, yy + r * 1.5, r * .7, 0, TAU); cv_fill();
	drawPolishedPixelCell(xx, yy + sin(t * 2.4 + xx * .004) * 5 - 4, r, L, ang, t, { anim: fic_anim(golpe), isEnemy: foe });
}
/// Rótulo con sombra dura
function fic_rot(s, xx, yy, col, px, al = 1) { cv_alpha(clamp(al, 0, 1)); cr_plain(s, xx + 2, yy + 2, "#080e10", px, "center", "middle", "silkb"); cr_plain(s, xx, yy, col, px, "center", "middle", "silkb"); cv_alpha(1); }
/// Un disparo de p a q lanzado en t0 (520 u/s) con chispas al llegar; devuelve el tiempo desde el impacto (o -1)
function fic_tiro(t, t0, x0, y0, x1, y1, col, libre = false) {
	var h = t - t0, d = point_distance(x0, y0, x1, y1), v = d / 520;
	if (h < 0) return -1;
	if (h < v) { fic_bala(x0 + (x1 - x0) * h / v, y0 + (y1 - y0) * h / v, col); return -1; }
	var z = h - v;
	if (!libre && z < .4) { cv_alpha(1 - z * 2.5); for (var i = 0; i < 8; i++) fill_r(x1 + cos(i * .8) * z * 150, y1 + sin(i * .8) * z * 150, 6, 6, col); cv_alpha(1); }
	return z;
}
function fic_barra(xx, yy, f, col) { fill_r(xx - 30, yy - 50, 60, 9, "#080e10"); fill_r(xx - 28, yy - 48, 56 * clamp(f, 0, 1), 5, col); }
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
		var ing = F.a == 1 && F.o == "engineer";
		fic_rot(ing ? fic_ing_paso(t) : string_upper(F.a == 1 ? global.FICHA_ROL[$ F.o][0] : global.RACES[$ F.c].skillName), 240, 18, "#ffffff", ing ? 13 : 14);
		if (!F.play) fic_rot("PAUSA", ing ? 440 : 430, ing ? 258 : 18, "#ffd45e", 12); }
	cv_restore(); ui_clip_end();
}
function ficha_demo(F, t, L) {
	var kr = F.c, kit = kitOf(kr), R = global.RACES[$ kr], tool = F.a == 1 ? F.o : "", e = t - 1.2, on = e >= 0, col = global.RACE_PALETTES[$ kr].main, i, t0;
	if (tool == "engineer") { cv_scale(.4, .4); ficha_demo_ing(t, L); return; }
	cv_translate(0, -14); cv_scale(.7, .7);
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
		fic_rot(string(round(f * 80)) + "/80", 470, 180, "#7dffc4", 17);
	}
	if (tool == "scout") { var rv = on ? clamp(e / .45, 0, 1) * 200 : 0; ve = rv > 60;
		if (on) { rolFrame(spr_rol_bs, 0, 500, 275, 68, false); rolFrame(spr_rol_bfa, floor(t * 10) mod 12, 500, 275, 68, false); } }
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
	if (tool == "scout") {   // niebla: solo se ve lo que alcanzan la célula y la baliza
		for (var fy = 0; fy < 406; fy += 4) { var I = [], d1 = 110 * 110 - sqr(fy + 2 - me[1]), d2 = (on ? sqr(rv) : 0) - sqr(fy + 2 - 275), fx = 0;
			if (d1 > 0) array_push(I, [me[0] - sqrt(d1), me[0] + sqrt(d1)]); if (d2 > 0) array_push(I, [500 - sqrt(d2), 500 + sqrt(d2)]);
			for (i = 0; i <= array_length(I); i++) { var fe = i < array_length(I) ? I[i][0] : 690; if (fe > fx) fill_r(round(fx / 4) * 4, fy, round((fe - fx) / 4) * 4, 4, "rgba(5,2,12,.86)"); if (i < array_length(I)) fx = max(fx, I[i][1]); } }
		if (on) { rolFrame(spr_rol_bfa, floor(t * 10) mod 12, 500, 275, 68, false); if (rv > 150) ring_stroke(500, 275, rv, "#4fc1ee", 2, [10, 10]); } }
	fic_unidad(me[0], me[1], kr == "leukocyte" ? 28 : 24, L, arctan2(fo[1] - me[1], (ve ? fo[0] : 600) - me[0]), t, mh); fic_barra(me[0], me[1], mhp, "#4ddb8f");
	if (ve) { var V = look_copy(global.LOOK_BASE); V.race = kr == "virus" ? "amoeba" : "virus"; V.trail = "none"; V.colorId = "race";
		fic_unidad(fo[0], fo[1], 24, V, pi, t, fh, true); fic_barra(fo[0], fo[1], max(.1, fhp), "#ff576d"); }
	if (on && tool == "hunter") { ring_stroke(me[0], me[1], 34, "#f9924d", 2); ring_stroke(fo[0], fo[1], 38 + sin(t * 8) * 2, "#ff576d", 3, [5, 4]); }
	if (on && tool == "" && kr == "leukocyte") ring_stroke(me[0], me[1], 42, "#8cd9f8", 3);
	if (!on) return;
	var SW = { amoeba: 75, virus: 130, parasite: 85, leukocyte: 120, anti: 260, neutro: 170, nk: 120, plaq: 160 }, rs = tool == "" ? (SW[$ kr] ?? 0) : (tool == "hunter" ? 320 : 0), cs = tool == "" ? col : "#ff576d";
	if (rs > 0 && e < .45) { cv_alpha(1 - e / .45); ring_stroke(me[0], me[1], 8 + (rs - 8) * e / .45, cs, 3); cv_alpha(1); }
	if ((tool == "" || tool == "hunter") && e < 1.15) fic_rot("¡" + (tool == "" ? tr(R.skillName) : tr("GRITO DE GUERRA")) + "!", me[0] + 20, me[1] - 60 - e * 30, cs, 17, (1.15 - e) * 1.4);
}
// Ingeniero: 19 segundos de base completa (mundo de 1200 x 675 a escala .4). La Madre está en (600, 390).
global.fic_ing = undefined;
global.fic_cup = undefined;   // la cúpula pequeña de la lista de obras
function fic_ing_paso(t) { static S = ["1 · LEVANTA TUS OBRAS", "2 · AMPLÍA LA COLONIA", "3 · LIBERA EL OJO (TORRE REFORZADA)", "4 · COLOCA LA CÚPULA", "5 · LAS TORRES DEFIENDEN", "6 · ROMPEN UNA ZONA Y ENTRAN", "7 · CAE LA CÚPULA ENTERA"]; return S[t < 2.5 ? 0 : (t < 3.6 ? 1 : (t < 6 ? 2 : (t < 8.6 ? 3 : (t < 10.6 ? 4 : (t < 13.4 ? 5 : 6)))))]; }
/// Posición en el instante q siguiendo los puntos [t, x, y]
function fic_ruta(K, q) { var n = array_length(K), i = 0; while (i < n - 1 && q >= K[i + 1][0]) i++; var A = K[i], B = K[min(i + 1, n - 1)], w = i >= n - 1 ? 0 : clamp((q - A[0]) / (B[0] - A[0]), 0, 1); return [A[1] + (B[1] - A[1]) * w, A[2] + (B[2] - A[2]) * w]; }
/// Prepara el guion: torres, rivales, golpes a la cúpula y todos los disparos ya resueltos
function fic_ing_crear() {
	var TP = [[-390, 0], [-235, -145], [235, -145], [390, 0], [235, 150], [-235, 150]], M = { x: 600, y: 390 }, P = [], G, i, j, k;
	for (i = 0; i < 6; i++) array_push(P, [600 + TP[i][0], 390 + TP[i][1]]);
	G = { T: P, mom: M, F: cup_forma(P, M), D: { team: "ally", sf: [-1, -1], box: [[0, 0], [0, 0]], n: 0, t0: 7.2, caida: undefined, forma: undefined, sec: [] } };
	G.D.forma = G.F;
	// rivales: vul = desde cuándo pueden caer, hp = impactos que aguantan
	G.foes = [{ b: 8.2, vul: 11.2, hp: 13, k: [[8.2, 1190, 455], [9, 1125, 455], [11.1, 1125, 455], [12.8, 885, 455]], h: [], dead: 99 }, { b: 8.5, vul: 15, hp: 12, k: [[8.5, 10, 455], [9.3, 75, 455], [15, 75, 455], [17, 330, 440]], h: [], dead: 99 },
		{ b: 12.9, vul: 15, hp: 9, k: [[12.9, 20, 170], [13.4, 110, 210], [15, 110, 210], [17, 400, 290]], h: [], dead: 99 }, { b: 13.4, vul: 15, hp: 9, k: [[13.4, 1190, 200], [13.9, 1100, 235], [15, 1100, 235], [17, 800, 290]], h: [], dead: 99 }];
	// golpes contra la cúpula: [segundo, zona, daño, rival]
	G.hits = [[9.2, 0, 25, 0], [9.5, 5, 20, 1], [9.9, 0, 25, 0], [10.3, 5, 20, 1], [10.6, 0, 30, 0], [13.6, 5, 80, 1], [13.9, 7, 80, 2], [14.1, 2, 80, 1], [14.3, 9, 80, 3], [14.5, 11, 80, 3]];
	G.puesto = [[300, 325], [900, 325], [290, 465], [910, 465], [500, 290], [700, 290], [490, 420], [710, 420]];
	var Q = [];
	for (k = 0; k < 12; k++) { for (i = 0; i < 6; i++) array_push(Q, { t0: 8.4 + k * 1.1 + i * .17, d: .4, i: i, m: -1, x: P[i][0], y: P[i][1] - 40, r: 560 });
		for (i = 0; i < 8; i++) array_push(Q, { t0: 9 + k * .9 + i * .11, d: .05, i: -1, m: i, x: G.puesto[i][0], y: G.puesto[i][1], r: 430 }); }
	array_sort(Q, function(a, b) { return sign(a.t0 - b.t0); });
	G.shots = [];
	for (i = 0; i < array_length(Q); i++) { var v = Q[i], f = v.t0 + v.d, best = v.r, e, p; k = -1;
		for (j = 0; j < 4; j++) { e = G.foes[j]; if (f < e.b + .3 || (v.m >= 0 && f < e.vul) || f >= e.dead - .15) continue; p = fic_ruta(e.k, f); var d = point_distance(v.x, v.y, p[0], p[1]); if (d < best) { best = d; k = j; } }
		if (k < 0) continue;
		e = G.foes[k]; p = fic_ruta(e.k, f + best / 900);
		var ti = f + point_distance(v.x, v.y, p[0], p[1]) / 900;
		array_push(G.shots, { i: v.i, m: v.m, j: k, t0: v.t0, f: f, ti: ti, x: v.x, y: v.y, qx: p[0], qy: p[1] });
		array_push(e.h, ti);
		if (ti >= e.vul) { var c = 0; for (j = 0; j < array_length(e.h); j++) if (e.h[j] >= e.vul) c++; if (c == e.hp) e.dead = ti; } }
	// suelo de la colonia ampliada
	var A = [{ x: 590, y: 550, r: 84 }, { x: 600, y: 360, r: 50 }, { x: 405, y: 400, r: 44 }, { x: 795, y: 385, r: 50 }];
	for (i = 0; i < 6; i++) array_push(A, { x: P[i][0], y: P[i][1], r: 30 });
	for (i = 0; i < 4; i++) { var N = global.SC_NIDOS[i]; array_push(A, { x: 440 + N[0] * 2 + N[2], y: 424 + N[1] * 2 + N[3] * 1.35, r: N[2] }); }
	G.S = { sf: -1, team: "ally", x: 600, y: 400, rx: 425, up: 185, down: 195, ox: 0, oy: 0, sueltas: true };
	G.S.bocas = suelo_bocas(G.S, [{ x: 475, y: 465 }, { x: 735, y: 455 }], A);
	for (i = 0; i < array_length(G.S.bocas); i++) { var b = G.S.bocas[i]; array_push(A, { x: b.x, y: b.y + b.nido[3] * .35, r: b.r }); }
	G.A = A;
	return G;
}
function fic_ing_soltar() { cup_soltar(global.fic_cup); global.fic_cup = undefined; var G = global.fic_ing; if (G == undefined) return; cup_soltar(G.D); if (surface_exists(G.S.sf)) surface_free(G.S.sf); global.fic_ing = undefined; }
function fic_bolt(x0, y0, x1, y1, w, col) { var xx = x0 + (x1 - x0) * w, yy = y0 + (y1 - y0) * w; fill_r(xx - 13, yy - 13, 26, 26, "#080e10"); fill_r(xx - 10, yy - 10, 20, 20, col); fill_r(xx - 4, yy - 4, 8, 8, "#ffffff"); }
function fic_chispas(xx, yy, z, col, r) { if (z < 0 || z > .4) return; cv_alpha(1 - z * 2.5); for (var i = 0; i < 8; i++) fill_r(xx + cos(i * .8) * z * r * 4 - 6, yy + sin(i * .8) * z * r * 4 - 6, 12, 12, col); cv_alpha(1); }
/// Estado de la cúpula en el instante t, repasando los golpes (el vídeo puede volver atrás)
function fic_ing_cupula(G, t) {
	var D = G.D, F = G.F, i, j; D.sec = []; D.caida = undefined;
	for (i = 0; i < CUP_N; i++) array_push(D.sec, { hp: 1, broke: undefined, mend: undefined, ht: -9, hx: 0, hy: 0 });
	for (i = 0; i < array_length(G.hits); i++) { var h = G.hits[i]; if (t < h[0] || D.caida != undefined) break;
		var p = cup_punto(F, (h[1] + .5) / CUP_N * TAU, 0), q = D.sec[h[1]], rotas = 0;
		q.ht = h[0]; q.hx = p[0]; q.hy = p[1]; if (q.hp > 0) { q.hp = max(0, q.hp - h[2] / (CUP_HP / CUP_N)); if (q.hp == 0) q.broke = h[0]; }
		for (j = 0; j < CUP_N; j++) if (D.sec[j].hp <= 0) rotas++;
		if (rotas >= CUP_N / 2) { for (j = 0; j < CUP_N; j++) D.sec[j].hp = 0; D.caida = { t: h[0], o: cup_superf(F, p[0], p[1]) }; } }
}
function fic_ing_capa(G, delante, t) {
	var D = G.D; if (D.caida != undefined && t - D.caida.t > CUP_FIN) return;
	var F = t < 8 ? cup_crece(G.F, (t - 7.2) / .8) : G.F;
	if (!surface_exists(D.sf[delante]) || D.n mod 2 == delante || F != G.F) cup_capa(D, F, delante, t);
	gpu_set_blendmode_ext(bm_one, bm_inv_src_alpha);
	draw_surface_ext(D.sf[delante], D.box[delante][0], D.box[delante][1], CUP_PX, CUP_PX, 0, c_white, 1);
	cv_target_blend();
	if (delante) cup_adornos(D, F, t);
}
/// El suelo crece desde el nido: crece va de 0 a 1
function fic_ing_suelo(G, crece, t) {
	var S = G.S, q = crece * crece * (3 - 2 * crece), R = 100 + 560 * q, f = floor(t / .15), i;
	if (!surface_exists(S.sf)) suelo_hornear(S, G.A);
	if (crece >= 1) draw_surface_ext(S.sf, S.ox * 2, S.oy * 2, 2, 2, 0, c_white, 1);
	else { var w = surface_get_width(S.sf), h = surface_get_height(S.sf);
		for (i = 0; i < h; i += 3) { var dy = ((S.oy + i) * 2 - 550) * 1.35, d = sqr(R * (1 + (esc_h2(i, 0, 21) - .5) * .12)) - dy * dy; if (d <= 0) continue;
			var x0 = max(0, floor((590 - sqrt(d)) / 2 - S.ox)), x1 = min(w, ceil((590 + sqrt(d)) / 2 - S.ox)); if (x1 > x0) draw_surface_part_ext(S.sf, x0, i, x1 - x0, min(3, h - i), (S.ox + x0) * 2, (S.oy + i) * 2, 2, 2, c_white, 1); }
		if (crece > 0) { var np = sprite_get_width(spr_ing_piedras_a) div 16;   // piedras que brotan en el frente
			for (i = 0; i < 70; i++) { var a = i / 70 * TAU, xx = 590 + cos(a) * R, yy = 550 + sin(a) * R / 1.35; if (suelo_borde(S, xx, yy) > 1) continue;
				fill_r(round(xx / 2) * 2 - 6, round(yy / 2) * 2, 12, 4, "#c2566e"); ingBlit(spr_ing_piedras_a, (i mod np) * 16, 0, 16, 16, round(xx / 2) * 2 - 16, round((yy - abs(sin(t * 9 + i * 2.4)) * 8) / 2) * 2 - 24, false); } } }
	for (i = 0; i < array_length(S.bocas); i++) { var b = S.bocas[i], N = b.nido; if (crece < 1 && point_distance(b.x, b.y * 1.35, 590, 742) > R) continue;
		ingBlit(spr_ing_ca_a, ((f + b.fase) mod 8) * 160 + N[0], N[1], N[2], N[3], b.x - N[2], b.y - N[3], false); suelo_frente("ally", { x: b.x, y: b.y + N[3] * .35, r: b.r }); }
}
/// Ingeniero: levanta la base, la colonia crece, las torres sueltan el ojo, coloca la cúpula y los rivales la rompen
function ficha_demo_ing(t, L) {
	if (global.fic_ing == undefined) global.fic_ing = fic_ing_crear();
	var G = global.fic_ing, at = function(t, s, d = .4) { return clamp((t - s) / d, 0, 1); }, op = at(t, 6, 2), i, j, v, cup = t > 7.2, U = [], V = look_copy(global.LOOK_BASE), f8 = floor(t * 8) mod 8;
	V.race = "virus"; V.trail = "none"; V.colorId = "race";
	G.D.n++;
	if (cup) fic_ing_cupula(G, t);
	if (t >= 2.6) fic_ing_suelo(G, clamp((t - 2.6) / 3.2, 0, 1), t);
	if (cup) fic_ing_capa(G, 0, t);
	// qué disparo lleva cada torre y cada esbirro
	var AT = array_create(6, undefined), AM = array_create(8, undefined), nS = array_length(G.shots);
	for (i = 0; i < nS; i++) { v = G.shots[i]; if (v.t0 > t) break; if (v.i >= 0) { if (t < v.t0 + 1) AT[v.i] = v; } else if (t >= v.f && t < v.f + .3) AM[v.m] = v; }
	// todo por profundidad: [y, tipo, índice]
	array_push(U, [355, 0, 0], [375, 1, 0], [376, 2, 0], [520, 3, 0]);
	for (i = 0; i < 6; i++) array_push(U, [390 + (G.T[i][1] - 390) * (.9 + .1 * op), 4, i]);
	for (i = 0; i < 8; i++) if (t >= 3.8 + i * .4) array_push(U, [G.puesto[i][1], 5, i]);
	for (i = 0; i < 4; i++) { var e = G.foes[i]; if (t >= e.b && t < e.dead) array_push(U, [t >= e.vul ? fic_ruta(e.k, t)[1] : 9999, 6, i]); }
	array_sort(U, function(a, b) { return sign(a[0] - b[0]); });
	var cura = (t > 12.4 && t < 14.4) || (t > 16.2 && t < 18.4), lleno = t < 4.8 ? 0 : (t < 6.2 ? 4 : (t < 7.2 ? 8 : (t < 10.4 ? 4 : 8))), dw = (t > 4.4 && t < 6.6) || (t > 9.6 && t < 10.8), delante = false;
	for (j = 0; j < array_length(U); j++) { var o = U[j], n = o[2], q, p;
		if (!delante && o[0] > 9000) { delante = true; if (cup) fic_ing_capa(G, 1, t); }
		switch (o[1]) {
			case 0: fic_unidad(600, 345, 36, L, 0, t, false); break;
			case 1: q = at(t, .5); if (q > 0) { cv_alpha(q); ingBlit(cura ? spr_ing_c3 : spr_ing_h3, (cura ? floor(t / .09) mod 12 : floor(t / .15) mod 8) * 96, 0, 96, 96, 309, 255, false); cv_alpha(1); } break;
			case 2: q = at(t, .8); if (q > 0) { cv_alpha(q); ingBlit(dw ? spr_ing_wda : spr_ing_wla, (floor(t * 8) mod (dw ? 6 : 8)) * 64, lleno * 2 * 64, 64, 64, 731, 305, false); cv_alpha(1); } break;
			case 3: if (t < 2.6) { q = at(t, .2); if (q > 0) { cv_alpha(q); ficha_obra("colony", 600, 540, 1); cv_alpha(1); } }
				else { var dp = t > 4.5 && (t < 7.4 || (t > 9 && t < 11.5)); ingBlit(dp ? spr_ing_cad_a : spr_ing_ca_a, (floor(t * (dp ? 10 : 8)) mod (dp ? 6 : 8)) * 160, 0, 160, 96, 440, 424, false); suelo_frente("ally", { x: 590, y: 550, r: 84 }); } break;
			case 4: q = at(t, 1 + n * .15); if (q <= 0) break; cv_alpha(q);
				var tx = 600 + (G.T[n][0] - 600) * (.9 + .1 * op), ty = o[0];
				ingBlit(spr_ing_ts, 144, 0, 72, 72, tx - 72, ty - 96, false);
				if (t < 3.6) ingBlit(spr_ing_t3a, f8 * 72, 0, 72, 72, tx - 72, ty - 96, false);
				else { v = AT[n]; var hj = spr_ing_ojo_defensor_a, fila = n, cu = floor(t * 10) mod 8;
					if (v != undefined) { hj = spr_ing_ojo_ataca_a; fila = ((round(arctan2(v.qy - ty, v.qx - tx) / (pi / 3)) mod 6) + 6) mod 6; cu = min(9, floor((t - v.t0) * 10)); }
					else if (t < 5.6) { hj = spr_ing_ojo_salida_a; cu = min(15, floor((t - 3.6) * 8)); } else if (op > 0 && op < 1) hj = spr_ing_ojo_camina_a;
					ingBlit(hj, cu * 88, fila * 96, 88, 96, tx - 88, ty - 144, false); }
				cv_alpha(1); break;
			case 5: var w = at(t, 3.8 + n * .4, 1), ms = global.SC_SALIDAS[n mod 5], r0 = G.puesto[n]; v = AM[n];
				p = [lerp(600 + ms[0], r0[0], w), lerp(520 + ms[1], r0[1], w) + (w < 1 ? 0 : sin(t * 3 + n) * 4)];
				fic_unidad(p[0], p[1], 16, L, v != undefined ? arctan2(v.qy - p[1], v.qx - p[0]) : 0, t, false); break;
			case 6: var R = G.foes[n], gp = false, c = 0; p = fic_ruta(R.k, t);
				for (i = 0; i < array_length(R.h); i++) { if (t >= R.h[i] && t < R.h[i] + .12) gp = true; if (R.h[i] >= R.vul && R.h[i] <= t) c++; }
				fic_unidad(p[0], p[1], 32, V, arctan2(390 - p[1], 600 - p[0]), t, gp, true); if (t >= R.vul) fic_barra(p[0], p[1], 1 - c / R.hp, "#ff576d"); break;
		} }
	if (!delante && cup) fic_ing_capa(G, 1, t);
	for (i = 0; i < nS; i++) { v = G.shots[i]; if (v.f > t) { if (v.t0 > t) break; continue; } if (t < v.ti) fic_bolt(v.x, v.y, v.qx, v.qy, (t - v.f) / (v.ti - v.f), "#4fc1ee"); else fic_chispas(v.qx, v.qy, t - v.ti, "#4fc1ee", 40); }
	for (i = 0; i < array_length(G.hits); i++) { var h = G.hits[i]; if (t < h[0] - .3 || t > h[0] + .4) continue; p = cup_punto(G.F, (h[1] + .5) / CUP_N * TAU, 0);
		if (t < h[0]) { var fr = fic_ruta(G.foes[h[3]].k, h[0] - .3); fic_bolt(fr[0], fr[1], p[0], p[1], (t - h[0] + .3) / .3, "#ff576d"); } else fic_chispas(p[0], p[1], t - h[0], "#ff576d", 60); }
	// biomasa que entra en la colonia y pasa al almacén
	static BM = [[4.5, 7, 300, 325, 600, 500], [4.6, 7, 910, 465, 600, 500], [4.4, 6.6, 600, 480, 795, 360], [9, 11, 290, 465, 600, 500], [9.6, 10.8, 600, 480, 795, 360]];
	cv_fill_style("#4ddb8f");
	for (i = 0; i < 5; i++) { var bm = BM[i]; if (t >= bm[0] && t < bm[1]) for (j = 0; j < 4; j++) { q = frac((t - bm[0]) * 1.2 + j / 4); cv_begin(); cv_arc(lerp(bm[2], bm[4], q), lerp(bm[3], bm[5], q) - sin(q * pi) * 60, 9, 0, TAU); cv_fill(); } }
	// los rivales que entran hieren al Ingeniero y el órgano curativo lo sana
	static HR = [[12, 0], [12.5, 0], [15.6, 1], [16, 1]];
	var vida = 1;
	for (i = 0; i < 4; i++) { var hr = HR[i]; if (G.foes[hr[1]].dead < hr[0] - .3 || t < hr[0] - .3) continue; p = fic_ruta(G.foes[hr[1]].k, hr[0] - .3);
		if (t < hr[0]) fic_bolt(p[0], p[1], 600, 345, (t - hr[0] + .3) / .3, "#ff576d"); else { fic_chispas(600, 345, t - hr[0], "#ff576d", 60); vida -= .22; } }
	if (cura) { vida = min(1, vida + (t - (t < 15 ? 12.4 : 16.2)) * .35);
		for (i = 0; i < 5; i++) { q = frac(t * 1.4 + i / 5); var hx = 405 + 195 * q, hy = 350 - sin(q * pi) * 70; fill_r(hx - 4, hy - 12, 8, 24, "#7dffc4"); fill_r(hx - 12, hy - 4, 24, 8, "#7dffc4"); }
		cv_alpha(.8); ring_stroke(600, 345, 62 + sin(t * 8) * 5, "#7dffc4", 5); cv_alpha(1); }
	if (vida < .999 && t > 11.5 && t < 18.4) fic_barra(600, 320, vida, "#4ddb8f");
	for (i = 0; i < 4; i++) { var fd = G.foes[i]; if (t >= fd.dead) { p = fic_ruta(fd.k, fd.dead); fic_chispas(p[0], p[1], t - fd.dead, "#ff576d", 90); } }
}
/// Estado de animación de las células del ensayo (parpadeo blanco al recibir un golpe)
function fic_anim(golpe) { static A = createCellAnimState(); static B = createCellAnimState(); B.hitFlash = .2; return golpe ? B : A; }
