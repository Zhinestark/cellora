/// scr_galeria — Tarjetas del lobby: PERSONAJES, HÁBITAT (decorar y criaturas), MI COLECCIÓN y TALLER, con vista previa y deseos.
/// Cada artículo es { id, g, key, name, desc, p, cur, cat, r }. g = race | cos | crop | food | theme | grass | block | tree | decor | egg | infector | enclosure.
/// Se compra con el mismo saldo y va al mismo inventario que usa el hábitat.

global.shop_secs = [];   // el Taller dibuja secciones aunque no se haya abierto la tienda
global.LAB_HUBS = [
	{ id: "play", label: "JUGAR", spr: "spr_ui_play", tabs: [["play", "JUGAR"], ["squad", "ESCUADRÓN"]] },
	{ id: "char", label: "PERSONAJES", spr: "spr_ui_char", tabs: [["races", "PERSONAJES"], ["char", "ROL Y NIVEL"], ["locker", "COSMÉTICOS"], ["coll", "MI COLECCIÓN"], ["craft", "TALLER"]] },
	{ id: "deco", label: "HÁBITAT", spr: "spr_cur_habitat", tabs: [["deco", "DECORAR"], ["pets", "CRIATURAS"]] },
	{ id: "shop", label: "TIENDA", spr: "spr_ui_shop", tabs: [["shop", "COFRES"], ["bank", "NÚCLEOS Y ADN"]] },
	{ id: "quests", label: "PREMIOS", spr: "spr_ui_quest", tabs: [["quests", "PREMIOS"]] }
];
global.gal = { f: { races: "todas", deco: "crop", pets: "egg", coll: "todo" }, L: undefined, huerto: undefined };
#macro GAL_ARBOL 250

function lab_hub_de(tab) { for (var i = 0; i < array_length(global.LAB_HUBS); i++) { var T = global.LAB_HUBS[i].tabs; for (var j = 0; j < array_length(T); j++) if (T[j][0] == tab) return i; } return 0; }

