/// scr_galeria — Tarjetas del lobby: PERSONAJES, HÁBITAT (decorar y criaturas), MI COLECCIÓN y TALLER, con vista previa y deseos.
/// Cada artículo es { id, g, key, name, desc, p, cur, cat, r }. g = race | cos | crop | food | theme | grass | block | tree | decor | egg | infector | enclosure.
/// Se compra con el mismo saldo y va al mismo inventario que usa el hábitat.

global.shop_secs = [];
global.LAB_HUBS = [
	{ id: "play", label: "JUGAR", spr: "spr_ui_play", tabs: [["play", "JUGAR"], ["squad", "ESCUADRÓN"]] },
	{ id: "char", label: "PERSONAJES", spr: "spr_ui_char", tabs: [["races", "PERSONAJES"], ["locker", "COSMÉTICOS"], ["coll", "MI COLECCIÓN"], ["craft", "TALLER"]] },
	{ id: "deco", label: "HÁBITAT", spr: "spr_cur_habitat", tabs: [["deco", "DECORAR"], ["pets", "CRIATURAS"]] },
	{ id: "shop", label: "TIENDA", spr: "spr_ui_shop", tabs: [["shop", "COFRES"], ["bank", "NÚCLEOS Y ADN"]] },
	{ id: "quests", label: "PREMIOS", spr: "spr_ui_quest", tabs: [["quests", "PREMIOS"]] }
];
global.gal = { f: { races: "todas", deco: "crop", pets: "egg", coll: "todo" }, L: undefined, huerto: undefined, ir: undefined };
#macro GAL_ARBOL 250

function lab_hub_de(tab) { for (var i = 0; i < array_length(global.LAB_HUBS); i++) { var T = global.LAB_HUBS[i].tabs; for (var j = 0; j < array_length(T); j++) if (T[j][0] == tab) return i; } return 0; }

