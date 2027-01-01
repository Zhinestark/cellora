/// scr_territorios — Altura de los disparos.
/// El suelo de las zonas de criaturas va en sh_suelo: el mismo suelo con otro tono que se desvanece, sin borde.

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