// ---------- artículos ----------
function gal_lista() {
	var G = global.gal, i, L, it;
	if (G.L != undefined) return G.L;
	var O = [];
	L = lab_race_all();
	for (i = 0; i < array_length(L); i++) { it = global.RACES[$ L[i]]; array_push(O, { id: "r_" + it.id, g: "race", key: it.id, name: it.name, desc: it.species + " · " + it.skillName, p: 0, cur: "", cat: "PERSONAJE", r: "" }); }
	var NC = { eyes: "Ojos", mouths: "Boca", hats: "Accesorio", patterns: "Patrón", trails: "Estela", morphs: "Morfología" }, KC = ["eyes", "mouths", "hats", "patterns", "morphs", "trails"];
	for (var c = 0; c < 6; c++) { L = lab_cat_list(KC[c]); for (i = 0; i < array_length(L); i++) if (L[i].id != "none") array_push(O, { id: "k_" + KC[c] + "_" + L[i].id, g: "cos", key: L[i].id, name: L[i].name, desc: NC[$ KC[c]], p: 0, cur: "", cat: KC[c], r: L[i].rarity }); }
	L = global.HABITAT_CROPS_CATALOG;
	for (i = 0; i < array_length(L); i++) { it = L[i]; var q = gal_quien(it.id);
		array_push(O, { id: "c_" + it.id, g: "crop", key: it.id, name: it.name, desc: "Crece en " + string(round(it.growSec / 60)) + " min", nota: q, p: it.cost, cur: "dna", cat: "CULTIVO", r: "" });
		array_push(O, { id: "f_" + it.id, g: "food", key: it.id, name: it.name, desc: q != "" ? q : "Comida para tus criaturas", nota: "", p: it.cost, cur: "dna", cat: "COMIDA", r: "", n: global.FOOD_PACK[$ it.id] ?? 3 }); }
	L = global.HABITAT_THEMES;
	for (i = 0; i < array_length(L); i++) array_push(O, { id: "h_" + L[i].id, g: "theme", key: L[i].id, name: L[i].name, desc: "Cambia el suelo de tu hábitat. Es solo visual.", p: L[i].cost, cur: "dna", cat: "SUSTRATO", r: "" });
	for (i = 0; i < array_length(global.GRASS); i++) array_push(O, { id: "g_" + string(i), g: "grass", key: i, name: "Pasto " + global.GRASS[i][0], desc: "Se siembra y se extiende solo.", p: GRASS_PRICE, cur: "dna", cat: "PASTO", r: "" });
	var B = [["soil", "Tierra arada", "Terreno"], ["lake", "Agua de lago", "Líquido"], ["nectar", "Néctar", "Líquido"], ["bio", "Bioluz", "Líquido"], ["magma", "Magma", "Líquido"], ["abyss", "Líquido abisal", "Líquido"]];
	for (i = 0; i < 6; i++) array_push(O, { id: "b_" + B[i][0], g: "block", key: B[i][0], name: B[i][1], desc: "Consumible: se gasta al colocarlo.", p: global.HAB_BLOCK_PRICE[$ B[i][0]], cur: "dna", cat: string_upper(B[i][2]), r: "", n: HAB_PACK });
	array_push(O, { id: "t_tree", g: "tree", key: "tree", name: "Semilla de Árbol", desc: "Tres semillas completan un Árbol.", p: GAL_ARBOL, cur: "dna", cat: "ÁRBOL", r: "" });
	L = global.HABITAT_DECORS;
	for (i = 0; i < array_length(L); i++) array_push(O, { id: "d_" + L[i].id, g: "decor", key: L[i].id, name: L[i].name, desc: L[i].desc, p: L[i].cost, cur: "dna", cat: "DECORACIÓN", r: "" });
	L = global.SHOP_CONSUMABLES_CATALOG;
	for (i = 0; i < array_length(L); i++) { it = L[i]; array_push(O, { id: "s_" + it.id, g: it.kind, key: it.id, name: it.name, desc: it.desc, p: it.cost, cur: it.costType, cat: it.kind == "egg" ? "HUEVO" : "OBJETO", r: it.rarity }); }
	G.L = O;
	return O;
}
function gal_busca(iid) { return arr_find_by(gal_lista(), "id", iid); }
function gal_def(it) {
	switch (it.g) {
		case "crop": case "food": return arr_find_by(global.HABITAT_CROPS_CATALOG, "id", it.key);
		case "theme": return arr_find_by(global.HABITAT_THEMES, "id", it.key);
		case "decor": return arr_find_by(global.HABITAT_DECORS, "id", it.key);
		case "egg": case "infector": case "enclosure": return arr_find_by(global.SHOP_CONSUMABLES_CATALOG, "id", it.key);
		case "cos": return arr_find_by(lab_cat_list(it.cat), "id", it.key);
	}
	return undefined;
}
/// Para qué sirve cada comida
function gal_quien(k) {
	switch (k) {
		case "calma": return "Calma a una cría salvaje: quita la espera";
		case "gen": return "Mejora la herencia al aparear";
		case "linaje": return "Reduce el riesgo de cría degradada";
		case "memb": return "Adaptación celular: vida";
		case "enzi": return "Adaptación celular: ataque";
		case "flag": return "Adaptación celular: velocidad";
	}
	var K = struct_get_names(global.FOOD_OF);
	for (var i = 0; i < array_length(K); i++) if (global.FOOD_OF[$ K[i]] == k) { var d = getFaunaDef(K[i]); if (d != undefined) return "Favorita de " + d.name; }
	return "";
}
function gal_unico(it) { return it.g == "race" || it.g == "cos" || it.g == "theme" || it.g == "grass"; }
/// Unidades que tienes (en los artículos únicos, 1 si ya es tuyo)
function gal_hay(it) {
	var I = PF.inventory, n = 0, i;
	switch (it.g) {
		case "race": return arr_includes(PF.unlockedRaces, it.key) ? 1 : 0;
		case "cos": return arr_includes(cosOwned(it.cat), it.key) ? 1 : 0;
		case "crop": return sget(I.crops, it.key, 0);
		case "food": return despensa_hay(it.key);
		case "theme": return arr_includes(PF.habitat.unlockedThemes, it.key) ? 1 : 0;
		case "grass": return arr_includes(PF.habitat.grass.owned, it.key) ? 1 : 0;
		case "block": return parc_hay(it.key);
		case "tree": return I.treeSeeds;
		case "decor": return sget(I.decors, it.key, 0);
		case "infector": return I.infectors;
		case "enclosure": return I.enclosures;
		case "egg": var sp = gal_def(it).species; for (i = 0; i < array_length(I.eggs); i++) { var e = I.eggs[i]; if (e.species == sp && !(e[$ "isWild"] ?? false) && !(e[$ "domesticVariant"] ?? false)) n++; } return n;
	}
	return 0;
}
function gal_deseos() { if (!is_struct(PF[$ "wish"])) PF.wish = {}; return PF.wish; }
function gal_desea(iid) { return gal_deseos()[$ iid] ?? false; }
function gal_nombre(it) { return it.name; }
function gal_compra(it) {
	if (it.p <= 0 && !gal_unico(it)) return;
	if (gal_unico(it) && gal_hay(it) > 0) { pushToast("Ya lo tienes"); return; }
	if (it.g == "food" && despensa_hay(it.key) >= 99) { pushToast("Despensa llena"); sfx_play("lose"); return; }
	if ((it.cur == "gems" ? PF.gems : PF.dna) < it.p) { pushToast(it.cur == "gems" ? "No te alcanzan los núcleos" : "No te alcanza el ADN"); sfx_play("lose"); return; }
	if (it.g == "block") { if (!parc_compra(it.key)) return; }
	else {
		if (it.p > 0 && !ecoSpend(it.cur, it.p, "shop")) return;
		switch (it.g) {
			case "food": despensa_guarda(it.key, it.n); break;
			case "grass": array_push(PF.habitat.grass.owned, it.key); break;
			case "tree": PF.inventory.treeSeeds++; break;
			default: applyDrop({ kind: it.g, id: it.id, rarity: "Común", item: gal_def(it) }, 1, 0); break;
		}
	}
	variable_struct_remove(gal_deseos(), it.id);
	saveProfile(); sfx_play("deposit");
	pushToast(tr(it.name) + " · " + tr("ADQUIRIDO"));
	if (it.g == "crop") huerto_planta(it.key);
}

