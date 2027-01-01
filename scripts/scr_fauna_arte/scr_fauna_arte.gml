/// scr_fauna_arte — Dibujo y animación de las criaturas con sus sprites (cuadros en scr_fauna_sprites): salvajes, invasoras, mascotas y contaminadas.
/// Larva, joven y adulta son tres diseños distintos. La adulta es la misma que la salvaje: a su tamaño si se crió bien y más pequeña si se
/// crió mal (el tamaño ya lo da petVisualSize). La degradada tiene sus propias tres etapas.
/// Fluidez: cada criatura lleva su propio reloj de cuadros, así que al cambiar de ritmo el ciclo sigue donde iba, y el giro y el tamaño se
/// acercan poco a poco. El ataque y el golpe son un empujón sobre el cuadro de ese instante, igual que en las hojas originales.

#macro FAU_ESCALA .038     // unidades del mundo por píxel del dibujo y unidad de radio: una adulta ocupa unos 3 radios de punta a punta
#macro FAU_ATAQUE .5       // segundos que dura la animación de atacar
#macro FAU_GOLPE .25       // segundos que dura la de recibir un golpe
#macro FAU_MUERTE .67      // segundos que tarda en deshacerse

// ---------- texturas: solo las especies que se usan ----------
global.FAU_TEX = {};
/// Deja cargadas las hojas de las mascotas de la lista y suelta las demás. virus = true: lo mismo con las contaminadas
function fau_texturas(tipos, virus = false) {
	var pre = virus ? "Virus_" : "Fauna_", ids = struct_get_names(global.FAU_CELDAS), quiero = {}, i;
	for (i = 0; i < array_length(tipos); i++) quiero[$ tipos[i]] = true;
	for (i = 0; i < array_length(ids); i++) { var e = ids[i], g = pre + e;
		if (virus && global.FAU_CELDAS[$ e][$ "virus"] == undefined) continue;
		if (quiero[$ e] != undefined) { if (global.FAU_TEX[$ g] == undefined) { tex_cargar(g); global.FAU_TEX[$ g] = true; } }
		else { tex_soltar(g); if (global.FAU_TEX[$ g] != undefined) variable_struct_remove(global.FAU_TEX, g); } }
}
/// Especies de una lista de mascotas, sin repetir
function fau_especies(L, solo = "") {
	var out = [];
	for (var i = 0; i < array_length(L); i++) { var f = L[i];
		if (is_struct(f) && f[$ "type"] != undefined && (solo == "" || sget(f, solo, false)) && !arr_includes(out, f.type)) array_push(out, f.type); }
	return out;
}

// ---------- qué hoja y a qué escala ----------
/// Especie de un mob de la partida; "" si no tiene sprite
function fau_de_mob(m) {
	static B = { bacteria: "wild_bacteria", protozoa: "wild_protozoa", macrophage: "wild_macrophage" };
	var e = B[$ m.type] ?? m.type;
	return global.FAU_CELDAS[$ e] == undefined ? "" : e;
}
function fau_de_invasor(kind, boss) {
	var e = boss ? (kind == "worm" ? "inv_queen" : "inv_titan") : "inv_" + string(kind);
	return global.FAU_CELDAS[$ e] == undefined ? "" : e;
}
/// Datos de una etapa. La primera vez guarda en ella su hoja (_s) y su escala por unidad de radio (_k).
/// El radio de crías y degradadas ya viene reducido (petVisualSize) y sus dibujos también son más pequeños: se compensa para que entre
/// etapas quede la proporción con la que se dibujaron.
function fau_etapa(especie, etapa) {
	var A = global.FAU_CELDAS[$ especie]; if (A == undefined) return undefined;
	var E = A[$ etapa];
	if (E == undefined) { etapa = "adult"; E = A.adult; }
	if (E[$ "_s"] != undefined) return E;
	var k = FAU_ESCALA * (E[$ "esc"] ?? 1), full = global.WILD_FULL[$ especie], mid = global.WILD_MID[$ especie];
	if (etapa != "adult" && etapa != "libre" && etapa != "virus") {
		if (full != undefined && mid != undefined) k *= full / mid;
		if (string_pos("d_", etapa) == 1) k /= .75;
		if (string_pos("larva", etapa) > 0) k /= .8; else if (string_pos("young", etapa) > 0) k /= .9;
	}
	E._k = k;
	E._s = asset_get_index(etapa == "libre" ? "spr_fau_libres" : "spr_fau_" + especie + (etapa == "virus" ? "_virus" : ""));
	return E;
}

