// =====================================================================================
// BARRA DE BUILD EN PARTIDA: subir mejoras sin pausar, guiada por la build equipada, y panel para cambiarla
// =====================================================================================
global.mob = { open: false, pick: "", tab: "rec", got: "", gotT: 0, abil: [], pag: 0 };

function build_partida(rol) { var b = build_equipada(rol); return { id: b.id, n: b.n, lv: build_limpia(b.lv), mia: string_char_at(b.id, 1) == "m" }; }
function plan_lv() { return (ST.run != undefined && ST.run[$ "build"] != undefined) ? ST.run.build.lv : []; }
function plan_hecho() { var L = plan_lv(); for (var i = 0; i < array_length(L); i++) if ((ST.run.cards[$ L[i][0]] ?? 0) < L[i][1]) return false; return true; }
/// Tope por mejora = lo repartido en la build; al completarla, sus mejoras suben hasta 5. Lo que no está en la build no se compra
function plan_tope(sid) { var n = build_nivel(plan_lv(), sid); return n > 0 && plan_hecho() ? 5 : n; }
function plan_habs_usadas() { var n = 0, K = struct_get_names(ST.run.cards); for (var i = 0; i < array_length(K); i++) if (build_es_hab(K[i]) && ST.run.cards[$ K[i]] > 0) n++; return n; }
function plan_puede(sid) { var l = ST.run.cards[$ sid] ?? 0; return l < plan_tope(sid) && (l > 0 || !build_es_hab(sid) || plan_habs_usadas() < global.RUN_TUNING.slots); }
/// La siguiente mejora recomendada: un nivel de cada cosa por vuelta
function plan_mejor() {
	var L = plan_lv();
	for (var r = 1; r <= 5; r++) for (var i = 0; i < array_length(L); i++) if (L[i][1] >= r && (ST.run.cards[$ L[i][0]] ?? 0) < r && plan_puede(L[i][0])) return L[i][0];
	return "";
}
function mob_compra(sid) {
	var p = runPlayer(), run = ST.run;
	if (run == undefined || p == undefined || sid == "") return;
	var a = run.cards[$ sid] ?? 0;
	runBuySkill(sid);
	if ((run.cards[$ sid] ?? 0) <= a) return;
	global.mob.got = sid; global.mob.gotT = current_time;
	var debe = run[$ "hpOwed"] ?? 0;
	if (sid == "st_hp" && debe > 0) { var d = min(22, debe); p.hp = max(1, p.hp - d); run.hpOwed = debe - d; }
	spawnShockwave(p.x, p.y, 90, "#ffd45e");
}
/// Teclas Z X C (habilidades de la build o, con las mejoras a la vista, las tres primeras), B (la recomendada). Devuelve true si se usó.
function mob_teclas() {
	if (ST.run == undefined || !tut_ok("lvl")) return false;
	var K = ["Z", "X", "C"], L = plan_lv(), n = 0;
	if (global.mob.pag > 1) { L = hud_mejoras(); for (var j = 0; j < 3; j++) { var q = (global.mob.pag - 1) * 4 + j; if (q < array_length(L) && keyboard_check_pressed(ord(K[j]))) { mob_compra(L[q][0]); return true; } } L = []; }
	for (var i = 0; i < array_length(L); i++) if (build_es_hab(L[i][0])) { if (n < 3 && keyboard_check_pressed(ord(K[n]))) { mob_compra(L[i][0]); return true; } n++; }
	if (keyboard_check_pressed(ord("B"))) { mob_compra(plan_mejor()); return true; }
	return false;
}
function mob_abre(v = undefined) {
	var M = global.mob, p = runPlayer();
	M.open = v ?? !M.open; M.pick = "";
	if (M.open && (p == undefined || global.tut.active)) M.open = false;
	if (M.open) { M.tab = "rec"; global.ui_scroll[$ "mob"] = 0; global.ui_scroll[$ "mobf"] = 0; sfx_play("treeOpen"); }
}
/// Pone otro plan solo para esta partida: devuelve los puntos gastados de más. Quitar vida no cura al volver a comprarla.
function plan_pon(lv, nombre = undefined, mia = undefined) {
	var run = ST.run, p = runPlayer(), antes = p.maxHp, K = struct_get_names(run.cards);
	run.build = { id: run.build.id, n: nombre ?? run.build.n, lv: lv, mia: mia ?? run.build.mia };
	for (var i = 0; i < array_length(K); i++) { var c = run.cards[$ K[i]], q = min(c, build_nivel(lv, K[i])); run.skillPoints += c - q; if (q > 0) run.cards[$ K[i]] = q; else variable_struct_remove(run.cards, K[i]); }
	applyRunStats(p);
	var pierde = antes - p.maxHp;
	if (pierde > 0) { var quita = min(pierde, max(0, p.hp - 1)); p.hp -= quita; run.hpOwed = (run[$ "hpOwed"] ?? 0) + pierde - quita; }
	p.hp = min(p.hp, p.maxHp);
	global.mob.pick = "";
}
function mob_action(P) {
	var M = global.mob, p = runPlayer(), v = array_length(P) > 2 ? P[2] : "", L = plan_lv(), N = [], i;
	if (ST.run == undefined || p == undefined || ST.mode != "playing") return;
	switch (P[1]) {
		case "buy": mob_compra(v); break;
		case "mas": mob_abre(); break;
		case "pag": M.pag++; sfx_play("tab"); break;
		case "x": M.open = false; break;
		case "tab": M.tab = v; M.pick = ""; global.ui_scroll[$ "mobf"] = 0; break;
		case "pick": M.pick = v; global.ui_scroll[$ "mobf"] = 0; break;
		case "use": var b = build_busca(p.role, v); if (b != undefined) { plan_pon(build_limpia(b.lv), b.n, string_char_at(b.id, 1) == "m"); pushToast("BUILD CAMBIADA"); } break;
		case "add":
			if (build_nivel(L, v) > 0 || build_gasto(L) >= BUILD_MAX || (build_es_hab(v) && build_habs(L) >= global.RUN_TUNING.slots)) break;
			for (i = 0; i < array_length(L); i++) array_push(N, [L[i][0], L[i][1]]);
			array_push(N, [v, min(build_es_hab(v) ? 3 : 5, BUILD_MAX - build_gasto(L))]); plan_pon(N);   // mismas reglas que el editor: 19 puntos
			if (ST.run.skillPoints > 0) mob_compra(v); else pushToast(org_nombre(v) + " añadida a tu build");
			break;
		case "swap":
			var inn = M.pick;
			if (inn == "" || build_nivel(L, v) == 0 || build_nivel(L, inn) > 0 || build_es_hab(v) != build_es_hab(inn)) break;
			for (i = 0; i < array_length(L); i++) array_push(N, [L[i][0] == v ? inn : L[i][0], L[i][1]]);
			plan_pon(N); pushToast(tr(org_nombre(v)) + " > " + tr(org_nombre(inn)));
			break;
	}
}