// ---------- dibujo de cada artículo ----------
function gal_mira(it) {   // aspecto de la célula que enseña un personaje o un cosmético
	var lk = look_copy(lookOf(it.g == "race" ? it.key : ST.custom.race));
	if (it.g == "cos") switch (it.cat) { case "eyes": lk.eyeStyle = it.key; break; case "mouths": lk.mouthStyle = it.key; break; case "hats": lk.hatStyle = it.key; break; case "patterns": lk.pattern = it.key; break; case "morphs": lk.morph[$ it.key] = true; break; case "trails": lk.trail = it.key; break; }
	return lk;
}
function gal_icono(it, cx, cy, S) {
	var f = (current_time div 120) mod 12, d = gal_def(it), k;
	switch (it.g) {
		case "race": case "cos": lab_mini_cell(cx, cy, S, gal_mira(it), it.g == "cos" && it.cat == "trails"); break;
		case "crop": k = max(1, floor(S / 40)); com_parte(spr_com_semilla, comida_idx(it.key), f * 40, 0, 40, 40, round(cx - 20 * k), round(cy - 27 * k), k); break;
		case "food": k = max(1, floor(S / 40)); com_parte(spr_com_paquete, comida_idx(it.key), f * 40, 0, 40, 40, round(cx - 20 * k), round(cy - 20 * k), k); break;
		case "theme": theme_icon_draw(d, cx - S * .42, cy - S * .42, floor(S * .84 / 16) * 16); break;
		case "grass": k = max(1, floor(S / 36)); for (var i = 0; i < 6; i++) draw_sprite_part_ext(spr_hab_grass, 0, it.key * 4 * 13 + (i mod 4) * 13, 0, 13, 13, round(cx - 20 * k + (i mod 3) * 13 * k + (i div 3) * 4 * k), round(cy - 13 * k + (i div 3) * 9 * k), k, k, c_white, global.cv.alpha); break;
		case "block": gal_bloque(it.key, cx, cy, max(1, floor(S / 48))); break;
		case "tree": hab_item_art("seed", cx, cy, S * .7); break;
		case "decor": var s = asset_get_index("spr_hab_" + it.key); if (s >= 0) { var h = sprite_get_height(s), w = sprite_get_width(s); k = max(1, floor(S / h)); cv_draw_sprite(s, f, round(cx - w * k / 2), round(cy - h * k / 2), w * k, h * k); } else decor_icon_draw(d, cx, cy, S); break;
		case "egg": huevo_dibujar(d.species, false, cx, cy, floor(S / 20) * 20, d.color, d.color); break;
		case "infector": case "enclosure": cv_draw_sprite(pixIconSprite(it.g, d.color, mixHex(d.color, "#ffffff", .55)), 0, cx - S * .4, cy - S * .4, S * .8, S * .8); break;
	}
}
/// Bloque de tierra o líquido (48×32), dibujado una vez
function gal_bloque(kk, cx, cy, k) {
	static P = { soil: ["#4a3222", "#8b5e3c", "#6b452c", "#a9774c", "#c69562"], lake: ["#1f5c52", "#2f8fc4", "#1d6293", "#62c4e8", "#d8f6ff"], nectar: ["#6b3f12", "#d9961f", "#a9660f", "#f4c24a", "#fff2b8"],
		bio: ["#14503a", "#2fae6e", "#17704c", "#6ee8a2", "#e2ffd0"], magma: ["#3a1a1a", "#e0521b", "#a32a12", "#ff9a2e", "#ffe27a"], abyss: ["#24163f", "#5b3aa6", "#301d63", "#8d66d8", "#e6d4ff"] };
	var c = P[$ kk], X = round(cx - 24 * k), Y = round(cy - 16 * k), i, t = current_time / 1000;
	var R = function(X, Y, k, col, xx, yy, w, h) { fill_r(X + xx * k, Y + yy * k, w * k, h * k, col); };
	var caja = function(R, X, Y, k, col, xx, yy, w, h) { R(X, Y, k, col, xx + 3, yy, w - 6, h); R(X, Y, k, col, xx + 1, yy + 1, w - 2, h - 2); R(X, Y, k, col, xx, yy + 3, w, h - 6); };
	caja(R, X, Y, k, "#120c1c", 1, 3, 46, 28); caja(R, X, Y, k, c[2], 2, 4, 44, 26); caja(R, X, Y, k, c[0], 2, 4, 44, 22); caja(R, X, Y, k, c[1], 4, 6, 40, 18);
	if (kk == "soil") { for (i = 8; i < 23; i += 5) { R(X, Y, k, c[2], 5, i + 2, 38, 2); R(X, Y, k, c[3], 6, i, 36, 1); for (var q = 7 + i mod 3; q < 41; q += 7) R(X, Y, k, c[4], q, i, 2, 1); } return; }
	for (i = 0; i < 5; i++) { var w2 = 6 + (i * 5) mod 7, xx = 5 + (i * 13 + floor(t * 3 + i * 2) mod 8) mod 30; R(X, Y, k, c[3], xx, 9 + i * 3, w2, 1); R(X, Y, k, c[4], xx + 1, 9 + i * 3, 2, 1); }
	if (kk == "magma") { R(X, Y, k, "#5a1c14", 10, 13, 9, 4); R(X, Y, k, "#5a1c14", 28, 10, 9, 4); }
	if (kk == "abyss") { R(X, Y, k, "#1a0f38", 16, 11, 16, 8); R(X, Y, k, "#c9a6ff", 21, 14, 2, 2); R(X, Y, k, "#c9a6ff", 26, 14, 2, 2); }
	if (kk == "bio") for (i = 0; i < 4; i++) R(X, Y, k, c[4], 9 + i * 9, 10 + (i * 7) mod 11, 2, 2);
}

