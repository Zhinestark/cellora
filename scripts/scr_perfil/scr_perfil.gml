/// scr_perfil — Perfil del jugador (ADN, gemas, desbloqueos, hábitat...) y guardado.
/// En el original se guarda en localStorage con la clave "biomasa_io_pixel_retro_v3";
/// aquí se guarda en el archivo perfil.json del área de guardado (con copia de seguridad).

#macro PERFIL_ARCHIVO "perfil.json"
#macro PERFIL_COPIA "perfil_backup.json"

function defaultProfile() {
	return {
		saveVersion: 2,
		name: "Célula Alfa",
		dna: 0, gems: 0, xp: 0, level: 1,
		unlockedRaces: ["amoeba"],
		starter: undefined,   // personaje inicial elegido
		unlockedEyes: ["classic", "angry"],
		unlockedMouths: ["smile", "flat"],
		unlockedHats: ["none"],
		unlockedPatterns: ["solid"],
		unlockedMorphs: ["halo"],
		unlockedTrails: ["none", "bubbles"],
		permUpgrades: { mitosis: 0, membrane: 0, enzymes: 0, cargo: 0, synapse: 0 },
		inventory: {
			infectors: 0, enclosures: 0, treeSeeds: 0,
			crops: { glucose: 0, protein: 0, solar: 0 },
			decors: { algae: 0, crystal: 0, coral: 0, anemone: 0, vent: 0, stone: 0 },
			eggs: []
		},
		habitat: { theme: "abyss", unlockedThemes: ["abyss"], unlockedDomesticSpecies: [], enclosures: [], decors: [], crops: [], fauna: [] },
		frags: {},
		raceCards: {},   // cartas acumuladas de cada personaje
		raceLv: {},      // nivel (1-5) de cada personaje
		chests: { habitat: [0, 0, 0, 0], creatures: [0, 0, 0, 0], cosmetic: [0, 0, 0, 0], tech: [0, 0, 0, 0], resources: [0, 0, 0, 0], heroes: [0, 0, 0, 0] },
		cosmeticShards: 0, techComponents: 0,
		shop: { freeAt: 0, dealsDay: "", dealsBought: [] },
		achievements: { version: 2, progress: ach_progress_zero(), sets: { combos: [], creatures: [] }, claimed: [] },
		roleQuests: {
			engineer: { progress: 0, claimed: false, extra: {} }, scout: { progress: 0, claimed: false, extra: {} },
			harvester: { progress: 0, claimed: false, extra: {} }, hunter: { progress: 0, claimed: false, extra: {} }
		},
		quests: [
			{ id: "q_bio", title: "Deposita 250 de biomasa", target: 250, progress: 0, reward: 120, claimed: false },
			{ id: "q_kills", title: "Elimina 10 microbios rivales", target: 10, progress: 0, reward: 140, claimed: false },
			{ id: "q_organs", title: "Usa 3 veces las habilidades de tu rol", target: 3, progress: 0, reward: 160, claimed: false }
		],
		cos: {}, looks: {}, lookRace: "amoeba", eggPity: 0
	};
}

