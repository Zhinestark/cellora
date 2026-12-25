/// scr_tienda — Tienda de cofres por categoría (módulo crShop del original y modules/chests.js):
/// ofertas diarias, cofre gratis, mis cofres, cofres por categoría y rareza, taller (canje de fragmentos y fabricación de INY),
/// ADN, núcleos (modo prueba), donaciones (modo prueba) y la pantalla de apertura con las cartas de recompensa.

// Configuración de la tienda (window.SHOP_CONFIG del original). En modo prueba las compras con dinero real se simulan.
global.SHOP_CONFIG = { testMode: true, freeChestHours: 6 };

global.RAR = ["Común", "Raro", "Épico", "Mítico"];           // ids de datos
global.RAR_LBL = ["Común", "Raro", "Épico", "Legendario"];   // lo que ve el jugador
global.FRAG_NEED = { "Común": 4, "Raro": 3, "Épico": 3, "Mítico": 2 };
global.CHEST_CATS = [
	{ id: "habitat", label: "HÁBITAT", icon: "spr_ri_crops", color: "#4ddb8f",
	  desc: "Todo para construir y ampliar tu hábitat.",
	  contains: ["Semillas de cultivo", "Decoraciones", "Sustratos (variantes visuales del hábitat)", "Corrales (módulos de instalación)"],
	  dupes: "Los sustratos ya desbloqueados no vuelven a salir. Semillas, decoraciones y corrales se acumulan en tu inventario." },
	{ id: "creatures", label: "CRIATURAS", icon: "spr_ico_egg", color: "#ff8fa9",
	  desc: "Mascotas, inyectores, componentes y cartas de personaje.",
	  contains: ["Huevos de mascotas domésticas", "Huevos de variantes domésticas desbloqueadas", "Inyector Mutágeno (INY)", "Componentes tecnológicos", "Cartas de personaje (épicas y legendarias)"],
	  dupes: "El personaje que tengas elegido en el lobby sale con más frecuencia en las cartas. Las cartas de un personaje en nivel 5 se convierten en ADN (8 por carta). Las mascotas repetidas NO se convierten: se conservan como huevos porque se usan como ingredientes (por ejemplo, convertirlas en alimento)." },
	{ id: "cosmetic", label: "COSMÉTICO", icon: "spr_ui_cell", color: "#b092f7",
	  desc: "Apariencia de tu célula: ojos, bocas, accesorios, patrones, morfologías y estelas.",
	  contains: ["Fragmentos de ojos", "Fragmentos de bocas", "Fragmentos de accesorios", "Fragmentos de patrones", "Fragmentos de morfologías", "Fragmentos de estelas"],
	  dupes: "Prioriza cosméticos que aún no tienes. Al completar la colección, los repetidos se convierten en FRAGMENTOS COSMÉTICOS canjeables por skins." },
	{ id: "tech", label: "TECNOLÓGICO", icon: "spr_ico_gear", color: "#8cd9f8",
	  desc: "Dispositivos y componentes de laboratorio.",
	  contains: ["Inyector Mutágeno (INY, sin cambios)", "Componentes tecnológicos"],
	  dupes: "Los desbloqueos tecnológicos únicos que ya tengas se convierten en COMPONENTES TECNOLÓGICOS (se fabrican INY con ellos)." },
	{ id: "resources", label: "RECURSOS", icon: "spr_cur_dna", color: "#f3c349",
	  desc: "Materiales para gastar en la tienda y el laboratorio.",
	  contains: ["ADN"],
	  dupes: "Los recursos se acumulan: pueden repetirse las veces que salgan." }
];
// 1.5.34: solo se entregan tres cofres (Normal, Épico y Legendario); el hueco "Raro" pasa a Épico.
global.CHEST_LBL = ["Normal", "Épico", "Épico", "Legendario"];
global.SHOP_TIERS = [0, 2, 3];
// Tablas por rareza de cofre (pesos, garantía y precio) y objetos por cofre.
global.CH_TIERS = [
	{ ri: 0, w: [74, 21, 4.6, 0.4], mn: -1, ptype: "dna",  cost: 120 },
	{ ri: 1, w: [38, 44, 15, 3],    mn: 1,  ptype: "dna",  cost: 360 },
	{ ri: 2, w: [8, 38, 42, 12],    mn: 2,  ptype: "gems", cost: 45 },
	{ ri: 3, w: [0, 16, 50, 34],    mn: 3,  ptype: "gems", cost: 140 }
];
global.CH_DROPS = { habitat: [1, 2, 4, 5], creatures: [1, 2, 3, 4], cosmetic: [2, 3, 4, 5], tech: [2, 3, 4, 5], resources: [3, 4, 5, 6] };
global.CH_DUP = { cosmetic: [3, 8, 20, 50], tech: [3, 8, 20, 50] };
global.SHARD_COST = [24, 48, 120, 200];
global.PARTS_PER_INY = 15;
global.COSM = [
	{ cat: "eyes", label: "OJOS" }, { cat: "mouths", label: "BOCA" }, { cat: "hats", label: "ACCESORIO" },
	{ cat: "patterns", label: "PATRÓN" }, { cat: "morphs", label: "MORFOLOGÍA" }, { cat: "trails", label: "ESTELA" }
];
global.ADN_PACKS = [{ id: "a1", gems: 10, dna: 300, tag: "" }];   // canje núcleos → ADN
global.ADN_CASH_PACKS = [{ id: "dna.pack.3200", dna: 3200, price: "$0.99", tag: "" }, { id: "dna.pack.10500", dna: 10500, price: "$2.99", tag: "+9%" }];   // solo MODO PRUEBA
global.GEM_PACKS = [
	{ id: "gems.pack.80", gems: 80, price: "$0.99", tag: "" }, { id: "gems.pack.500", gems: 500, price: "$4.99", tag: "+24%" },
	{ id: "gems.pack.1200", gems: 1200, price: "$9.99", tag: "+49%" }, { id: "gems.pack.2800", gems: 2800, price: "$19.99", tag: "+73%" }
];
global.DONATIONS = [[1, 15], [3, 50], [5, 90], [10, 200]];
global.shopCat = "habitat";
global.reveal = undefined;

function rIdx(r) { var i = array_get_index(global.RAR, r); return max(0, i); }
function RCOL(ri) { return global.RARITY_COLORS[$ global.RAR[ri]]; }
function chest_cat(cid) { for (var i = 0; i < array_length(global.CHEST_CATS); i++) if (global.CHEST_CATS[i].id == cid) return global.CHEST_CATS[i]; return global.CHEST_CATS[0]; }
/// Categorías que vende la tienda (TECNOLÓGICO y RECURSOS se retiraron: su contenido pasó a CRIATURAS)
function shopCats() { var L = []; for (var i = 0; i < array_length(global.CHEST_CATS); i++) if (global.CHEST_CATS[i].id != "tech" && global.CHEST_CATS[i].id != "resources") array_push(L, global.CHEST_CATS[i]); return L; }
function randomCategory() { return rand_pick(shopCats()).id; }
function chestTier(ri) { return ri == 1 ? 2 : ri; }
/// Los cofres guardados de categorías o rarezas retiradas se conservan como CRIATURAS / Épico
function moveRetiredChests() {
	var C = PF.chests, K = ["habitat", "creatures", "cosmetic", "tech", "resources", "heroes"], i, r;
	for (i = 0; i < 6; i++) { var a = C[$ K[i]]; if (!is_array(a) || array_length(a) < 4) { C[$ K[i]] = [0, 0, 0, 0]; continue; } a[@ 2] += a[1]; a[@ 1] = 0; }
	for (i = 3; i < 6; i++) for (r = 0; r < 4; r++) { C.creatures[@ r] += C[$ K[i]][r]; C[$ K[i]][@ r] = 0; }
}
/// Milisegundos desde 1970 (Date.now() del original) para los temporizadores guardados.
function epoch_ms() { return round((date_current_datetime() - date_create_datetime(1970, 1, 1, 0, 0, 0)) * 86400000); }
function shop_today_key() { return string(current_year) + "-" + string(current_month) + "-" + string(current_day); }
function shop_ms_to_midnight() {
	var d = date_create_datetime(current_year, current_month, current_day, 0, 0, 0);
	d = date_inc_day(d, 1);
	return max(0, (d - date_current_datetime()) * 86400000);
}
function shop_fmt(ms) {
	var s = max(0, ceil(ms / 1000)), h = floor(s / 3600), m = floor((s mod 3600) / 60), sec = s mod 60;
	return string_replace_all(string_format(h, 2, 0) + ":" + string_format(m, 2, 0) + ":" + string_format(sec, 2, 0), " ", "0");
}

// ---------- fragmentos cosméticos ----------
function cosFragKey(cat, iid, race = undefined) { return cosRace(race) + "|" + cat + ":" + iid; }
function fragCount(cat, item, race = undefined) {
	race = cosRace(race);
	if (arr_includes(cosOwned(cat, race), item.id)) return global.FRAG_NEED[$ item.rarity] ?? 1;
	return sget(PF.frags, cosFragKey(cat, item.id, race), 0);
}