// ---------- pestañas del apartado y filtros ----------
function hub_tabs(X, Y, W, H, tabs, actual) {
	var n = array_length(tabs), g = 6, bw = (W - (n - 1) * g) / n;
	for (var i = 0; i < n; i++) {
		var xx = round(X + i * (bw + g)), w = floor(bw), on = tabs[i][0] == actual, hv = ui_btn(xx, Y, w, H, "lab:tab:" + tabs[i][0]);
		ui_mark("tab_" + tabs[i][0], xx, Y, w, H);
		cr_rrect(xx, Y, w, H, 8, on ? "#7dffc4" : "#4b3380"); if (!on) cr_rrect(xx + 2, Y + 2, w - 4, H - 4, 6, hv ? "#3f2670" : "#2f1c52");
		cr_plain(tabs[i][1], xx + w / 2, Y + H / 2, on ? "#14301f" : "#e9dcff", 13, "center", "middle", "lilita", w - 8);
	}
}
/// Fila de filtros; pasa de línea si no caben. Devuelve la altura usada
function gal_filtros(X, Y, W, F, k) {
	var xx = X, yy = Y;
	for (var i = 0; i < array_length(F); i++) {
		cv_font("lilita", 12); var w = cv_measure_text(tr(F[i][1])) + 24, on = global.gal.f[$ k] == F[i][0];
		if (xx + w > X + W && xx > X) { xx = X; yy += 36; }
		var hv = ui_btn(xx, yy, w, 30, "gal:f:" + k + ":" + F[i][0]);
		cr_rrect(xx, yy, w, 30, 8, on ? "#ffd45e" : "#4b3380"); cr_rrect(xx + 2, yy + 2, w - 4, 26, 6, on ? "#3a2a08" : (hv ? "#3f2670" : "#24133f"));
		cr_plain(F[i][1], xx + w / 2, yy + 15, on ? "#ffd45e" : "#e9dcff", 12, "center", "middle", "lilita");
		xx += w + 6;
	}
	return yy + 38 - Y;
}
/// Rejilla con desplazamiento. arriba(X, Y, W) dibuja algo antes de las tarjetas y devuelve su altura
function gal_rejilla(key, L, X, Y, W, H, arriba = undefined) {
	var sc = ui_scroll_get(key), cw = W - 14, gap = 12, cols = max(2, floor((cw + gap) / 232)), w = floor((cw - (cols - 1) * gap) / cols), h = 252, n = array_length(L);
	ui_clip_begin(X - 2, Y, W + 4, H);
	var y0 = Y + 4 - sc, a = arriba != undefined ? arriba(X, y0, cw) : 0;
	for (var i = 0; i < n; i++) { var cx = X + (i mod cols) * (w + gap), cy = y0 + a + (i div cols) * (h + gap); if (cy > Y + H || cy + h < Y) continue; gal_carta(L[i], cx, cy, w, h); }
	if (n == 0) cr_plain("No hay elementos aquí todavía.", X + cw / 2, y0 + a + 40, "#c5b4ec", 14, "center", "middle", "lilita");
	ui_clip_end();
	ui_scroll_update(key, X, Y, W, H, a + ceil(n / cols) * (h + gap) + 10);
}
function gal_carta(it, X, Y, W, H) {
	var hay = gal_hay(it), uni = gal_unico(it), mio = uni && hay > 0, rc = it.r != "" ? global.RARITY_COLORS[$ it.r] : "#5a3da0", uso = it.g == "race" && ST.custom.race == it.key;
	cr_rrect(X, Y + 3, W, H, 10, "rgba(10,4,22,0.55)"); cr_rrect(X, Y, W, H, 10, uso ? "#7dffc4" : rc); cr_rrect(X + 2, Y + 2, W - 4, H - 4, 8, "#432580", "#2b1559");
	var g = cv_radial(X + W / 2, Y + 58, 8, X + W / 2, Y + 58, W * .5).add(0, "rgba(140,90,240,.55)").add(1, "rgba(30,14,64,.2)");
	cr_rrect(X + 6, Y + 6, W - 12, 104, 6, "#1c0f38"); cv_fill_style(g); cv_fill_rect(X + 6, Y + 6, W - 12, 104);
	ui_btn(X + 6, Y + 6, W - 12, 104, "gal:ver:" + it.id);
	ui_clip_begin(X + 6, Y + 6, W - 12, 104);
	if (uni && !mio && it.p == 0) cv_alpha(.6);
	gal_icono(it, X + W / 2, Y + 62, 88); cv_alpha(1);
	ui_clip_end();
	cr_plain(uso ? "EN USO" : (mio ? "ADQUIRIDO" : (it.g == "cos" ? global.RAR_LBL[rIdx(it.r)] : it.cat)), X + 14, Y + 13, mio ? "#7dffc4" : "#d2c2ea", 10, "left", "top", "lilita", W * .5);
	if (!uni && hay > 0) { var tx = "x" + string(hay); cv_font("lilita", 12); var bw = cv_measure_text(tx) + 14; cr_rrect(X + W - bw - 10, Y + 10, bw, 20, 6, "#1d9c66"); cr_plain(tx, X + W - 10 - bw / 2, Y + 20, "#ffffff", 12, "center", "middle", "lilita"); }
	cr_crudo(tr(it.name) + ((it[$ "n"] ?? 0) > 0 ? " ×" + string(it.n) : ""), X + 12, Y + 124, "#ffffff", 14, "left", "middle", "lilita", W - 24);
	var by = Y + H - 76;
	if (it.g == "race") {   // color de la membrana: gratis para todos
		cr_plain(it.desc, X + 12, Y + 140, "#c5b4ec", 11, "left", "middle", "lilita", W - 24);
		var P = global.EXTRA_PALETTES, n = array_length(P), st = min(20, (W - 24) / n), ac = lookOf(it.key).colorId, ax = X + W / 2 - st * n / 2;
		for (var i = 0; i < n; i++) { ui_btn(ax + i * st, Y + 150, st, 22, "gal:col:" + it.key + ":" + P[i].id); cr_rrect(ax + i * st + 1, Y + 152, st - 3, st - 3, st / 2, ac == P[i].id ? "#ffffff" : CR_OL); cr_rrect(ax + i * st + 3, Y + 154, st - 7, st - 7, st / 2, P[i].id == "race" ? global.RACE_PALETTES[$ it.key].main : P[i].main); }
		if (mio) cr_btn(X + 8, by, W - 16, 30, uso ? "EN USO" : "ELEGIR", uso ? "dark" : "mint", "gal:usa:" + it.key, 13, !uso);
		else { var need = unlockNeed(), have = min(need, raceCardsOf(it.key)); cr_rrect(X + 8, by, W - 16, 30, 8, CR_OL); cr_rrect(X + 10, by + 2, W - 20, 26, 6, "#24133f"); if (have > 0) cr_rrect(X + 10, by + 2, max(8, (W - 20) * have / need), 26, 6, "#5a2bc0"); cr_crudo(tr("EN COFRES") + " · " + string(have) + "/" + string(need), X + W / 2, by + 15, "#ffd45e", 12, "center", "middle", "lilita", W - 24); }
	} else {
		var T = ui_wrap(it.desc + ((it[$ "nota"] ?? "") != "" ? " · " + tr(it.nota) : ""), "lilita", 11, W - 24);
		for (var q = 0; q < min(2, array_length(T)); q++) cr_plain(T[q], X + 12, Y + 141 + q * 14, "#c5b4ec", 11, "left", "middle", "lilita", W - 24);
		if (it.g == "cos") cr_btn(X + 8, by, W - 16, 30, mio ? "EDITAR" : "EN COFRES", mio ? "violet" : "dark", mio ? "gal:edita:" + it.cat : "gal:cofres:cosmetic", 13);
		else if (mio) cr_btn(X + 8, by, W - 16, 30, "ADQUIRIDO", "dark", "gal:nada", 13, false);
		else { var pag = (it.cur == "gems" ? PF.gems : PF.dna) >= it.p; cr_btn(X + 8, by, W - 16, 30, "", pag ? "mint" : "dark", "gal:buy:" + it.id, 13); price_draw(X + W / 2, by + 15, it.cur, it.p); }
	}
	var ds = gal_desea(it.id), vw = mio ? W - 16 : W - 60;
	cr_btn(X + 8, by + 38, vw, 28, it.g == "race" ? "FICHA" : "VISTA PREVIA", "violet", "gal:ver:" + it.id, 12);
	if (!mio) { cr_btn(X + W - 46, by + 38, 38, 28, "", ds ? "pink" : "dark", "gal:wish:" + it.id, 12); gal_corazon(X + W - 27, by + 52, ds ? "#ffffff" : "#ff7ab8", ds); }
}
function gal_corazon(cx, cy, col, lleno) {
	static A = [".##.##.", "#######", "#######", ".#####.", "..###..", "...#..."], B = [".##.##.", "#..#..#", "#.....#", ".#...#.", "..#.#..", "...#..."];
	var M = lleno ? A : B; for (var i = 0; i < 6; i++) for (var j = 0; j < 7; j++) if (string_char_at(M[i], j + 1) == "#") fill_r(cx - 7 + j * 2, cy - 6 + i * 2, 2, 2, col);
}