/// Completa un perfil cargado con los campos que falten (equivale a parseProfileSave)
function perfil_normalizar(p) {
	var df = defaultProfile();
	var names = struct_get_names(df);
	for (var i = 0; i < array_length(names); i++) {
		var k = names[i];
		if (p[$ k] == undefined) p[$ k] = df[$ k];
	}
	p.dna = min(1000000000, max(0, floor(p.dna)));
	p.gems = min(1000000000, max(0, floor(p.gems)));
	// personajes desbloqueados sin repetir; personaje inicial válido o se vuelve a elegir
	var ur = [];
	for (var u = 0; u < array_length(p.unlockedRaces); u++) if (!arr_includes(ur, p.unlockedRaces[u])) array_push(ur, p.unlockedRaces[u]);
	p.unlockedRaces = ur;
	if (!is_string(p[$ "starter"]) || global.RACES[$ p.starter] == undefined) p.starter = undefined;
	struct_merge_missing(p.inventory, df.inventory);
	struct_merge_missing(p.habitat, df.habitat);
	struct_merge_missing(p.achievements, df.achievements);
	struct_merge_missing(p.achievements.progress, df.achievements.progress);
	struct_merge_missing(p.roleQuests, df.roleQuests);
	struct_merge_missing(p.chests, df.chests);
	struct_merge_missing(p.shop, df.shop);
	// logros v2: contadores nuevos y conjuntos (combos de personaje y rol, criaturas descubiertas)
	var A = p.achievements;
	if (!is_struct(A.progress)) A.progress = {};
	var ak = global.ACH_PROGRESS_KEYS;
	for (var a = 0; a < array_length(ak); a++) A.progress[$ ak[a]] = min(100000000, max(0, floor(A.progress[$ ak[a]] ?? 0)));
	if (!is_struct(A[$ "sets"])) A.sets = {};
	var sk = global.ACH_SET_KEYS;
	for (var s = 0; s < array_length(sk); s++) {
		var src = A.sets[$ sk[s]], dst = [];
		if (is_array(src)) for (var e = 0; e < array_length(src) && array_length(dst) < 300; e++) if (is_string(src[e]) && string_length(src[e]) > 0 && string_length(src[e]) <= 48 && !arr_includes(dst, src[e])) array_push(dst, src[e]);
		A.sets[$ sk[s]] = dst;
	}
	A.progress.combos = max(A.progress.combos, array_length(A.sets.combos));
	A.progress.discovered = max(A.progress.discovered, array_length(A.sets.creatures));
	A.version = 2;
	// misiones de rol con objetivos extra
	var rq = ["engineer", "scout", "harvester", "hunter"];
	for (var r0 = 0; r0 < 4; r0++) {
		var q0 = p.roleQuests[$ rq[r0]], ex = is_struct(q0[$ "extra"]) ? q0.extra : {}, extra = {}, defs = global.ROLE_QUEST_EXTRA[$ rq[r0]] ?? [];
		for (var d0 = 0; d0 < array_length(defs); d0++) { var e0 = ex[$ defs[d0].id] ?? {};
			extra[$ defs[d0].id] = { progress: min(defs[d0].target, max(0, floor(e0[$ "progress"] ?? 0))), claimed: e0[$ "claimed"] ?? false }; }
		q0.extra = extra;
	}
	// cartas y nivel de cada personaje
	var rids = struct_get_names(global.RACES);
	if (!is_struct(p.raceCards)) p.raceCards = {};
	if (!is_struct(p.raceLv)) p.raceLv = {};
	for (var r1 = 0; r1 < array_length(rids); r1++) {
		var cv0 = floor(real(p.raceCards[$ rids[r1]] ?? 0));
		p.raceCards[$ rids[r1]] = cv0 > 0 ? min(cv0, 9999) : 0;
		p.raceLv[$ rids[r1]] = min(global.RACE_LV_MAX, max(1, floor(real(p.raceLv[$ rids[r1]] ?? 1))));
	}
	p.inventory.treeSeeds = max(0, floor(p.inventory.treeSeeds ?? 0));
	// Cosméticos por personaje
	var races = struct_get_names(global.RACES);
	var cats = struct_get_names(global.COS_DEFAULTS);
	for (var r = 0; r < array_length(races); r++) {
		var rid = races[r];
		if (!is_struct(p.cos[$ rid])) {
			p.cos[$ rid] = {};
			for (var c = 0; c < array_length(cats); c++) {
				var legacy = p[$ global.COS_LEGACY[$ cats[c]]];
				p.cos[$ rid][$ cats[c]] = is_array(legacy) ? json_parse(json_stringify(legacy)) : json_parse(json_stringify(global.COS_DEFAULTS[$ cats[c]]));
			}
		}
		for (var c2 = 0; c2 < array_length(cats); c2++) {
			var arr = p.cos[$ rid][$ cats[c2]];
			if (!is_array(arr)) { arr = []; p.cos[$ rid][$ cats[c2]] = arr; }
			var dd = global.COS_DEFAULTS[$ cats[c2]];
			for (var q = 0; q < array_length(dd); q++) if (!arr_includes(arr, dd[q])) array_push(arr, dd[q]);
		}
	}
	// Fauna del hábitat normalizada
	habitat_normalizar(p.habitat);
	var fa = p.habitat.fauna, out = [], un = p.habitat.unresolvedFauna;
	for (var f = 0; f < array_length(fa); f++) { var nf = normalizeFaunaEntry(fa[f]);
		if (nf != undefined) array_push(out, nf);
		else if (is_struct(fa[f]) && arr_find_by(un, "id", fa[f][$ "id"]) == undefined) array_push(un, fa[f]); }   // especies que esta versión no conoce: se conservan
	p.habitat.fauna = out;
	return p;
}
function struct_merge_missing(dst, src) {
	if (!is_struct(dst) || !is_struct(src)) return;
	var n = struct_get_names(src);
	for (var i = 0; i < array_length(n); i++) if (dst[$ n[i]] == undefined) dst[$ n[i]] = src[$ n[i]];
}

