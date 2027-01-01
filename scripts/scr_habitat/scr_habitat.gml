/// scr_habitat — MI HÁBITAT: placa de cultivo, crianza, corrales, árboles, pasto e invasiones (sección 7B del original).
/// El dibujo está en scr_habitat_dibujo, los menús en scr_habitat_ui y el arte de las mascotas en scr_fauna_arte.
/// Fuera del hábitat la simulación está en pausa: nada crece por fotogramas (el crecimiento usa el reloj guardado) ni hay ataques.
#macro WALL_COST 6
#macro WALL_HP 120
#macro TILES_PER_SEED 6
#macro HABITAT_RAID_GAP_MIN 300
#macro HABITAT_RAID_GAP_MAX 480
#macro HABITAT_MAX 16
#macro CORRAL_MAX 3
#macro TAME_MAX_FEEDS 5
#macro TAME_PER_FEED 17
#macro GRASS_PRICE 150
#macro GRASS_MAX_SEEDS 12
#macro GRASS_STEP 45000
#macro GRASS_MATURE 300000
#macro GRASS_CELL 24
#macro TREE_SEC 18000
#macro TREE_MAX 5
#macro TREE_GAP 600

global.GRASS = [["Esmeralda", "#1d9c66"], ["Turquesa", "#1f9d8c"], ["Glacial", "#2f93cf"], ["Violeta", "#7a55d6"], ["Coral", "#d9587c"], ["Ámbar", "#d99a1c"]];
global.hab = { save_t: -1, grow_t: 0, ctx: undefined, listo: false, win: undefined, rev: 0, color: -1, moving: undefined };

// ---------- utilidades ----------
function habDist(xx, yy) { return max(abs(xx), abs(yy)); }   // la placa es cuadrada, como el mundo de la partida
function habSnap(v) { return floor(v / global.HAB_TILE + 0.5) * global.HAB_TILE; }
function habAt(list, xx, yy) { for (var i = 0; i < array_length(list); i++) if (list[i].x == xx && list[i].y == yy) return list[i]; return undefined; }
function habDef(list, iid) { return arr_find_by(list, "id", iid); }
function hab_heart(xx, yy, txt, col, life) { array_push(ST.habitatHearts, { x: xx, y: yy, text: txt, color: col, life: life, maxLife: life }); }
function hab_wx(mx) { return ST.habitatCam.x + mx - view_w() / 2; }
function hab_wy(my) { return ST.habitatCam.y + my - view_h() / 2; }
/// Guardado aplazado: al pintar casillas o en plena invasión no se escribe el archivo en cada cambio
function hab_save_soon() { if (global.hab.save_t < 0) global.hab.save_t = 1.5; }
function hab_flush() { if (global.hab.save_t >= 0) { global.hab.save_t = -1; saveProfile(); } }
function hab_changed() { global.hab.rev++; }

function syncHabitatSize() {
	global.HABITAT_RADIUS = max(1200 + min(12, max(0, PF.level - 1)) * 50, ceil(max(view_w(), view_h()) / 2) + 60);
}
/// Sanea el hábitat de una partida cargada (los campos nuevos de la 1.9.68 incluidos)
function habitat_normalizar(h) {
	var K = ["walls", "crops", "decors", "enclosures", "unlockedDomesticSpecies", "earnedDomesticSpecies", "unlockedThemes", "fauna", "unresolvedFauna", "soil", "water", "almacen"];
	for (var i = 0; i < array_length(K); i++) if (!is_array(h[$ K[i]])) h[$ K[i]] = K[i] == "unlockedThemes" ? ["abyss"] : [];
	if (!is_struct(h[$ "tilePool"])) h.tilePool = {};
	if (!is_struct(h[$ "confianza"])) h.confianza = {};
	if (!is_struct(h[$ "nidadas"])) h.nidadas = {};
	nido_normalizar(h);
	var P = ["walls", "crops", "decors", "enclosures", "soil", "water"];
	for (var p = 0; p < 6; p++) { var A = h[$ P[p]];
		for (var q = array_length(A) - 1; q >= 0; q--) if (!is_struct(A[q]) || !is_real(A[q][$ "x"]) || !is_real(A[q][$ "y"])) array_delete(A, q, 1); }
	for (var w = 0; w < array_length(h.walls); w++) if (!is_real(h.walls[w][$ "hp"])) h.walls[w].hp = WALL_HP;
	for (var e = 0; e < array_length(h.enclosures); e++) if (!is_real(h.enclosures[e][$ "radius"])) h.enclosures[e].radius = global.HABITAT_ENCLOSURE_DEF.radius;
	for (var c = 0; c < array_length(h.crops); c++) { h.crops[c].x = habSnap(h.crops[c].x); h.crops[c].y = habSnap(h.crops[c].y); if (!is_string(h.crops[c][$ "type"])) h.crops[c].type = "glucose"; if (habAt(h.soil, h.crops[c].x, h.crops[c].y) == undefined) array_push(h.soil, { x: h.crops[c].x, y: h.crops[c].y }); }
	// el Árbol ya colocado en partidas anteriores sigue adulto
	var T = is_array(h[$ "trees"]) ? h.trees : [], O = h[$ "tree"], out = [];
	for (var t = 0; t < array_length(T); t++) if (is_struct(T[t]) && is_real(T[t][$ "x"]) && is_real(T[t][$ "y"])) { if (!is_real(T[t][$ "growth"])) T[t].growth = 0; array_push(out, T[t]); }
	if (is_struct(O) && is_real(O[$ "x"]) && is_real(O[$ "y"])) array_push(out, { x: O.x, y: O.y, growth: 100 });
	if (O != undefined) variable_struct_remove(h, "tree");
	h.trees = out;
	// pasto
	var g = is_struct(h[$ "grass"]) ? h.grass : {}, ow = [], sd = [];
	var o0 = is_array(g[$ "owned"]) ? g.owned : [], s0 = is_array(g[$ "seeds"]) ? g.seeds : [];
	for (var a = 0; a < array_length(o0); a++) if (is_real(o0[a]) && o0[a] >= 0 && o0[a] < 6 && !arr_includes(ow, floor(o0[a]))) array_push(ow, floor(o0[a]));
	for (var b = max(0, array_length(s0) - GRASS_MAX_SEEDS); b < array_length(s0); b++) { var s = s0[b];
		if (is_struct(s) && is_real(s[$ "x"]) && is_real(s[$ "y"]) && is_real(s[$ "c"]) && is_real(s[$ "t"]) && s.c >= 0 && s.c < 6) array_push(sd, { x: s.x, y: s.y, c: floor(s.c), t: g[$ "v"] == 2 ? s.t : epoch_ms() }); }
	h.grass = { v: 2, owned: ow, seeds: sd };
}