// ---------- PERSONAJES / HÁBITAT / MI COLECCIÓN / TALLER ----------
function gal_filtra(g) { var A = gal_lista(), O = []; for (var i = 0; i < array_length(A); i++) if (A[i].g == g) array_push(O, A[i]); return O; }
function lab_tab_races(X, Y, W, H) {
	var a = gal_filtros(X, Y, W, [["todas", "TODAS"], ["mias", "ADQUIRIDAS"], ["faltan", "POR CONSEGUIR"]], "races"), A = gal_filtra("race"), L = [], f = global.gal.f.races;
	for (var i = 0; i < array_length(A); i++) { var h = gal_hay(A[i]) > 0; if (f == "todas" || (f == "mias") == h) array_push(L, A[i]); }
	gal_rejilla("g_races", L, X, Y + a, W, H - a);
}
function lab_tab_deco(X, Y, W, H) {
	var a = gal_filtros(X, Y, W, [["crop", "CULTIVO"], ["food", "COMIDA"], ["theme", "SUSTRATO"], ["grass", "PASTO"], ["block", "SUELO Y AGUA"], ["tree", "ÁRBOL"], ["decor", "DECORACIÓN"]], "deco"), f = global.gal.f.deco;
	gal_rejilla("g_deco_" + f, gal_filtra(f), X, Y + a, W, H - a, f == "crop" ? huerto_draw : undefined);
}
function lab_tab_pets(X, Y, W, H) {
	var a = gal_filtros(X, Y, W, [["egg", "MASCOTAS"], ["obj", "OBJETOS"]], "pets"), f = global.gal.f.pets;
	gal_rejilla("g_pets_" + f, f == "egg" ? gal_filtra("egg") : array_concat(gal_filtra("infector"), gal_filtra("enclosure")), X, Y + a, W, H - a);
}
function lab_tab_coll(X, Y, W, H) {
	var a = gal_filtros(X, Y, W, [["todo", "TODO"], ["race", "PERSONAJES"], ["cos", "COSMÉTICOS"], ["pets", "CRIATURAS"], ["hab", "HÁBITAT"], ["wish", "DESEOS"]], "coll"), f = global.gal.f.coll, A = gal_lista(), L = [];
	for (var i = 0; i < array_length(A); i++) {
		var it = A[i], g = it.g, grupo = g == "race" || g == "cos" ? g : (g == "egg" || g == "infector" || g == "enclosure" ? "pets" : "hab");
		if (f == "wish" ? gal_desea(it.id) : ((f == "todo" || f == grupo) && gal_hay(it) > 0)) array_push(L, it);
	}
	cr_plain(string(array_length(L)) + " elementos", X + W - 14, Y + 15, "#7dffc4", 13, "right", "middle", "lilita");
	gal_rejilla("g_coll_" + f, L, X, Y + a, W, H - a);
}
function lab_tab_craft(X, Y, W, H) {
	var cw = min(W - 14, 560), w = floor((cw - 12) / 2);
	shop_section(X, Y, W - 14, "TALLER", "#8cd9f8", "CANJEA TUS REPETIDOS");
	pack_card(X, Y + 44, w, 176, "#b092f7", "spr_ico_palette", string(sget(PF, "cosmeticShards", 0)), "FRAG. COSMÉTICOS", "CANJEAR SKIN", "violet", "", "shop:redeem");
	pack_card(X + w + 12, Y + 44, w, 176, "#8cd9f8", "spr_ico_cog", string(sget(PF, "techComponents", 0)), "COMP. TECNOLÓGICOS", "FABRICAR INY · " + string(global.PARTS_PER_INY), "gold", "", "shop:craft");
	cr_para("Los cosméticos repetidos se convierten en fragmentos: canjéalos por uno que te falte. Con los componentes tecnológicos fabricas Inyectores Mutágenos.", X + 4, Y + 240, "#c5b4ec", 12, W - 24, "lilita", 17);
}