// ---------- cofres ganados ----------
function grantEarnedChest(source, category, ri) {
	ri = chestTier(ri);
	var arr = PF.chests[$ category];
	if (!is_array(arr)) { arr = [0, 0, 0, 0]; PF.chests[$ category] = arr; }
	arr[@ ri] = min(9999, arr[ri] + 1);
	saveProfile();
	var srcMap = { play: "partida", quest: "misión", event: "evento" };
	var src = srcMap[$ source] ?? source;
	var msg = "Cofre " + string_lower(global.CHEST_LBL[ri]) + " de " + string_lower(chest_cat(category).label) + " (" + src + "). Ábrelo en la tienda.";
	pushToast(msg);
	return msg;
}
function chests_owned() {
	var L = [];
	for (var i = 0; i < array_length(global.CHEST_CATS); i++) {
		var cid = global.CHEST_CATS[i].id, a = PF.chests[$ cid];
		if (!is_array(a)) continue;
		for (var ri = 0; ri < 4; ri++) if (a[ri] > 0) array_push(L, { category: cid, ri: ri, n: a[ri] });
	}
	return L;
}
function chest_consume(category, ri) {
	var a = PF.chests[$ category];
	if (!is_array(a) || a[ri] < 1) return false;
	a[@ ri] -= 1; return true;
}

// ---------- contenido posible de los cofres (chestPool) ----------
function shop_tier_rarity(cost, a, b) { return cost <= a ? "Común" : (cost <= b ? "Raro" : "Épico"); }
function chestPool() {
	var P = [], races = lab_race_all();
	for (var r = 0; r < array_length(races); r++) for (var g = 0; g < array_length(global.COSM); g++) {
		var G = global.COSM[g], list = lab_cat_list(G.cat);
		for (var i = 0; i < array_length(list); i++) { var it = list[i]; if (it.cost <= 0) continue;
			array_push(P, { category: "cosmetic", kind: "cosmetic", cat: G.cat, glabel: G.label + " · " + global.RACES[$ races[r]].name, race: races[r], item: it, rarity: it.rarity, unique: true, noDup: false, id: races[r] + "|" + G.cat + ":" + it.id }); }
	}
	var C = global.HABITAT_CROPS_CATALOG;
	for (var c = 0; c < array_length(C); c++) array_push(P, { category: "habitat", kind: "crop", item: C[c], rarity: C[c].cost <= 50 ? "Común" : (C[c].cost <= 90 ? "Raro" : "Épico"), unique: false, id: "crop:" + C[c].id });
	var D = global.HABITAT_DECORS;
	for (var d = 0; d < array_length(D); d++) array_push(P, { category: "habitat", kind: "decor", item: D[d], rarity: D[d].cost <= 40 ? "Común" : (D[d].cost <= 75 ? "Raro" : "Épico"), unique: false, id: "decor:" + D[d].id });
	var T = global.HABITAT_THEMES;
	for (var t = 0; t < array_length(T); t++) if (T[t].cost > 0) array_push(P, { category: "habitat", kind: "theme", item: T[t], rarity: T[t].cost <= 160 ? "Raro" : "Épico", unique: true, noDup: true, id: "theme:" + T[t].id });
	var S = global.SHOP_CONSUMABLES_CATALOG;
	for (var s = 0; s < array_length(S); s++) { var it2 = S[s];
		if (it2.kind == "enclosure") array_push(P, { category: "habitat", kind: "enclosure", item: it2, rarity: it2.rarity, unique: false, id: "cons:" + it2.id });
		else if (it2.kind == "egg") array_push(P, { category: "creatures", kind: "egg", item: it2, rarity: "Común", unique: false, id: "cons:" + it2.id });
		else if (it2.kind == "infector") array_push(P, { category: "creatures", kind: "infector", item: it2, rarity: "Épico", weight: 3, unique: false, id: "cons:" + it2.id });
	}
	array_push(P, { category: "habitat", kind: "treeseed", item: { name: "Semilla de Árbol" }, rarity: "Mítico", chest: 3, bonus: 0.35, unique: false, id: "treeseed" });
	array_push(P, { category: "creatures", kind: "techparts", item: { name: "Componentes tecnológicos" }, rarity: "Común", tiers: [0, 1, 2, 3], weight: 1, unique: false, id: "techparts" });
	array_push(P, { category: "resources", kind: "dna", item: { name: "ADN" }, rarity: "Común", tiers: [0, 1, 2, 3], unique: false, id: "dna" });
	var dom = PF.habitat[$ "unlockedDomesticSpecies"] ?? [];
	for (var k = 0; k < array_length(dom); k++) { var df = getFaunaDef(dom[k]); if (df != undefined && sget(df, "wild", false)) array_push(P, { category: "creatures", kind: "domegg", item: df, rarity: string_pos("inv_", df.id) != 1 ? "Raro" : (df.baseHp >= 600 ? "Mítico" : "Épico"), unique: false, id: "dom:" + dom[k] }); }
	// cartas de personaje: el elegido en el laboratorio pesa más; los que están al máximo, poco
	var RN = lab_race_all();
	for (var n = 0; n < array_length(RN); n++) { var rk = RN[n], RR = global.RACES[$ rk];
		array_push(P, { category: "creatures", kind: "racecard", item: { name: RR.name }, race: rk, weight: raceLevel(rk) >= global.RACE_LV_MAX ? 0.25 : (rk == ST.custom.race ? 2 : 1), rarity: RR.unlockCost > 0 ? "Mítico" : "Épico", unique: false, id: "card:" + rk }); }
	return P;
}
function chest_entry_owned(e) {
	if (!sget(e, "unique", false)) return false;
	if (e.kind == "cosmetic") return arr_includes(cosOwned(e.cat, e.race), e.item.id);
	if (e.kind == "theme") return arr_includes(PF.habitat.unlockedThemes, e.item.id);
	return false;
}
function chest_tiers_of(e) { return is_array(e[$ "tiers"]) ? e.tiers : [rIdx(e.rarity)]; }
function wPick(ws) { var t = 0; for (var i = 0; i < array_length(ws); i++) t += ws[i]; var r = random(t); for (var j = 0; j < array_length(ws); j++) { r -= ws[j]; if (r < 0) return j; } return array_length(ws) - 1; }
function rint(a, b) { return a + irandom(b - a); }
function qtyFor(e, ri) {
	switch (e.kind) {
		case "racecard": return ri == 3 ? rint(3, 5) : rint(6, 10);
		case "cosmetic": var cq = [rint(1, 3), rint(1, 2), rint(1, 2), 1]; return cq[rIdx(e.rarity)];
		case "crop": var crq = [rint(3, 5), rint(2, 3), rint(1, 2)]; return crq[min(2, rIdx(e.rarity))];
		case "decor": return rIdx(e.rarity) == 0 ? rint(1, 2) : 1;
		case "enclosure": return rint(1, 2);
		case "infector": var iq = [1, 1, 2, 2]; return iq[ri];
		case "techparts": var tq = [rint(2, 4), rint(5, 8), rint(12, 18), rint(30, 45)]; return tq[ri];
		case "dna": var dq = [rint(10, 20), rint(30, 60), rint(90, 150), rint(220, 380)]; return dq[ri];
	}
	return 1;
}
/// Elige un objeto de la categoría para la rareza ri respetando las reglas de duplicados.
function pickEntry(category, ri, pool) {
	var cands = [], anyUnowned = false;
	for (var i = 0; i < array_length(pool); i++) if (pool[i].category == category && sget(pool[i], "bonus", 0) == 0) { array_push(cands, pool[i]); if (pool[i].unique && !chest_entry_owned(pool[i])) anyUnowned = true; }
	var allowed = [];
	for (var a = 0; a < array_length(cands); a++) { var e = cands[a], own = chest_entry_owned(e); if (!(own && (sget(e, "noDup", false) || anyUnowned))) array_push(allowed, e); }
	if (array_length(allowed) == 0) for (var b = 0; b < array_length(cands); b++) { var e2 = cands[b]; if (!(chest_entry_owned(e2) && sget(e2, "noDup", false))) array_push(allowed, e2); }
	if (array_length(allowed) == 0) return undefined;
	var order = [ri];
	for (var d = 1; d < 4; d++) { if (ri - d >= 0) array_push(order, ri - d); if (ri + d <= 3) array_push(order, ri + d); }
	for (var o = 0; o < array_length(order); o++) {
		var rr = order[o], l = [], ws = [];
		for (var k = 0; k < array_length(allowed); k++) if (array_contains(chest_tiers_of(allowed[k]), rr)) { array_push(l, allowed[k]); array_push(ws, sget(allowed[k], "weight", 1)); }
		if (array_length(l) > 0) return { entry: l[wPick(ws)], ri: rr };
	}
	return undefined;
}
function rollChest(category, ri) {
	var pool = chestPool(), t = global.CH_TIERS[ri], n = global.CH_DROPS[$ category][ri], rs = [];
	for (var i = 0; i < n; i++) array_push(rs, wPick(t.w));
	var mx = 0; for (var j = 0; j < n; j++) mx = max(mx, rs[j]);
	if (t.mn >= 0 && mx < t.mn) rs[irandom(n - 1)] = t.mn;
	array_sort(rs, true);
	var out = [];
	for (var k = 0; k < n; k++) {
		var p = pickEntry(category, rs[k], pool);
		if (p != undefined) array_push(out, applyDrop(p.entry, qtyFor(p.entry, p.ri), p.ri));
	}
	// premios extra con probabilidad propia (no quitan sitio a los demás objetos)
	for (var b = 0; b < array_length(pool); b++) { var pb = pool[b]; if (sget(pb, "bonus", 0) > 0 && pb.category == category && pb.chest == ri && random(1) < pb.bonus) array_push(out, applyDrop(pb, 1, 3)); }
	return out;
}
/// Rareza que sale de verdad al pedir r (si la categoría no tiene objetos de esa rareza se usa la más cercana)
function chest_real_rarity(category, r, pool) { var x1 = pickEntry(category, r, pool); return x1 != undefined ? x1.ri : r; }
/// Probabilidad real de cada rareza por objeto, contando la garantía mínima del cofre
function chest_odds(category, ri) {
	var t = global.CH_TIERS[ri], n = global.CH_DROPS[$ category][ri], tot = 0, p = [0, 0, 0, 0], out = [0, 0, 0, 0], q = 0, i, pool = chestPool();
	for (i = 0; i < 4; i++) tot += t.w[i];
	for (i = 0; i < 4; i++) { p[i] = t.w[i] / tot; if (i < t.mn) q += p[i]; }
	if (t.mn >= 0 && q > 0) { var none = power(q, n); for (i = 0; i < 4; i++) p[i] = i < t.mn ? p[i] - none * (p[i] / q) / n : (i == t.mn ? p[i] + none / n : p[i]); }
	for (i = 0; i < 4; i++) { var rr = chest_real_rarity(category, i, pool); out[rr] += p[i]; }
	return out;
}
function shardsOf(units, rarity) {
	if (units <= 0) return 0;
	var amt = units * global.CH_DUP.cosmetic[rIdx(rarity)];
	PF.cosmeticShards = sget(PF, "cosmeticShards", 0) + amt;
	return amt;
}
/// Aplica una recompensa al perfil y devuelve la carta que se muestra (applyDrop del original).
function applyDrop(e, qty, dropRi) {
	var res = { e: e, qty: qty, ri: dropRi, name: "", sub: "", dup: 0, dupText: "", bar: undefined, isNew: false };
	var inv = PF.inventory;
	switch (e.kind) {
		case "cosmetic":
			var list = cosOwned(e.cat, e.race), it = e.item, need = global.FRAG_NEED[$ it.rarity];
			res.name = it.name; res.sub = e.glabel;
			if (arr_includes(list, it.id)) { res.dup = shardsOf(qty, it.rarity); res.bar = { from: need, to: need, need: need }; }
			else {
				var before = sget(PF.frags, e.id, 0), after = before + qty;
				if (after >= need) { array_push(list, it.id); variable_struct_remove(PF.frags, e.id); res.isNew = true; res.dup = shardsOf(after - need, it.rarity); after = need; }
				else PF.frags[$ e.id] = after;
				res.bar = { from: before, to: after, need: need };
			}
			if (res.dup > 0) res.dupText = "REPETIDO +" + string(res.dup) + " FRAG. COSMÉTICOS";
			break;
		case "racecard":
			var cid = e.race, lv = raceLevel(cid), have = raceCardsOf(cid);
			res.name = e.item.name; res.sub = "CARTA DE PERSONAJE";
			if (!arr_includes(PF.unlockedRaces, cid)) {
				var goal = unlockNeed(), aft = have + qty;
				if (aft >= goal) { array_push(PF.unlockedRaces, cid); aft -= goal; res.isNew = true; }
				PF.raceCards[$ cid] = aft;
				res.bar = { from: have, to: res.isNew ? goal : aft, need: res.isNew ? goal : unlockNeed() };
			} else if (lv >= global.RACE_LV_MAX) { res.dup = qty * global.CARD_DNA; ecoGrant("dna", res.dup, "chest"); res.dupText = "NIVEL MÁX. +" + string(res.dup) + " ADN"; }
			else {
				var nd = sget(global.RACE_LV_CARDS, string(lv + 1), 0); if (nd == 0) nd = sget(global.RACE_LV_CARDS, string(lv + 2), 1);
				PF.raceCards[$ cid] = have + qty;
				res.bar = { from: min(have, nd), to: min(have + qty, nd), need: nd };
			}
			break;
		case "treeseed": inv.treeSeeds = sget(inv, "treeSeeds", 0) + qty; res.name = e.item.name; res.sub = "HÁBITAT"; break;
		case "crop": inv.crops[$ e.item.id] = sget(inv.crops, e.item.id, 0) + qty; res.name = "Semilla " + e.item.name; res.sub = "HÁBITAT"; break;
		case "decor": inv.decors[$ e.item.id] = sget(inv.decors, e.item.id, 0) + qty; res.name = e.item.name; res.sub = "DECORACIÓN"; break;
		case "theme":
			res.name = "Sustrato " + e.item.name; res.sub = "HÁBITAT";
			if (arr_includes(PF.habitat.unlockedThemes, e.item.id)) { res.dup = round(e.item.cost * 0.5); PF.dna += res.dup; res.dupText = "REPETIDO +" + string(res.dup) + " ADN"; }
			else { array_push(PF.habitat.unlockedThemes, e.item.id); res.isNew = true; }
			break;
		case "infector": inv.infectors += qty; res.name = e.item.name; res.sub = "TECNOLOGÍA"; break;
		case "enclosure": inv.enclosures += qty; res.name = e.item.name; res.sub = "INSTALACIÓN"; break;
		case "techparts": PF.techComponents = sget(PF, "techComponents", 0) + qty; res.name = "Componentes tecnológicos"; res.sub = "TECNOLOGÍA"; break;
		case "dna": PF.dna += qty; res.name = "ADN"; res.sub = "RECURSO"; break;
		case "egg":
			var df = getFaunaDef(e.item.species) ?? {};
			for (var q = 0; q < qty; q++) array_push(inv.eggs, { id: "egg_" + string(epoch_ms()) + "_" + string(irandom(99999)), species: e.item.species, name: e.item.name, isWild: false, color: df[$ "color"] ?? e.item.color, accent: df[$ "accent"] ?? e.item.color });
			res.name = e.item.name; res.sub = "HUEVO";
			break;
		case "domegg":
			array_push(inv.eggs, { id: "egg_dom_" + string(epoch_ms()) + "_" + string(irandom(999999)), species: e.item.id, name: "Huevo doméstico: " + e.item.name, isWild: false, domesticVariant: true, color: e.item.color, accent: e.item.accent });
			res.name = "Huevo " + e.item.name; res.sub = "DOMÉSTICO";
			break;
	}
	return res;
}