// ---------- reloj y crecimiento persistentes ----------
/// El reloj del hábitat solo avanza: atrasar la hora del equipo no permite cosechar dos veces.
/// Un retroceso de más de 7 días se toma como corrección de un reloj mal puesto.
function hab_clock() {
	var h = PF.habitat, t = epoch_ms(), last = is_real(h[$ "clock"]) ? h.clock : 0;
	h.clock = (t >= last || last - t > 604800000) ? t : last;
	return h.clock;
}
function hab_grow() {
	var h = PF.habitat, t = hab_clock(), i, o, gr, el;
	for (i = 0; i < array_length(h.crops); i++) {
		o = h.crops[i];
		var df = habDef(global.HABITAT_CROPS_CATALOG, o.type) ?? global.HABITAT_CROPS_CATALOG[0];
		gr = is_real(o[$ "growth"]) ? clamp(o.growth, 0, 100) : 0;
		el = is_real(o[$ "t"]) ? max(0, t - o.t) / 1000 : 0;
		o.growth = min(100, gr + 100 / df.growSec * el); o.t = t;
	}
	for (i = 0; i < array_length(h.trees); i++) {
		o = h.trees[i]; gr = clamp(o.growth, 0, 100); el = is_real(o[$ "t"]) ? max(0, t - o.t) / 1000 : 0;
		o.growth = min(100, gr + 100 / TREE_SEC * el); o.t = t;
	}
}
function hab_tree_px(t) { return t.growth >= 100 ? 3 : (t.growth >= 33.3 ? 2 : 1); }
/// Huella sólida del árbol: tronco y parte gruesa de las raíces; las puntas finas se pisan
function hab_tree_pie(t) { var k = hab_tree_px(t) / 3; return { x: t.x + 6 * k, y: t.y + 6 * k, rx: 270 * k, ry: 126 * k }; }
function hab_tree_fits(xx, yy, me) { var T = PF.habitat.trees; for (var i = 0; i < array_length(T); i++) if (T[i] != me && point_distance(T[i].x, T[i].y, xx, yy) < TREE_GAP) return false; return true; }
function hab_seed_at(xx, yy) { var S = PF.habitat.grass.seeds; for (var i = 0; i < array_length(S); i++) if (dist(S[i].x, S[i].y, xx, yy) < 30) return S[i]; return undefined; }
function hab_remove_seed(s) { var S = PF.habitat.grass.seeds, i = array_get_index(S, s); if (i >= 0) { array_delete(S, i, 1); saveProfile(); sfx_play("bounce"); } }

// ---------- entrada y mascotas ----------
/// Rehace las mascotas del mundo a partir del perfil (las muertas en batalla ya no están)
function hab_sync_from_profile() {
	var fa = PF.habitat.fauna, cur = ST.habitatFauna, out = [];
	for (var i = 0; i < array_length(fa); i++) {
		var f = fa[i], df = is_struct(f) ? getFaunaDef(sget(f, "type", "")) : undefined;
		if (df == undefined) continue;
		var e = arr_find_by(cur, "id", f.id);
		array_push(out, hab_entity(normalizeFaunaEntry(f), df, e != undefined ? e.happiness : 85));   // el perfil manda: en batalla pudo cambiar
	}
	ST.habitatFauna = out;
}
function hab_entity(n, df, happy) {
	n.vx = 0; n.vy = 0; n.angle = random(TAU); n.speed = n.spd;
	n.size = petVisualSize(df, n.kin, n.level, n.maxLevel, n.domesticVariant);
	n.color = df.color; n.accent = df.accent; n.happiness = happy; n.attackCd = 0; n.wanderTimer = 0.5 + random(2); n.anim = createCellAnimState();
	return n;
}
function habitat_toggle(on) {
	if (on == ST.habitatMode) return;
	if (on) {
		var lk = (global.tut.active || global.tour.active) ? 0 : hab_lock_left();
		if (lk > 0) { pushToast("Hábitat cerrado. Vuelve en " + hab_lock_text(lk) + "."); sfx_play("lose"); return; }
		ST.habitatPlayer.life = HAB_LIFE; ST.habitatPlayer.inv = 2; ST.habitatPlayer.hurt = 0; ST.tameOff = "";
		syncHabitatSize();
		hab_sync_from_profile();
		if (!global.hab.listo) {   // primera entrada: siempre hay un margen sin invasores
			global.hab.listo = true;
			ST.habitatRaidTimer = max(ST.habitatRaidTimer, global.HABITAT_RAID_FIRST); ST.tameSel = undefined;
			ST.habitatPlayer.x = 0; ST.habitatPlayer.y = 0; ST.habitatCam.x = 0; ST.habitatCam.y = 0;
		}
		global.lab.modal = undefined; global.lab.diffOpen = false; global.lab.rolOpen = false;
		tex_soltar("Partida"); tex_cargar("Habitat"); tex_cargar("Fauna"); fau_texturas(fau_especies(ST.habitatFauna)); fau_texturas([], true); global.fau_muertes = [];
		ST.habitatMode = true; ST.habitatTool = "interact"; ST.habDrag = false;
		hab_grow(); hab_changed(); nido_acomoda(); hab_jugador_libre();
		var nr = 0;
		for (var i = 0, _q1 = ST.habitatFauna; i < array_length(_q1); i++) { hab_auto_level(_q1[i]); if (raza_asegura(_q1[i])) nr++; }
		if (nr > 0) syncHabitatFaunaToProfile();
		sfx_play("skill");
	} else {
		hab_ctx_close(); hab_flush();
		ST.habitatMode = false; ST.habDrag = false; global.hab.win = undefined;
		ST.habitatParasites = []; ST.habitatBolts = []; global.hab_brotes = []; habfx_reset();   // fuera no queda ninguna invasión
		syncHabitatFaunaToProfile();
		sfx_play("pickup");
	}
}
function habitat_open() { habitat_toggle(true); }

function syncHabitatFaunaToProfile(deferred = false) {
	var out = [], U = PF.habitat.unresolvedFauna, i;
	for (i = 0; i < array_length(U); i++) array_push(out, U[i]);
	for (i = 0; i < array_length(ST.habitatFauna); i++) { var f = ST.habitatFauna[i];
		var raw = { id: f.id, type: f.type, name: f.name, role: f.role, isWild: f.isWild, domesticVariant: f.domesticVariant, maxLevel: petMax(getFaunaDef(f.type), f.isWild, f.domesticVariant),
			untamed: f.untamed, tameAttemptsLeft: f.tameAttemptsLeft, level: f.level, xp: f.xp, hp: round(f.hp), maxHp: f.maxHp, atk: f.atk, spd: f.spd, kin: f.kin,
			preyXp: f.preyXp, kinLost: f.kinLost, fasting: f.fasting, skills: f.skills, bred: f.bred, adapt: f.adapt, deployed: f.untamed ? false : f.deployed, x: round(f.x), y: round(f.y) };
		if (is_array(f.innate)) raw.innate = f.innate;
		array_push(out, raw); }
	PF.habitat.fauna = out;
	if (deferred) hab_save_soon(); else { global.hab.save_t = -1; saveProfile(); }
}
// Evolución a tamaño adulto: en CADA nivel, al menos el 60% de la XP debe venir de presas de su especie
function petHasOwnGrowth(p) { return !p.domesticVariant && (global.WILD_FULL[$ p.type] ?? 0) != 0; }
function canSizeEvolve(p) { return petHasOwnGrowth(p) && !p.kinLost; }
function hab_valid_prey(pet, species, fromDom, fromRaid) { return species == pet.type && (string_pos("inv_", pet.type) == 1 || (!fromRaid && !fromDom)); }
function hab_can_eat_meat(p) { return !p.untamed && !p.fasting && p.level < p.maxLevel; }

