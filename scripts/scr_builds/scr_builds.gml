// =====================================================================================
// BARRA DE BUILD EN PARTIDA: subir mejoras sin pausar, guiada por la build equipada, y panel para cambiarla
// =====================================================================================
global.mob = { open: false, pick: "", tab: "hunter", got: "", gotT: 0, abil: [], pag: 0 };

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
/// Teclas Z X C (habilidades de la build), B (la recomendada). Devuelve true si se usó.
function mob_teclas() {
	if (ST.run == undefined || !tut_ok("lvl")) return false;
	var K = ["Z", "X", "C"], L = plan_lv(), n = 0;
	for (var i = 0; i < array_length(L); i++) if (build_es_hab(L[i][0])) { if (n < 3 && keyboard_check_pressed(ord(K[n]))) { mob_compra(L[i][0]); return true; } n++; }
	if (keyboard_check_pressed(ord("B"))) { mob_compra(plan_mejor()); return true; }
	return false;
}
function mob_abre(v = undefined) {
	var M = global.mob, p = runPlayer();
	M.open = v ?? !M.open; M.pick = "";
	if (M.open && (p == undefined || global.tut.active)) M.open = false;
	if (M.open) { M.tab = p.role; global.ui_scroll[$ "mob"] = 0; global.ui_scroll[$ "mobf"] = 0; sfx_play("treeOpen"); }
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

// ---------- barra ----------
function mob_draw(p, vw, vh) {
	var run = ST.run, M = global.mob;
	if (run == undefined || !tut_ok("lvl")) { M.open = false; return; }
	if (global.IS_TOUCH) return;   // en táctil las mejoras van en el arco de botones (hud_arco)
	var L = plan_lv(), pts = run.skillPoints, hecho = plan_hecho(), mejor = pts > 0 ? plan_mejor() : "", chico = global.IS_TOUCH || vh < 560;
	var sw = chico ? 44 : 64, sh = chico ? 46 : 64, gap = chico ? 6 : 10, n = array_length(L), O = [], i, tot = 0, van = 0;
	for (i = 0; i < n; i++) { if (build_es_hab(L[i][0])) array_push(O, L[i]); tot += L[i][1]; van += min(L[i][1], run.cards[$ L[i][0]] ?? 0); }
	var na = array_length(O); for (i = 0; i < n; i++) if (!build_es_hab(L[i][0])) array_push(O, L[i]);
	array_push(O, undefined);
	var m = n + 1, porFila = max(3, floor((min(640, vw * (chico ? .56 : .9)) - 8) / (sw + gap))), filas = ceil(m / porFila), Y = global.hud_dock_top - 8 - filas * (sh + 8), k0 = 0, x0 = vw, x1 = 0;
	// texto: nombre de la build, avance y consejo
	var s = tr(run.build.n) + " " + string(van) + "/" + string(tot) + (hecho ? " · " + tr("BUILD COMPLETA") : ""), tip = "";
	if (pts > 0) { tip = " · " + string(pts) + " P"; if (mejor != "") tip += " > " + (global.IS_TOUCH ? "" : "[B] ") + tr(org_nombre(mejor)); }
	global.tr_off++;
	cv_font("lilita", chico ? 11 : 13); var w1 = cv_measure_text(s), w2 = tip != "" ? cv_measure_text(tip) : 0, tw = w1 + w2 + 20, th = chico ? 18 : 22, ty = Y - th - 8, tx = round(vw / 2 - tw / 2);
	fill_r(tx, ty, tw, th, pts > 0 ? "#ffd45e" : "#4b3a8a"); fill_r(tx + 2, ty + 2, tw - 4, th - 4, "#150d25");
	ui_text(s, tx + 10, ty + th / 2, "#ffffff", chico ? 11 : 13, "left", "lilita", "middle"); if (tip != "") ui_text(tip, tx + 10 + w1, ty + th / 2, "#ffd45e", chico ? 11 : 13, "left", "lilita", "middle");
	global.tr_off--;
	for (var f = 0; f < filas; f++) { var c = min(porFila, m - k0), fw = c * (sw + gap) - gap + ((k0 < na && k0 + c > na) ? 6 : 0), xx = round(vw / 2 - fw / 2), yy = Y + f * (sh + 8);
		x0 = min(x0, xx);
		for (i = k0; i < k0 + c; i++) {
			if (i == na && i > k0) { fill_r(xx, yy + 10, 2, sh - 20, "#4b3a8a"); xx += 6; }
			var o = O[i];
			if (o == undefined) { var hm = ui_btn(xx, yy, sw, sh, "mob:mas"); fill_r(xx, yy, sw, sh, "#7342c8"); fill_r(xx + 2, yy + 2, sw - 4, sh - 4, hm || M.open ? "#2c1650" : "#150d25"); ui_text("+", xx + sw / 2, yy + sh / 2 - (chico ? 1 : 7), "#ffd45e", 26, "center", "lilita", "middle"); if (!chico) ui_text("BUILD", xx + sw / 2, yy + sh - 14, "#d2c2ea", 11, "center", "lilita", "middle"); }
			else mob_slot(xx, yy, sw, sh, o[0], run.cards[$ o[0]] ?? 0, o[1], hecho, pts > 0 && plan_puede(o[0]), o[0] == mejor, i < na && !global.IS_TOUCH ? string_char_at("ZXC", i + 1) : "", chico);
			xx += sw + gap; }
		x1 = max(x1, xx - gap); k0 += c; }
	global.hud_rects.skl = [x0, Y, x1 - x0, filas * (sh + 8) - 8, current_time];
}
function mob_slot(X, Y, W, H, sid, l, meta, hecho, puede, best, tecla, chico) {
	var M = global.mob, lleno = l >= meta, T = current_time / 1000, g = M.got == sid ? (current_time - M.gotT) / 500 : 1;
	if (hecho) { meta = 5; lleno = l >= 5; }
	var hov = ui_btn(X, Y, W, H, "mob:buy:" + sid);
	if (puede) Y -= round((best ? 6 : 4) * abs(sin(T * (best ? 4 : 3.2))));
	if (best) { cv_alpha(.35); fill_r(X - 4, Y - 4, W + 8, H + 8, "#ffd45e"); cv_alpha(1); }
	fill_r(X, Y, W, H, g < 1 ? "#ffffff" : (best ? "#ffd45e" : (puede ? "#7dffc4" : "#4b3a8a"))); fill_r(X + 3, Y + 3, W - 6, H - 6, best ? "#3a2a08" : (hov ? "#2c1650" : "#150d25"));
	var is = chico ? 24 : 32; if (g < 1) is = round(is * (1.3 - .3 * g));
	draw_ico(sid, X + W / 2 - is / 2, Y + (chico ? 21 : 24) - is / 2, is, l > 0 ? 1 : .55);
	if (!chico) { cv_font("lilita", 12); var nw = cv_measure_text(tr(org_nombre(sid))); ui_text(org_nombre(sid), X + W / 2, Y + H - 17, "#ffffff", clamp(12 * (W - 9) / max(1, nw), 8, 12), "center", "lilita", "middle"); }
	var pw = (W - 8 - (meta - 1) * 2) / meta; for (var i = 0; i < meta; i++) fill_r(X + 4 + i * (pw + 2), Y + H - 8, pw, 4, i < l ? "#ffd45e" : "#3b2d63");
	fill_r(X + W - 20, Y - 6, 25, 13, lleno ? "#1d9c66" : "#4b3a8a"); ui_text(string(l) + "/" + string(meta), X + W - 7, Y, "#ffffff", 11, "center", "lilita", "middle");
	if (tecla != "") { fill_r(X - 5, Y - 6, 15, 14, "#eeeeee"); ui_text(tecla, X + 2, Y + 1, "#150d25", 11, "center", "lilita", "middle"); }
}

// ---------- panel "+": cambiar la build solo en esta partida ----------
function mob_chip(X, yy, s, on, act) {
	cv_font("lilita", 13); var w = cv_measure_text(tr(s)) + 22, h = ui_btn(X, yy, w, 32, act);
	cr_rrect(X, yy, w, 32, 7, on ? "#7dffc4" : "#4b3a8a"); cr_rrect(X + 2, yy + 2, w - 4, 28, 5, h ? "#3a1c66" : "#23103f");
	cr_plain(s, X + w / 2, yy + 16, on ? "#7dffc4" : "#ffffff", 13, "center", "middle", "lilita"); return w + 6;
}
function mob_ancho(s) { cv_font("lilita", 13); return cv_measure_text(tr(s)) + 28; }
function mob_panel(vw, vh) {
	var M = global.mob, run = ST.run, p = runPlayer();
	if (!M.open || run == undefined || p == undefined) return;
	var lado = vh <= 560, W = min(lado ? 780 : 620, vw - 16), H = min(vh - 16, 600), X = round((vw - W) / 2), Y = round((vh - H) / 2), L = plan_lv(), i, n = array_length(L);
	ui_btn(0, 0, vw, vh, "mob:x"); cv_alpha(.45); fill_r(0, 0, vw, vh, "#05040c"); cv_alpha(1);
	ui_btn(X, Y, W, H, "hud:none"); cr_rrect(X, Y, W, H, 10, "#7342c8"); cr_rrect(X + 3, Y + 3, W - 6, H - 6, 8, "#150d25");
	cr_plain("TU BUILD", X + 14, Y + 23, "#ffd45e", 18, "left", "middle", "lilita"); cr_plain("PUNTOS " + string(run.skillPoints), X + W - 60, Y + 23, "#7dffc4", 15, "right", "middle", "lilita");
	cr_btn(X + W - 48, Y + 7, 36, 30, "×", "dark", "mob:x", 18);
	var fw = lado ? 256 : W - 6, fh = lado ? H - 50 : 168, bx = X + 12, by = Y + 48, bw = lado ? W - fw - 24 : W - 24, bh = lado ? H - 54 : H - 54 - fh;
	// cuerpo
	ui_clip_begin(bx, by, bw, bh);
	var yy = by - ui_scroll_get("mob"), y0 = yy, iw = bw - 12, xx = bx, cw = max(74, floor(iw / max(1, floor(iw / 80))));
	for (i = 0; i < n; i++) { if (xx + cw > bx + iw + 1) { xx = bx; yy += 76; }
		cr_rrect(xx, yy, cw - 5, 70, 7, "#ffd45e"); cr_rrect(xx + 2, yy + 2, cw - 9, 66, 5, "#3a2a08"); draw_ico(L[i][0], xx + (cw - 5) / 2 - 14, yy + 5, 28);
		cr_plain(org_nombre(L[i][0]), xx + (cw - 5) / 2, yy + 42, "#ffffff", 12, "center", "middle", "lilita", cw - 12); cr_plain(string(run.cards[$ L[i][0]] ?? 0) + "/" + string(L[i][1]), xx + (cw - 5) / 2, yy + 57, "#ffd45e", 12, "center", "middle", "lilita"); xx += cw; }
	yy += 82; cr_plain("MIS BUILDS", bx, yy, "#a586d3", 13, "left", "top", "lilita"); yy += 20; xx = bx;
	var B = build_todas(p.role);
	for (i = 0; i < array_length(B); i++) { var aw = mob_ancho(B[i].n); if (xx + aw > bx + iw && xx > bx) { xx = bx; yy += 38; } xx += mob_chip(xx, yy, B[i].n, B[i].n == run.build.n, "mob:use:" + B[i].id); }
	yy += 44; cr_plain("SUBIR O CAMBIAR", bx, yy, "#a586d3", 13, "left", "top", "lilita"); yy += 20; xx = bx;
	var TB = ["hunter", "harvester", "scout", "engineer", "stats"];
	for (i = 0; i < 5; i++) { var an = mob_ancho(global.FIC_NOM[$ TB[i]]); if (xx + an > bx + iw && xx > bx) { xx = bx; yy += 38; } xx += mob_chip(xx, yy, global.FIC_NOM[$ TB[i]], M.tab == TB[i], "mob:tab:" + TB[i]); }
	yy += 42;
	var A = M.tab == "stats" ? global.RUN_STATS : global.RUN_ABILITIES[$ M.tab], cols = max(2, floor(iw / 104)), gw = iw / cols;
	for (i = 0; i < array_length(A); i++) { var sid = A[i].id, tiene = build_nivel(L, sid) > 0, on = M.pick == sid, gx = bx + (i mod cols) * gw, gy = yy + (i div cols) * 82, h = ui_btn(gx, gy, gw - 6, 76, "mob:pick:" + sid);
		cr_rrect(gx, gy, gw - 6, 76, 7, on ? "#7dffc4" : (tiene ? "#ffd45e" : "#4b3a8a")); cr_rrect(gx + 2, gy + 2, gw - 10, 72, 5, on ? "#17503d" : (h ? "#3a1c66" : "#23103f"));
		draw_ico(sid, gx + (gw - 6) / 2 - 14, gy + 5, 28, tiene && !on ? .7 : 1);
		cr_plain(org_nombre(sid), gx + (gw - 6) / 2, gy + 44, "#ffffff", 13, "center", "middle", "lilita", gw - 12); cr_plain(tiene ? "EQUIPADA" : global.ORGANOS[$ sid].s, gx + (gw - 6) / 2, gy + 61, tiene ? "#ffd45e" : "#b9a8d8", 11, "center", "middle", "lilita", gw - 12); }
	yy += ceil(array_length(A) / cols) * 82;
	ui_clip_end(); ui_scroll_update("mob", bx, by, bw, bh, yy - y0 + 8, true);
	// pie: qué hace lo elegido y cómo ponerlo
	var fx = lado ? X + W - fw - 3 : X + 3, fy = lado ? Y + 47 : Y + H - fh - 3;
	fill_r(fx, fy, fw, fh, "#1f1237"); if (lado) fill_r(fx, fy, 2, fh, "#4b3a8a"); else fill_r(fx, fy, fw, 2, "#4b3a8a");
	ui_clip_begin(fx, fy + 2, fw, fh - 2);
	var gyy = fy + 12 - ui_scroll_get("mobf"), g0 = gyy, q = M.pick, tx = fx + 12, tw = fw - 30;
	if (q == "") gyy += cr_para("Toca lo que quieras subir o poner en tu build.", tx, gyy, "#ffffff", 14, tw, "lilita", 18);
	else {
		cr_plain(org_nombre(q), tx, gyy, "#ffd45e", 16, "left", "top", "lilita"); gyy += 21;
		gyy += cr_para(global.ORGANOS[$ q].i, tx, gyy, "#ffffff", 13, tw, "lilita", 16); gyy += cr_para(org_efecto(q, min(5, (run.cards[$ q] ?? 0) + 1)), tx, gyy, "#7dffc4", 13, tw, "lilita", 16) + 6;
		if (build_nivel(L, q) > 0) gyy += cr_para("Ya está en tu build. Súbela desde la barra o elige otra para cambiar.", tx, gyy, "#b9a8d8", 13, tw, "lilita", 16);
		else {
			var hab = build_es_hab(q), llena = build_gasto(L) >= BUILD_MAX, cabe = !llena && (!hab || build_habs(L) < global.RUN_TUNING.slots), u = 0;
			if (cabe) { cr_btn(tx, gyy, min(tw, 260), 36, "+ SUMAR A MI BUILD", "mint", "mob:add:" + q, 14); gyy += 48; }
			else gyy += cr_para(llena ? "Build llena (19 puntos): cambia una." : "Ya llevas 3 habilidades: cambia una.", tx, gyy, "#ffd45e", 13, tw, "lilita", 16) + 4;
			gyy += cr_para("Cambiar por (recuperas sus puntos):", tx, gyy, "#ffffff", 13, tw, "lilita", 16) + 4;
			var fc = max(2, floor(tw / 78));
			for (i = 0; i < n; i++) { if (build_es_hab(L[i][0]) != hab) continue;
				var sx = tx + (u mod fc) * 78, sy = gyy + (u div fc) * 72, hs = ui_btn(sx, sy, 72, 66, "mob:swap:" + L[i][0]); u++;
				cr_rrect(sx, sy, 72, 66, 7, "#4b3a8a"); cr_rrect(sx + 2, sy + 2, 68, 62, 5, hs ? "#3a1c66" : "#23103f"); draw_ico(L[i][0], sx + 23, sy + 4, 26);
				cr_plain(org_nombre(L[i][0]), sx + 36, sy + 39, "#ffffff", 12, "center", "middle", "lilita", 66); cr_plain(string(run.cards[$ L[i][0]] ?? 0) + " P", sx + 36, sy + 54, "#b9a8d8", 11, "center", "middle", "lilita"); }
			gyy += ceil(u / fc) * 72;
		}
	}
	ui_clip_end(); ui_scroll_update("mobf", fx, fy + 2, fw - 4, fh - 2, gyy - g0 + 20, true);
}