// ---------- ofertas diarias (mismo generador con semilla que el original) ----------
function u32(v) { return int64(v) & int64(0xFFFFFFFF); }
function imul32(a, b) { a = u32(a); b = u32(b); var al = a & int64(0xFFFF), ah = a >> 16; return u32((((ah * b) & int64(0xFFFF)) << 16) + al * b); }
function seeded_make(str) {
	var h = int64(2166136261);
	for (var i = 1; i <= string_length(str); i++) { h = u32(h ^ int64(ord(string_char_at(str, i)))); h = imul32(h, 16777619); }
	return { h: h };
}
function seeded_next(S) {
	S.h = u32(S.h + int64(0x6D2B79F5));
	var h = S.h;
	var t = imul32(h ^ (h >> 15), h | 1);
	t = u32(t ^ u32(t + imul32(t ^ (t >> 7), t | 61)));
	return real(u32(t ^ (t >> 14))) / 4294967296;
}
function dealQty(e) {
	if (e.kind == "cosmetic") { var a = [3, 2, 2, 1]; return a[rIdx(e.rarity)]; }
	if (e.kind == "crop") return 4;
	if (e.kind == "enclosure") return 2;
	return 1;
}
function dealsOfDay() {
	var key = shop_today_key();
	if (variable_global_exists("deals_cache") && global.deals_cache.key == key) return global.deals_cache.list;
	var S = seeded_make("biomasa" + key), pool0 = chestPool(), pool = [], used = [], out = [];
	for (var i = 0; i < array_length(pool0); i++) { var k = pool0[i].kind; if (k != "domegg" && k != "techparts" && k != "dna" && k != "racecard" && k != "treeseed") array_push(pool, pool0[i]); }
	var OPTS = [["Común", "Raro"], ["Raro"], ["Épico", "Mítico"]];
	var UNIT = { "Común": ["dna", 20], "Raro": ["dna", 55], "Épico": ["gems", 12], "Mítico": ["gems", 30] };
	for (var o = 0; o < 3; o++) {
		var opts = OPTS[o], rar = opts[floor(seeded_next(S) * array_length(opts))], list = [];
		for (var j = 0; j < array_length(pool); j++) if (pool[j].rarity == rar && !array_contains(used, pool[j].id)) array_push(list, pool[j]);
		if (array_length(list) == 0) continue;
		var e = list[floor(seeded_next(S) * array_length(list))]; array_push(used, e.id);
		var qty = dealQty(e), u = UNIT[$ rar];
		array_push(out, { e: e, qty: qty, costType: u[0], cost: max(1, round(u[1] * qty * (e.kind == "cosmetic" ? 1 : 1.5))) });
	}
	global.deals_cache = { key: key, list: out };
	return out;
}
function shopState() {
	var s = PF.shop;
	if (!is_struct(s)) { s = {}; PF.shop = s; }
	if (sget(s, "dealsDay", "") != shop_today_key()) { s.dealsDay = shop_today_key(); s.dealsBought = []; }
	if (!is_array(s[$ "dealsBought"])) s.dealsBought = [];
	if (s[$ "freeAt"] == undefined) s.freeAt = 0;
	return s;
}
function shop_badge_count() {
	var n = (epoch_ms() >= shopState().freeAt) ? 1 : 0;
	var L = chests_owned(); for (var i = 0; i < array_length(L); i++) n += L[i].n;
	return n;
}