// ---------- vista previa ----------
function gal_previa(Mo, X, Y, W, measure) {
	var it = gal_busca(Mo.data.item), cul = it.g == "crop", H = 200 + (cul ? 54 : 0), T = ui_wrap(tr(it.desc) + ((it[$ "nota"] ?? "") != "" ? " · " + tr(it.nota) : ""), "lilita", 13, W), hh = H + 14 + array_length(T) * 18 + 46;
	if (measure) return hh;
	cr_rrect(X, Y, W, 196, 8, CR_OL); cr_rrect(X + 3, Y + 3, W - 6, 190, 6, "#1c0f38");
	var g = cv_radial(X + W / 2, Y + 98, 8, X + W / 2, Y + 98, W * .5).add(0, "rgba(140,90,240,.6)").add(1, "rgba(30,14,64,0)"); cv_fill_style(g); cv_fill_rect(X + 3, Y + 3, W - 6, 190);
	if (cul) {
		var c = gal_def(it), e = Mo.data[$ "etapa"] ?? 0, f = (current_time div 217) mod 12, N = ["SEMILLA", "MEDIANA", "GRANDE"], mi = c.growSec / 60, tt = ["AL SEMBRAR", "A LOS " + fmt1(mi / 2) + " MIN", "A LOS " + string(round(mi)) + " MIN"], w = (W - 16) / 3;
		com_parte(spr_com_etapas, comida_idx(it.key), f * 40, e * 48, 40, 48, round(X + W / 2 - 80), Y + 2, 4);
		for (var i = 0; i < 3; i++) { cr_btn(X + i * (w + 8), Y + 204, w, 42, "", e == i ? "mint" : "dark", "gal:etapa:" + string(i), 12); cr_text(N[i], X + i * (w + 8) + w / 2, Y + 218, "#ffffff", 12, "center", "middle"); cr_plain(tt[i], X + i * (w + 8) + w / 2, Y + 234, e == i ? "#14301f" : "#c5b4ec", 10, "center", "middle", "lilita", w - 6); }
	} else gal_icono(it, X + W / 2, Y + 100, 168);
	for (var j = 0; j < array_length(T); j++) cr_plain(T[j], X, Y + H + 10 + j * 18, "#efe6ff", 13, "left", "top", "lilita");
	cr_btn(X, Y + hh - 36, W, 30, "CERRAR", "dark", "mod:close", 13);
	return hh;
}

