/// scr_datos — Datos del juego (roles, razas, mobs, catálogos, balance...).
/// Los datos se extrajeron tal cual del código original a datafiles/data/datos.json
/// y se cargan aquí como variables globales con el mismo nombre: global.ROLES, global.RACES, global.BAL...

function datos_cargar() {
	var txt = archivo_leer_texto("data/datos.json");
	var d = json_parse(txt);
	var names = struct_get_names(d);
	for (var i = 0; i < array_length(names); i++) variable_global_set(names[i], d[$ names[i]]);
	global.DATOS = d;
	// Valores que en el original se recalculan en tiempo de partida
	global.WORLD_SIZE = global.WORLD_BASE;
	global.MAP_SCALE = 1;
	global.FOG_CELL_SIZE = global.WORLD_SIZE / global.FOG_GRID;
	global.IS_TOUCH = (os_type == os_android || os_type == os_ios);
	// Copia de los sectores de diseño (los biomas los reescalan)
	global.MAP_SECTORS_BASE = json_parse(json_stringify(global.MAP_SECTORS));
	// Cofres
	var cm = archivo_leer_texto("data/chest_meta.json");
	global.CHEST_META = (cm != "") ? json_parse(cm) : {};
}

function archivo_leer_texto(fname) {
	if (!file_exists(fname)) return "";
	var b = buffer_load(fname);
	var s = buffer_read(b, buffer_text);
	buffer_delete(b);
	return s;
}
function archivo_guardar_texto(fname, txt) {
	var b = buffer_create(string_byte_length(txt) + 1, buffer_fixed, 1);
	buffer_write(b, buffer_text, txt);
	buffer_save_ext(b, fname, 0, string_byte_length(txt));
	buffer_delete(b);
}

// ---------- utilidades del original ----------
#macro dist point_distance
function rnd() { return random(1); }
function atan2r(dy, dx) { return arctan2(dy, dx); }
/// a[$ k] ?? df para structs que pueden no tener el campo
function sget(s, k, df) { if (argument_count < 3) df = 0; if (!is_struct(s)) return df; var v = s[$ k]; return (v == undefined) ? df : v; }
function arr_find(arr, fn) { var i = array_find_index(arr, fn); return i >= 0 ? arr[i] : undefined; }
function arr_find_by(arr, key, val) { for (var i = 0; i < array_length(arr); i++) if (arr[i][$ key] == val) return arr[i]; return undefined; }
function arr_remove_dead(arr, fn) { // filtra en el sitio (mantiene la referencia)
	var w = 0;
	for (var i = 0; i < array_length(arr); i++) if (fn(arr[i])) { arr[w] = arr[i]; w++; }
	array_resize(arr, w);
}
function arr_includes(arr, v) { return array_get_index(arr, v) >= 0; }
function struct_copy(s) { var o = {}; var n = struct_get_names(s); for (var i = 0; i < array_length(n); i++) o[$ n[i]] = s[$ n[i]]; return o; }
function struct_merge(dst, src) { var n = struct_get_names(src); for (var i = 0; i < array_length(n); i++) dst[$ n[i]] = src[$ n[i]]; return dst; }
function rand_pick(arr) { return arr[irandom(array_length(arr) - 1)]; }
function fmt1(v) { return string_format(v, 0, 1); }
function fmt2(v) { return string_format(v, 0, 2); }
function str_trim_num(v) { return string(round(v)); }
function now_ms() { return current_time; }

// ---------- colores hex (mismos algoritmos que el original) ----------
function hex_ok(h) { return is_string(h) && string_length(h) == 7 && string_char_at(h, 1) == "#"; }
function hex_to_int(h) { return hex_val(string_delete(h, 1, 1)); }
function int_to_hex(n) {
	var s = "", dig = "0123456789abcdef";
	for (var i = 5; i >= 0; i--) s += string_char_at(dig, ((n >> (i * 4)) & 15) + 1);
	return "#" + s;
}
function shadeHex(hex, k) {
	if (!hex_ok(hex)) return is_string(hex) ? hex : "#000000";
	var n = hex_to_int(hex);
	var r = clamp(round(((n >> 16) & 255) * k), 0, 255), g = clamp(round(((n >> 8) & 255) * k), 0, 255), b = clamp(round((n & 255) * k), 0, 255);
	return int_to_hex((r << 16) | (g << 8) | b);
}
function mixHex(a, b, t) {
	if (!hex_ok(a) || !hex_ok(b)) return is_string(a) ? a : (is_string(b) ? b : "#ffffff");
	var xa = hex_to_int(a), ya = hex_to_int(b);
	var r = round(((xa >> 16) & 255) * (1 - t) + ((ya >> 16) & 255) * t);
	var g = round(((xa >> 8) & 255) * (1 - t) + ((ya >> 8) & 255) * t);
	var bb = round((xa & 255) * (1 - t) + (ya & 255) * t);
	return int_to_hex((r << 16) | (g << 8) | bb);
}
/// "rgba(r,g,b,a)" a partir de "#rrggbb"
function hex_rgba(hex, a) {
	if (!hex_ok(hex)) return hex;
	var n = hex_to_int(hex);
	return "rgba(" + string((n >> 16) & 255) + "," + string((n >> 8) & 255) + "," + string(n & 255) + "," + string(a) + ")";
}

// ---------- balance (funciones de RUN_TUNING) ----------
function run_need(l) { return round(42 + 24 * (l - 1) + 2.5 * (l - 1) * (l - 1)); }
function run_need_at(l, stage) {
	var base = run_need(l);
	var cap = global.BAL.stageLevelSoftCap[max(1, min(5, stage == undefined ? 1 : stage))];
	var over = max(0, l - cap);
	return round(base * (1 + global.BAL.overLevelNeedMult * over));
}
function run_gather(l) { return 1 + 0.06 * (l - 1); }
function run_magnet(l) { return 1 + 0.04 * (l - 1); }
function pressureLevel() { return min(global.BAL.pressureMax, max(0, sget(global.state, "threat", 1) - 1)); }