// ---------- compras ----------
function shop_pay(ptype, cost) {
	if (ptype == "dna") {
		if (PF.dna < cost) { sfx_play("lose"); pushToast("Te faltan " + string(cost - PF.dna) + " ADN. Cambia núcleos por ADN más abajo."); return false; }
		PF.dna -= cost; return true;
	}
	if (PF.gems < cost) { sfx_play("lose"); pushToast("Te faltan " + string(cost - PF.gems) + " núcleos."); return false; }
	PF.gems -= cost; return true;
}
function openChest(category, ri, mode) {
	if (global.reveal != undefined) return;
	var s = shopState();
	if (mode == "free") { if (epoch_ms() < s.freeAt) return; s.freeAt = epoch_ms() + global.SHOP_CONFIG.freeChestHours * 3600000; }
	else if (mode == "stock") { if (!chest_consume(category, ri)) return; }
	else { var t = global.CH_TIERS[ri]; if (!shop_pay(t.ptype, t.cost)) return; }
	var drops = rollChest(category, ri);
	addLabXp(mode == "free" ? 5 : 12);
	saveProfile();
	reveal_start({ ri: ri, cat: category, name: "COFRE " + string_upper(global.CHEST_LBL[ri]) + " · " + chest_cat(category).label }, drops, "");
}
function buyDeal(i) {
	if (global.reveal != undefined) return;
	var s = shopState(), D = dealsOfDay();
	if (i >= array_length(D) || array_contains(s.dealsBought, i)) return;
	var d = D[i];
	if (!shop_pay(d.costType, d.cost)) return;
	array_push(s.dealsBought, i);
	var res = applyDrop(d.e, d.qty, rIdx(d.e.rarity));
	saveProfile();
	reveal_start(undefined, [res], "¡OFERTA DEL DÍA!");
}
function buyAdn(i) {
	var p = global.ADN_PACKS[i];
	if (!shop_pay("gems", p.gems)) return;
	PF.dna += p.dna; saveProfile(); sfx_play("win"); pushToast("+" + string(p.dna) + " ADN");
}
function buyGems(i) {
	var p = global.GEM_PACKS[i];
	PF.gems += p.gems; saveProfile(); sfx_play("win"); pushToast("MODO PRUEBA: pago simulado · +" + string(p.gems) + " núcleos");
}
function buyDnaPack(i) {
	var p = global.ADN_CASH_PACKS[i];
	ecoGrant("dna", p.dna, "test"); saveProfile(); sfx_play("win"); pushToast("MODO PRUEBA: pago simulado · +" + string(p.dna) + " ADN");
}
/// Confirmación previa que deja claro que es una simulación: nunca se cobra dinero real
function confirmTest(kind, i) {
	if (!global.SHOP_CONFIG.testMode) { pushToast("Compras no disponibles todavía."); return; }
	var p = kind == "gems" ? global.GEM_PACKS[i] : global.ADN_CASH_PACKS[i];
	lab_modal("simbuy", { title: "COMPRA SIMULADA", rc: "#8cd9f8", w: 420, kind: kind, i: i, what: kind == "gems" ? string(p.gems) + " núcleos" : string(p.dna) + " ADN", price: p.price });
}
function shop_donate(i) {
	var d = global.DONATIONS[i];
	if (!global.SHOP_CONFIG.testMode) return;
	PF.gems += d[1]; saveProfile(); sfx_play("win");
	pushToast("♥ ¡Gracias por donar $" + string(d[0]) + "! +" + string(d[1]) + " núcleos (prueba)");
	lab_modal_close();
}
function redeem_items() {
	var items = [], races = lab_race_all();
	for (var r = 0; r < array_length(races); r++) for (var g = 0; g < array_length(global.COSM); g++) {
		var G = global.COSM[g], list = lab_cat_list(G.cat), own = cosOwned(G.cat, races[r]);
		for (var i = 0; i < array_length(list); i++) if (list[i].cost > 0 && !arr_includes(own, list[i].id))
			array_push(items, { race: races[r], cat: G.cat, glabel: G.label + " · " + global.RACES[$ races[r]].name, it: list[i], ri: rIdx(list[i].rarity) });
	}
	array_sort(items, function(a, b) { return a.ri - b.ri; });
	return items;
}
function shop_redeem(i) {
	var items = redeem_items();
	if (i < 0 || i >= array_length(items)) return;
	var rx = items[i], c = global.SHARD_COST[rx.ri];
	if (sget(PF, "cosmeticShards", 0) < c) return;
	PF.cosmeticShards -= c;
	array_push(cosOwned(rx.cat, rx.race), rx.it.id);
	variable_struct_remove(PF.frags, cosFragKey(rx.cat, rx.it.id, rx.race));
	saveProfile(); sfx_play("win"); pushToast("¡" + rx.it.name + " desbloqueado!");
	lab_modal_close();
}
function craftInfector() {
	var need = global.PARTS_PER_INY;
	if (sget(PF, "techComponents", 0) < need) { sfx_play("lose"); pushToast("Necesitas " + string(need) + " componentes tecnológicos."); return; }
	PF.techComponents -= need; PF.inventory.infectors += 1; saveProfile(); sfx_play("win");
	pushToast("Fabricaste 1 Inyector Mutágeno (INY).");
}

