/// scr_territorios — Zona de los salvajes hostiles: suelo teñido y moteado alrededor de su nido (radio = alcance de detección).
/// Los círculos que se solapan se funden en una sola mancha y desaparecen al limpiar la zona. Solo es dibujo.

function territorios_dibujar(v) {
	var Z = [[], []], i, j, k;
	for (i = 0; i < array_length(ST.mobs); i++) { var m = ST.mobs[i];
		if (m.type == "invader" || (m[$ "infected"] ?? false) || m.hp <= 0 || !((m[$ "aggroRange"] ?? 0) > 0)) continue;
		var r = m.aggroRange, zx = m.homeX, zy = m.homeY;
		if (zx + r < v.x0 || zx - r > v.x1 || zy + r < v.y0 || zy - r > v.y1 || !isPointExplored(zx, zy)) continue;
		array_push(Z[m.behavior == "boss" ? 1 : 0], [zx, zy, r]); }
	if (array_length(Z[0]) + array_length(Z[1]) == 0) return;
	static uMe = shader_get_uniform(sh_territorio, "u_me"), uOt = shader_get_uniform(sh_territorio, "u_otra"), uAn = shader_get_uniform(sh_territorio, "u_antes"), uCo = shader_get_uniform(sh_territorio, "u_col");
	shader_set(sh_territorio);
	for (k = 0; k < 2; k++) { var L = Z[k], n = array_length(L);
		if (n == 0) continue;
		if (k == 0) shader_set_uniform_f(uCo, 1, .47, .314); else shader_set_uniform_f(uCo, .73, .43, 1);
		for (i = 0; i < n; i++) { var q = L[i], ot = [], an = 0;
			for (j = 0; j < n && array_length(ot) < 18; j++) { if (j == i) continue; var o = L[j];
				if (point_distance(q[0], q[1], o[0], o[1]) >= q[2] + o[2]) continue;
				array_push(ot, o[0], o[1], o[2]); if (j < i) an++; }
			while (array_length(ot) < 18) array_push(ot, 0);
			shader_set_uniform_f(uMe, q[0], q[1], q[2]); shader_set_uniform_f_array(uOt, ot); shader_set_uniform_f(uAn, an, 0);
			var x0 = max(q[0] - q[2] - 4, v.x0), y0 = max(q[1] - q[2] - 4, v.y0), x1 = min(q[0] + q[2] + 4, v.x1), y1 = min(q[1] + q[2] + 4, v.y1);
			draw_primitive_begin(pr_trianglestrip); draw_vertex(x0, y0); draw_vertex(x1, y0); draw_vertex(x0, y1); draw_vertex(x1, y1); draw_primitive_end(); } }
	shader_reset();
}

// ---------- altura de los disparos ----------
#macro SHOT_DROP_SEC .45
/// El disparo sale desde la altura a la que está quien dispara (encima de una pieza, saltando o flotando) y baja en su primer tramo
function shot_height(b) {
	if (b[$ "z0"] == undefined) {
		var o = arr_find_by(ST.agents, "id", b[$ "ownerId"]);
		b.z0 = (o != undefined && point_distance(b.x, b.y, o.x, o.y) <= o.radius + 60) ? (o[$ "_z"] ?? 0) : 0; b.life0 = b.life;
	}
	return b.z0 > 0 ? b.z0 * max(0, 1 - (b.life0 - b.life) / SHOT_DROP_SEC) : 0;
}
