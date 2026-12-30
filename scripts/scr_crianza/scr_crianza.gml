/// scr_crianza — Reglas de las mascotas: adaptación celular, afinidad de habilidades y habilidades propias de raza.

// ---------- Adaptación celular: tres orgánulos, con límites (nadie puede subir todo al máximo) ----------
#macro ADAPT_PARTE 5
#macro ADAPT_TOTAL 8
#macro ADAPT_BONO .03
/// [id, atributo, nombre]
function adapt_partes() { static P = [["memb", "vida", "Membrana"], ["enzi", "ataque", "Lisosomas"], ["flag", "velocidad", "Flagelos"]]; return P; }
/// Sanea lo guardado: partidas antiguas quedan en cero y los datos alterados no pasan de los límites
function adapt_limpia(a) {
	var out = {}, left = ADAPT_TOTAL, P = adapt_partes();
	for (var i = 0; i < 3; i++) { var k = P[i][0], v = is_struct(a) ? (a[$ k] ?? 0) : 0; if (!is_numeric(v)) v = 0;
		v = min(left, clamp(floor(v), 0, ADAPT_PARTE)); out[$ k] = v; left -= v; }
	return out;
}
function adapt_total(a) { return a.memb + a.enzi + a.flag; }
function adapt_tope(level) { return clamp(floor(level), 1, ADAPT_TOTAL); }   // un punto por nivel, hasta 8
/// Atributos finales a partir de los base: aplicarlo dos veces no acumula
function adapt_aplica(a, b, spd) { return { hp: round(b.hp * (1 + ADAPT_BONO * a.memb)), atk: round(b.atk * (1 + ADAPT_BONO * a.enzi)), spd: round(spd * (1 + ADAPT_BONO * a.flag)) }; }
function adapt_coste(units) { return 1 + clamp(units, 1, 3); }
/// "" si se puede; si no, el motivo
function adapt_bloqueo(p, k) {
	if (p.untamed) return "Primero hay que domesticarla.";
	var a = adapt_limpia(p[$ "adapt"]), n = adapt_total(a);
	if (a[$ k] >= ADAPT_PARTE) return "Ese orgánulo ya está al máximo.";
	if (n >= ADAPT_TOTAL) return "Ya completó sus adaptaciones.";
	if (n >= adapt_tope(p.level)) return "Sube de nivel para seguir adaptándose.";
	return "";
}
function adapt_aprende(type, skill) { return arr_includes(global.ADAPT_POOL[$ type] ?? [], skill); }