// ---------- artículos ----------
function gal_lista() {
	var G = global.gal, i, L, it;
	if (G.L != undefined) return G.L;
	var O = [];
	L = lab_race_all();
	for (i = 0; i < array_length(L); i++) { it = global.RACES[$ L[i]]; array_push(O, { id: "r_" + it.id, g: "race", key: it.id, name: it.name, desc: it.species + " · " + (it[$ "shortSkill"] ?? it.skillName), p: 0, cur: "", cat: "PERSONAJE", r: "" }); }
	var NC = { eyes: "Ojos", mouths: "Boca", hats: "Accesorio", patterns: "Patrón", trails: "Estela", morphs: "Morfología" }, KC = ["eyes", "mouths", "hats", "patterns", "morphs", "trails"];
	for (var c = 0; c < 6; c++) { L = lab_cat_list(KC[c]); for (i = 0; i < array_length(L); i++) if (L[i].id != "none") array_push(O, { id: "k_" + KC[c] + "_" + L[i].id, g: "cos", key: L[i].id, name: L[i].name, tit: tr(NC[$ KC[c]]) + ": " + tr(L[i].name), desc: NC[$ KC[c]], p: 0, cur: "", cat: KC[c], r: L[i].rarity }); }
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
	L = global.EXTRA_PALETTES;
	for (i = 0; i < array_length(L); i++) array_push(O, { id: "p_" + L[i].id, g: "pal", key: L[i].id, name: L[i].label, desc: "Color de la membrana. Gratis para todos los personajes.", p: 0, cur: "", cat: "COLOR", r: "" });
	L = shopCats();
	for (i = 0; i < array_length(L); i++) for (var t = 0; t < 3; t++) { var rr = global.SHOP_TIERS[t], ct = global.CH_TIERS[rr]; array_push(O, { id: "x_" + L[i].id + "_" + string(rr), g: "chest", key: L[i].id + ":" + string(rr), name: "Cofre " + global.CHEST_LBL[rr] + " · " + L[i].label, desc: L[i].desc, p: ct.cost, cur: ct.ptype, cat: L[i].id, r: global.RAR[rr] }); }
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
	if (it.g == "pal") { lk.colorId = it.key; lk.pattern = "solid"; }
	return lk;
}
/// Célula de una tarjeta: respira y parpadea mirando al frente; la elegida mira al puntero, como en JUGAR. Con estela, nada hacia la derecha
function gal_celula(cx, cy, r, lk, estela, elegida = false) {
	var i = cx * .013 + cy * .004 * (r > 40), t = current_time / 1000, x0 = cx, y0 = round((cy + sin(t * 2 + i) * r * .13) / 2) * 2;
	lk.morph.halo = false;
	if (estela) {
		var T = arr_find_by(global.TRAILS_CATALOG, "id", lk.trail); x0 = round(cx + r * .93);
		if (T != undefined) for (var k = 0; k < 4; k++) { var p = frac(t * .9 + k / 4); cv_alpha(1 - p * .75); drawTrailShape(T.id, x0 - r - p * r * 2.3, y0 + sin(p * 9 - t * 6) * 4, r * .6 * (1 - p * .35), T.color); }
		cv_alpha(1);
	}
	drawPolishedPixelCell(x0, y0, r, lk, elegida ? -degtorad(point_direction(x0, y0, ST.mouse.x, ST.mouse.y)) : 0, t + i * .37, { frente: !elegida && !estela, anim: { bobPhase: 0, hitFlash: 0, isBlinking: ((t + i * 1.3) mod 3.4) < .14 } });
}
function gal_icono(it, cx, cy, S) {
	var f = (current_time div 120) mod 12, d = gal_def(it), k;
	switch (it.g) {
		case "race": case "cos": case "pal": gal_celula(cx, cy, S / 96 * 30, gal_mira(it), it.g == "cos" && it.cat == "trails", gal_uso(it)); break;
		case "chest": chest_draw(cx, cy - 4 + sin(current_time / 500 + cx) * 3, 6, it.cat, rIdx(it.r), 0, 1, S * .69); break;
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

// ---------- página con título, filtros y tarjetas (diseño de la 1.9.184) ----------
/// Dibujo fijo y opaco guardado como sprite: fn(w, h) lo pinta una sola vez
function ui_hoja(key, xx, yy, w, h, fn) {
	static H = {}; static n = 0;
	w = max(1, round(w)); h = max(1, round(h));
	var k = key + "|" + string(w) + "|" + string(h), s = H[$ k];
	if (s == undefined) {
		if (n >= 24) { var K = struct_get_names(H); for (var i = 0; i < array_length(K); i++) sprite_delete(H[$ K[i]]); H = {}; n = 0; }
		var C = cv_canvas(w, h); cv_target_push(C, true); fn(w, h); cv_target_pop();
		s = sprite_create_from_surface(C.surf, 0, 0, w, h, false, false, 0, 0); surface_free(C.surf);
		H[$ k] = s; n++;
	}
	cv_draw_sprite(s, 0, round(xx), round(yy), w, h);
}
function hub_tabs(X, Y, W, tabs, actual) {
	fill_r(X, Y, W, 56, "#24133f"); fill_r(X, Y + 56, W, 3, "#140a24");
	var n = array_length(tabs), g = 6, bw = (W - 28 - (n - 1) * g) / n;
	for (var i = 0; i < n; i++) {
		var xx = round(X + 14 + i * (bw + g)), w = round(X + 14 + i * (bw + g) + bw) - xx, on = tabs[i][0] == actual, hv = ui_btn(xx, Y + 8, w, 40, "lab:tab:" + tabs[i][0]);
		ui_mark("tab_" + tabs[i][0], xx, Y + 8, w, 40);
		cr_rrect(xx, Y + 8, w, 40, 4, on ? "#7dffc4" : "#4b3380"); if (!on) cr_rrect(xx + 2, Y + 10, w - 4, 36, 2, hv ? "#3f2670" : "#2f1c52");
		cr_plain(tabs[i][1], xx + w / 2, Y + 28, on ? "#14301f" : "#e9dcff", 11, "center", "middle", "silk", w - 8);
	}
}
/// Empieza una página que se desliza; devuelve la y donde se dibuja
function pag_abre(key, X, Y, W, H) { ui_clip_begin(X - 14, Y, W + 28, H); return Y - ui_scroll_get(key); }
function pag_cierra(key, X, Y, W, H, fin) { ui_clip_end(); ui_scroll_update(key, X, Y, W + 14, H, fin - (Y - ui_scroll_get(key)) + 14); }
/// Título, explicación y etiqueta de la derecha. Devuelve la altura usada
function pag_cab(X, Y, W, titulo, sub, tag = "") {
	cr_plain(titulo, X + 1, Y + 27, "#e8edf2", 20, "left", "middle", "silkb", W);
	var tw = 0;
	if (tag != "") { cv_font("silk", 9); tw = cv_measure_text(tr(tag)) + 14; cr_rrect(X + W - tw, Y + 48, tw, 21, 4, "#4a346f"); cr_rrect(X + W - tw + 1, Y + 49, tw - 2, 19, 3, "#3a1f66"); cr_plain(tag, X + W - tw / 2, Y + 58, "#9edbd1", 9, "center", "middle", "silk"); tw += 16; }
	var L = ui_wrap(sub, "silk", 12, W - tw);
	for (var i = 0; i < array_length(L); i++) cr_plain(L[i], X, Y + 60 + i * 17, "#b091df", 12, "left", "middle", "silk");
	return 69 + array_length(L) * 17;
}
/// Fila de filtros; pasa de línea si no caben. Devuelve la altura usada
function pag_filtros(X, Y, W, F, actual, act) {
	var xx = X, yy = Y;
	for (var i = 0; i < array_length(F); i++) {
		cv_font("silk", 11); var w = ceil(cv_measure_text(tr(F[i][1]))) + 24, on = actual == F[i][0];
		if (xx + w > X + W && xx > X) { xx = X; yy += 38; }
		var hv = ui_btn(xx, yy, w, 31, act + F[i][0]);
		cr_rrect(xx, yy, w, 31, 4, on ? "#ffd45e" : "#43307a"); cr_rrect(xx + 1, yy + 1, w - 2, 29, 3, on ? "#3a3428" : (hv ? "#43307a" : "#311f4f"));
		cr_plain(F[i][1], xx + w / 2, yy + 15, on ? "#f0d58f" : "#e8edf2", 11, "center", "middle", "silk");
		xx += w + 7;
	}
	return yy + 45 - Y;
}
/// Aviso con raya azul a la izquierda. Devuelve la altura usada
function pag_aviso(X, Y, W, texto) {
	var L = ui_wrap(texto, "silk", 11, W - 27), h = 18 + array_length(L) * 15;
	cr_rrect(X, Y, W, h, 4, "#4fc1ee"); cr_rrect(X + 3, Y, W - 3, h, 3, "#1f1237");
	for (var i = 0; i < array_length(L); i++) cr_plain(L[i], X + 15, Y + 16 + i * 15, "#a9c7c4", 11, "left", "middle", "silk");
	return h;
}
/// Subtítulo de una sección dentro de la página. Devuelve la altura usada
function pag_seccion(X, Y, W, titulo, der = "") {
	cr_plain(titulo, X + 1, Y + 14, "#e8edf2", 16, "left", "middle", "silkb");
	if (der != "") cr_plain(der, X + W, Y + 15, "#b091df", 11, "right", "middle", "silk");
	return 38;
}
/// Botón de la 1.9.184. tipo: "oro", "oro_off" (dorado apagado), "gris"
function pag_boton(xx, yy, w, h, txt, act, tipo = "gris", activo = true, px = 11) {
	var hv = ui_btn(xx, yy, w, h, act, activo) && activo, al = global.cv.alpha;
	if (tipo == "gris") {
		if (!activo) cv_alpha(al * .5);
		cr_rrect(xx, yy, w, h, 4, "#43307a"); cr_rrect(xx + 1, yy + 1, w - 2, h - 2, 3, hv ? "#43307a" : "#311f4f");
		cr_plain(txt, xx + w / 2, yy + h / 2, "#e8edf2", px, "center", "middle", "silk", w - 10);
	} else {
		var off = tipo == "oro_off" || !activo;
		cr_rrect(xx, yy, w, h, 4, off ? "#84705c" : "#e6ca82"); cr_rrect(xx + 1, yy + 1, w - 2, h - 2, 3, off ? (hv ? "#85705f" : "#735a4d") : (hv ? "#f0d489" : "#e1c16f"), off ? (hv ? "#75604f" : "#61473f") : (hv ? "#caa150" : "#b78e3c"));
		cr_plain(txt, xx + w / 2, yy + h / 2, off ? "#1f1430" : "#1f1a27", px, "center", "middle", "silkb", w - 10);
	}
	cv_alpha(al);
}
/// Marco de una tarjeta con su hueco de dibujo
function pag_marco(X, Y, W, H, ah = 155, luz = "#6a5a86", medio = "#342351", borde = "#140a24") {
	cr_rrect(X, Y, W, H, 4, borde); cr_rrect(X + 3, Y + 3, W - 6, H - 6, 2, "#20113b");
	var G = { luz: luz, medio: medio };
	ui_hoja("arte" + luz, X + 3, Y + 3, W - 6, ah, method(G, function(w, h) {
		var r = point_distance(0, 0, w / 2, h * .6); fill_r(0, 0, w, h, "#23143e");
		cv_fill_style(cv_radial(w / 2, h * .4, 0, w / 2, h * .4, r).add(0, luz).add(.54, medio).add(1, "#23143e")); cv_fill_rect(0, 0, w, h); }));
}
/// Etiqueta oscura de la esquina; der: pegada a la derecha
function pag_etiq(X, Y, txt, col = "#f1d68f", der = false) { cv_font("silk", 9); var w = ceil(cv_measure_text(tr(txt))) + 13; if (der) X -= w; cr_rrect(X, Y, w, 21, 3, "rgba(11,20,36,0.73)"); cr_plain(txt, X + w / 2, Y + 10, col, 9, "center", "middle", "silk"); return w; }
/// Precio con su moneda, alineado a la izquierda
function pag_precio(X, Y, cur, p) { lab_spr(cur == "gems" ? "spr_cur_gem" : "spr_cur_dna", X, Y - 11, 22); cr_crudo(lab_miles(p), X + 28, Y, "#e6c779", 12, "left", "middle", "silkb"); }
/// Medidas de los textos de una tarjeta, guardadas en ella mientras no cambie el ancho ni el idioma
function pag_textos(C, W) {
	var k = string(W) + global.lang;
	if (C[$ "_k"] == k) return C;
	C._k = k; C._n = ui_wrap(C[$ "tit"] ?? C.name, "silkb", 14, W - 28); C._d = C.desc == "" ? [] : ui_wrap(C.desc + ((C[$ "nota"] ?? "") != "" ? " · " + tr(C.nota) : ""), "silk", 11, W - 28);
	return C;
}
function pag_rotulos(C, X, Y, ah = 155) {
	var i, n = array_length(C._n);
	for (i = 0; i < n; i++) cr_crudo(C._n[i], X + 14, Y + ah + 24 + i * 20, "#e8edf2", 14, "left", "middle", "silkb");
	for (i = 0; i < array_length(C._d); i++) cr_crudo(C._d[i], X + 14, Y + ah + 32 + n * 20 + i * 15.4, "#b3a7c7", 11, "left", "middle", "silk");
}
/// Altura de la parte de textos (hasta donde empieza lo demás)
function pag_alto(C, W, ah = 155) { pag_textos(C, W); return ah + 25 + array_length(C._n) * 20 + array_length(C._d) * 15.4; }
/// Rejilla: cada fila toma la altura de su tarjeta más alta. Devuelve la y siguiente
function pag_rejilla(L, X, Y, W, top, bot, alto, pinta) {
	var gap = 12, cols = clamp(floor((W + gap) / 190), 2, 4), w = (W - (cols - 1) * gap) / cols, n = array_length(L), j;
	for (var i = 0; i < n; i += cols) {
		var h = 0, m = min(n, i + cols);
		for (j = i; j < m; j++) h = max(h, ceil(alto(L[j], floor(w))));
		if (Y < bot && Y + h > top) for (j = i; j < m; j++) pinta(L[j], round(X + (j - i) * (w + gap)), round(Y), floor(w), h);
		Y += h + gap;
	}
	return Y;
}

// ---------- tarjeta de un artículo ----------
function gal_colores(W) { return max(1, floor((W - 21) / 25)); }
function gal_botones(it) { return 2 + (gal_tengo(it) ? 0 : 1); }
function gal_uso(it) { return it.g == "race" ? ST.custom.race == it.key : (it.g == "pal" ? ST.custom.colorId == it.key : (it.g == "cos" && lab_is_equipped(it.cat, it.key))); }
function gal_tengo(it) { return it.g == "pal" || (gal_unico(it) && gal_hay(it) > 0); }
function gal_alto(it, W) { return pag_alto(it, W) + (it.g == "race" ? ceil(array_length(global.EXTRA_PALETTES) / gal_colores(W)) * 25 + 21 : 0) + (it.p > 0 && !gal_tengo(it) ? 48 : 43) + gal_botones(it) * 41.5 + 7.5; }
function gal_carta(it, X, Y, W, H) {
	var hay = it.g == "pal" ? 1 : gal_hay(it), mio = gal_tengo(it), uso = gal_uso(it), nb = gal_botones(it), b0 = Y + H - 14 - nb * 41.5 + 6.5, w = W - 28, xx = X + 14;
	pag_marco(X, Y, W, H, 155, "#6a5a86", "#342351", uso ? "#7dffc4" : "#140a24");
	ui_btn(X + 3, Y + 3, W - 6, 155, "gal:ver:" + it.id);
	ui_clip_begin(X + 3, Y + 3, W - 6, 155);
	gal_icono(it, X + W / 2, Y + 80, 96);
	ui_clip_end();
	pag_etiq(X + 12, Y + 12, uso ? "EN USO" : (mio ? "ADQUIRIDO" : (it.r != "" ? global.RAR_LBL[rIdx(it.r)] : it.cat)), uso ? "#7dffc4" : "#f1d68f");
	if (!gal_unico(it) && hay > 0 && it.g != "pal") pag_etiq(X + W - 12, Y + 12, "x" + string(hay), "#7dffc4", true);
	pag_rotulos(it, X, Y);
	if (it.g == "race") {   // color de la membrana: gratis para todos
		var P = global.EXTRA_PALETTES, n = array_length(P), nc = gal_colores(W), ac = lookOf(it.key).colorId, y1 = b0 - 65 - ceil(n / nc) * 25 + 25;
		for (var i = 0; i < n; i++) { var cx = xx + (i mod nc) * 25, cy = y1 + (i div nc) * 25, c = P[i].id == "race" ? "#ffffff" : P[i].main;
			ui_btn(cx - 3, cy - 3, 25, 25, "gal:col:" + it.key + ":" + P[i].id); if (ac == P[i].id) { cr_rrect(cx - 2, cy - 2, 22, 22, 5, "#ffffff"); cr_rrect(cx, cy, 18, 18, 4, "#20113b"); cr_rrect(cx + 1, cy + 1, 16, 16, 3, c); } else cr_rrect(cx, cy, 18, 18, 4, c); }
	}
	// estado o precio
	if (it.p > 0 && !mio) pag_precio(xx, b0 - 20, it.cur, it.p);
	else if (mio) cr_plain(it.g == "pal" ? "GRATIS" : "EN COLECCIÓN", xx, b0 - 17, "#e6c779", 12, "left", "middle", "silkb", w);
	else { var nd = it.g == "race" ? unlockNeed() : (it.g == "cos" ? (global.FRAG_NEED[$ it.r] ?? 1) : 0), hv = it.g == "race" ? min(nd, raceCardsOf(it.key)) : (it.g == "cos" ? fragCount(it.cat, gal_def(it)) : 0); cr_crudo(tr("EN COFRES") + (nd > 0 ? " · " + string(hv) + "/" + string(nd) : ""), xx, b0 - 17, "#e6c779", 12, "left", "middle", "silkb", w); }
	// botones
	if (it.g == "race") { if (mio) pag_boton(xx, b0, w, 35, uso ? "EN USO" : "ELEGIR", "gal:usa:" + it.key, "oro", !uso); else pag_boton(xx, b0, w, 35, "EN COFRES", "gal:cofres:creatures", "oro_off"); }
	else if (it.g == "cos" || it.g == "pal") { var mf = it.cat == "morphs"; if (mio) pag_boton(xx, b0, w, 35, mf ? (uso ? "DESACTIVAR" : "ACTIVAR") : (uso ? "EQUIPADO" : "EQUIPAR"), "lab:opt:" + (it.g == "pal" ? "palette" : it.cat) + ":" + it.key, "oro", mf || !uso); else pag_boton(xx, b0, w, 35, "EN COFRES", "gal:cofres:cosmetic", "oro_off"); }
	else if (mio) pag_boton(xx, b0, w, 35, "ADQUIRIDO", "gal:nada", "oro", false);
	else if (it.g == "chest") pag_boton(xx, b0, w, 35, "ADQUIRIR", "shop:buy:" + it.key, (it.cur == "gems" ? PF.gems : PF.dna) >= it.p ? "oro" : "oro_off");
	else pag_boton(xx, b0, w, 35, "ADQUIRIR", "gal:buy:" + it.id, (it.cur == "gems" ? PF.gems : PF.dna) >= it.p ? "oro" : "oro_off");
	pag_boton(xx, b0 + 41.5, w, 35, it.g == "race" ? "FICHA" : "VISTA PREVIA", "gal:ver:" + it.id);
	if (nb > 2) { var ds = gal_desea(it.id); pag_boton(xx, b0 + 83, w, 35, "", "gal:wish:" + it.id); cv_font("silk", 11); var tw = cv_measure_text(tr("DESEAR")); gal_corazon(round(X + W / 2 - tw / 2 - 6), round(b0 + 101), ds ? "#ff7ab8" : "#8f7ab8", ds); cr_plain("DESEAR", X + W / 2 + 10, b0 + 100.5, ds ? "#ff9ecb" : "#e8edf2", 11, "center", "middle", "silk"); }
}
function gal_corazon(cx, cy, col, lleno) {
	static A = [".##.##.", "#######", "#######", ".#####.", "..###..", "...#..."], B = [".##.##.", "#..#..#", "#.....#", ".#...#.", "..#.#..", "...#..."];
	var M = lleno ? A : B; for (var i = 0; i < 6; i++) for (var j = 0; j < 7; j++) if (string_char_at(M[i], j + 1) == "#") fill_r(cx - 7 + j * 2, cy - 6 + i * 2, 2, 2, col);
}

// ---------- PERSONAJES / COSMÉTICOS / HÁBITAT / MI COLECCIÓN / TALLER ----------
function gal_filtra(g) { var A = gal_lista(), O = []; for (var i = 0; i < array_length(A); i++) if (A[i].g == g) array_push(O, A[i]); return O; }
/// Página completa: cabecera, filtros y tarjetas. arriba(X, Y, W) dibuja algo antes de las tarjetas y devuelve su altura
function gal_pagina(key, X, Y, W, H, titulo, sub, tag, F, actual, act, L, arriba = undefined) {
	var yy = pag_abre(key, X, Y, W, H);
	yy += pag_cab(X, yy, W, titulo, sub, tag);
	var y0 = yy; yy += pag_filtros(X, yy, W, F, actual, act);
	if (arriba != undefined) yy += arriba(X, yy, W);
	if (array_length(L) == 0) { cr_plain("No hay elementos aquí todavía.", X + W / 2, yy + 40, "#b091df", 14, "center", "middle", "silk"); yy += 80; }
	yy = pag_rejilla(L, X, yy, W, Y, Y + H, gal_alto, gal_carta);
	pag_cierra(key, X, Y, W, H, yy - 12);
	return y0;
}
function lab_tab_races(X, Y, W, H) {
	var A = gal_filtra("race"), L = [], f = global.gal.f.races;
	for (var i = 0; i < array_length(A); i++) { var h = gal_hay(A[i]) > 0; if (f == "todas" || (f == "mias") == h) array_push(L, A[i]); }
	gal_pagina("g_races", X, Y, W, H, "PERSONAJES", "Cambia la apariencia de tus personajes. Las skins son cosméticas y no alteran estadísticas.", "VISTA PREVIA DISPONIBLE", [["todas", "TODAS"], ["mias", "ADQUIRIDAS"], ["faltan", "POR CONSEGUIR"]], f, "gal:f:races:", L);
}
function lab_tab_locker(X, Y, W, H) {
	var c = global.lab.editorCat, F = [["todo", "TODOS"]], L = [], E = global.EDITOR_CATS, i, n, k;
	for (i = 0; i < array_length(E); i++) array_push(F, [E[i].id, E[i].label]);
	if (c != "palette") { var A = gal_filtra("cos"); for (k = 0; k < 2; k++) for (i = 0; i < array_length(A); i++) if ((c == "todo" || A[i].cat == c) && (gal_hay(A[i]) > 0) == (k == 0)) array_push(L, A[i]); }   // primero lo que ya tienes
	if (c == "todo" || c == "palette") L = array_concat(L, gal_filtra("pal"));
	ui_mark("editor", X, Y, W, H);
	var y0 = gal_pagina("g_locker", X, Y, W, H, "COSMÉTICOS", "Personaliza la identidad visual y las expresiones de tu colonia.", "", F, c, "lab:ecat:", L);
	ui_clip_begin(X, Y, W, H); pag_boton(X + W - 120, y0, 120, 31, "ALEATORIO", "lab:random"); ui_clip_end();
}
function lab_tab_deco(X, Y, W, H) {
	var f = global.gal.f.deco;
	gal_pagina("g_deco", X, Y, W, H, "HÁBITAT", "Decoraciones, cultivos y sustratos.", "", [["crop", "CULTIVO"], ["food", "COMIDA"], ["theme", "SUSTRATO"], ["grass", "PASTO"], ["block", "SUELO Y AGUA"], ["tree", "ÁRBOL"], ["decor", "DECORACIÓN"]], f, "gal:f:deco:", gal_filtra(f), f == "crop" ? huerto_draw : undefined);
}
function lab_tab_pets(X, Y, W, H) {
	var f = global.gal.f.pets;
	gal_pagina("g_pets", X, Y, W, H, "CRIATURAS", "Mascotas y objetos para tu colonia.", "", [["egg", "MASCOTAS"], ["obj", "OBJETOS"]], f, "gal:f:pets:", f == "egg" ? gal_filtra("egg") : array_concat(gal_filtra("infector"), gal_filtra("enclosure")));
}
function lab_tab_coll(X, Y, W, H) {
	var f = global.gal.f.coll, A = gal_lista(), L = [];
	for (var i = 0; i < array_length(A); i++) {
		var it = A[i], g = it.g, grupo = g == "race" || g == "cos" ? g : (g == "egg" || g == "infector" || g == "enclosure" ? "pets" : "hab");
		if (g == "pal") continue;
		if (f == "wish" ? gal_desea(it.id) : ((f == "todo" || f == grupo) && gal_hay(it) > 0)) array_push(L, it);
	}
	gal_pagina("g_coll", X, Y, W, H, "MI COLECCIÓN", "Todo tu contenido desbloqueado, listo para equipar.", string(array_length(L)) + " ELEMENTOS", [["todo", "TODO"], ["race", "PERSONAJES"], ["cos", "COSMÉTICOS"], ["pets", "CRIATURAS"], ["hab", "HÁBITAT"], ["wish", "DESEOS"]], f, "gal:f:coll:", L);
}
function lab_tab_craft(X, Y, W, H) {
	static T = [{ name: "", tit: "FRAGMENTOS COSMÉTICOS", desc: "Canjéalos por un cosmético que te falte.", spr: "spr_ico_palette", v: "cosmeticShards", b: "CANJEAR SKIN", a: "shop:redeem" }, { name: "", tit: "COMPONENTES TECNOLÓGICOS", desc: "Con ellos fabricas Inyectores Mutágenos.", spr: "spr_ico_cog", v: "techComponents", b: "FABRICAR INY", a: "shop:craft" }];
	var yy = pag_abre("craft", X, Y, W, H);
	yy += pag_cab(X, yy, W, "FABRICACIÓN", "Convierte fragmentos en cosméticos. No necesitas comprar duplicados.");
	yy = pag_rejilla(T, X, yy, W, Y, Y + H, function(C, W) { return pag_alto(C, W) + 92; }, function(C, X, Y, W, H) {
		pag_marco(X, Y, W, H); lab_spr(C.spr, X + W / 2 - 40, Y + 40, 80); pag_rotulos(C, X, Y);
		cr_crudo(string(sget(PF, C.v, 0)) + (C.v == "techComponents" ? " / " + string(global.PARTS_PER_INY) : ""), X + 14, Y + H - 66, "#e6c779", 12, "left", "middle", "silkb");
		pag_boton(X + 14, Y + H - 49, W - 28, 35, C.b, C.a, "oro"); });
	yy += pag_aviso(X, yy, W, "Los fragmentos se obtienen como recompensas y al convertir duplicados.");
	pag_cierra("craft", X, Y, W, H, yy);
}

// ---------- vista previa ----------
function gal_previa(Mo, X, Y, W, measure) {
	var it = gal_busca(Mo.data.item), cul = it.g == "crop", H = 230 + (cul ? 50 : 0), T = ui_wrap(tr(it.desc) + ((it[$ "nota"] ?? "") != "" ? " · " + tr(it.nota) : ""), "silk", 13, W), hh = H + 14 + array_length(T) * 18 + 8;
	if (measure) return hh;
	cr_rrect(X, Y, W, 230, 6, "#43307a");
	ui_hoja("previa", X + 1, Y + 1, W - 2, 228, function(w, h) {
		fill_r(0, 0, w, h, "#23143e");
		cv_fill_style(cv_radial(w / 2, h * .5, 0, w / 2, h * .5, w * .62).add(0, "#5a4a86").add(.45, "#3b2563").add(1, "#23143e")); cv_fill_rect(0, 0, w, h);
		cv_fill_style(cv_radial(w / 2, h * .42, 0, w / 2, h * .42, 120).add(0, "rgba(125,200,150,.45)").add(1, "rgba(125,200,150,0)")); cv_fill_rect(0, 0, w, h); });
	if (cul) {
		var c = gal_def(it), e = Mo.data[$ "etapa"] ?? 0, f = (current_time div 217) mod 12, N = ["SEMILLA", "MEDIANA", "GRANDE"], mi = c.growSec / 60, tt = ["AL SEMBRAR", "A LOS " + fmt1(mi / 2) + " MIN", "A LOS " + string(round(mi)) + " MIN"], w = (W - 16) / 3;
		com_parte(spr_com_etapas, comida_idx(it.key), f * 40, e * 48, 40, 48, round(X + W / 2 - 80), Y + 18, 4);
		for (var i = 0; i < 3; i++) { pag_boton(X + i * (w + 8), Y + 238, w, 42, "", "gal:etapa:" + string(i), e == i ? "oro" : "gris"); cr_plain(N[i], X + i * (w + 8) + w / 2, Y + 252, e == i ? "#1f1a27" : "#ffffff", 11, "center", "middle", "silkb"); cr_plain(tt[i], X + i * (w + 8) + w / 2, Y + 268, e == i ? "#1f1a27" : "#b3a7c7", 9, "center", "middle", "silk", w - 6); }
	} else gal_icono(it, X + W / 2, Y + 115, 160);
	for (var j = 0; j < array_length(T); j++) cr_crudo(T[j], X, Y + H + 12 + j * 18, "#e8edf2", 13, "left", "top", "silk");
	return hh;
}

// ---------- acciones ----------
function gal_action(P) {
	var v = array_length(P) > 2 ? P[2] : "", it;
	switch (P[1]) {
		case "f": global.gal.f[$ v] = P[3];  sfx_play("tab"); break;
		case "col":
			if (ST.custom.race == v) ST.custom.colorId = P[3];
			else { var l = look_copy(lookOf(v)); l.colorId = P[3]; variable_struct_remove(l, "race"); variable_struct_remove(l, "role"); PF.looks[$ v] = l; }
			sfx_play("tab"); commitLook(); saveProfile(); break;
		case "usa": if (arr_includes(PF.unlockedRaces, v)) { switchRace(v); ST.inspectRace = v; saveProfile(); sfx_play("tab"); } break;
		case "ver": it = gal_busca(v); if (it == undefined) break;
			if (it.g == "chest") { shop_action(["shop", "info", it.cat, string(rIdx(it.r))]); break; }
			if (it.g == "race") { ficha_abrir(); global.ficha.c = it.key; } else lab_modal("ver", { item: it.id, title: string_upper(tr(it[$ "tit"] ?? it.name)), w: 520 });
			break;
		case "etapa": if (global.lab.modal != undefined) global.lab.modal.data.etapa = real(v); sfx_play("tab"); break;
		case "buy": it = gal_busca(v); if (it != undefined) gal_compra(it); break;
		case "wish": var D = gal_deseos(); if (D[$ v] ?? false) variable_struct_remove(D, v); else D[$ v] = true; sfx_play("tab"); saveProfile(); break;
		case "cofres": global.gal.ir = v; global.lab.tab = "shop"; sfx_play("tab"); break;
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
	for (i = 0; i < w; i += 3) fill_r(X + i * 2, Y + 24 + ((i * 37) mod 5) * 2, min(6, W - i * 2), 16, "#3f7a52");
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