function normalizeFaunaEntry(f) {
	if (!is_struct(f)) return undefined;
	var df = getFaunaDef(sget(f, "type", ""));
	if (df == undefined) return undefined;
	var domesticVariant = sget(f, "domesticVariant", false);
	var isWild = !domesticVariant && (sget(df, "wild", false) || sget(f, "isWild", false));
	var maxLevel = petMax(df, isWild, domesticVariant);
	var lvl = clamp(sget(f, "level", 1), 1, maxLevel);
	var role = sget(f, "role", df.role);
	var kinLost = sget(f, "kinLost", f[$ "preyXp"] == undefined && lvl > 1), bred = sget(f, "bred", false), adapt = adapt_limpia(sget(f, "adapt", undefined));
	var spd0 = round((domesticVariant ? domesticVariantBase(df, role).speed : df.speed) * (1 + (lvl - 1) * 0.06));
	var st = adapt_aplica(adapt, petStrength(df, role, lvl, domesticVariant, kinLost, bred), spd0);
	var oldMax = sget(f, "maxHp", st.hp); if (oldMax <= 0) oldMax = st.hp;
	var oldHp = sget(f, "hp", oldMax);
	return {
		id: sget(f, "id", "f_" + string(irandom(999999))),
		type: df.id, name: sget(f, "name", df.name), role: role,
		isWild: isWild, domesticVariant: domesticVariant, maxLevel: maxLevel,
		untamed: sget(f, "untamed", false),
		tameAttemptsLeft: sget(f, "tameAttemptsLeft", 5),
		level: lvl, xp: sget(f, "xp", 0), preyXp: sget(f, "preyXp", 0), fasting: sget(f, "fasting", false),
		kinLost: kinLost, bred: bred, adapt: adapt, skills: is_array(f[$ "skills"]) ? f.skills : [], innate: is_array(f[$ "innate"]) ? f.innate : undefined,
		hp: clamp(round(oldHp / max(1, oldMax) * st.hp), 1, st.hp),
		maxHp: st.hp, atk: st.atk, kin: sget(f, "kin", 0),
		spd: adapt_total(adapt) > 0 ? st.spd : sget(f, "spd", spd0),
		deployed: sget(f, "untamed", false) ? false : sget(f, "deployed", false),
		x: sget(f, "x", 0), y: sget(f, "y", 0)
	};
}

function loadProfile() {
	var raw = archivo_leer_texto(PERFIL_ARCHIVO);
	if (raw != "") {
		try { return perfil_normalizar(json_parse(raw)); }
		catch (e) {
			var bk = archivo_leer_texto(PERFIL_COPIA);
			if (bk != "") { try { return perfil_normalizar(json_parse(bk)); } catch (e2) {} }
		}
	}
	return perfil_normalizar(defaultProfile());
}

function saveProfile() {
	commitLook();
	if (variable_global_exists("selftest") && global.selftest >= 0) return;   // la prueba automática no toca la partida guardada
	var raw = json_stringify(global.profile);
	if (file_exists(PERFIL_ARCHIVO)) {
		var cur = archivo_leer_texto(PERFIL_ARCHIVO);
		try { json_parse(cur); archivo_guardar_texto(PERFIL_COPIA, cur); } catch (e) {}
	}
	archivo_guardar_texto(PERFIL_ARCHIVO, raw);
}

function addLabXp(amount) {
	var p = global.profile;
	p.xp += amount;
	while (p.xp >= p.level * 150) {
		p.xp -= p.level * 150;
		p.level++;
		p.gems += 5;
		if (p.level <= 13) pushToast("¡Tu hábitat se ha expandido!");
	}
	saveProfile();
}