// ---------- acciones ----------
function gal_action(P) {
	var v = array_length(P) > 2 ? P[2] : "", it;
	switch (P[1]) {
		case "f": global.gal.f[$ v] = P[3]; global.ui_scroll[$ "g_" + v] = 0; sfx_play("tab"); break;
		case "col":
			if (ST.custom.race == v) ST.custom.colorId = P[3];
			else { var l = look_copy(lookOf(v)); l.colorId = P[3]; variable_struct_remove(l, "race"); variable_struct_remove(l, "role"); PF.looks[$ v] = l; }
			sfx_play("tab"); commitLook(); saveProfile(); break;
		case "usa": if (arr_includes(PF.unlockedRaces, v)) { switchRace(v); ST.inspectRace = v; saveProfile(); sfx_play("tab"); } break;
		case "ver": it = gal_busca(v); if (it == undefined) break;
			if (it.g == "race") { ficha_abrir(); global.ficha.c = it.key; } else lab_modal("ver", { item: it.id, title: string_upper(tr(it.name)), rc: it.r != "" ? global.RARITY_COLORS[$ it.r] : "#8cd9f8", w: 420 });
			break;
		case "etapa": if (global.lab.modal != undefined) global.lab.modal.data.etapa = real(v); sfx_play("tab"); break;
		case "buy": it = gal_busca(v); if (it != undefined) gal_compra(it); break;
		case "wish": var D = gal_deseos(); if (D[$ v] ?? false) variable_struct_remove(D, v); else D[$ v] = true; sfx_play("tab"); saveProfile(); break;
		case "edita": global.lab.editorCat = v; global.lab.tab = "locker"; sfx_play("tab"); break;
		case "cofres": global.shopCat = v; global.lab.tab = "shop"; sfx_play("tab"); break;
		case "huerto": huerto_toca(); break;
	}
}