function hab_level_up(pet) {
	if (pet.untamed) return false;
	var mx = pet.maxLevel;
	if (pet.level >= mx) { pet.xp = 0; return false; }
	var cost = pet.level * 60;
	if (pet.xp < cost) return false;
	pet.xp -= cost;
	var need = ceil(cost * global.PREY_SHARE);
	if (canSizeEvolve(pet) && pet.preyXp < need) { pet.kinLost = true; pushToast(pet.name + " creció sin cazar lo suficiente: quedará pequeña y con media fuerza."); }
	pet.preyXp = min(pet.xp, max(0, pet.preyXp - need));
	var prevStage = petStage(pet.level, mx).id, df = getFaunaDef(pet.type);
	pet.level++;
	if (pet.level >= mx && canSizeEvolve(pet)) { pet.kin = 1; pushToast("¡" + pet.name + " evolucionó a su tamaño adulto!"); }
	hab_pet_stats(pet, df); pet.hp = pet.maxHp;
	pet.size = petVisualSize(df, pet.kin, pet.level, mx, pet.domesticVariant);
	var stg = petStage(pet.level, mx);
	trackProgressEvent("petLevel", 1);
	if (stg.id != prevStage) trackProgressEvent("evolution", 1);
	hab_heart(pet.x, pet.y - 22, "▲ NV." + string(pet.level) + "/" + string(mx) + " · " + stg.name, "#f3c349", 1.5);
	return true;
}
/// Vida, ataque y velocidad finales = especie + nivel + adaptación celular
function hab_pet_stats(p, df) {
	var spd = round((p.domesticVariant ? domesticVariantBase(df, p.role).speed : df.speed) * (1 + (p.level - 1) * 0.06)), st = adapt_aplica(p.adapt, petStrength(df, p.role, p.level, p.domesticVariant, p.kinLost, p.bred), spd), k = p.maxHp > 0 ? min(1, p.hp / p.maxHp) : 1;
	p.maxHp = st.hp; p.hp = max(1, round(st.hp * k)); p.atk = st.atk; p.spd = st.spd; p.speed = st.spd;
}
/// Las mascotas suben de nivel solas en cuanto reúnen la XP necesaria
function hab_auto_level(pet) {
	if (pet.untamed) return false;
	var n = 0;
	while (n < 20 && hab_level_up(pet)) n++;
	if (n == 0) return false;
	syncHabitatFaunaToProfile();
	if (ST.habitatMode) sfx_play("win");
	pushToast(pet.name + " subió al nivel " + string(pet.level) + "/" + string(pet.maxLevel) + ".");
	return true;
}
function hab_grant_xp(pet, gain, prey = 0) {
	if (pet.untamed || pet.fasting || !(gain > 0)) return;
	if (pet.level >= pet.maxLevel) { pet.xp = 0; return; }
	pet.xp += gain; pet.preyXp += prey;
	if (prey > 0) hab_learn(pet, "voraz", .2);   // comer de su propia especie
	syncHabitatFaunaToProfile(true);
	hab_auto_level(pet);
}
/// Sacrificar una mascota: explota y deja alimento con XP para las demás (pide confirmar)
function hab_explode_pet(pet) {
	var idx = array_get_index(ST.habitatFauna, pet), ok = false, i;
	if (idx < 0 || pet.untamed) return;
	for (i = 0; i < array_length(ST.habitatFauna); i++) if (ST.habitatFauna[i] != pet && hab_can_eat_meat(ST.habitatFauna[i])) ok = true;
	if (!ok) { pushToast("Necesitas otra mascota domesticada que pueda subir de nivel."); sfx_play("lose"); return; }
	if (!hab_confirming(pet)) { ST.confirmFeed = { id: pet.id, t: current_time + 4000 }; pushToast("Toca otra vez para sacrificar a " + pet.name + ". No se puede deshacer."); return; }
	ST.confirmFeed = undefined;
	array_delete(ST.habitatFauna, idx, 1);
	var total = 60 + pet.level * 40 + (pet.isWild ? 60 : 0);
	for (i = 0; i < 8; i++) {
		var a = i / 8 * TAU, r = 35 + random(45);
		array_push(ST.habitatFood, { x: pet.x + cos(a) * r, y: pet.y + sin(a) * r, phase: random(6), life: 60, meat: true, species: pet.type, fromDomestic: pet.domesticVariant, xp: ceil(total / 8) });
		hab_heart(pet.x + cos(a) * r * 0.6, pet.y + sin(a) * r * 0.6, "+", pet.color, 0.8);
	}
	hab_heart(pet.x, pet.y - 20, "¡BOOM!", "#ff576d", 1.4);
	ST.petSel = undefined;
	sfx_play("win");
	syncHabitatFaunaToProfile();
}
function hab_confirming(pet) { var C = ST.confirmFeed; return C != undefined && C.id == pet.id && current_time < C.t; }

// ---------- domesticación ----------
function hab_enclosure_at(xx, yy) { var E = PF.habitat.enclosures; for (var i = 0; i < array_length(E); i++) if (dist(xx, yy, E[i].x, E[i].y) <= E[i].radius) return E[i]; return undefined; }
function hab_wild_pet() { for (var i = 0, _q2 = ST.habitatFauna; i < array_length(_q2); i++) if (_q2[i].untamed) return _q2[i]; return undefined; }
function hab_wild_in(E) { var n = 0; for (var i = 0; i < array_length(ST.habitatFauna); i++) { var f = ST.habitatFauna[i]; if (f.untamed && dist(f.x, f.y, E.x, E.y) <= E.radius) n++; } return n; }
/// Las crías salvajes encerradas en un corral no ocupan cupo del hábitat
function hab_count() { var n = 0; for (var i = 0; i < array_length(ST.habitatFauna); i++) { var f = ST.habitatFauna[i]; if (!f.untamed || hab_enclosure_at(f.x, f.y) == undefined) n++; } return n; }
function hab_wild_ids() { var s = ""; for (var i = 0; i < array_length(ST.habitatFauna); i++) if (ST.habitatFauna[i].untamed) s += string(ST.habitatFauna[i].id) + ","; return s; }
/// Cría sobre la que actúan DAR COMIDA y DOMESTICAR: la elegida en Crianza, la tocada o la más cercana
function hab_wild_target() {
	var F = ST.habitatFauna, P = ST.habitatPlayer, best = undefined, bd = 1000000, i;
	var a = (ST.habitatTrayOpen && ST.habitatCat == "fauna") ? arr_find_by(F, "id", ST.petSel) : undefined; if (a != undefined && a.untamed) return a;
	a = ST.tameSel != undefined ? arr_find_by(F, "id", ST.tameSel) : undefined; if (a != undefined && a.untamed) return a;
	for (i = 0; i < array_length(F); i++) if (F[i].untamed) { var d = dist(F[i].x, F[i].y, P.x, P.y); if (d < bd) { bd = d; best = F[i]; } }
	return best;
}
function hab_trust(p) { return PF.habitat.confianza[$ p.id] ?? { n: 0, at: 0 }; }
function hab_feeds(p) { return min(TAME_MAX_FEEDS, hab_trust(p).n); }
/// Cada ración sube la probabilidad: 10% sin comer, hasta 94% con cinco
function hab_tame_chance(pet) {
	var base = 10 + hab_feeds(pet) * TAME_PER_FEED;
	if (hab_enclosure_at(pet.x, pet.y) == undefined) base -= 15;
	return max(2, round(round(clamp(base, 5, 94)) * sget(getFaunaDef(pet.type), "tameMult", 1)));
}
function hab_feed_wild(gold = false) {
	var w = hab_wild_target(); if (w == undefined) return;
	var t = hab_trust(w), wait = max(0, t.at - epoch_ms());
	if (t.n >= TAME_MAX_FEEDS) { pushToast("Ya no quiere más comida. Presiona DOMESTICAR."); return; }
	if (wait > 0) { pushToast("Sigue comiendo. Vuelve en " + string(ceil(wait / 60000)) + " min."); return; }
	if (!(gold ? despensa_paga("dorado", 1) : despensa_paga(comida_de(w), comida_racion(w)))) return;
	t.n = min(TAME_MAX_FEEDS, t.n + (gold ? 2 : 1)); t.at = epoch_ms() + (hab_near(w, "coral") ? 150000 : 300000); PF.habitat.confianza[$ w.id] = t;
	saveProfile(); sfx_play("pickup"); hab_heart(w.x, w.y - 24, "♥ ÑAM", "#ff8fa9", 1.4);
	pushToast("Comió con gusto. Probabilidad: " + string(hab_tame_chance(w)) + "%.");
}
function hab_calm(w) {
	if (!despensa_paga("calma", 1)) return;
	var t = PF.habitat.confianza[$ w.id]; if (t != undefined) t.at = 0;
	saveProfile(); pushToast(w.name + " se calmó: ya puedes volver a alimentarlo.");
}
function hab_tame() {
	var w = hab_wild_target(); if (w == undefined) return;
	var chance = hab_tame_chance(w), isolated = hab_enclosure_at(w.x, w.y) != undefined, h = PF.habitat;
	w.tameAttemptsLeft = max(0, w.tameAttemptsLeft - 1);
	if (random(100) < chance) {
		w.untamed = false; w.hp = w.maxHp; w.happiness = 95; ST.tameSel = undefined; variable_struct_remove(h.confianza, w.id);
		if (!arr_includes(h.unlockedDomesticSpecies, w.type)) array_push(h.unlockedDomesticSpecies, w.type);
		if (!arr_includes(h.earnedDomesticSpecies, w.type)) array_push(h.earnedDomesticSpecies, w.type);
		raza_asegura(w); hab_learn(w, "agil", .3);
		syncHabitatFaunaToProfile();
		hab_heart(w.x, w.y - 24, "¡DOMESTICADO!", "#f3c349", 1.6);
		pushToast("¡" + w.name + " domesticado! Desbloqueaste su versión doméstica en la Tienda. Tu ejemplar conserva su potencial salvaje.");
		sfx_play("win");
		if (hab_count() > HABITAT_MAX) { almacen_guarda(w, false); pushToast("Hábitat lleno: " + w.name + " fue al Almacén."); }
	} else if (w.tameAttemptsLeft <= 0) {
		hab_heart(w.x, w.y - 24, "¡ESCAPÓ!", "#ff576d", 1.6);
		pushToast(w.name + " resistió 5 intentos y escapó de tu Hábitat.");
		variable_struct_remove(h.confianza, w.id);
		array_delete(ST.habitatFauna, array_get_index(ST.habitatFauna, w), 1);
		syncHabitatFaunaToProfile(); sfx_play("lose");
	} else {
		hab_heart(w.x, w.y - 22, "FALLÓ (" + string(chance) + "%)", "#f9924d", 1.1);
		pushToast("Falló domesticación (" + string(chance) + "% prob.). Quedan " + string(w.tameAttemptsLeft) + " intentos." + (isolated ? "" : " (¡Aíslalo en un Corral!)"));
		sfx_play("bounce"); syncHabitatFaunaToProfile();
	}
}