// ---------- animación ----------
/// Empujón del ataque en píxeles del dibujo (u de 0 a 1): se echa atrás, embiste y vuelve. Son los desplazamientos de las hojas originales
function fau_empuje(u) {
	static K = [0, -1.2, -2, -1.6, -1, 1.5, 3.5, 4, 3, 2, 1, .4, 0];
	var p = clamp(u, 0, 1) * 12, i = min(11, floor(p));
	return lerp(K[i], K[i + 1], p - i);
}
/// Reloj de la criatura: avanza su ciclo, su giro y su tamaño hasta el instante t. Dibujarla dos veces en el mismo fotograma no la adelanta
function fau_reloj(e, t, r, ang, golpe) {
	var a = e[$ "_fau"];
	if (a == undefined) { a = { t: t, p: (t * 12) mod 12, v: 12, a: ang, r: r, mv: false, at: -99, ht: -99, c: undefined, g: 0, s: 0, h: 0 }; e._fau = a; }
	var dt = t - a.t; a.t = t;
	if (dt < 0 || dt > .4) { dt = 0; a.a = ang; a.r = r; if (a.at > t) a.at = -99; if (a.ht > t) a.ht = -99; }   // reaparece en pantalla o es otra partida
	var vel = e[$ "contaminated"] == true ? (e.anim == "move" ? 99 : 0) : point_distance(0, 0, e[$ "vx"] ?? 0, e[$ "vy"] ?? 0);
	a.mv = vel > (a.mv ? 7 : 16);
	// ataca cuando su espera entre ataques vuelve a empezar; las que embisten (mobChargeAI), al lanzarse y en cada golpe de contacto
	var c = e[$ "fireTimer"] ?? (e[$ "attackCd"] ?? e[$ "cd"]), g = e[$ "contactCd"] ?? 0, s = e[$ "chState"] ?? 0;
	if (c != undefined) {
		if (t - a.at >= FAU_ATAQUE && ((a.c != undefined && c > a.c + .05) || (s == 2 && a.s != 2) || g > a.g + .05)) a.at = t;
		a.c = c; a.g = g; a.s = s;
	}
	if (golpe > a.h + .01 && t - a.ht > FAU_GOLPE * .8) a.ht = t;
	a.h = golpe;
	if (dt > 0) {
		a.v += ((a.mv || t - a.at < FAU_ATAQUE ? 18 : 12) - a.v) * min(1, dt * 8);
		a.p = (a.p + a.v * dt) mod 12;
		a.a += angle_difference(radtodeg(ang), radtodeg(a.a)) * pi / 180 * (1 - exp(-16 * dt));
		a.r += (r - a.r) * (1 - exp(-7 * dt));
	}
	return a;
}
/// Pinta el cuadro i de la animación F centrado en la criatura; dx = desplazamiento hacia delante en píxeles del dibujo
function fau_cuadro(E, F, i, k, ang, dx, blanco, col = c_white, alfa = 1) {
	var j = i * 6, c = cos(ang), s = sin(ang), w = F[j + 2], h = F[j + 3], x0 = (F[j + 4] + dx - w / 2) * k, y0 = (F[j + 5] - h / 2) * k;
	if (blanco) gpu_set_fog(true, c_white, 0, 0);
	draw_sprite_general(E._s, 0, F[j], F[j + 1], w, h, x0 * c - y0 * s, x0 * s + y0 * c, k, k, -radtodeg(ang), col, col, col, col, global.cv.alpha * alfa);
	if (blanco) gpu_set_fog(false, c_white, 0, 0);
}
/// Reducido en pantalla se suaviza, para no perder píxeles sueltos (ojos, contorno); a su tamaño o ampliado, píxel nítido
function fau_fino(k) { return k * cv_scale_factor() * surface_get_width(application_surface) / max(1, view_w()) < 1; }
/// Dibuja la criatura centrada en (0,0). hit: destello de golpe (segundos que le quedan, o sí/no). ent: de quién salen el movimiento y el ataque (sin él, quieta)
function fau_dibujar(especie, etapa, r, ang, t, hit, ent = undefined) {
	var E = fau_etapa(especie, etapa); if (E == undefined) return;
	var F = E.idle, i, dx = 0, blanco = false;
	ang = ang ?? 0;
	if (ent == undefined) { i = floor(((t * 12) mod 12 + 12) mod 12); blanco = hit > 0; }
	else {
		var a = fau_reloj(ent, t, r, ang, real(hit)), u = t - a.at, q = t - a.ht;
		r = a.r; ang = round(a.a / TAU * 72) / 72 * TAU;   // de 5 en 5 grados: gira suave y el píxel no tiembla
		if (a.mv) F = E[$ "move"] ?? F;
		i = floor(a.p);
		if (u < FAU_ATAQUE) dx = fau_empuje(u / FAU_ATAQUE);
		if (q < FAU_GOLPE) { blanco = q < .08; dx -= 3 * (1 - q / FAU_GOLPE); }
	}
	i = i mod (array_length(F) div 6);
	var k = E._k * r, fino = fau_fino(k);
	if (fino) gpu_set_texfilter(true);
	fau_cuadro(E, F, i, k, ang, dx, blanco);
	if (fino) gpu_set_texfilter(false);
}