// =====================================================================================
// Dibujo de la tienda
// =====================================================================================
/// Cofre de la tienda (sprite por categoría, 9 fotogramas: 0 cerrado). s = escala base del original.
function chest_draw(cx, cy, s, cat, ri, frame, alpha = 1, pxw = 0) {   // pxw: ancho objetivo en la tienda (píxeles enteros, sin sombra)
	var spr = lab_ui_sprite("spr_chest_" + cat + "_" + string(ri));
	if (spr < 0) return;
	var meta = global.CHEST_META[$ cat + ":" + string(ri)];
	var w = meta.w, h = meta.h, ch = meta.ch;
	var e = max(1, min(floor(17 * s / w), floor(16 * s / ch)));
	if (pxw > 0) e = max(1, min(round(pxw / w), floor(96 / w)));
	var dw = w * e, dh = h * e, ox = round(cx - dw / 2), oy = pxw > 0 ? round(cy + 43 - dh) : round(cy + ch * e / 2 - dh);
	if (pxw <= 0) { cv_alpha(0.38 * alpha); cv_fill_style("#000000"); cv_begin(); cv_ellipse(round(cx), oy + dh - e * 0.5, dw * 0.55, max(2, e * 1.6), 0, 0, TAU); cv_fill(); }
	cv_alpha(alpha);
	cv_draw_sprite(spr, clamp(frame, 0, meta.n - 1), ox, oy, dw, dh);
	cv_alpha(1);
}
function price_draw(cx, cy, ptype, cost, px = 13) {
	var s = string(cost); cv_font("lilita", px); var tw = cv_measure_text(s);
	var iw = px + 8, x0 = round(cx - (iw + 4 + tw) / 2);
	lab_spr(ptype == "dna" ? "spr_cur_dna" : "spr_cur_gem", x0, cy - iw / 2, iw, 0);
	cr_text(s, x0 + iw + 4, cy, "#ffffff", px, "left", "middle");
}
/// Icono de una recompensa (iconFor del original).
function reward_icon(e, cx, cy, S) {
	switch (e.kind) {
		case "cosmetic":
			var lk = look_copy(lookOf(e.race));
			switch (e.cat) { case "eyes": lk.eyeStyle = e.item.id; break; case "mouths": lk.mouthStyle = e.item.id; break; case "hats": lk.hatStyle = e.item.id; break;
				case "patterns": lk.pattern = e.item.id; break; case "morphs": lk.morph[$ e.item.id] = true; break; case "trails": lk.trail = e.item.id; break; }
			lk.race = e.race;
			lab_mini_cell(cx, cy, S, lk, e.cat == "trails");
			break;
		case "racecard": lab_mini_cell(cx, cy, S, lookOf(e.race)); break;
		case "treeseed": hab_item_art("seed", cx, cy, S * 0.75); break;
		case "crop": cv_draw_sprite(pixIconSprite(e.item.id, e.item.color, e.item.accent), 0, cx - S / 2, cy - S / 2, S, S); break;
		case "decor": decor_icon_draw(e.item, cx, cy, S); break;
		case "theme": theme_icon_draw(e.item, cx - S / 2, cy - S / 2, S); break;
		case "infector": cv_draw_sprite(pixIconSprite("infector", e.item.color, mixHex(e.item.color, "#ffffff", 0.55)), 0, cx - S / 2, cy - S / 2, S, S); break;
		case "enclosure": cv_draw_sprite(pixIconSprite("enclosure", e.item.color, mixHex(e.item.color, "#ffffff", 0.55)), 0, cx - S / 2, cy - S / 2, S, S); break;
		case "egg": pet_portrait(e.item.species, cx, cy, S, false); break;
		case "domegg": pet_portrait(e.item.id, cx, cy, S, true); break;
		case "techparts": hab_item_art("chip", cx, cy, S * 0.75); break;
		case "dna": lab_spr("spr_cur_dna", cx - S * 0.33, cy - S * 0.33, S * 0.66, lab_cur_frame()); break;
	}
}
function theme_icon_draw(th, X, Y, S) {
	var u = S / 16;
	for (var yy = 0; yy < 16; yy++) for (var xx = 0; xx < 16; xx++) {
		var d = point_distance(xx + 0.5, yy + 0.5, 8, 8), col = undefined;
		if (d <= 6.2) col = (xx mod 4 == 0 || yy mod 4 == 0) ? th.grid : th.bg;
		else if (d <= 7.3) col = th.rim;
		else if (d <= 8.2) col = "#080e10";
		if (col != undefined) fill_r(X + xx * u, Y + yy * u, ceil(u), ceil(u), col);
	}
}
/// Retrato de mascota (petPortrait del original).
function pet_portrait(species, cx, cy, S, domestic) {
	var d = getFaunaDef(species);
	if (d == undefined) return;
	cv_save(); cv_translate(cx, cy);
	var sc = S / (max(10, d.size) * 3.9); cv_scale(sc, sc);
	drawHabitatFauna({ type: d.id, x: 0, y: 0, angle: 0, size: domestic ? min(16, round(d.size * 0.72)) : d.size, color: d.color, accent: d.accent, domesticVariant: domestic, anim: undefined, level: 0, maxLevel: 0 }, current_time / 1000);
	cv_restore();
}
function shop_section(X, yy, W, title, col, right) {
	array_push(global.shop_secs, [title, yy]);
	cr_rrect(X, yy, W, 28, 8, CR_OL);
	cr_rrect(X + 3, yy + 3, W - 6, 22, 6, mixHex(col, "#ffffff", 0.18), shadeHex(col, 0.55));
	cv_alpha(0.22); cr_rrect(X + 3, yy + 3, W - 6, 10, 6, "#ffffff"); cv_alpha(1);
	cr_text(title, X + 12, yy + 14, "#ffffff", 13, "left", "middle");
	if (right != "") cr_plain(right, X + W - 12, yy + 14, "#ffffff", 7, "right", "middle", "crs");
}
function shop_card_base(X, Y, W, H, rc, rib) {
	cr_rrect(X, Y + 3, W, H, 8, "rgba(10,4,22,0.55)");
	cr_rrect(X, Y, W, H, 8, CR_OL);
	cr_rrect(X + 3, Y + 3, W - 6, H - 6, 6, "#432580", "#2b1559");
	cr_rstroke(X + 3, Y + 3, W - 6, H - 6, 6, "rgba(180,108,255,0.35)", 2);
	if (rib != "") {
		cr_rrect(X + 3, Y + 3, W - 6, 20, 6, rc);
		fill_r(X + 3, Y + 15, W - 6, 8, rc);
		fill_r(X + 3, Y + 23, W - 6, 2, CR_OL);
		cr_text(rib, X + W / 2, Y + 13, "#ffffff", 11, "center", "middle");
	}
}
function chest_card(X, Y, W, H, category, ri, mode, n) {
	var cat = chest_cat(category), t = global.CH_TIERS[ri];
	shop_card_base(X, Y, W, H, RCOL(ri), mode == "free" ? "COFRE GRATIS" : string_upper(global.CHEST_LBL[ri]));
	var PXW = [48, 64, 64, 82];
	chest_draw(X + W / 2, Y + 74, 6, category, ri, 0, 1, PXW[ri]);   // más raro = más grande
	cr_rrect(X + 9, Y + 30, 18, 18, 3, CR_OL); cr_rrect(X + 10, Y + 31, 16, 16, 2, "#4a2a8a");
	ui_btn(X + 8, Y + 29, 20, 20, mode == "free" ? "shop:freeinfo" : "shop:info:" + category + ":" + string(ri));
	cr_plain("?", X + 18, Y + 39, "#ffffff", 9, "center", "middle", "crs");
	if (mode == "free") hab_item_art("gift", X + 41, Y + 39, 20); else chest_cat_icon(cat.id, X + 41, Y + 39, 20);
	if (mode == "stock") { cr_rrect(X + W - 34, Y + 30, 26, 18, 3, CR_OL); cr_plain("x" + string(n), X + W - 21, Y + 39, "#ffffff", 9, "center", "middle", "crs"); }
	var nd = global.CH_DROPS[$ category][ri];
	cr_plain(mode == "free" ? "COFRE SORPRESA" : "COFRE DE " + cat.label, X + W / 2, Y + 128, "#ffffff", 11, "center", "middle", "lilita", W - 12);
	var note = mode == "free" ? "Un Cofre Normal cada " + string(global.SHOP_CONFIG.freeChestHours) + " h · categoría sorpresa" : string(nd) + " objeto" + (nd > 1 ? "s" : "");
	cr_para(note, X + 10, Y + 142, "#a586d3", 7, W - 20, "crs", 11, "center");
	var by = Y + H - 40;
	if (mode == "free") {
		var left = shopState().freeAt - epoch_ms();
		if (left > 0) { cr_btn(X + 8, by, W - 16, 30, "", "dark", "shop:none", 11, false); cr_text(shop_fmt(left), X + W / 2, by + 15, "#ffffff", 12, "center", "middle"); }
		else cr_btn(X + 8, by, W - 16, 30, "¡RECLAMAR!", "gold", "shop:free", 11);
	} else if (mode == "stock") cr_btn(X + 8, by, W - 16, 30, "ABRIR", "mint", "shop:stock:" + category + ":" + string(ri), 12);
	else { cr_btn(X + 8, by, W - 16, 30, "", "gold", "shop:buy:" + category + ":" + string(ri), 11); price_draw(X + W / 2, by + 15, t.ptype, t.cost); }
}
function deal_card(X, Y, W, H, d, i) {
	var s = shopState(), sold = array_contains(s.dealsBought, i), ri = rIdx(d.e.rarity);
	shop_card_base(X, Y, W, H, RCOL(ri), string_upper(global.RAR_LBL[ri]));
	reward_icon(d.e, X + W / 2, Y + 72, 66);
	cr_rrect(X + W - 34, Y + 30, 26, 18, 3, CR_OL); cr_plain("x" + string(d.qty), X + W - 21, Y + 39, "#ffffff", 9, "center", "middle", "crs");
	var nm = "", sub = "", e = d.e;
	switch (e.kind) {
		case "cosmetic": nm = e.item.name; var have = fragCount(e.cat, e.item, e.race), need = global.FRAG_NEED[$ e.item.rarity];
			sub = e.glabel + (have >= need ? " · YA LA TIENES" : " · " + string(have) + "/" + string(need)); break;
		case "crop": nm = "Semilla " + e.item.name; sub = "HÁBITAT"; break;
		case "decor": nm = e.item.name; sub = "DECORACIÓN"; break;
		case "theme": nm = "Sustrato " + e.item.name; sub = "HÁBITAT"; break;
		case "egg": nm = e.item.name; sub = "HUEVO"; break;
		default: nm = e.item.name; sub = "ÍTEM"; break;
	}
	cr_plain(nm, X + W / 2, Y + 128, "#ffffff", 11, "center", "middle", "lilita", W - 12);
	cr_para(string_upper(sub), X + 10, Y + 142, "#a586d3", 7, W - 20, "crs", 11, "center");
	var by = Y + H - 40;
	cr_btn(X + 8, by, W - 16, 30, "", "gold", "shop:deal:" + string(i), 11, !sold);
	price_draw(X + W / 2, by + 15, d.costType, d.cost);
	if (sold) { cv_alpha(0.6); cr_rrect(X + 3, Y + 3, W - 6, H - 6, 6, "#0a0416"); cv_alpha(1); cr_text("COMPRADO", X + W / 2, Y + H / 2, "#ffd45e", 14, "center", "middle"); }
}
/// Icono de categoría en pixel art (hoja, huevo, paleta, engranaje)
function chest_cat_icon(cid, cx, cy, S) { hab_item_art(cid == "habitat" ? "leaf" : (cid == "creatures" ? "egg" : (cid == "cosmetic" ? "palette" : "gear")), cx, cy, S); }
function pack_card(X, Y, W, H, rc, spr, big, sub, label, style, tag, act) {
	shop_card_base(X, Y, W, H, rc, "");
	if (tag != "") { cr_rrect(X + W / 2 - 46, Y - 6, 92, 18, 6, CR_OL); cr_rrect(X + W / 2 - 44, Y - 4, 88, 14, 5, "#ff7ab8"); cr_plain(tag, X + W / 2, Y + 3, "#ffffff", 7, "center", "middle", "crs"); }
	lab_spr(spr, X + W / 2 - 22, Y + 20, 44, lab_cur_frame());
	cr_text(big, X + W / 2, Y + 84, "#ffffff", 18, "center", "middle");
	cr_plain(sub, X + W / 2, Y + 104, "#a586d3", 8, "center", "middle", "crs");
	cr_btn(X + 8, Y + H - 40, W - 16, 30, label, style, act, 11);
}

