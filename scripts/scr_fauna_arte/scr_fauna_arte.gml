/// scr_fauna_arte — Dibujo de las criaturas domesticables con sus sprites (spr_fau_<especie>, celdas en scr_fauna_sprites).
/// Larva, joven y adulta son tres diseños distintos. La adulta es la misma que la salvaje: a su tamaño si se crió bien y más pequeña si se
/// crió mal (el tamaño ya lo da petVisualSize). La degradada tiene sus propias tres etapas.

#macro FAU_ESCALA .038     // unidades del mundo por píxel del dibujo y unidad de radio: una adulta ocupa unos 3 radios de punta a punta
#macro FAU_ATAQUE .5       // segundos que dura la animación de atacar

global.FAU_SPR = {};
function fau_sprite(especie) {
	var s = global.FAU_SPR[$ especie];
	if (s == undefined) { s = global.FAU_CELDAS[$ especie] == undefined ? -1 : asset_get_index("spr_fau_" + especie); global.FAU_SPR[$ especie] = s; }
	return s;
}
/// Especie de un mob de la partida; "" si no tiene sprite
function fau_de_mob(m) {
	static B = { bacteria: "wild_bacteria", protozoa: "wild_protozoa", macrophage: "wild_macrophage" };
	var e = B[$ m.type] ?? m.type;
	return fau_sprite(e) < 0 ? "" : e;
}
function fau_de_invasor(kind, boss) {
	var e = boss ? (kind == "worm" ? "inv_queen" : "inv_titan") : "inv_" + string(kind);
	return fau_sprite(e) < 0 ? "" : e;
}
/// Escala del dibujo. El radio de crías y degradadas ya viene reducido (petVisualSize) y sus dibujos también son más pequeños: se compensa
/// para que entre etapas quede la proporción con la que se dibujaron.
function fau_escala(especie, etapa, r) {
	var k = FAU_ESCALA * r, full = global.WILD_FULL[$ especie], mid = global.WILD_MID[$ especie];
	if (etapa == "adult" || etapa == "libre") return k;
	if (full != undefined && mid != undefined) k *= full / mid;
	if (string_pos("d_", etapa) == 1) k /= .75;
	if (etapa == "larva" || etapa == "d_larva") return k / .8;
	if (etapa == "young" || etapa == "d_young") return k / .9;
	return k;
}
/// Qué está haciendo: [animación, segundos desde que empezó]. Ataca cuando su espera entre ataques vuelve a empezar; las que embisten
/// (mobChargeAI), al lanzarse y en cada golpe de contacto
function fau_accion(e, t) {
	if (e == undefined) return ["idle", t];
	var c = e[$ "fireTimer"] ?? e[$ "attackCd"], g = e[$ "contactCd"] ?? 0, s = e[$ "chState"] ?? 0;
	if (c != undefined) {
		var d = t - (e[$ "_fauT"] ?? -99);
		if (c > (e[$ "_fauC"] ?? c) + .05 || (s == 2 && (e[$ "_fauS"] ?? 0) != 2) || (g > (e[$ "_fauG"] ?? g) + .05 && (d < 0 || d >= FAU_ATAQUE))) { e._fauT = t; d = 0; }
		e._fauC = c; e._fauG = g; e._fauS = s;
		if (d >= 0 && d < FAU_ATAQUE) return ["attack", d];
	}
	return [point_distance(0, 0, e[$ "vx"] ?? 0, e[$ "vy"] ?? 0) > 8 ? "move" : "idle", t];
}
/// Dibuja la criatura centrada en (0,0). ent: de quién salen el movimiento y el ataque (sin él, quieta)
function fau_dibujar(especie, etapa, r, ang, t, hit, ent = undefined) {
	var spr = fau_sprite(especie);
	if (spr < 0) return;
	var A = global.FAU_CELDAS[$ especie], E = A[$ etapa] ?? A.adult, q = fau_accion(ent, t), n = q[0];
	var C = E[$ n] ?? E.idle;
	var i = n == "attack" ? min(5, floor(q[1] / FAU_ATAQUE * 6)) : floor(max(0, q[1]) * (n == "move" ? 10 : 6)) mod 6;
	var k = fau_escala(especie, etapa, r) * (E[$ "esc"] ?? 1), stp = ((round((ang ?? 0) / TAU * 24) mod 24) + 24) mod 24;
	// reducido en pantalla se suaviza, para no perder píxeles sueltos (ojos, contorno); a su tamaño o ampliado, píxel nítido
	var fino = k * cv_scale_factor() * surface_get_width(application_surface) / max(1, view_w()) < 1, antes = gpu_get_texfilter();
	if (fino != antes) gpu_set_texfilter(fino);
	cv_draw_part_rot(spr, C[0] + i * C[2], C[1], C[2], C[3], 0, 0, k, stp / 24 * TAU, hit);
	if (fino != antes) gpu_set_texfilter(antes);
}