// ---------- Habilidades propias de cada raza salvaje o parásita ----------
function raza_de(type, ids) {
	var P = global.RACIAL_POOL[$ type] ?? [], out = [];
	if (is_array(ids)) for (var i = 0; i < array_length(P); i++) if (arr_includes(ids, P[i].id)) array_push(out, P[i]);
	return out;
}
/// Al domesticar: 1 habilidad (70%), 2 (25%) o las 3 (5%)
function raza_sorteo(type) {
	var P = global.RACIAL_POOL[$ type] ?? [], left = [], out = [], r = random(1), n = r < .7 ? 1 : (r < .95 ? 2 : 3);
	for (var i = 0; i < array_length(P); i++) array_push(left, P[i].id);
	while (array_length(out) < n && array_length(left) > 0) { var k = irandom(array_length(left) - 1); array_push(out, left[k]); array_delete(left, k, 1); }
	return out;
}
/// Cría: la que tienen ambos padres pasa al 90%; la de uno solo al 50% (80% con GEN). Nunca nace sin ninguna si los padres tienen
function raza_hereda(type, a, b, gene) {
	var P = global.RACIAL_POOL[$ type] ?? [], has = [], out = [];
	if (!is_array(a)) a = []; if (!is_array(b)) b = [];
	for (var i = 0; i < array_length(P); i++) { var k = P[i].id, ia = arr_includes(a, k), ib = arr_includes(b, k);
		if (!ia && !ib) continue;
		array_push(has, k); if (random(1) < ((ia && ib) ? .9 : (gene ? .8 : .5))) array_push(out, k); }
	if (array_length(out) == 0 && array_length(has) > 0) array_push(out, rand_pick(has));
	return out;
}
/// Probabilidad de que dos padres puros tengan una cría doméstica degradada; el Fruto Dorado resta 8 puntos
function raza_degrada(df, special) { return max(0, (global.RACIAL_DEGRADE[$ global.FAUNA_CLASS_BY_ID[$ df.id] ?? "wild"] ?? .15) - (special ? .08 : 0)); }
/// Mascotas domesticadas antes de que hubiera sorteo. Las domésticas de tienda no reciben ninguna
function raza_asegura(p) {
	if (global.RACIAL_POOL[$ p.type] == undefined || sget(p, "untamed", false) || sget(p, "domesticVariant", false) || is_array(p[$ "innate"])) return false;
	p.innate = raza_sorteo(p.type); return true;
}
function raza_tiene(pet, kind) { var L = pet[$ "innate"]; if (is_array(L)) for (var i = 0; i < array_length(L); i++) if (L[i].id == kind) return true; return false; }
function raza_tiro(p, ang) {
	array_push(ST.bullets, { x: p.x + cos(ang) * (p.size + 6), y: p.y + sin(ang) * (p.size + 6), vx: cos(ang) * 440, vy: sin(ang) * 440, team: "ally", ownerId: "pet_" + string(p.profileId),
		dmg: p.atk * .6, radius: 5, color: p.color, life: .9, siege: false, isInfector: false });
}
/// Rivales y criaturas hostiles a menos de r, del más cercano al más lejano: [distancia, objetivo, esAgente]
function raza_cerca(p, r) {
	var L = [], i, o, d;
	for (i = 0; i < array_length(ST.agents); i++) { o = ST.agents[i]; if (o.team != "enemy" || o.respawnTimer > 0 || o.hp <= 0) continue; d = dist(p.x, p.y, o.x, o.y); if (d < r) array_push(L, [d, o, true]); }
	for (i = 0; i < array_length(ST.mobs); i++) { o = ST.mobs[i]; if (o.hp <= 0 || o.behavior == "neutral") continue; d = dist(p.x, p.y, o.x, o.y); if (d < r) array_push(L, [d, o, false]); }
	array_sort(L, function(a, b) { return sign(a[0] - b[0]); });
	return L;
}
function raza_batalla(p, dt) {
	var I = p[$ "innate"]; if (!is_array(I)) return;
	static CD = { raf: 4, ani: 7, car: 6, est: 8 };
	for (var i = 0; i < array_length(I); i++) { var k = I[i].id, j;
		if (k == "reg") { p.hp = min(p.maxHp, p.hp + p.maxHp * .01 * dt); continue; }
		if (k == "cor") continue;
		p.cds[$ k] = (p.cds[$ k] ?? 0) - dt;
		if (p.cds[$ k] > 0) continue;
		var L = raza_cerca(p, k == "est" ? 140 : 300);
		if (array_length(L) == 0) { p.cds[$ k] = .25; continue; }
		p.cds[$ k] = CD[$ k];
		var f = L[0][1], ang = arctan2(f.y - p.y, f.x - p.x);
		switch (k) {
			case "raf": for (j = -1; j <= 1; j++) raza_tiro(p, ang + j * .22); break;
			case "ani": for (j = 0; j < 10; j++) raza_tiro(p, j * pi / 5); break;
			case "car": p.vx = cos(ang) * 650; p.vy = sin(ang) * 650; if (L[0][2]) damageAgent(f, p.atk * 1.8, undefined); else damageMob(f, p.atk * 1.8, undefined); break;
			case "est": spawnShockwave(p.x, p.y, 140, p.color);
				for (j = 0; j < array_length(L); j++) if (L[j][2]) damageAgent(L[j][1], p.atk * 1.4, undefined); else damageMob(L[j][1], p.atk * 1.4, undefined); break;
		}
		addFloatingText(p.x, p.y - 24, string_upper(I[i].name), p.color); }
}