function shop_draw(X, Y, W, H) {
	cr_text("★ TIENDA", X + 4, Y + 18, "#ffd45e", 16, "left", "middle");
	cr_btn(X + W - 104, Y + 3, 100, 30, "♥ DONAR", "pink", "shop:donate", 11);
	var sy = Y + 44, sh = H - 44, sc = ui_scroll_get("shop");
	ui_clip_begin(X - 2, sy, W + 4, sh);
	var yy = sy - sc, cw = W - 14, gap = 12, cardW = floor((cw - 3 * gap) / 4), cardH = 232;
	var s0 = shopState();
	global.shop_secs = [];   // secciones dibujadas y su altura, para el recorrido
	// 1. Ofertas diarias
	shop_section(X, yy, cw, "OFERTAS DIARIAS", "#f3c349", "RENUEVA EN " + shop_fmt(shop_ms_to_midnight())); yy += 38;
	chest_card(X, yy, cardW, cardH, "habitat", 0, "free", 0);
	var D = dealsOfDay();
	for (var i = 0; i < array_length(D); i++) deal_card(X + (i + 1) * (cardW + gap), yy, cardW, cardH, D[i], i);
	yy += cardH + 18;
	// 2. Mis cofres
	moveRetiredChests();
	var mine = chests_owned(), c3 = floor((cw - 2 * gap) / 3);
	if (array_length(mine) > 0) {
		shop_section(X, yy, cw, "MIS COFRES", "#7dffc4", "GANADOS JUGANDO Y EN MISIONES"); yy += 38;
		for (var m = 0; m < array_length(mine); m++) {
			var col = m mod 3, row = m div 3;
			chest_card(X + col * (c3 + gap), yy + row * (cardH + gap), c3, cardH, mine[m].category, mine[m].ri, "stock", mine[m].n);
		}
		yy += ceil(array_length(mine) / 3) * (cardH + gap) + 6;
	}
	// 3. Cofres por categoría
	shop_section(X, yy, cw, "COFRES", "#b092f7", "ELIGE QUÉ RECOMPENSA QUIERES · TOCA ? PARA VER EL DETALLE"); yy += 38;
	var cx = X, SC = shopCats();
	for (var k = 0; k < array_length(SC); k++) {
		var K = SC[k], on = K.id == global.shopCat;
		cv_font("crs", 7); var bw = cv_measure_text(K.label) + 34;
		var hv = ui_btn(cx, yy, bw, 28, "shop:cat:" + K.id);
		cr_rrect(cx, yy, bw, 28, 7, CR_OL);
		cr_rrect(cx + 2, yy + 2, bw - 4, 24, 6, on ? mixHex(K.color, "#ffffff", 0.15) : (hv ? "#3a1f66" : "#2b1559"), on ? shadeHex(K.color, 0.6) : "#1c0d38");
		chest_cat_icon(K.id, cx + 15, yy + 14, 18);
		cr_plain(K.label, cx + 26, yy + 14, on ? "#ffffff" : "#efe6ff", 7, "left", "middle", "crs");
		cx += bw + 6;
	}
	yy += 38;
	for (var r = 0; r < 3; r++) chest_card(X + r * (c3 + gap), yy, c3, cardH, global.shopCat, global.SHOP_TIERS[r], "buy", 0);
	yy += cardH + 18;
	// 4. Taller
	shop_section(X, yy, cw, "TALLER", "#8cd9f8", "CANJEA TUS REPETIDOS"); yy += 38;
	var pH = 168;
	pack_card(X, yy, cardW, pH, "#b092f7", "spr_ico_palette", string(sget(PF, "cosmeticShards", 0)), "FRAG. COSMÉTICOS", "CANJEAR SKIN", "violet", "", "shop:redeem");
	pack_card(X + cardW + gap, yy, cardW, pH, "#8cd9f8", "spr_ico_cog", string(sget(PF, "techComponents", 0)), "COMP. TECNOLÓGICOS", "FABRICAR INY · " + string(global.PARTS_PER_INY), "gold", "", "shop:craft");
	yy += pH + 18;
	// 5. ADN
	shop_section(X, yy, cw, "ADN", "#4ddb8f", global.SHOP_CONFIG.testMode ? "CANJE O COMPRA · MODO PRUEBA" : "CANJE O COMPRA"); yy += 38;
	for (var a = 0; a < array_length(global.ADN_PACKS); a++) { var p = global.ADN_PACKS[a];
		pack_card(X + a * (cardW + gap), yy, cardW, pH, "#4ddb8f", "spr_cur_dna", "+" + string(p.dna), "ADN", "◆ " + string(p.gems), "violet", p.tag, "shop:adn:" + string(a)); }
	for (var ac = 0; ac < array_length(global.ADN_CASH_PACKS); ac++) { var cp = global.ADN_CASH_PACKS[ac];
		pack_card(X + (ac + array_length(global.ADN_PACKS)) * (cardW + gap), yy, cardW, pH, "#4ddb8f", "spr_cur_dna", "+" + string(cp.dna), "ADN", global.SHOP_CONFIG.testMode ? cp.price : "NO DISPONIBLE", "gold", cp.tag, "shop:dnacash:" + string(ac)); }
	yy += pH + 18;
	// 6. Núcleos
	shop_section(X, yy, cw, "NÚCLEOS", "#8cd9f8", global.SHOP_CONFIG.testMode ? "COMPRA DE NÚCLEOS · MODO PRUEBA" : "COMPRA DE NÚCLEOS"); yy += 38;
	for (var g = 0; g < array_length(global.GEM_PACKS); g++) { var gp = global.GEM_PACKS[g];
		pack_card(X + g * (cardW + gap), yy, cardW, pH, "#8cd9f8", "spr_cur_gem", string(gp.gems), "NÚCLEOS", global.SHOP_CONFIG.testMode ? gp.price : "NO DISPONIBLE", "gold", gp.tag, "shop:gems:" + string(g)); }
	yy += pH + 18;
	// 7. Donar
	shop_section(X, yy, cw, "APOYA EL JUEGO", "#ff8fa9", ""); yy += 38;
	cr_card(X, yy, cw, 70);
	cr_text("♥", X + 34, yy + 35, "#ff7ab8", 26, "center", "middle");
	cr_para("¿Te gusta CELLORA? Con tu donación seguimos creando criaturas, mapas y mejoras.", X + 62, yy + 22, "#efe6ff", 8, cw - 200, "crs", 13);
	cr_btn(X + cw - 124, yy + 18, 110, 32, "♥ DONAR", "pink", "shop:donate", 11);
	yy += 84;
	for (var q = 0, SS = global.shop_secs, sn = array_length(SS); q < sn; q++) ui_mark("sec_" + string(q), X + 4, SS[q][1] + 4, cw - 8, (q + 1 < sn ? SS[q + 1][1] - 18 : yy - 14) - SS[q][1] - 4, "shop");
	ui_clip_end();
	ui_scroll_update("shop", X, sy, W, sh, yy - (sy - sc));
	var unused = s0;
}