// ---------- fauna (progresión de mascotas) ----------
function getFaunaDef(type) { return arr_find_by(global.HABITAT_FAUNA_CATALOG, "id", type); }
function faunaClassOf(df, domesticVariant = false) {
	if (domesticVariant) return global.FAUNA_CLASS.domestic;
	var fid = is_struct(df) ? df.id : "";
	var cls = global.FAUNA_CLASS_BY_ID[$ fid];
	if (cls == undefined) cls = (is_struct(df) && sget(df, "wild", false)) ? "wild" : "domestic";
	return global.FAUNA_CLASS[$ cls];
}
function petMax(df, isWild, domesticVariant = false) { return faunaClassOf(df, domesticVariant).maxLevel; }
function domesticVariantBase(df, role) {
	var hp = clamp(round(sget(df, "baseHp", 100) * 0.45), 85, 145);
	var atk = clamp(round(sget(df, "baseAtk", 12) * 0.55), 8, 18);
	var spd = clamp(round(sget(df, "speed", 100) * 0.82), 90, 155);
	if (role == "defender") return { hp: round(hp * 1.12), atk: atk, speed: spd };
	if (role == "hunter") return { hp: hp, atk: round(atk * 1.12), speed: spd };
	return { hp: hp, atk: atk, speed: round(spd * 1.12) };
}
function petStage(level, maxLevel) {
	var mx = max(1, maxLevel == undefined ? 10 : maxLevel);
	var lv = clamp(level == undefined ? 1 : level, 1, mx);
	var larvaEnd = floor(mx / 3), youngEnd = floor(mx * 2 / 3);
	if (lv <= larvaEnd) return { id: "larva", name: "LARVA" };
	if (lv <= youngEnd) return { id: "young", name: "JOVEN" };
	return { id: "adult", name: "ADULTA" };
}
function petPower(df, role, level, matchLvl = 0, domesticVariant = false) {
	var category = faunaClassOf(df, domesticVariant);
	var permanentLevel = clamp(level == undefined ? 1 : level, 1, category.maxLevel);
	var temporaryLevel = clamp(matchLvl, 0, 5);
	var pg = 1 + 0.035 * (permanentLevel - 1), tg = 1 + 0.01 * temporaryLevel;
	var pot = category.potential;
	var db = domesticVariant ? domesticVariantBase(df, role) : undefined;
	var baseHp = max(1, db != undefined ? db.hp : sget(df, "baseHp", 100));
	var baseAtk = max(1, db != undefined ? db.atk : sget(df, "baseAtk", 12));
	return { hp: round(baseHp * pot * pg * tg), atk: round(baseAtk * pot * pg * tg) };
}
/// Fuerza real de una especie salvaje o parásita. 100% = pura sangre bien alimentada; mal alimentada, 50%.
/// Doméstica degradada: 30% si nació en el hábitat y 20% si es de tienda, sin bajar del doméstico básico de su rol.
function petStrength(df, role, level, domesticVariant, kinLost, bred) {
	if ((global.WILD_FULL[$ df.id] ?? 0) == 0) return petPower(df, role, level, 0, domesticVariant);
	var mx = global.FAUNA_CLASS.domestic.maxLevel, top = petMax(df, true), pure = petPower(df, role, top, 0, false), C = global.HABITAT_FAUNA_CATALOG;
	var bas = { hp: 0, atk: 0 }, any = false;
	for (var ps = 0; ps < 2 && !any; ps++) for (var i = 0; i < array_length(C); i++) { var c = C[i];
		if (global.FAUNA_CLASS_BY_ID[$ c.id] != "domestic" || (ps == 0 && c.role != role)) continue;
		var q = petPower(c, c.role, mx); any = true; bas.hp = max(bas.hp, q.hp); bas.atk = max(bas.atk, q.atk); }
	// misma curva para puras y degradadas según el tramo de vida recorrido: el orden se mantiene en cada etapa
	var m = domesticVariant ? mx : top, rise = .035 * (mx - 1), growth = (1 + rise * (clamp(level, 1, m) - 1) / (m - 1)) / (1 + rise), K = ["hp", "atk"], out = {};
	for (var k = 0; k < 2; k++) { var n = K[k], full = pure[$ n] * max(1, bas[$ n] * 2.5 / pure[$ n]);   // una pura vale al menos 2,5 veces el básico
		out[$ n] = round((domesticVariant ? max(full * (bred ? .3 : .2), bas[$ n] * (bred ? 1.15 : 1.05)) : full * (kinLost ? .5 : 1)) * growth); }
	return out;
}
function petSize(df, kin) {
	if (!is_struct(df)) return 12;
	var full = global.WILD_FULL[$ df.id];
	if (full == undefined) return df.size;
	var mid = global.WILD_MID[$ df.id] ?? max(10, round(full * 0.70));
	return round(mid + (full - mid) * clamp(kin == undefined ? 0 : kin, 0, 1));
}
function petVisualSize(df, kin, level, maxLevel, domesticVariant = false) {
	var nb = petSize(df, kin);
	// degradada salvaje o parásita: 75% del tamaño de una pura mal alimentada
	var base = !domesticVariant ? nb : ((global.WILD_FULL[$ df.id] ?? 0) != 0 ? round(petSize(df, 0) * .75) : min(16, max(12, round(nb * 0.72))));
	var stg = petStage(level, maxLevel).id;
	var f = stg == "larva" ? 0.8 : (stg == "young" ? 0.9 : 1);
	return max(8, round(base * f));
}