// ---------- invasiones, comida y huevos ----------
function hab_call_raid() {
	if (!global.tut.active) {
		if (PF.gems < global.HABITAT_RAID_COST) { pushToast("Necesitas " + string(global.HABITAT_RAID_COST) + " núcleos para llamar una oleada."); sfx_play("lose"); return; }
		ecoSpend("gems", global.HABITAT_RAID_COST, "habitat-raid"); saveProfile();
	}
	hab_spawn_raid(2);
}
function hab_spawn_raid(count) {
	for (var i = 0; i < count; i++) {
		var a = random(TAU), t = rand_pick(global.INVADER_TYPES), sc = 0.85 + random(0.35), hp = round(t.hp * sc), k = (global.HABITAT_RADIUS + 50) / habDist(cos(a), sin(a));
		var p = struct_copy(t);
		p.id = "par_" + string(current_time) + "_" + string(i); p.x = cos(a) * k; p.y = sin(a) * k; p.vx = 0; p.vy = 0; p.angle = a + pi;
		p.size = round(t.size * sc); p.hp = hp; p.maxHp = hp; p.attackCd = 0.5; p.anim = createCellAnimState(); p.squash = 0; p.hitAng = 0; p.stun = 0; p.ghostT = 0; p.ghost = hp; p.bumpCd = 0; p.inside = false; p.noBar = true;
		array_push(ST.habitatParasites, p);
	}
	pushToast("¡INVASIÓN! " + string(count) + " parásito(s) atacan tu Hábitat.");
	sfx_play("lose");
}
/// Soltar nutrientes a mano cuesta ADN: es rápido, pero los cultivos salen más baratos a la larga
function hab_drop_food(wx = undefined, wy = undefined) {
	var i, n = 0, C = global.HABITAT_FEED_COST;
	if (!global.tut.active) {
		for (i = 0; i < array_length(ST.habitatFood); i++) if (!sget(ST.habitatFood[i], "meat", false)) n++;
		if (n >= 20) { pushToast("Ya hay mucha comida en el hábitat. Deja que se la coman."); return; }
		if (PF.dna < C) { pushToast("Necesitas " + string(C) + " ADN para soltar nutrientes. Los cultivos dan comida sin gastar ADN."); sfx_play("lose"); return; }
		ecoSpend("dna", C, "habitat-food"); saveProfile();
	}
	var px = wx ?? ST.habitatPlayer.x, py = wy ?? ST.habitatPlayer.y;
	for (i = 0; i < 4; i++) {
		var a = random(TAU), r = 24 + random(44), fx = px + cos(a) * r, fy = py + sin(a) * r;
		if (habDist(fx, fy) < global.HABITAT_RADIUS - 35) array_push(ST.habitatFood, { x: fx, y: fy, phase: random(TAU), life: 24 });
	}
	var ex = array_length(ST.habitatFood) - 28;
	if (ex > 0) array_delete(ST.habitatFood, 0, ex);
	sfx_play("pickup");
	hab_heart(px, py - 24, "NUTRIENTES -" + string(C) + " ADN", "#4ddb8f", 1);
}
function hab_harvest(crop) {
	var df = habDef(global.HABITAT_CROPS_CATALOG, crop.type) ?? global.HABITAT_CROPS_CATALOG[0];
	crop.growth = 0; crop.brotada = true; crop.t = hab_clock(); despensa_guarda(crop.type);
	var units = floor(df.foodYield / TILES_PER_SEED + random(1));
	for (var i = 0; i < units; i++) { var a = random(TAU);
		array_push(ST.habitatFood, { x: crop.x + cos(a) * (18 + random(24)), y: crop.y + sin(a) * (18 + random(24)), xp: df.xpYield, phase: random(TAU), life: 30 }); }
	hab_heart(crop.x, crop.y - 18, units > 0 ? "+" + string(units) + " COSECHA" : "+", df.color, 1);
	if (ST.habitatMode) sfx_play("pickup");
}
function hab_hatch(idx) {
	var E = PF.inventory.eggs, h = PF.habitat, P = ST.habitatPlayer;
	if (idx < 0 || idx >= array_length(E)) return;
	var egg = E[idx], df = getFaunaDef(egg.species), test = sget(egg, "testTamed", false);
	if (df == undefined) { pushToast("No se reconoce la especie de " + sget(egg, "name", "este huevo") + ". El huevo se conservó en tu inventario."); sfx_play("lose"); return; }
	var dom = sget(egg, "domesticVariant", false) && !test;
	// isWild define categoría y potencial; untamed define si requiere domesticación
	var wild = !dom && (sget(df, "wild", false) || sget(egg, "isWild", false)), bred = sget(egg, "bred", false), loose = wild && !test && !bred, pen = undefined, i;
	if (loose) for (i = 0; i < array_length(h.enclosures) && pen == undefined; i++) if (hab_wild_in(h.enclosures[i]) < CORRAL_MAX) pen = h.enclosures[i];
	if (pen == undefined) {
		var suelta = false; if (loose) for (i = 0; i < array_length(ST.habitatFauna); i++) { var ff = ST.habitatFauna[i]; if (ff.untamed && hab_enclosure_at(ff.x, ff.y) == undefined) suelta = true; }
		if (suelta || hab_count() >= HABITAT_MAX) { pushToast(suelta ? "Corrales llenos y ya hay una cría suelta. Coloca otro Corral o domestica una." : "Hábitat lleno (" + string(HABITAT_MAX) + "). Guarda una mascota en el Almacén (pestaña CRIANZA)."); sfx_play("lose"); return; }
	}
	array_delete(E, idx, 1);
	var nx, ny, inEnc = pen != undefined, R = global.HABITAT_RADIUS - 60, a = random(TAU);
	if (inEnc) { var turn = hab_wild_in(pen) * TAU / CORRAL_MAX; nx = round(pen.x + cos(turn) * 40); ny = round(pen.y + sin(turn) * 40); }
	else { nx = round(clamp(P.x + cos(a) * 85, -R, R)); ny = round(clamp(P.y + sin(a) * 85, -R, R)); }
	var n = normalizeFaunaEntry({ id: "f_" + string(epoch_ms()) + "_" + string(irandom(998)), type: df.id, name: df.name, role: df.role, isWild: wild, domesticVariant: dom, untamed: loose, tameAttemptsLeft: 5, bred: bred, innate: egg[$ "innate"], skills: h.nidadas[$ egg.id] ?? [], level: 1, xp: 0, preyXp: 0, deployed: false, x: nx, y: ny });
	hab_entity(n, df, loose ? 40 : 100); n.angle = 0; n.attackCd = 0.6; n.wanderTimer = 1;
	variable_struct_remove(h.nidadas, egg.id); raza_asegura(n);
	array_push(ST.habitatFauna, n);
	syncHabitatFaunaToProfile();
	hab_heart(nx, ny - 22, loose ? "¡SALVAJE!" : "¡NACIÓ " + string_upper(df.name) + "!", loose ? "#ff576d" : df.color, 1.5);
	if (loose) {
		pushToast(inEnc ? "¡" + df.name + " SALVAJE nació AISLADO! Dale su comida favorita y presiona DOMESTICAR." : "¡PELIGRO! " + df.name + " nació SUELTO sin Corral y te ataca. ¡Enciérralo en un Corral!");
		sfx_play("lose");
	} else {
		pushToast(dom ? "¡Nació la versión doméstica de " + df.name + "! Máx. Nv.10." : (wild ? "¡" + df.name + " salvaje/invasora domesticada de prueba! Conserva su potencial original." : "¡" + df.name + " doméstica (Máx. Nv.10) nació en tu Hábitat!"));
		if (bred && global.RACIAL_POOL[$ df.id] != undefined) pushToast(dom ? "La cría de " + df.name + " nació doméstica degradada." : "¡La cría de " + df.name + " es pura sangre!");
		sfx_play("win");
	}
}