// ---------- panel ☰: ver y cambiar la build solo en esta partida ----------
function mob_caja(X, Y, d, sid, borde, hv, n) {
	fill_r(X, Y, d, d, borde); fill_r(X + 2, Y + 2, d - 4, d - 4, hv ? "#33205f" : "#241546");
	var is = d >= 44 ? 26 : 18; draw_ico(sid, X + (d - is) / 2, Y + (d - is) / 2, is);
	if (n == "") return;
	cv_font("silk", 8); var w = ceil(cv_measure_text(n)) + 8;
	fill_r(X + d + 3 - w, Y + d - 9, w, 13, "#8a6a2c"); fill_r(X + d + 4 - w, Y + d - 8, w - 2, 11, "#0d0818"); cr_crudo(n, X + d + 3 - w / 2, Y + d - 2.5, "#ffd45e", 8, "center", "middle", "silk");
}
function mob_ids(tab) {
	var R = [], i, A;
	if (tab == "rec") { A = plan_lv(); for (i = 0; i < array_length(A); i++) array_push(R, A[i][0]); return R; }
	A = tab == "stats" ? global.RUN_STATS : global.RUN_ABILITIES[$ tab];
	for (i = 0; i < array_length(A); i++) array_push(R, A[i].id);
	return R;
}
function mob_panel(vw, vh) {
	var M = global.mob, run = ST.run, p = runPlayer();
	if (!M.open || run == undefined || p == undefined) return;
	var ch = vh <= 520, W = floor(min(1000, vw * .96)), H = floor(min(600, vh * (ch ? .96 : .94))), X = round((vw - W) / 2), Y = round((vh - H) / 2), L = plan_lv(), n = array_length(L), i, hv;
	var nw = ch ? 104 : 150, sw = ch ? 220 : 280, fh = ch ? 46 : 61, t = ch ? 8 : 10, d = ch ? 34 : 44, bh = H - 4 - fh, x0 = X + 2, y0 = Y + 2, bx = x0 + nw, bw = W - 4 - nw - sw, sx = X + W - 2 - sw;
	ui_btn(0, 0, vw, vh, "mob:x"); fill_r(0, 0, vw, vh, "rgba(6,3,14,.6)");
	ui_btn(X, Y, W, H, "hud:none", false); fill_r(X, Y, W, H, "#8a6a2c"); fill_r(X + 2, Y + 2, W - 4, H - 4, "#150d25");
	// categorías
	var TB = ["rec", "hunter", "harvester", "scout", "engineer", "stats"], ch6 = bh / 6;
	for (i = 0; i < 6; i++) { var on = M.tab == TB[i], cy = y0 + i * ch6; hv = ui_btn(x0, cy, nw - 1, ch6, "mob:tab:" + TB[i]);
		if (on) { cv_fill_style(cv_linear(x0, 0, x0 + nw, 0).add(0, "rgba(255,212,94,0)").add(1, "rgba(255,212,94,.18)")); cv_fill_rect(x0, cy, nw - 1, ch6); cr_rrect(x0 + nw - 4, cy, 3, ch6, 1.5, "#ffd45e"); }
		cr_plain(i == 0 ? "MI BUILD" : global.FIC_NOM[$ TB[i]], x0 + nw / 2, cy + ch6 / 2, on ? "#ffd45e" : (hv ? "#ffffff" : "#b5a2dd"), t, "center", "middle", "silk", nw - 10); }
	fill_r(x0 + nw - 1, y0, 1, bh, "#5a4720"); fill_r(sx, y0, 1, bh, "#5a4720"); fill_r(x0, y0 + bh, W - 4, 1, "#8a6a2c");
	// lista
	var ids = mob_ids(M.tab), ni = array_length(ids);
	if (M.pick == "" && ni > 0) M.pick = ids[0];
	ui_clip_begin(bx, y0, bw, bh);
	var yy = y0 + 10 - ui_scroll_get("mob"), g0 = yy, lx = bx + 10, lw = bw - 20, xx = lx;
	if (M.tab == "rec") { var B = build_todas(p.role), hh = ch ? 25 : 29;
		for (i = 0; i < array_length(B); i++) { cv_font("silk", t); var aw = ceil(cv_measure_text(tr(B[i].n))) + 22, sel = B[i].n == run.build.n; if (xx + aw > lx + lw && xx > lx) { xx = lx; yy += hh + 6; }
			hv = ui_btn(xx, yy, aw, hh, "mob:use:" + B[i].id);
			cr_rrect(xx, yy, aw, hh, 7, sel ? "#ffd45e" : "#5a4720"); cr_rrect(xx + 1, yy + 1, aw - 2, hh - 2, 6, sel ? "#31251f" : (hv ? "#24173c" : "#150d25"));
			cr_plain(B[i].n, xx + aw / 2, yy + hh / 2, sel ? "#ffd45e" : "#f4efff", t, "center", "middle", "silk"); xx += aw + 6; }
		yy += hh + 10; }
	var cols = max(1, floor((lw + 6) / 186)), iw = (lw - (cols - 1) * 6) / cols, ih = d + 14;
	for (i = 0; i < ni; i++) { var sid = ids[i], ix = lx + (i mod cols) * (iw + 6), iy = yy + (i div cols) * (ih + 6), sl = M.pick == sid, tope = build_nivel(L, sid); hv = ui_btn(ix, iy, iw, ih, "mob:pick:" + sid);
		if (sl) { cr_rrect(ix, iy, iw, ih, 7, "#ffd45e"); cr_rrect(ix + 1, iy + 1, iw - 2, ih - 2, 6, "#2d212b"); } else if (hv) cr_rrect(ix, iy, iw, ih, 7, "#1f1434");
		mob_caja(ix + 7, iy + 7, d, sid, tope > 0 ? "#8a6a2c" : "#4b3a8a", false, string(run.cards[$ sid] ?? 0) + "/" + string(tope > 0 ? (plan_hecho() ? 5 : tope) : 5));
		cr_plain(org_nombre(sid), ix + d + 17, iy + ih / 2 - (ch ? 6 : 7), "#f4efff", ch ? 9 : 11, "left", "middle", "silkb", iw - d - 24); cr_plain(global.ORGANOS[$ sid].s, ix + d + 17, iy + ih / 2 + (ch ? 7 : 9), "#9f8fc4", ch ? 8 : 9, "left", "middle", "silk", iw - d - 24); }
	yy += ceil(ni / cols) * (ih + 6);
	ui_clip_end(); ui_scroll_update("mob", bx, y0, bw, bh, yy - g0 + 14, true);
	// detalle
	var q = M.pick, tx = sx + 13, tw = sw - 25, lv = 0, mx = 0;
	if (q != "") {
		var O = global.ORGANOS[$ q], mio = build_nivel(L, q), ah = 56, hab = build_es_hab(q), llena = build_gasto(L) >= BUILD_MAX, cabe = !llena && (!hab || build_habs(L) < global.RUN_TUNING.slots), u = 0, C = [];
		lv = run.cards[$ q] ?? 0; mx = mio > 0 ? (plan_hecho() ? 5 : mio) : 5;
		if (mio == 0 && !cabe) { for (i = 0; i < n; i++) if (build_es_hab(L[i][0]) == hab) array_push(C, L[i][0]); ah = 46 + ceil(array_length(C) / floor((tw + 6) / (d + 6))) * (d + 6); }
		if (ch) ah -= 8;
		ui_clip_begin(sx + 1, y0, sw - 1, bh - ah);
		var gy = y0 + (ch ? 30 : 36) - ui_scroll_get("mobf"), gg = gy, df = run_def(q);
		mob_caja(tx, gy, d, q, "#4b3a8a", false, "");
		cr_plain(org_nombre(q), tx + d + 10, gy + d / 2 - 4, "#f4efff", ch ? 9 : 11, "left", "middle", "silkb", tw - d - 12);
		for (i = 0; i < mx; i++) fill_r(tx + d + 10 + i * 15, gy + d / 2 + 8, 12, 4, i < lv ? "#ffd45e" : "#3b2d63");
		gy += d + 8; gy += cr_para(df != undefined ? skill_desc(df, min(5, lv + 1)) : O.i, tx, gy, "#f4efff", t, tw, "silk", ch ? 12 : 14) + 4;
		cr_plain(O.l, tx, gy, "#9f8fc4", t, "left", "top", "silk", tw); gy += ch ? 15 : 20;
		for (i = 0; i < min(mx, array_length(O.v)); i++) { var rh = ch ? 16 : 19, c = i < lv ? "#f4efff" : (i == lv ? "#7dffc4" : "#776a99"); if (i == lv) fill_r(tx, gy, tw, rh, "#1f2535");
			cr_plain("NIVEL " + string(i + 1), tx + 6, gy + rh / 2, c, t, "left", "middle", "silk"); cr_plain(O.v[i], tx + tw - 6, gy + rh / 2, c, t, "right", "middle", "silkb", tw - 70); gy += rh; }
		ui_clip_end(); ui_scroll_update("mobf", sx + 1, y0, sw - 3, bh - ah, gy - gg + 44, true);
		var ay = y0 + bh - ah; fill_r(sx, ay, sw, 1, "#5a4720"); ay += 8;
		if (mio > 0) { var sube = run.skillPoints > 0 && lv < mx; mob_boton(sx + 11, ay, sw - 22, ch ? 32 : 39, lv >= mx ? "AL MÁXIMO" : (sube ? "SUBIR NIVEL" : "SIN PUNTOS"), sube ? "mob:buy:" + q : "hud:none", sube, t); }
		else if (cabe) mob_boton(sx + 11, ay, sw - 22, ch ? 32 : 39, "AÑADIR A MI BUILD", "mob:add:" + q, true, t);
		else { var fc = floor((tw + 6) / (d + 6)); cr_para((llena ? tr("Build llena (19 puntos): cambia una.") : tr("Ya llevas 3 habilidades: cambia una.")) + " " + tr("Cambiar por (recuperas sus puntos):"), tx, ay, "#9f8fc4", t, tw, "silk", ch ? 11 : 13);
			for (i = 0; i < array_length(C); i++) { var qx = tx + (i mod fc) * (d + 6), qy = ay + (ch ? 24 : 30) + (i div fc) * (d + 6); hv = ui_btn(qx, qy, d, d, "mob:swap:" + C[i]); mob_caja(qx, qy, d, C[i], hv ? "#ffd45e" : "#4b3a8a", hv, string(run.cards[$ C[i]] ?? 0)); } }
	}
	// pie: puntos y casillas de la build
	var fy = y0 + bh + (fh + 1) / 2, px = x0 + 12;
	cr_crudo(string(run.skillPoints), px, fy, "#ffd45e", 18, "left", "middle", "silkb"); cv_font("silkb", 18); cr_plain("PUNTOS", px + cv_measure_text(string(run.skillPoints)) + 8, fy + 2, "#b5a2dd", t, "left", "middle", "silk");
	px = x0 + (ch ? 104 : 158);
	px = mob_rotulo(tr("BUILD") + " " + string(build_gasto(L)) + "/" + string(BUILD_MAX), px, fy, t) + 18;
	for (var g = 0; g < 2; g++) { var R = []; for (i = 0; i < n; i++) if (build_es_hab(L[i][0]) == (g == 0)) array_push(R, L[i][0]);
		px = mob_rotulo(tr(g == 0 ? "HABILIDADES" : "PASIVAS") + " " + string(array_length(R)) + (g == 0 ? "/" + string(global.RUN_TUNING.slots) : ""), px, fy, t) + 8;
		for (i = 0; i < array_length(R); i++) { if (px + d > X + W - 8) break; hv = ui_btn(px, fy - d / 2, d, d, "mob:pick:" + R[i]); mob_caja(px, fy - d / 2, d, R[i], R[i] == q ? "#ffd45e" : "#4b3a8a", hv, string(run.cards[$ R[i]] ?? 0)); px += d + 8; }
		if (g == 0) for (; i < global.RUN_TUNING.slots; i++) { cv_alpha(.6); cr_rstroke(px, fy - d / 2, d, d, 7, "#4b3a8a", 2); ui_text("+", px + d / 2, fy, "#f4efff", 12, "center", "silkb", "middle"); cv_alpha(1); px += d + 8; }
		px += 10; }
	// cerrar
	hv = ui_btn(X + W - 36, Y + 6, 30, 30, "mob:x"); cr_rrect(X + W - 36, Y + 6, 30, 30, 7, "#8a6a2c"); cr_rrect(X + W - 35, Y + 7, 28, 28, 6, hv ? "#33205f" : "#241546"); ui_text("×", X + W - 21, Y + 21, "#ffd45e", 14, "center", "cifras", "middle");
}
function mob_rotulo(s, X, Y, t) { cr_crudo(s, X, Y, "#b0a9bd", t, "left", "middle", "silk"); cv_font("silk", t); return X + cv_measure_text(s); }
function mob_boton(X, Y, W, H, s, act, on, t) {
	var hv = ui_btn(X, Y, W, H, act, on);
	cr_rrect(X, Y, W, H, 7, on ? "#ffd45e" : "#4b3a8a"); cr_rrect(X + 2, Y + 2, W - 4, H - 4, 5, on ? (hv ? "#4a3a30" : "#352a2d") : "#150d25");
	cr_plain(s, X + W / 2, Y + H / 2, on ? "#ffd45e" : "#776a99", t, "center", "middle", "silk");
}