// ---------- huerto vivo: los cultivos pasean encima de sus tarjetas ----------
function huerto_nuevo(k, xx, yy) { return { k: k, x: xx, y: yy, z: 0, e: "quieto", t: random_range(.3, 2), dx: xx, dy: yy, izq: false, pie: 0 }; }
function huerto_terr(H, xx, yy, n) { repeat (n) array_push(H.polvo, { x: xx + random_range(-7, 7), y: yy, vx: random_range(-28, 28), vy: random_range(-55, -15), v: random_range(.3, .6), s: yy }); }
function huerto_planta(k) {   // el cultivo comprado cae, corre y se entierra
	var H = global.gal.huerto; if (H == undefined || global.lab.tab != "deco") return;
	var b = huerto_nuevo(k, random_range(20, H.w - 20), random_range(40, 70)); b.e = "cae"; b.z = 75; b.dx = clamp(b.x + (b.x < H.w / 2 ? 1 : -1) * random_range(60, 140), 16, H.w - 16); b.dy = random_range(42, 72);
	array_push(H.b, b); if (array_length(H.b) > 14) array_delete(H.b, 0, 1);
	global.ui_scroll[$ "g_deco_crop"] = 0;
}
function huerto_toca() {
	var H = global.gal.huerto; if (H == undefined) return;
	var mx = (ST.mouse.x - H.X) / 2, my = (ST.mouse.y - H.Y) / 2;
	for (var i = 0; i < array_length(H.b); i++) { var b = H.b[i]; if (abs(b.x - mx) < 18 && my > b.y - 34 && my < b.y + 8) { huerto_terr(H, b.x, b.y, 6); b.e = "salta"; b.t = .55; sfx_play("bounce"); return; } }
}
function huerto_paso(H, b, dt) {
	b.t -= dt;
	var anda = b.e == "corre" || b.e == "camina"; b.pie = clamp(b.pie + (anda ? dt : -dt), 0, .2);
	if (anda && b.pie < .2) return;
	if (b.e == "cae") { b.z -= 190 * dt; if (b.z <= 0) { b.z = 0; huerto_terr(H, b.x, b.y, 8); b.e = "aterriza"; b.t = .3; } return; }
	if (anda) {
		var v = b.e == "corre" ? 85 : 24, xx = b.dx - b.x, yy = b.dy - b.y, d = point_distance(0, 0, xx, yy); b.izq = xx < 0;
		if (d <= v * dt) { b.x = b.dx; b.y = b.dy; if (b.e == "corre") { b.e = "hunde"; b.t = .5; huerto_terr(H, b.x, b.y, 10); } else { b.e = "quieto"; b.t = random_range(.6, 2); } } else { b.x += xx / d * v * dt; b.y += yy / d * v * dt; }
		return;
	}
	if (b.e == "aterriza") { if (b.t <= 0) b.e = "corre"; return; }
	if (b.t > 0) { if (b.e == "salta") b.z = sin((1 - b.t / .55) * pi) * 15; return; }
	if (b.e == "hunde") { b.e = "enterrado"; b.t = random_range(1.2, 3); }
	else if (b.e == "enterrado") { b.e = "brota"; b.t = .45; huerto_terr(H, b.x, b.y, 8); }
	else if (b.e == "quieto") { var r = random(1);
		if (r < .45) { b.e = "camina"; b.dx = clamp(b.x + random_range(-70, 70), 16, H.w - 16); b.dy = random_range(38, 73); } else if (r < .68) { b.e = "salta"; b.t = .55; } else if (r < .86) { b.e = "hunde"; b.t = .5; huerto_terr(H, b.x, b.y, 7); } else b.t = random_range(.8, 2.2); }
	else { b.z = 0; b.e = "quieto"; b.t = random_range(.6, 1.8); }
}
function huerto_draw(X, Y, W) {
	var G = global.gal, w = floor(W / 2), C = global.HABITAT_CROPS_CATALOG, i, H = G.huerto;
	if (H == undefined || H.w != w) {
		H = { w: w, b: [], polvo: [], X: X, Y: Y, ms: current_time }; G.huerto = H;
		var n = clamp(floor(w / 48), 4, 11), M = []; for (i = 0; i < array_length(C); i++) array_push(M, C[i].id); M = array_shuffle(M);
		for (i = 0; i < n; i++) array_push(H.b, huerto_nuevo(M[i], (i + .5) * w / n, random_range(40, 72)));
	}
	H.X = X; H.Y = Y;
	var dt = min(.05, (current_time - H.ms) / 1000); H.ms = current_time;
	if (Y + 150 < 0) return 162;
	ui_btn(X, Y, W, 150, "gal:huerto");
	cr_rrect(X - 2, Y - 2, W + 4, 154, 6, CR_OL);
	fill_r(X, Y, W, 36, "#2c5b4a"); fill_r(X, Y + 36, W, 114, "#6e4a36");
	for (i = 0; i < w; i += 3) fill_r(X + i * 2, Y + 24 + ((i * 37) mod 5) * 2, 6, 16, "#3f7a52");
	for (i = 28; i < 75; i += 16) { fill_r(X, Y + i * 2, W, 10, "#57382a"); fill_r(X, Y + i * 2 + 10, W, 4, "#8a6247"); }
	for (i = 0; i < w * .3; i++) fill_r(X + ((i * 97 + i * i * 13) mod w) * 2, Y + (20 + (i * 53 + i * i * 7) mod 53) * 2, 4, 2, i mod 2 == 0 ? "#8a6247" : "#4a2f22");
	for (i = 0; i < array_length(H.b); i++) huerto_paso(H, H.b[i], dt);
	array_sort(H.b, function(a, b) { return sign(a.y - b.y); });
	for (i = 0; i < array_length(H.b); i++) huerto_pinta(H, H.b[i]);
	for (i = array_length(H.polvo) - 1; i >= 0; i--) { var p = H.polvo[i]; p.v -= dt; if (p.v <= 0) { array_delete(H.polvo, i, 1); continue; } p.vy += 150 * dt; p.x += p.vx * dt; p.y = min(p.s + 3, p.y + p.vy * dt); fill_r(X + round(p.x) * 2, Y + round(p.y) * 2, 4, 4, p.v > .25 ? "#b08660" : "#5a3c2a"); }
	return 162;
}
function huerto_pinta(H, b) {
	var xx = round(b.x), yy = round(b.y), rj = current_time / 1000 + b.x * .01, f = 0, corte = 0;
	switch (b.e) {
		case "quieto": f = frac(rj / 2.6) < .054 ? 1 : 0; break;
		case "camina": f = 4 + floor(rj * 7) mod 4; break;
		case "corre": f = 4 + floor(rj * 15) mod 4; break;
		case "salta": case "cae": f = 3; break;
		case "aterriza": f = 2; break;
		case "hunde": f = 1; corte = round(24 * (1 - b.t / .5)); break;
		case "brota": f = 3; corte = round(26 * b.t / .45); break;
		default: f = 1; corte = 26;
	}
	if (b.pie > 0 && (b.e == "corre" || b.e == "camina" || b.e == "quieto") && (b.pie < .2 || b.e == "quieto")) f = b.pie < .1 ? 8 : 9;
	corte = clamp(corte, 0, 37);
	cv_fill_style("rgba(20,8,14,.35)"); cv_begin(); cv_ellipse(H.X + xx * 2, H.Y + yy * 2, max(6, 22 - b.z * .5), 6, 0, 0, TAU); cv_fill();
	var iz = b.izq && f > 3;
	draw_sprite_part_ext(spr_com_bicho, comida_idx(b.k), f * 40, 0, 40, 38 - corte, H.X + (iz ? xx + 20 : xx - 20) * 2, H.Y + (yy - round(b.z) + corte - 38) * 2, iz ? -2 : 2, 2, c_white, global.cv.alpha);
	if (corte > 0) { fill_r(H.X + (xx - 11) * 2, H.Y + (yy - 1) * 2, 44, 6, "#3d2a1c"); fill_r(H.X + (xx - 7) * 2, H.Y + (yy - 2) * 2, 28, 4, "#8a6247"); }
}