// ---------- pintar, colocar y tocar ----------
/// Pinta una casilla según la herramienta activa (al hacer clic y al arrastrar)
function hab_paint(mx, my) {
	var xx = habSnap(hab_wx(mx)), yy = habSnap(hab_wy(my)), h = PF.habitat, tool = ST.habitatTool, msg = "";
	if (habDist(xx, yy) > global.HABITAT_RADIUS - 36 || habAt(h.crops, xx, yy) != undefined || habAt(h.walls, xx, yy) != undefined) return;
	if (tool == "till" || tool == "lake") {
		var kd = tool == "till" ? "soil" : "water", need = tool == "till" ? "soil" : ST.waterKind, wet = habAt(h.water, xx, yy);
		if (parc_tipo(xx, yy) != 0 && !(kd == "water" && wet != undefined && (wet[$ "v"] ?? "lake") != need)) return;
		if (parc_hay(need) > 0 || global.tut.active) { parc_pon(kd, xx, yy); return; }
		msg = "Sin bloques de " + parc_nombre(need) + ". Compra más en SIEMBRA o en la TIENDA.";
	} else if (tool == "wall") {
		if (PF.dna < WALL_COST) msg = "Necesitas " + string(WALL_COST) + " ADN por bloque de muro.";
		else { ecoSpend("dna", WALL_COST, "habitat-wall"); array_push(h.walls, { x: xx, y: yy, hp: WALL_HP }); }
	} else if (tool == "plant") {
		var df = habDef(global.HABITAT_CROPS_CATALOG, ST.habitatSelectedCrop);
		if (df == undefined) return;
		var pool = sget(h.tilePool, df.id, 0), stock = sget(PF.inventory.crops, df.id, 0);
		if (habAt(h.water, xx, yy) != undefined) return;
		if (parc_tipo(xx, yy) != 1 && !global.tut.active) msg = "Primero prepara la parcela: elige ARAR y toca la tierra.";
		else if (pool <= 0 && stock <= 0) msg = "No te quedan semillas de " + df.name + ".";
		else {
			if (pool <= 0) { PF.inventory.crops[$ df.id] = stock - 1; pool = TILES_PER_SEED; }
			h.tilePool[$ df.id] = pool - 1;
			if (habAt(h.soil, xx, yy) == undefined) array_push(h.soil, { x: xx, y: yy });
			var nc = { id: "c_" + string(xx) + "_" + string(yy), type: df.id, x: xx, y: yy, growth: 0, t: hab_clock(), hp: df.maxHp, maxHp: df.maxHp };
			array_push(h.crops, nc); brote_sembrar(nc);
		}
	} else return;
	if (msg != "") { ST.habDrag = false; pushToast(msg); sfx_play("lose"); return; }
	hab_save_soon(); hab_changed(); sfx_play("pickup");
}
function hab_shoot(ang) {
	var P = ST.habitatPlayer;
	array_push(ST.habitatBolts, { x: P.x + cos(ang) * 28, y: P.y + sin(ang) * 28, vx: cos(ang) * 520, vy: sin(ang) * 520, owner: "player", dmg: 20, color: "#4fc1ee", life: 1.15 });
	sfx_play("shoot");
}
function habitat_click(mx, my) {
	var wx = hab_wx(mx), wy = hab_wy(my), R = global.HABITAT_RADIUS, h = PF.habitat, inv = PF.inventory, tool = ST.habitatTool, i;
	if (global.hab.win != undefined) return;
	if (nido_click(wx, wy, tool)) return;
	if (tool == "place_enclosure") {
		if (corral_apretado(wx, wy)) { pushToast("Los corrales no pueden encimarse. Elige otro sitio."); sfx_play("lose"); return; }
		var ER = global.HABITAT_ENCLOSURE_DEF.radius;
		if (habDist(wx, wy) > R - ER - 12) { pushToast("Coloca el Corral completamente dentro de la Placa de Petri."); sfx_play("lose"); return; }
		if (inv.enclosures <= 0) { pushToast("No tienes Corrales en tu bolsa. Consíguelo en los cofres de la TIENDA."); sfx_play("lose"); return; }
		inv.enclosures--;
		array_push(h.enclosures, { id: "enc_" + string(epoch_ms()), x: round(wx), y: round(wy), radius: ER });
		saveProfile(); hab_changed();
		hab_heart(wx, wy - 20, "CORRAL ACTIVO", "#4fc1ee", 1.2);
		if (inv.enclosures <= 0) ST.habitatTool = "interact";
		sfx_play("deposit"); return;
	}
	if (tool == "grass") { hab_grass_tap(wx, wy); return; }
	if (tool == "plant" || tool == "wall" || tool == "till" || tool == "lake") { ST.habDrag = true; hab_paint(mx, my); return; }
	if (tool == "place") {
		if (habDist(wx, wy) > R - 32) { pushToast("Coloca la decoración dentro de la Placa de Petri."); sfx_play("lose"); return; }
		var df = habDef(global.HABITAT_DECORS, ST.habitatSelectedDecor);
		if (df == undefined) return;
		var qty = sget(inv.decors, df.id, 0);
		if (qty <= 0) { pushToast("No tienes \"" + df.name + "\" en tu bolsa. Consíguelo en los cofres de la TIENDA."); sfx_play("lose"); return; }
		inv.decors[$ df.id] = qty - 1;
		array_push(h.decors, { id: "d_" + string(epoch_ms()) + "_" + string(irandom(998)), type: df.id, x: habSnap(wx), y: habSnap(wy) });
		saveProfile(); hab_changed();
		hab_heart(wx, wy - 18, "+" + string_upper(df.name), df.color, 1.1);
		sfx_play("deposit"); return;
	}
	if (tool == "erase") { hab_erase(wx, wy); return; }
	var abierto = global.hab.ctx != undefined;
	hab_ctx_close();
	// con invasores, el clic dispara desde tu célula
	if (array_length(ST.habitatParasites) > 0) { hab_shoot(arctan2(wy - ST.habitatPlayer.y, wx - ST.habitatPlayer.x)); return; }
	// cosechar un cultivo maduro y toda su zona contigua del mismo tipo
	var sobre = false; for (i = 0; i < array_length(ST.habitatFauna); i++) if (dist(ST.habitatFauna[i].x, ST.habitatFauna[i].y, wx, wy) < ST.habitatFauna[i].size + 22) sobre = true;
	for (i = 0; i < array_length(h.crops) && !sobre; i++) { var c = h.crops[i];
		if (c.growth < 100 || dist(c.x, c.y, wx, wy) >= 28) continue;
		var zone = [c];
		for (var z = 0; z < array_length(zone); z++) for (var q = 0; q < array_length(h.crops); q++) { var o = h.crops[q];
			if (o.type == c.type && o.growth >= 100 && abs(o.x - zone[z].x) + abs(o.y - zone[z].y) == global.HAB_TILE && !arr_includes(zone, o)) array_push(zone, o); }
		for (var k = 0; k < array_length(zone); k++) hab_harvest(zone[k]);
		saveProfile(); return;
	}
	// sobre un objeto, su menú; en el suelo libre, alimentar (si había un menú abierto, solo se cierra)
	if (!hab_ctx_open(wx, wy) && !abierto && habDist(wx, wy) < R - 30) hab_drop_food(wx, wy);
}
function hab_erase(wx, wy) {
	var h = PF.habitat, inv = PF.inventory, i, o;
	for (i = 0; i < array_length(h.enclosures); i++) { o = h.enclosures[i];
		if (dist(o.x, o.y, wx, wy) >= o.radius) continue;
		if (hab_wild_in(o) > 0) { pushToast("No puedes retirar el Corral mientras haya una cría salvaje dentro."); sfx_play("lose"); return; }
		array_delete(h.enclosures, i, 1); inv.enclosures++;
		saveProfile(); hab_changed(); hab_heart(o.x, o.y - 14, "CORRAL GUARDADO", "#4fc1ee", 1); sfx_play("bounce"); return; }
	o = habAt(h.walls, habSnap(wx), habSnap(wy));
	if (o != undefined) {
		array_delete(h.walls, array_get_index(h.walls, o), 1);
		if (o.hp >= WALL_HP) ecoGrant("dna", WALL_COST, "wall-refund");
		saveProfile(); hab_changed(); sfx_play("bounce"); return;
	}
	for (i = 0; i < array_length(h.crops); i++) { o = h.crops[i];
		if (dist(o.x, o.y, wx, wy) >= 24) continue;
		array_delete(h.crops, i, 1);
		saveProfile(); hab_changed(); hab_heart(o.x, o.y - 14, "QUITADO", "#ff8fa9", 0.9); sfx_play("bounce"); return; }
	for (i = 0; i < array_length(h.decors); i++) { o = h.decors[i];
		if (dist(o.x, o.y, wx, wy) >= 40) continue;
		array_delete(h.decors, i, 1); inv.decors[$ o.type] = sget(inv.decors, o.type, 0) + 1;
		saveProfile(); hab_changed(); hab_heart(o.x, o.y - 14, "GUARDADO", "#4fc1ee", 1); sfx_play("bounce"); return; }
	if (parc_quita(habSnap(wx), habSnap(wy))) return;
	var s = hab_seed_at(wx, wy);
	if (s != undefined) hab_remove_seed(s);
}