// ---------- muerte ----------
/// u de 0 a 1. Las adultas se deshacen con su hoja; las crías, que no la tienen, se apagan y se encogen
function fau_morir(especie, etapa, r, ang, u) {
	var E = fau_etapa(especie, etapa); if (E == undefined) return;
	var M = E[$ "muerte"], k = E._k * r, fino = fau_fino(k);
	if (fino) gpu_set_texfilter(true);
	if (M != undefined) fau_cuadro(E, M, min(7, floor(u * 8)), k, ang, 0, false, c_white, 1 - max(0, u - .6) * 2);
	else fau_cuadro(E, E.idle, 0, k * (1 - .25 * u), ang, 0, false, merge_colour(c_white, c_black, u * .6), 1 - u);
	if (fino) gpu_set_texfilter(false);
}
global.fau_muertes = [];
/// Deja a la criatura deshaciéndose donde cayó. e: con x, y y, si se ha dibujado antes, su reloj
function fau_muere(especie, etapa, e, r, t) {
	if (especie == "" || global.FAU_CELDAS[$ especie] == undefined) return;
	if (array_length(global.fau_muertes) > 24) array_delete(global.fau_muertes, 0, 1);
	var a = e[$ "_fau"];
	array_push(global.fau_muertes, { e: especie, s: etapa, x: e.x, y: e.y, r: a != undefined ? a.r : r, a: a != undefined ? a.a : (e[$ "angle"] ?? 0), t: t });
}
/// Etapa con la que se dibuja una mascota
function fau_etapa_de(f) {
	var s = (sget(f, "level", 0) != 0 && sget(f, "maxLevel", 0) != 0) ? petStage(f.level, f.maxLevel).id : "adult";
	return (sget(f, "domesticVariant", false) && global.FAU_CELDAS[$ f.type] != undefined && global.FAU_CELDAS[$ f.type][$ "d_adult"] != undefined) ? "d_" + s : s;
}
function fau_muertes_dibujar(t, partida) {
	var L = global.fau_muertes;
	for (var i = array_length(L) - 1; i >= 0; i--) { var m = L[i], u = (t - m.t) / FAU_MUERTE;
		if (u < 0 || u >= 1) { array_delete(L, i, 1); continue; }
		if (partida && (!isPointVisibleToAlly(m.x, m.y) || !inViewPad(m.x, m.y, m.r * 3))) continue;
		cv_save(); cv_translate(m.x, m.y - (partida ? liftAt(m.x, m.y) : 0)); fau_morir(m.e, m.s, m.r, m.a, u); cv_restore(); }
}
