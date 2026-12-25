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
	for (var j = 0; j < array_length(ST.beacons); j++) { var bc = ST.beacons[j];
		if (bc.team == "ally" && dist(bc.x, bc.y, wx, wy) <= bc.radius) return true; }
	return false;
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
	for (var o = 0; o < array_length(ST.organs); o++) { var org = ST.organs[o];
		var ov = global.STRUCT_VISION[$ org.type] ?? 260;
		if (org.team == "ally" && ov > 0) revealFogCircle(org.x, org.y, ov); }
	for (var m = 0; m < array_length(ST.minions); m++) if (ST.minions[m].team == "ally") revealFogCircle(ST.minions[m].x, ST.minions[m].y, 175);
	for (var b = array_length(ST.beacons) - 1; b >= 0; b--) {
		var bc = ST.beacons[b];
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
			array_delete(ST.beacons, b, 1); continue;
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
	// si la Madre rival asoma un borde, se despeja entera (dibujo, minimapa y apuntado)
	var mom = ST.enemyMother;
	if (mom != undefined) {
		var see = isPointVisibleToAlly(mom.x, mom.y);
		for (var q = 0; q < 24 && !see; q++) { var qa = q / 24 * TAU; see = isPointVisibleToAlly(mom.x + cos(qa) * mom.radius * 1.1, mom.y + sin(qa) * mom.radius * 1.1); }
		if (see) revealFogCircle(mom.x, mom.y, mom.radius * 1.3);
	}
	ST.fogDirty = true;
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
		surface_reset_target();
		global.fogExpRebuild = false;
		global.fogExpCircles = [];
	}
	if (array_length(global.fogExpCircles) > 0) {
		surface_set_target(global.fogSurfExp);
		fog_draw_circles(global.fogExpCircles);
		surface_reset_target();
		global.fogExpCircles = [];
	}
	surface_set_target(global.fogSurfVis);
	draw_clear_alpha(c_black, 1);
	fog_draw_circles(global.fogCircles);
	surface_reset_target();
	surface_set_target(global.fogSurfOut);
	draw_clear_alpha(c_black, 0);
	shader_set(sh_niebla);
	texture_set_stage(shader_get_sampler_index(sh_niebla, "u_vis"), surface_get_texture(global.fogSurfVis));
	gpu_set_blendenable(false);
	draw_surface(global.fogSurfExp, 0, 0);
	gpu_set_blendenable(true);
	shader_reset();
	surface_reset_target();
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