// ---------- pasto y árboles (bandeja SIEMBRA) ----------
function hab_grass_select(i) {
	var g = PF.habitat.grass;
	if (!arr_includes(g.owned, i)) {
		if (!ecoSpend("dna", GRASS_PRICE, "habitat-grass")) { pushToast("Necesitas " + string(GRASS_PRICE) + " ADN para el pasto " + global.GRASS[i][0] + "."); return false; }
		sfx_play("deposit"); array_push(g.owned, i); saveProfile();
	}
	global.hab.color = i; global.hab.moving = undefined; ST.habitatTool = "grass";
	return true;
}
function hab_tree_plant_mode() {
	if (PF.inventory.treeSeeds <= 0) { pushToast("No tienes semillas de árbol. Salen en el cofre Legendario de HÁBITAT."); return; }
	if (array_length(PF.habitat.trees) >= TREE_MAX) { pushToast("Máximo " + string(TREE_MAX) + " árboles."); return; }
	global.hab.moving = undefined; global.hab.color = -3; ST.habitatTool = "grass"; pushToast("Toca el suelo para sembrar el árbol.");
}
function hab_tree_move_mode(t) { global.hab.moving = t; global.hab.color = -3; ST.habitatTool = "grass"; pushToast("Toca el suelo para mover el árbol."); }
function hab_grass_tap(xx, yy) {
	var R = global.HABITAT_RADIUS, h = PF.habitat, H = global.hab;
	if (habDist(xx, yy) > R - 14) { pushToast("Siembra dentro de tu zona."); return; }
	if (H.color == -3) {
		var m = R - 600, tx = round(clamp(xx, -m, m)), ty = round(clamp(yy, -m, m));
		if (!hab_tree_fits(tx, ty, H.moving)) { pushToast("Muy cerca de otro árbol."); return; }
		if (H.moving != undefined) { H.moving.x = tx; H.moving.y = ty; }
		else {
			if (PF.inventory.treeSeeds <= 0 || array_length(h.trees) >= TREE_MAX) return;
			PF.inventory.treeSeeds--; array_push(h.trees, { x: tx, y: ty, growth: 0, t: hab_clock() });
		}
		H.moving = undefined; saveProfile(); hab_changed(); ST.habitatTool = "interact"; sfx_play("deposit");
		return;
	}
	if (H.color < 0) { pushToast("Elige un color de pasto."); return; }
	if (array_length(h.grass.seeds) >= GRASS_MAX_SEEDS) { pushToast("Máximo " + string(GRASS_MAX_SEEDS) + " semillas: quita alguna primero."); return; }
	array_push(h.grass.seeds, { x: round(xx), y: round(yy), c: H.color, t: hab_clock() });
	saveProfile(); sfx_play("pickup");
}
/// Una semilla adelanta el árbol un tercio de su vida; tres lo hacen adulto
function hab_tree_boost(t) {
	if (PF.inventory.treeSeeds <= 0 || t.growth >= 100) return false;
	PF.inventory.treeSeeds--; t.growth += 100 / 3; if (t.growth > 99.9) t.growth = 100;
	saveProfile(); hab_changed(); sfx_play("deposit");
	return true;
}