// ---------- aspecto por personaje ----------
function cosRace(race) {
	if (is_string(race) && global.RACES[$ race] != undefined) return race;
	if (variable_global_exists("state") && is_struct(global.state) && global.RACES[$ global.state.custom.race] != undefined) return global.state.custom.race;
	return "amoeba";
}
function cosOwned(cat, race) {
	race = cosRace(race);
	var p = global.profile;
	if (!is_struct(p.cos[$ race])) p.cos[$ race] = {};
	var r = p.cos[$ race];
	if (!is_array(r[$ cat])) r[$ cat] = json_parse(json_stringify(global.COS_DEFAULTS[$ cat]));
	return r[$ cat];
}
function look_copy(src) {
	var m = src.morph;
	return {
		race: sget(src, "race", "amoeba"), role: sget(src, "role", "hunter"),
		eyeStyle: src.eyeStyle, mouthStyle: src.mouthStyle, hatStyle: src.hatStyle, pattern: src.pattern,
		trail: src.trail, colorId: src.colorId,
		morph: { halo: sget(m, "halo", true), spines: sget(m, "spines", false), flagella: sget(m, "flagella", false), auraOrbs: sget(m, "auraOrbs", false), armor: sget(m, "armor", false) }
	};
}
function lookOf(race) {
	race = cosRace(race);
	var c = global.state.custom;
	if (c.race == race) return c;
	var st = sget(global.profile.looks, race, {});
	var b = look_copy(global.LOOK_BASE);
	struct_merge(b, st);
	b.morph = struct_merge(look_copy(global.LOOK_BASE).morph, sget(st, "morph", {}));
	b.race = race; b.role = c.role;
	return b;
}
function commitLook() {
	if (!variable_global_exists("state") || !is_struct(global.state) || !sget(global.state, "_lookInit", false)) return;
	var c = global.state.custom;
	if (!is_struct(global.profile.looks)) global.profile.looks = {};
	var l = look_copy(c);
	variable_struct_remove(l, "race"); variable_struct_remove(l, "role");
	global.profile.looks[$ c.race] = l;
	global.profile.lookRace = c.race;
}
function fixLookForRace(race) {
	race = cosRace(race);
	var c = global.state.custom;
	if (!arr_includes(cosOwned("eyes", race), c.eyeStyle)) c.eyeStyle = "classic";
	if (!arr_includes(cosOwned("mouths", race), c.mouthStyle)) c.mouthStyle = "smile";
	if (!arr_includes(cosOwned("hats", race), c.hatStyle)) c.hatStyle = "none";
	if (!arr_includes(cosOwned("patterns", race), c.pattern)) c.pattern = "solid";
	if (!arr_includes(cosOwned("trails", race), c.trail)) c.trail = "none";
	var ow = cosOwned("morphs", race), ks = struct_get_names(c.morph);
	for (var i = 0; i < array_length(ks); i++) if (c.morph[$ ks[i]] && !arr_includes(ow, ks[i])) c.morph[$ ks[i]] = false;
}
function applyLook(race) {
	race = cosRace(race);
	var st = sget(global.profile.looks, race, {});
	var c = global.state.custom;
	var b = look_copy(global.LOOK_BASE);
	struct_merge(c, b);
	struct_merge(c, st);
	c.morph = struct_merge(look_copy(global.LOOK_BASE).morph, sget(st, "morph", {}));
	c.race = race;
	fixLookForRace(race);
}
function switchRace(rid) { commitLook(); applyLook(rid); }

/// Paleta efectiva de un aspecto (raza o color elegido)
function getEffectivePalette(custom) {
	var rk = sget(custom, "race", "amoeba");
	var base = global.RACE_PALETTES[$ rk] ?? global.RACE_PALETTES.amoeba;
	var pal = struct_copy(base);
	var cid = sget(custom, "colorId", "race");
	if (cid != "race") {
		var ex = arr_find_by(global.EXTRA_PALETTES, "id", cid);
		if (ex != undefined && ex[$ "main"] != undefined) pal = struct_copy(ex);
	}
	return pal;
}

function ach_progress_zero() { var o = {}, k = global.ACH_PROGRESS_KEYS; for (var i = 0; i < array_length(k); i++) o[$ k[i]] = 0; return o; }
