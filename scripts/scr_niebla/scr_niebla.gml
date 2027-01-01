/// scr_niebla — Niebla de guerra (rejilla de 96x96 celdas, igual que el original).
/// La lógica usa dos ds_grid (explorado / visible); el dibujo, dos máscaras de 96x96 que se
/// combinan con sh_niebla y se estiran sobre el mundo con filtrado suave, como el canvas del original.

function fog_init() {
	var G = global.FOG_GRID;
	global.fogExp = ds_grid_create(G, G);
	global.fogVis = ds_grid_create(G, G);
	global.fogCircles = [];          // círculos revelados este fotograma (para las máscaras)
	global.fogExpCircles = [];       // círculos que aún no se han pintado en la máscara de explorado
	global.fogSurfExp = -1; global.fogSurfVis = -1; global.fogSurfOut = -1;
	global.fogExpRebuild = true;
}
function resetFogOfWar() {
	ds_grid_clear(global.fogExp, 0);
	ds_grid_clear(global.fogVis, 0);
	global.fogExpCircles = [];
	global.fogExpRebuild = true;
}
function revealFogCircle(wx, wy, radius) {
	var cs = global.FOG_CELL_SIZE;
	var gx = wx / cs - 0.5, gy = wy / cs - 0.5, r = radius / cs;
	var e = global.fogExp;
	var before = ds_grid_get_disk_sum(e, gx, gy, r);
	ds_grid_set_disk(e, gx, gy, r, 1);
	var after = ds_grid_get_disk_sum(e, gx, gy, r);
	if (after > before) ST._fogNew += after - before;
	ds_grid_set_disk(global.fogVis, gx, gy, r, 1);
	array_push(global.fogCircles, gx, gy, r);
	if (after > before) array_push(global.fogExpCircles, gx, gy, r);
}
function isPointVisibleToAlly(wx, wy) {
	var G = global.FOG_GRID, cs = global.FOG_CELL_SIZE;
	var gx = clamp(floor(wx / cs), 0, G - 1), gy = clamp(floor(wy / cs), 0, G - 1);
	return global.fogVis[# gx, gy] == 1;
}
function isPointExplored(wx, wy) {
	var G = global.FOG_GRID, cs = global.FOG_CELL_SIZE;
	return global.fogExp[# clamp(floor(wx / cs), 0, G - 1), clamp(floor(wy / cs), 0, G - 1)] == 1;
}
function isPointSeenByScout(wx, wy) {
	var ag = ST.agents;
	for (var i = 0; i < array_length(ag); i++) { var a = ag[i];
		if (a.team != "ally" || a.role != "scout" || a.respawnTimer > 0) continue;
		if (dist(a.x, a.y, wx, wy) <= a.visionRadius) return true; }
	for (var j = 0, _q1 = ST.beacons; j < array_length(_q1); j++) { var bc = _q1[j];
		if (bc.team == "ally" && dist(bc.x, bc.y, wx, wy) <= bc.radius) return true; }
	return false;
}
/// Despeja la vista alrededor de un punto sin darlo por explorado (no cuenta como exploración)
function fog_destapa(wx, wy, radius) {
	if (isPointVisibleToAlly(wx, wy)) return;   // ya se ve: en un grupo basta con el claro del de al lado
	var cs = global.FOG_CELL_SIZE, gx = wx / cs - 0.5, gy = wy / cs - 0.5, r = max(100, radius) / cs;
	ds_grid_set_disk(global.fogVis, gx, gy, r, 1);
	array_push(global.fogCircles, gx, gy, r);
}
/// Nada te ataca desde la niebla sin verse: quien te persigue, te tiene a tiro o te acaba de herir queda a la vista, y también lo que te dispara.
/// Hay criaturas que alcanzan más lejos (300-800) que tu círculo de visión (330-370)
function fog_atacantes() {
	var p = runPlayer(), t = ST.timeElapsed, L, i, e, d;
	if (p == undefined || p.respawnTimer > 0) return;
	L = ST.bullets;   // los disparos que vienen hacia ti, y el rival que los lanzó mientras vuelan y un segundo más
	for (i = 0; i < array_length(L); i++) { e = L[i]; if (e.team == "ally") continue;
		var dx = p.x - e.x, dy = p.y - e.y, v = max(1, point_distance(0, 0, e.vx, e.vy)), av = (dx * e.vx + dy * e.vy) / v;
		if (av <= -p.radius || av > 800 || abs(dx * e.vy - dy * e.vx) / v > p.radius + 60 + max(0, av) * .35) continue;   // margen: puedes cruzarte en su camino
		fog_destapa(e.x, e.y, 0);
		d = agent_by_id(e.ownerId); if (d != undefined) d._alJug = max(d[$ "_alJug"] ?? -9, t + 1);
		if (av > 0 && av < v * e.life + p.radius && abs(dx * e.vy - dy * e.vx) / v < p.radius + e.radius + 20) flecha_ataca(d ?? e[$ "src"]); }   // va a darte: avisa desde el disparo
	L = ST.mobs;
	for (i = 0; i < array_length(L); i++) { e = L[i]; if (e.hp > 0 && !e.entering && t - (e[$ "_alJug"] ?? -9) < .3) fog_destapa(e.x, e.y, e.radius + 60); }
	L = ST.agents;
	for (i = 0; i < array_length(L); i++) { e = L[i]; if (e.team == "ally" || e.respawnTimer > 0) continue;
		d = dist(e.x, e.y, p.x, p.y);
		if (t < (e[$ "_alJug"] ?? -9) || (d < 640 && e._if && abs(angle_difference(radtodeg(e.angle), radtodeg(arctan2(p.y - e.y, p.x - e.x)))) < 12)) fog_destapa(e.x, e.y, e.radius + 60); }
	L = ST.minions;
	for (i = 0; i < array_length(L); i++) { e = L[i]; if (e.team != "ally" && e.hp > 0 && dist(e.x, e.y, p.x, p.y) < 290) fog_destapa(e.x, e.y, 0); }
	L = ST.contaminados;
	if (is_array(L)) for (i = 0; i < array_length(L); i++) { e = L[i]; if (!e.dead && dist(e.x, e.y, p.x, p.y) < global.CONT_CFG.aggro + p.radius) fog_destapa(e.x, e.y, e.radius + 60); }
	L = ST.organs;
	for (i = 0; i < array_length(L); i++) { e = L[i]; if (e.team == "ally" || e.type != "turret" || e.hp <= 0) continue;
		d = dist(e.x, e.y, p.x, p.y);
		if (d < (sget(e, "guardian", false) ? global.SPECIAL_BUILDS.heavy.range : 340) * org_range(e) || (d < 640 && sget(e, "aggroT", 0) > 0 && e.aggroId == p.id)) fog_destapa(e.x, e.y, 110); }
	e = ST.enemyMother;
	if (e != undefined && e.hp > 0 && dist(e.x, e.y, p.x, p.y) < e.radius + 580) fog_destapa(e.x, e.y, e.radius * 1.3);
}
function updateFogOfWar(dt) {
	var tm = ST.tacticalMarkers;
	for (var t = array_length(tm) - 1; t >= 0; t--) { tm[t].life -= dt; if (tm[t].life <= 0) array_delete(tm, t, 1); }
	ds_grid_clear(global.fogVis, 0);
	global.fogCircles = [];
	if (ST.allyMother != undefined) revealFogCircle(ST.allyMother.x, ST.allyMother.y, ST.allyMother.radius + 350);
	var ag = ST.agents;
	for (var i = 0; i < array_length(ag); i++) { var a = ag[i];
		if (a.team == "ally" && a.respawnTimer <= 0) {
			var f0 = ST._fogNew;
			revealFogCircle(a.x, a.y, a.visionRadius);
			if (a.isPlayer) runFogXp(ST._fogNew - f0);
		}
	}
	for (var o = 0, _q2 = ST.organs; o < array_length(_q2); o++) { var org = _q2[o];
		var ov = global.STRUCT_VISION[$ org.type] ?? 260;
		if (org.team == "ally" && ov > 0) revealFogCircle(org.x, org.y, ov); }
	for (var m = 0, _q3 = ST.minions; m < array_length(_q3); m++) if (_q3[m].team == "ally") revealFogCircle(_q3[m].x, _q3[m].y, 175);
	for (var _q4 = ST.beacons, b = array_length(_q4) - 1; b >= 0; b--) {
		var bc = _q4[b];
		bc.life -= dt; bc.pulse += dt * 4.5;
		if (bc.hitFlash > 0) bc.hitFlash = max(0, bc.hitFlash - dt);
		if (bc.alert > 0) bc.alert = max(0, bc.alert - dt);
		if (bc.pingCd > 0) bc.pingCd = max(0, bc.pingCd - dt);
		// Guardia: se cierra al recibir daño y se abre tras 0,8 s sin golpes
		var tNow = ST.timeElapsed, hp0 = bc[$ "_hp"];
		if (hp0 != undefined && bc.hp < hp0) { bc._hit = tNow; if (!sget(bc, "closed", false)) { bc.closed = true; bc._cl = tNow; } }
		else if (sget(bc, "closed", false) && tNow - bc._hit >= 0.8) { bc.closed = false; bc._op = tNow; }
		bc._hp = bc.hp;
		patrolBeacon(bc, dt);
		if (bc.life <= 0 || bc.hp <= 0) {
			var bpx = bc[$ "px"] ?? bc.x, bpy = bc[$ "py"] ?? bc.y;
			if (bc.hp <= 0) {
				dieLikeMob(bpx, bpy, bc.team == "enemy" ? "#ff576d" : "#4fc1ee", 18, global.ROLE_TUNING.scout.dropMass);
				if (bc.team == "ally" || isPointVisibleToAlly(bc.x, bc.y)) addFloatingText(bc.x, bc.y - 24, "¡BALIZA DESTRUIDA!", "#ff576d");
			} else spawnParticles(bpx, bpy, "#a0589f", 8, 100);   // se agotó: no suelta masa
			array_delete(_q4, b, 1); continue;
		}
		if (bc.team == "ally") {
			var f1 = ST._fogNew;
			revealFogCircle(bc.x, bc.y, bc.radius);
			if (bc.ownerId == "player") runFogXp(ST._fogNew - f1);
			if (bc.pingCd <= 0) {
				var foe = false;
				for (var k = 0; k < array_length(ag); k++) { var oo = ag[k]; if (oo.team != "ally" && oo.respawnTimer <= 0 && dist(oo.x, oo.y, bc.x, bc.y) <= bc.radius) { foe = true; break; } }
				if (foe) {
					bc.pingCd = global.ROLE_TUNING.scout.pingCd; bc.alert = 3.0;
					addFloatingText(bc.x, bc.y - 30, "¡ENEMIGO DETECTADO!", "#ff576d");
					if (bc.ownerId == "player") gainXp(runPlayer(), global.RUN_TUNING.xp.scout.ping, "scout");
				}
			}
		}
	}
	fog_atacantes();
	// si la Madre rival asoma un borde, se despeja entera (dibujo, minimapa y apuntado)
	var mom = ST.enemyMother;
	if (mom != undefined) {
		var see = isPointVisibleToAlly(mom.x, mom.y);
		for (var q = 0; q < 24 && !see; q++) { var qa = q / 24 * TAU; see = isPointVisibleToAlly(mom.x + cos(qa) * mom.radius * 1.1, mom.y + sin(qa) * mom.radius * 1.1); }
		if (see) revealFogCircle(mom.x, mom.y, mom.radius * 1.3);
	}
}

/// Prepara la textura de niebla (96x96) a partir de las máscaras
function fog_build_surface() {
	var G = global.FOG_GRID;
	if (!surface_exists(global.fogSurfExp)) { global.fogSurfExp = surface_create(G, G); global.fogExpRebuild = true; }
	if (!surface_exists(global.fogSurfVis)) global.fogSurfVis = surface_create(G, G);
	if (!surface_exists(global.fogSurfOut)) global.fogSurfOut = surface_create(G, G);
	var wm = matrix_get(matrix_world);
	matrix_set(matrix_world, matrix_build_identity());
	gpu_set_blendmode(bm_normal);
	if (global.fogExpRebuild) {
		// Reconstrucción completa desde la rejilla (solo al empezar o si la GPU perdió la superficie)
		surface_set_target(global.fogSurfExp);
		draw_clear_alpha(c_black, 1);
		for (var yy = 0; yy < G; yy++) for (var xx = 0; xx < G; xx++) if (global.fogExp[# xx, yy] == 1) draw_point_color(xx, yy, c_white);
		lienzo_soltar();
		global.fogExpRebuild = false;
		global.fogExpCircles = [];
	}
	if (array_length(global.fogExpCircles) > 0) {
		surface_set_target(global.fogSurfExp);
		fog_draw_circles(global.fogExpCircles);
		lienzo_soltar();
		global.fogExpCircles = [];
	}
	surface_set_target(global.fogSurfVis);
	draw_clear_alpha(c_black, 1);
	fog_draw_circles(global.fogCircles);
	lienzo_soltar();
	surface_set_target(global.fogSurfOut);
	draw_clear_alpha(c_black, 0);
	shader_set(sh_niebla);
	texture_set_stage(shader_get_sampler_index(sh_niebla, "u_vis"), surface_get_texture(global.fogSurfVis));
	gpu_set_blendenable(false);
	draw_surface(global.fogSurfExp, 0, 0);
	gpu_set_blendenable(true);
	shader_reset();
	lienzo_soltar();
	matrix_set(matrix_world, wm);
}
function fog_draw_circles(arr) {
	draw_set_color(c_white);
	for (var i = 0; i < array_length(arr); i += 3) {
		var gx = arr[i], gy = arr[i + 1], r = arr[i + 2];
		// celdas cuyo centro cae dentro del radio: centro de la celda (cx,cy) = píxel (cx+0.5)
		draw_circle(gx + 0.5, gy + 0.5, r + 0.25, false);
	}
}