// ---------- simulación ----------
function hab_limit(o, m) { var d = habDist(o.x, o.y), L = global.HABITAT_RADIUS - m; if (d > L) { o.x *= L / d; o.y *= L / d; } }
function hab_steer(f, k, resp, dt) { f.vx += (cos(f.angle) * f.speed * k - f.vx) * resp * dt; f.vy += (sin(f.angle) * f.speed * k - f.vy) * resp * dt; }
function hab_pet_bolt(f, v, life, owner, col) {
	array_push(ST.habitatBolts, { x: f.x + cos(f.angle) * (f.size + 4), y: f.y + sin(f.angle) * (f.size + 4), vx: cos(f.angle) * v, vy: sin(f.angle) * v, owner: owner, dmg: f.atk, color: col, life: life, shooter: f.id });
}
function habitat_paso(dt) {
	var H = global.hab;
	if (H.save_t >= 0) { H.save_t -= dt; if (H.save_t <= 0) { H.save_t = -1; saveProfile(); } }
	if (!ST.habitatMode) return;
	if (!global.tut.active && !global.tour.active && hab_lock_left() > 0) { habitat_toggle(false); return; }
	syncHabitatSize();
	var P = ST.habitatPlayer, K = ST.keys, cam = ST.habitatCam, R = global.HABITAT_RADIUS, i;
	updateCellAnim(P.anim, dt);
	P.inv = max(0, P.inv - dt); P.hurt = max(0, P.hurt - 2.5 * dt);
	if (array_length(ST.habitatParasites) == 0) P.life = min(HAB_LIFE, P.life + 10 * dt);   // se recupera sin invasores
	var mx = (K.right ? 1 : 0) - (K.left ? 1 : 0), my = (K.down ? 1 : 0) - (K.up ? 1 : 0), ml = point_distance(0, 0, mx, my);
	if (global.tac.hab) { mx = global.tac.dx; my = global.tac.dy; ml = 1; }
	if (ml > 1) { mx /= ml; my /= ml; }
	P.vx += (mx * 230 - P.vx) * min(1, 10 * dt); P.vy += (my * 230 - P.vy) * min(1, 10 * dt);
	P.x += P.vx * dt; P.y += P.vy * dt;
	hab_limit(P, P.radius + 12);
	if (global.tac.hab) P.angle = arctan2(my, mx); else if (!global.IS_TOUCH) P.angle = arctan2(hab_wy(ST.mouse.y) - P.y, hab_wx(ST.mouse.x) - P.x);
	cam.x += (P.x - cam.x) * min(1, 7 * dt); cam.y += (P.y - cam.y) * min(1, 7 * dt);
	// la cuenta atrás de las invasiones solo corre con el hábitat despejado
	if (array_length(ST.habitatParasites) == 0) {
		ST.habitatRaidTimer -= dt;
		if (ST.habitatRaidTimer <= 0) { ST.habitatRaidTimer = random_range(HABITAT_RAID_GAP_MIN, HABITAT_RAID_GAP_MAX); hab_spawn_raid(2 + irandom(1)); }
	}
	H.grow_t -= dt;
	if (H.grow_t <= 0) { H.grow_t = 0.5; hab_grow(); }
	var D = PF.habitat.decors, B = ST.habitatBubbles;
	for (i = 0; i < array_length(D); i++) if (D[i].type == "vent" && random(1) < dt * 0.9)
		array_push(B, { x: D[i].x + (random(1) - 0.5) * 14, y: D[i].y - 4, vy: -24 - random(20), size: 4 + irandom(3), life: 2.2, maxLife: 2.2 });
	for (i = array_length(B) - 1; i >= 0; i--) { var b = B[i]; b.y += b.vy * dt; b.life -= dt; if (b.life <= 0) array_delete(B, i, 1); }
	hab_parasites(dt);
	hab_physics(dt); habfx_paso(dt);
	hab_bolts(dt);
	var sel = hab_quieta(), sx = 0, sy = 0, sa = 0; if (sel != undefined) { sx = sel.x; sy = sel.y; sa = sel.angle; }
	hab_fauna(dt); corral_separa();
	if (sel != undefined) { sel.x = sx; sel.y = sy; sel.angle = sa; }   // la mascota elegida se queda quieta
	nido_paso(dt); decor_efectos(dt);
	for (i = array_length(ST.habitatHearts) - 1; i >= 0; i--) { var q = ST.habitatHearts[i]; q.y -= 24 * dt; q.life -= dt; if (q.life <= 0) array_delete(ST.habitatHearts, i, 1); }
	// choques: los árboles ya crecidos (tronco y raíces) y los corrales; decoraciones y muros se saltan
	corral_choca(P);
	var T = PF.habitat.trees;
	for (var t = 0; t < array_length(T); t++) if (T[t].growth >= 33.3) {
		solid_out(P, P.radius, hab_tree_pie(T[t]), false);
		var k = hab_tree_px(T[t]) / 3, ft = { x: T[t].x, y: T[t].y - 6 * k, rx: 66 * k, ry: 28 * k };   // mascotas e invasores solo rodean el tronco: entre las raíces puede haber cultivos
		for (i = 0; i < array_length(ST.habitatFauna); i++) solid_out(ST.habitatFauna[i], ST.habitatFauna[i].size, ft, true);
		for (i = 0; i < array_length(ST.habitatParasites); i++) solid_out(ST.habitatParasites[i], ST.habitatParasites[i].size, ft, true);
	}
	// la cámara se frena en la pared, con margen a la izquierda para el muelle
	var hw = view_w() / 2, hh = view_h() / 2;
	cam.x = clamp(cam.x, hw - R - 100, R - hw); cam.y = clamp(cam.y, hh - R - MARGEN_HUD - 40, R - hh);
}
/// Invasores: persiguen lo más cercano (mascotas, cultivos o tu célula) con inercia y rompen los muros que les cortan el paso
function hab_parasites(dt) {
	var A = ST.habitatParasites, h = PF.habitat, P = ST.habitatPlayer;
	for (var i = 0; i < array_length(A); i++) {
		var a = A[i], tg = P, best = dist(a.x, a.y, P.x, P.y), crop = false, j, d;
		for (j = 0; j < array_length(ST.habitatFauna); j++) { var f = ST.habitatFauna[j]; if (f.untamed || f.hp <= 1) continue; d = dist(a.x, a.y, f.x, f.y); if (d < best) { best = d; tg = f; } }
		for (j = 0; j < array_length(h.crops); j++) { var c = h.crops[j]; if (c.growth <= 0) continue; d = dist(a.x, a.y, c.x, c.y); if (d < best) { best = d; tg = c; crop = true; } }
		d = best;
		a.angle = arctan2(tg.y - a.y, tg.x - a.x); a.attackCd -= dt;
		if (a.anim.hitFlash > 0) a.anim.hitFlash -= dt;
		a.squash = max(0, a.squash - 5 * dt); a.bumpCd -= dt; a.stun = max(0, a.stun - dt); a.ghostT -= dt;
		if (a.ghostT <= 0) a.ghost = max(a.hp, a.ghost - a.maxHp * 1.6 * dt);
		var ca = cos(a.angle), sa = sin(a.angle), go = a.stun <= 0 && d > a.size + 14, tn = min(1, (a.stun > 0 ? 2.5 : 6) * dt);
		a.vx += ((go ? ca * a.speed : 0) - a.vx) * tn; a.vy += ((go ? sa * a.speed : 0) - a.vy) * tn;
		a.x += a.vx * dt; a.y += a.vy * dt;
		var wall = undefined;
		if (d > a.size + 14) { var fx = a.x + ca * (a.size + 6), fy = a.y + sa * (a.size + 6);
			for (j = 0; j < array_length(h.walls); j++) if (abs(fx - h.walls[j].x) < 22 && abs(fy - h.walls[j].y) < 22) { wall = h.walls[j]; break; } }
		if (wall != undefined) {
			if (a.attackCd <= 0) {
				a.attackCd = 1.1; wall.hp -= a.atk; a.vx += ca * 170; a.vy += sa * 170; hab_burst(wall.x, wall.y, "#cbdae1", 6, 120);
				hab_heart(wall.x, wall.y - 16, "-" + string(a.atk), "#cbdae1", 0.7);
				if (wall.hp <= 0) { array_delete(h.walls, j, 1); hab_changed(); }
				hab_save_soon();
			}
		} else if (tg != P && a.attackCd <= 0 && d <= a.size + 14 + (crop ? 0 : tg.size)) {
			a.attackCd = 1.1; a.vx += ca * 170; a.vy += sa * 170; hab_burst(tg.x, tg.y, "#ff576d", 6, 110);
			if (crop) tg.growth = max(0, tg.growth - a.atk * 2); else { tg.hp = max(1, tg.hp - a.atk); tg.anim.hitFlash = 0.2; }
			hab_heart(tg.x, tg.y - 16, "-" + string(a.atk), "#ff576d", 0.7);
		}
	}
}
function hab_bolts(dt) {
	var B = ST.habitatBolts, A = ST.habitatParasites, F = ST.habitatFauna, j;
	for (var i = array_length(B) - 1; i >= 0; i--) {
		var b = B[i];
		b.x += b.vx * dt; b.y += b.vy * dt; b.life -= dt;
		var hit = b.life <= 0;
		if (!hit) for (j = array_length(A) - 1; j >= 0; j--) {
			var a = A[j];
			if (dist(b.x, b.y, a.x, a.y) > a.size + 6) continue;
			a.hp -= b.dmg; hit = true; hab_hit(a, b);
			var sh = b.owner == "def" ? arr_find_by(F, "id", b.shooter) : undefined;
			if (sh != undefined) { var gain = a.hp <= 0 ? 28 : 4; hab_grant_xp(sh, gain, hab_valid_prey(sh, "inv_" + a.kind, false, true) ? gain : 0); }
			if (a.hp <= 0) {
				hab_death(a);
				var loot = habitatBounty(b.owner == "def" ? a.dna : floor(a.dna / 2));   // rematar tú paga la mitad que si remata una mascota
				ecoGrant("dna", loot, "habitat-invader"); hab_save_soon();
				hab_heart(a.x, a.y - 16, loot > 0 ? "+" + string(loot) + " ADN" : "BOTÍN DIARIO COMPLETO", loot > 0 ? "#4ddb8f" : "#94adb8", 1);
				array_delete(A, j, 1); sfx_play("win");
			}
			break;
		}
		if (hit) array_delete(B, i, 1);
	}
}
/// Las crías de un mismo corral se apartan unas de otras en vez de encimarse; si no caben sueltas, hasta donde da el corral
function corral_separa() {
	var F = ST.habitatFauna, C = [], i, j, v;
	for (i = 0; i < array_length(F); i++) if (F[i].untamed && (F[i][$ "penId"] ?? "") != "") array_push(C, F[i]);
	if (array_length(C) < 2) return;
	repeat (3) {
		for (i = 0; i < array_length(C); i++) for (j = i + 1; j < array_length(C); j++) { var a = C[i], b = C[j]; if (a.penId != b.penId) continue;
			var E = arr_find_by(PF.habitat.enclosures, "id", a.penId); if (E == undefined) continue;
			var mr = max(0, E.radius - max(a.size, b.size) - 8), mn = min((a.size + b.size) * 1.2, mr * 1.6), dx = b.x - a.x, dy = b.y - a.y, d = point_distance(0, 0, dx, dy);
			if (d >= mn) continue;
			if (d < .5) { dx = cos(i * 2.1 + j); dy = sin(i * 2.1 + j); d = 1; }
			v = (mn - d) * .5; a.x -= dx / d * v; a.y -= dy / d * v; b.x += dx / d * v; b.y += dy / d * v; }
		for (i = 0; i < array_length(C); i++) { var o = C[i], P = arr_find_by(PF.habitat.enclosures, "id", o.penId); if (P == undefined) continue;
			var q = dist(o.x, o.y, P.x, P.y), lim = P.radius - o.size - 8; if (q > lim && q > 0) { o.x = P.x + (o.x - P.x) / q * lim; o.y = P.y + (o.y - P.y) / q * lim; } }
	}
}
/// IA de la fauna: crías salvajes, defensores, cultivadores y mascotas
function hab_fauna(dt) {
	var F = ST.habitatFauna, h = PF.habitat, P = ST.habitatPlayer, i, j, d;
	for (i = 0; i < array_length(F); i++) {
		var f = F[i];
		updateCellAnim(f.anim, dt);
		if (f.attackCd > 0) f.attackCd -= dt;
		if (f.untamed) {   // te sigue; las mascotas ya no pelean con ella: se gana con comida
			f.hp = f.maxHp;
			d = dist(f.x, f.y, P.x, P.y); f.angle = arctan2(P.y - f.y, P.x - f.x);
			hab_steer(f, 1.15, 6, dt); f.x += f.vx * dt; f.y += f.vy * dt;
			if (f[$ "penId"] == undefined) { var E0 = hab_enclosure_at(f.x, f.y); f.penId = E0 != undefined ? E0.id : ""; }
			var E = f.penId != "" ? arr_find_by(h.enclosures, "id", f.penId) : undefined;
			if (E != undefined) {   // confinada dentro del corral
				var de = dist(f.x, f.y, E.x, E.y), mr = E.radius - f.size - 8;
				if (de > mr && de > 0) { f.x = E.x + (f.x - E.x) / de * mr; f.y = E.y + (f.y - E.y) / de * mr; }
			} else {
				f.penId = ""; corral_fuera(f);
				if (f.attackCd <= 0 && d < 220) { f.attackCd = 1; hab_hurt(f.atk, f); hab_heart(P.x, P.y - 24, "¡TE ATACA!", "#ff576d", 0.9); sfx_play("bounce"); }
				hab_limit(f, f.size + 16);
			}
			continue;
		}
		f.happiness = max(45, f.happiness - dt * 0.25);
		if (!f.fasting && (f.role == "defender" || f.role == "hunter") && array_length(ST.habitatParasites) > 0) {
			var np = undefined, bd = 1000000;
			for (j = 0; j < array_length(ST.habitatParasites); j++) { d = dist(f.x, f.y, ST.habitatParasites[j].x, ST.habitatParasites[j].y); if (d < bd) { bd = d; np = ST.habitatParasites[j]; } }
			f.angle = arctan2(np.y - f.y, np.x - f.x);
			if (bd > 110) hab_steer(f, 1.25, 6, dt);
			if (f.attackCd <= 0 && bd < 260) { f.attackCd = 0.8; hab_pet_bolt(f, 440, 0.9, "def", f.color); }
			f.x += f.vx * dt; f.y += f.vy * dt;
			continue;
		}
		if (!f.fasting && f.role == "farmer") {
			var ripe = undefined;
			for (j = 0; j < array_length(h.crops); j++) if (h.crops[j].growth >= 100) { ripe = h.crops[j]; break; }
			if (ripe != undefined) {
				f.angle = arctan2(ripe.y - f.y, ripe.x - f.x);
				hab_steer(f, 1.15, 5, dt);
				if (dist(f.x, f.y, ripe.x, ripe.y) < 28) { hab_harvest(ripe); hab_grant_xp(f, 15); hab_save_soon(); }
				f.x += f.vx * dt; f.y += f.vy * dt;
				continue;
			}
		}
		// comer para curarse y ganar XP; la carne atrae desde cualquier distancia
		var food = undefined, fd = 280, FL = ST.habitatFood;
		if (!f.fasting) for (j = 0; j < array_length(FL); j++) {
			var meat = sget(FL[j], "meat", false);
			if (meat && !hab_can_eat_meat(f)) continue;
			d = dist(f.x, f.y, FL[j].x, FL[j].y); if (meat) d = min(d, 279);
			if (d < fd) { fd = d; food = FL[j]; }
		}
		if (food != undefined) {
			f.angle = arctan2(food.y - f.y, food.x - f.x);
			hab_steer(f, 1.35, 5, dt);
			if (dist(f.x, f.y, food.x, food.y) < f.size + 10) {
				array_delete(FL, array_get_index(FL, food), 1);
				f.happiness = min(100, f.happiness + 24); f.hp = min(f.maxHp, f.hp + 20);
				var xpv = sget(food, "xp", 16);
				hab_heart(f.x, f.y - 16, "♥ +" + string(xpv) + " XP", "#4ddb8f", 1);
				sfx_play("pickup");
				hab_grant_xp(f, xpv, (sget(food, "meat", false) && hab_valid_prey(f, food.species, food.fromDomestic, false)) ? xpv : 0);
			}
		} else {
			f.wanderTimer -= dt;
			if (f.wanderTimer <= 0) {
				f.wanderTimer = 1.4 + random(2.4);
				f.angle = habDist(f.x, f.y) > global.HABITAT_RADIUS - 110 ? arctan2(-f.y, -f.x) + (random(1) - 0.5) * 0.9 : f.angle + (random(1) - 0.5) * 2.2;
			}
			hab_steer(f, 0.55, 3.5, dt);
		}
		f.x += f.vx * dt; f.y += f.vy * dt;
		hab_limit(f, f.size + 16);
	}
}