// ---------- ventanas de la tienda ----------
function shop_modal_body(Mo, X, Y, W, measure) {
	var D = Mo.data, yy = Y;
	switch (Mo.kind) {
		case "chestinfo":
			var cat = chest_cat(D.cat), ri = D.ri, t = global.CH_TIERS[ri], n = global.CH_DROPS[$ D.cat][ri];
			if (sget(D, "odds", undefined) == undefined) { D.odds = chest_odds(D.cat, ri); D.mnr = t.mn >= 0 ? chest_real_rarity(D.cat, t.mn, chestPool()) : -1; }
			var L = [
				["c", "Cofre " + string_upper(global.CHEST_LBL[ri]) + " · " + string(n) + " objeto" + (n > 1 ? "s" : "") + (t.mn >= 0 ? " · " + global.RAR_LBL[D.mnr] + " o mejor asegurado" : ""), RCOL(ri)],
				["p", cat.desc, "#efe6ff"], ["p", "Solo puede contener:", "#efe6ff"]
			];
			for (var c = 0; c < array_length(cat.contains); c++) array_push(L, ["p", "• " + cat.contains[c], "#c5b4ec"]);
			array_push(L, ["p", "Probabilidad de rareza de cada objeto:", "#efe6ff"]);
			for (var k = 0; k < 4; k++) if (D.odds[k] > 0) array_push(L, ["odd", k, D.odds[k]]);
			if (D.cat == "habitat" && ri == 3) array_push(L, ["p", "Extra: 35% de probabilidad de 1 Semilla de Árbol.", "#7dffc4"]);
			array_push(L, ["p", "Duplicados: " + cat.dupes, "#efe6ff"]);
			array_push(L, ["p", "Cómo conseguirlo: tienda (" + string(t.cost) + (t.ptype == "dna" ? " ADN" : " núcleos") + ") · ganando partidas · misiones · eventos (próximamente).", "#efe6ff"]);
			return modal_rows(L, X, Y, W, measure);
		case "freeinfo":
			var L2 = [["c", "Cofre NORMAL · gratis cada " + string(global.SHOP_CONFIG.freeChestHours) + " h", RCOL(0)], ["p", "La categoría se sortea al azar entre las disponibles, con la misma probabilidad:", "#efe6ff"]];
			var SC2 = shopCats(); for (var f = 0; f < array_length(SC2); f++) array_push(L2, ["p", "• " + SC2[f].label, "#c5b4ec"]);
			array_push(L2, ["p", "Dentro solo viene lo propio de la categoría que salga, igual que en un Cofre Normal de la tienda.", "#efe6ff"]);
			return modal_rows(L2, X, Y, W, measure);
		case "simbuy":
			if (!measure) {
				cr_para(D.what, X, yy, "#ffffff", 11, W, "crs", 15, "center"); cr_para("Precio previsto: " + D.price + " USD", X, yy + 20, "#efe6ff", 8, W, "crs", 13, "center");
				cr_para("MODO PRUEBA: no se cobra dinero real.", X, yy + 40, "#ff7ab8", 8, W, "crs", 13, "center");
				cr_btn(X, yy + 64, W, 36, "SIMULAR", "gold", "shop:simok", 12); cr_btn(X, yy + 108, W, 30, "CANCELAR", "dark", "mod:close", 10, true, "crs");
			}
			return 142;
		case "donate":
			var L3 = [["p", "Tu donación ayuda a seguir creando criaturas, mapas y mejoras. ¡Mil gracias por jugar!", "#efe6ff"], ["don"],
				["c", "MODO PRUEBA: no se cobra nada. Como agradecimiento simulado recibes núcleos de regalo.", "#ff7ab8"]];
			return modal_rows(L3, X, Y, W, measure);
		case "redeem":
			var items = redeem_items(), have = sget(PF, "cosmeticShards", 0);
			var hh = 300;
			if (!measure) {
				cr_para("Tienes " + string(have) + " fragmentos cosméticos. Elige un cosmético que aún no tengas:", X, yy, "#efe6ff", 8, W, "crs", 13);
				var ly = yy + 30, lh = hh - 30 - 44, sc = ui_scroll_get("redeem");
				ui_clip_begin(X, ly, W, lh);
				for (var r = 0; r < array_length(items); r++) {
					var it = items[r], by = ly + r * 40 - sc;
					if (by + 36 < ly || by > ly + lh) continue;
					var cst = global.SHARD_COST[it.ri], can = have >= cst;
					cr_btn(X, by, W - 12, 34, "", "dark", "shop:redeemi:" + string(r), 10, can);
					cr_plain(it.it.name, X + 12, by + 11, RCOL(it.ri), 9, "left", "middle", "lilita");
					cr_plain(it.glabel + " · " + global.RAR_LBL[it.ri], X + 12, by + 24, "#c5b4ec", 6, "left", "middle", "crs");
					cr_plain(string(cst) + " FRAG.", X + W - 24, by + 17, "#ffffff", 9, "right", "middle", "lilita");
				}
				if (array_length(items) == 0) cr_plain("Ya tienes todos los cosméticos.", X + W / 2, ly + 20, "#7dffc4", 9, "center", "middle", "crs");
				ui_clip_end();
				ui_scroll_update("redeem", X, ly, W, lh, array_length(items) * 40, true);
				cr_btn(X, yy + hh - 36, W, 30, "CERRAR", "dark", "mod:close", 10, true, "crs");
			}
			return hh;
	}
	return 40;
}
/// Lista de filas de una ventana: ["p", texto, color] párrafo, ["c", texto, color] línea destacada, ["odd", rareza, fracción], ["don"] montos.
function modal_rows(L, X, Y, W, measure) {
	var yy = Y;
	for (var i = 0; i < array_length(L); i++) {
		var r = L[i];
		switch (r[0]) {
			case "p": case "c":
				var n = array_length(cr_wrap(r[1], "crs", 8, W));
				if (!measure) cr_para(r[1], X, yy, r[2], 8, W, "crs", 13);
				yy += n * 13 + 6; break;
			case "odd":
				if (!measure) {
					var col = RCOL(r[1]);
					cr_plain(string_upper(global.RAR_LBL[r[1]]), X, yy + 6, col, 8, "left", "middle", "crs");
					fill_r(X + 90, yy + 2, W - 150, 9, "#140828"); fill_r(X + 90, yy + 2, (W - 150) * r[2], 9, col);
					var pc = r[2] * 100;
					cr_plain((pc < 10 ? string_format(pc, 0, 1) : string(round(pc))) + "%", X + W, yy + 6, col, 8, "right", "middle", "crs");
				}
				yy += 16; break;
			case "don":
				if (!measure) { var bw = (W - 3 * 8) / 4;
					for (var k = 0; k < 4; k++) { var dd = global.DONATIONS[k];
						cr_btn(X + k * (bw + 8), yy, bw, 44, "", "pink", "shop:don:" + string(k), 10);
						cr_text("$" + string(dd[0]), X + k * (bw + 8) + bw / 2, yy + 16, "#ffffff", 13, "center", "middle");
						cr_plain("+" + string(dd[1]) + " ◆", X + k * (bw + 8) + bw / 2, yy + 32, "#ffffff", 7, "center", "middle", "crs"); } }
				yy += 56; break;
		}
	}
	if (!measure) cr_btn(X, yy + 4, W, 30, "CERRAR", "dark", "mod:close", 10, true, "crs");
	return yy - Y + 40;
}

function shop_action(parts) {
	if (parts[0] == "rev") { reveal_action(parts[1]); return; }
	switch (parts[1]) {
		case "cat": global.shopCat = parts[2]; sfx_play("tab"); break;
		case "free": openChest(randomCategory(), 0, "free"); break;
		case "stock": openChest(parts[2], real(parts[3]), "stock"); break;
		case "buy": openChest(parts[2], real(parts[3]), "buy"); break;
		case "deal": buyDeal(real(parts[2])); break;
		case "info": lab_modal("chestinfo", { cat: parts[2], ri: real(parts[3]), title: "COFRE DE " + chest_cat(parts[2]).label, rc: RCOL(real(parts[3])) }); break;
		case "freeinfo": lab_modal("freeinfo", { title: "COFRE SORPRESA", rc: RCOL(0) }); break;
		case "donate": lab_modal("donate", { title: "♥ APOYA CELLORA", rc: "#ff8fa9" }); break;
		case "don": shop_donate(real(parts[2])); break;
		case "redeem": global.ui_scroll[$ "redeem"] = 0; lab_modal("redeem", { title: "CANJEAR FRAGMENTOS", rc: "#b092f7" }); break;
		case "redeemi": shop_redeem(real(parts[2])); break;
		case "craft": craftInfector(); break;
		case "adn": buyAdn(real(parts[2])); break;
		case "gems": case "dnacash": confirmTest(parts[1], real(parts[2])); break;
		case "simok": var MD = global.lab.modal; if (MD == undefined || MD.kind != "simbuy") break; lab_modal_close(); if (MD.data.kind == "gems") buyGems(MD.data.i); else buyDnaPack(MD.data.i); break;
	}
}

// =====================================================================================
// Pantalla de apertura / recompensas (showReveal del original)
// =====================================================================================
function reveal_start(chest, drops, title) {
	global.reveal = { chest: chest, drops: drops, title: title != "" ? title : chest.name, t0: current_time, tapSkip: 0,
		started: false, finished: false, startAt: 0, fast: false, shown: 0, sfx1: false, sfx2: false, cardAt: [] };
	if (chest == undefined) reveal_begin(false);
}
function reveal_t() { var R = global.reveal; return (current_time - R.t0) / 1000 + R.tapSkip; }
function reveal_begin(fast) {
	var R = global.reveal;
	if (R.started) return;
	R.started = true; R.fast = fast; R.startAt = reveal_t();
	R.cardAt = [];
	for (var i = 0; i < array_length(R.drops); i++) array_push(R.cardAt, R.startAt + (fast ? 0.04 : (R.chest != undefined ? 0.2 : 0.15)) + i * (fast ? 0.07 : 0.26));
}
function reveal_skip_all() {
	var R = global.reveal;
	if (R.finished) return;
	if (!R.started) reveal_begin(true);
	var t = reveal_t();
	for (var i = 0; i < array_length(R.cardAt); i++) R.cardAt[i] = min(R.cardAt[i], t);
}
function reveal_action(a) {
	var R = global.reveal;
	if (R == undefined) return;
	if (a == "skip") reveal_skip_all();
	else if (a == "done") { global.reveal = undefined; saveProfile(); }
	else if (a == "bg") {
		if (R.finished) { global.reveal = undefined; saveProfile(); }
		else if (R.chest != undefined && !R.started) R.tapSkip = max(R.tapSkip, 1.25 - 0.25 - (current_time - R.t0) / 1000);
		else reveal_skip_all();
	}
}
function reveal_draw(vw, vh) {
	var R = global.reveal, t = reveal_t();
	var col = R.chest != undefined ? RCOL(R.chest.ri) : "#f3c349";
	cv_alpha(0.92); fill_r(0, 0, vw, vh, "#07030f"); cv_alpha(1);
	var g = cv_radial(vw / 2, vh * 0.3, 10, vw / 2, vh * 0.3, vh * 0.7).add(0, hex_rgba(col, 0.28)).add(1, hex_rgba(col, 0));
	cv_fill_style(g); cv_fill_rect(0, 0, vw, vh);
	ui_btn(0, 0, vw, vh, "rev:bg");
	cr_text(R.title, vw / 2, 40, "#ffffff", 22, "center", "middle");
	var stageY = R.started ? vh * 0.24 : vh * 0.42;
	if (R.chest != undefined) {
		var T = { drop: 0.4, shake: 1.25, open: 0.7, reveal: 0.9 };
		var raw = clamp((t - T.shake) / T.open, 0, 1);
		var opn = R.started ? 1 : (raw < 0.5 ? 2 * raw * raw : 1 - power(-2 * raw + 2, 2) / 2);
		var k = 1;
		var dropY = (!R.started && t < T.drop) ? -(1 - easeOutBounce(t / T.drop)) * 190 : 0;
		var amp = (!R.started && t > T.drop && t < T.shake) ? power((t - T.drop) / (T.shake - T.drop), 2) * 7 : 0;
		var hop = (!R.started && t > T.shake && t < T.shake + 0.3) ? sin((t - T.shake) / 0.3 * pi) * 9 : 0;
		var cxp = vw / 2 + sin(t * 52) * amp, cyp = stageY + 10 + dropY - hop;
		var meta = global.CHEST_META[$ R.chest.cat + ":" + string(R.chest.ri)];
		var fi = min(meta.n - 1, floor(opn * meta.n));
		var sc = R.started ? 7 : 10;
		cv_save(); cv_translate(cxp, cyp); cv_rotate(sin(t * 38) * amp * 0.012); cv_translate(-cxp, -cyp);
		chest_draw(cxp, cyp, sc, R.chest.cat, R.chest.ri, fi);
		cv_restore();
		if (!R.sfx1 && t > 0.3) { R.sfx1 = true; sfx_play("chestDrop"); }
		if (!R.sfx2 && t > T.shake + 0.12) { R.sfx2 = true; sfx_play("chestOpen"); }
		if (!R.started && t > T.shake + T.reveal) reveal_begin(false);
		if (!R.started) cr_plain("TOCA PARA ABRIR", vw / 2, vh * 0.42 + 150, "#efe6ff", 10, "center", "middle", "crs");
	}
	// cartas
	if (R.started) {
		var n = array_length(R.drops), cw = 132, chh = 190, gap = 12;
		var perRow = max(1, min(n, floor((vw - 40 + gap) / (cw + gap))));
		var top = R.chest != undefined ? vh * 0.24 + 110 : vh * 0.3;
		cr_plain("OBTUVISTE:", vw / 2, top - 14, "#ffd45e", 10, "center", "middle", "crs");
		var shownNow = 0;
		for (var i = 0; i < n; i++) {
			if (t < R.cardAt[i]) continue;
			shownNow++;
			if (i >= R.shown) { R.shown = i + 1; var d0 = R.drops[i]; sfx_play("cardReveal", [d0.ri, d0.isNew]); }
			var row = i div perRow, inRow = min(perRow, n - row * perRow), col = i mod perRow;
			var x0 = vw / 2 - (inRow * cw + (inRow - 1) * gap) / 2 + col * (cw + gap), y0 = top + row * (chh + gap);
			var age = t - R.cardAt[i], pop = clamp(age / 0.22, 0, 1);
			var shake = (R.drops[i].ri == 3 && age < 0.52) ? sin(age * 48) * 4 : 0;
			cv_alpha(pop);
			reveal_card(x0 + shake, y0 + (1 - pop) * 16, cw, chh, R.drops[i], age);
			cv_alpha(1);
		}
		if (!R.finished && shownNow >= n && t > R.cardAt[n - 1] + 0.25) R.finished = true;
	}
	var bw = 150, by = vh - 64;
	if (!R.finished) cr_btn(vw / 2 - bw / 2, by, bw, 38, "SALTAR", "dark", "rev:skip", 13);
	else cr_btn(vw / 2 - bw / 2, by, bw, 38, "RECOGER", "mint", "rev:done", 14);
}
function easeOutBounce(xv) {
	var n = 7.5625, d = 2.75;
	if (xv < 1 / d) return n * xv * xv;
	if (xv < 2 / d) { xv -= 1.5 / d; return n * xv * xv + 0.75; }
	if (xv < 2.5 / d) { xv -= 2.25 / d; return n * xv * xv + 0.9375; }
	xv -= 2.625 / d; return n * xv * xv + 0.984375;
}
function reveal_card(X, Y, W, H, d, age) {
	var rc = RCOL(d.ri);
	cr_rrect(X, Y, W, H, 10, CR_OL);
	cr_rrect(X + 3, Y + 3, W - 6, H - 6, 8, "#432580", "#2b1559");
	cr_rstroke(X + 3, Y + 3, W - 6, H - 6, 8, rc, 3);
	cr_rrect(X + 3, Y + 3, W - 6, 20, 8, rc); fill_r(X + 3, Y + 14, W - 6, 9, rc);
	cr_text(string_upper(global.RAR_LBL[d.ri]), X + W / 2, Y + 13, "#ffffff", 11, "center", "middle");
	reward_icon(d.e, X + W / 2, Y + 64, 64);
	cr_rrect(X + W - 32, Y + 28, 26, 16, 3, CR_OL); cr_plain("x" + string(d.qty), X + W - 19, Y + 36, "#ffffff", 8, "center", "middle", "crs");
	cr_plain(d.name, X + W / 2, Y + 112, "#ffffff", 11, "center", "middle", "lilita", W - 10);
	cr_plain(d.sub, X + W / 2, Y + 127, "#a586d3", 6, "center", "middle", "crs", W - 10);
	if (d.bar != undefined) {
		var b = d.bar, pr = clamp((age - 0.35) / 0.35, 0, 1);
		var cur = lerp(b.from, b.to, pr), full = (age > 0.7 ? b.to : b.from) >= b.need;
		fill_r(X + 12, Y + 140, W - 24, 11, CR_OL);
		fill_r(X + 13, Y + 141, (W - 26) * clamp(cur / b.need, 0, 1), 9, full ? "#4ddb8f" : rc);
		cr_plain(string(age > 0.7 ? b.to : b.from) + "/" + string(b.need), X + W / 2, Y + 146, "#ffffff", 6, "center", "middle", "crs");
	}
	if (d.isNew) cr_text((d.e.kind == "cosmetic" || d.e.kind == "racecard") ? "¡DESBLOQUEADO!" : "¡NUEVO!", X + W / 2, Y + H - 20, "#7dffc4", 11, "center", "middle");
	else if (d.dupText != "") cr_para(d.dupText, X + 8, Y + H - 30, "#ffd45e", 6, W - 16, "crs", 10, "center");
}
