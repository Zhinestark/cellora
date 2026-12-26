/// scr_audio — Sonido del juego (bloque cl-sound-v3 del original):
/// efectos con anti-fatiga (enfriamiento por sonido, tope de voces), música con fundidos
/// y cambio a la pista de combate tras 3 s de peligro (vuelve tras 14 s de calma, mínimo 25 s por pista).

function audio_iniciar() {
	global.audio_cfg = { master: 0.7, music: 0.5, sfx: 0.9, muted: false };
	var raw = archivo_leer_texto("audio.json");
	if (raw != "") { try { struct_merge(global.audio_cfg, json_parse(raw)); } catch (e) {} }
	global.SFX = {
		dmg: snd_fx_01_dano_recibido, build: snd_fx_02_construccion_completada, bio: snd_fx_03_recoger_biomasa, hit: snd_fx_04_rechazo_impacto,
		hunter: snd_hab_01_cazador_impulso, harv: snd_hab_02_recolector_absorcion, scout: snd_hab_03_explorador_baliza, eng: snd_hab_04_ingeniero_mecanismo,
		btn: snd_ui_01_boton_suave, open: snd_ui_02_abrir_menu, close: snd_ui_03_cerrar_menu, sel: snd_ui_04_seleccionar, buy: snd_ui_05_compra_confirmada,
		err: snd_ui_06_error_sin_recursos, note: snd_ui_07_notificacion, lvl: snd_ui_08_subir_nivel, evo: snd_ui_09_evolucion_mascota,
		chest: snd_ui_10_abrir_cofre, rare: snd_ui_11_recompensa_rara
	};
	global.MUSIC = {
		lobby: { snd: mus_lobby, gain: -4.5 }, habitat: { snd: mus_habitat, gain: -4.8 }, intro: { snd: mus_intro, gain: -3.1 },
		explore: { snd: mus_explore, gain: -5.5 }, combat: { snd: mus_combat, gain: -3.0 }
	};
	global.aud_dying = [];
	global.aud = { lastAt: {}, recent: [], voices: [], soft: undefined, active: undefined, lastSwitch: 0,
		dangerSince: 0, calmSince: 0, combat: false, overAt: 0, duckUntil: 0, duckDb: 0, tickT: 0, starting: false, sup: false };
	// "soplido" del disparo: ruido corto sintetizado (no existe en el paquete de sonidos)
	var sr = 44100, n = floor(sr * 0.07);
	var b = buffer_create(n * 2, buffer_fixed, 2);
	var lp = 0;
	for (var i = 0; i < n; i++) {
		var t = i / sr;
		lp += ((random(2) - 1) - lp) * 0.2;
		var v = lp * exp(-t / 0.014) * min(1, t / 0.003) * 1.5;
		buffer_write(b, buffer_s16, clamp(round(v * 32767), -32768, 32767));
	}
	global.snd_puff = audio_create_buffer_sound(b, buffer_s16, sr, 0, n * 2, audio_mono);
	global.snd_puff_buf = b;
	if (global.audio_cfg.muted) audio_master_gain(0);
}
function audio_guardar_cfg() { if (global.selftest < 0) archivo_guardar_texto("audio.json", json_stringify(global.audio_cfg)); }
function dB(d) { return power(10, d / 20); }

/// Reproduce un efecto: o = { gain, cd, jit, key, prio, rate, delay, duck, hold }
function sfx_raw(snd, o) {
	var cfg = global.audio_cfg, A = global.aud;
	if (cfg.muted || snd == undefined) return false;
	var now = current_time, key = o[$ "key"] ?? string(snd), prio = o[$ "prio"] ?? 0;
	var cd = o[$ "cd"] ?? 80;
	var la = A.lastAt[$ key];
	if (la != undefined && now - la < cd) return false;
	var rc = [];
	for (var i = 0; i < array_length(A.recent); i++) if (now - A.recent[i] < 1000) array_push(rc, A.recent[i]);
	A.recent = rc;
	var vv = [];
	for (var j = 0; j < array_length(A.voices); j++) if (audio_is_playing(A.voices[j])) array_push(vv, A.voices[j]);
	A.voices = vv;
	var voices = array_length(vv);
	if (voices >= 12 || (prio < 2 && (voices >= 7 || array_length(rc) >= 6))) return false;
	if (prio >= 1) A.soft = undefined;
	var jit = o[$ "jit"] ?? 0.035;
	var pitch = (o[$ "rate"] ?? 1) * (1 + random_range(-1, 1) * jit);
	var g = (o[$ "gain"] ?? 1) * dB(random_range(-0.8, 0.8)) * cfg.sfx * cfg.master;
	var inst = audio_play_sound(snd, 10 + prio, false, g, 0, pitch);
	array_push(A.voices, inst);
	A.lastAt[$ key] = now; array_push(A.recent, now);
	var dk = o[$ "duck"];
	if (dk != undefined) { A.duckDb = dk; A.duckUntil = now + (o[$ "hold"] ?? 0.5) * 1000; }
	return true;
}
function sfx_soft(snd, o) { global.aud.soft = { snd: snd, o: o, at: current_time + 55 }; }

/// Eventos de sonido con el mismo nombre que en el original (audio.shoot(), audio.pickup()...)
function sfx_play(ev, kind = undefined) {
	var S = global.SFX, inMatch = global.state.mode == "playing", A = global.aud;
	switch (ev) {
		case "click": sfx_soft(S.btn, { gain: .55, cd: 50, jit: .05 }); break;
		case "tab": sfx_raw(S.sel, { gain: .6, cd: 80 }); break;
		case "error": sfx_raw(S.err, { gain: .7, cd: 450, jit: .02, key: "bad" }); break;
		case "toast": sfx_soft(S.note, { gain: .5, cd: 1300 }); break;
		case "levelUp": sfx_raw(S.lvl, { gain: .9, cd: 700, prio: 2, duck: -4, hold: .7 }); break;
		case "start": sfx_raw(S.open, { gain: .7, cd: 600, prio: 1 }); break;
		case "hurt": if (inMatch) sfx_raw(S.dmg, { gain: .75, cd: 500, jit: .05, prio: 1 }); break;
		case "ready": sfx_soft(S.btn, { gain: .5, rate: 1.5, cd: 400, key: "ready" }); break;
		case "heartbeat": sfx_raw(S.hit, { gain: .3, rate: .8, cd: 850, jit: .02, key: "hb" }); break;
		case "victory": sfx_raw(S.rare, { gain: 1, cd: 400, prio: 2, duck: -8, hold: 1.8, key: "end" }); break;
		case "defeat": sfx_raw(S.err, { gain: .85, rate: .72, cd: 400, prio: 2, duck: -8, hold: 1.5, key: "end" }); sfx_raw(S.hit, { gain: .6, rate: .8, cd: 400, prio: 2, key: "end2" }); break;
		case "shoot": sfx_raw(global.snd_puff, { gain: .17, cd: 280, jit: .12, key: "shoot" }); break;
		case "pickup": if (inMatch) sfx_raw(S.bio, { gain: .45, cd: 140, jit: .06 }); else sfx_raw(S.sel, { gain: .6, cd: 70, prio: 1 }); break;
		case "deposit": if (inMatch) sfx_raw(S.bio, { gain: .55, rate: 1.25, cd: 200, jit: .04, key: "dep" }); else sfx_raw(S.buy, { gain: .6, cd: 200, prio: 1 }); break;
		case "built": sfx_raw(S.build, { gain: .8, cd: 250, prio: 1 }); break;
		case "mech": sfx_raw(S.eng, { gain: .6, cd: 500, prio: 1 }); break;
		case "skill":
			if (A.starting) break;
			if (kind == "scout") sfx_raw(S.scout, { gain: .8, cd: 300, prio: 1 });
			else if (kind == "harvester") sfx_raw(S.harv, { gain: .8, cd: 300, prio: 1 });
			else if (kind == "hunter") sfx_raw(S.hunter, { gain: .85, cd: 300, prio: 1 });
			else sfx_raw(S.hunter, { gain: .55, rate: 1.12, cd: 300, prio: 1, key: "skillgen" });
			break;
		// 1.9.66: chasquido húmedo del virus al recibir daño y al lisarse (el original los sintetiza; aquí, el soplo grave)
		case "virusHit": if (inMatch) sfx_raw(global.snd_puff, { gain: .42, rate: 1.35, cd: 90, jit: .14, key: "vhit" }); break;
		case "virusPop": if (inMatch) sfx_raw(global.snd_puff, { gain: .7, rate: .7, cd: 120, jit: .1, prio: 1, key: "vpop" }); break;
		case "dash": sfx_raw(S.hunter, { gain: .4, rate: 1.4, cd: 600, key: "dash" }); break;
		case "bounce": if (inMatch) sfx_raw(S.hit, { gain: .4, cd: 400, jit: .06 }); else sfx_raw(S.sel, { gain: .55, cd: 80, prio: 1 }); break;
		case "win": if (A.sup) break; sfx_raw(S.buy, { gain: inMatch ? .5 : .75, cd: inMatch ? 700 : 200, prio: 1 }); break;
		case "lose": if (!A.sup) sfx_raw(S.err, { gain: .65, cd: 450, jit: .02, prio: 1, key: "bad" }); break;
		case "evolve": sfx_raw(S.evo, { gain: 1, cd: 800, prio: 2, duck: -5, hold: 1 }); break;
		case "chestDrop": sfx_raw(S.hit, { gain: .5, rate: .75, cd: 300, prio: 1, key: "cdrop" }); break;
		case "cardReveal":   // kind = [rareza, esNuevo]
			var cri = is_array(kind) ? kind[0] : 0, cnew = is_array(kind) ? kind[1] : false;
			if (cri >= 2 || cnew) sfx_raw(S.rare, { gain: cri == 3 ? 1 : .8, cd: 700, prio: 2, duck: -3, hold: .6, key: "crare" });
			else sfx_raw(S.sel, { gain: .5, rate: 1 + cri * .08, cd: 110, prio: 1, key: "ccard" });
			break;
		case "chestOpen": sfx_raw(S.chest, { gain: .9, cd: 400, prio: 2, duck: -5, hold: .9, key: "copen" }); break;
		case "menuOpen": case "treeOpen": sfx_raw(S.open, { gain: .55, cd: 250, prio: 1, key: "menu" }); break;
		case "menuClose": sfx_raw(S.close, { gain: .5, cd: 250, prio: 1, key: "menu" }); break;
		case "treeTick": sfx_raw(S.sel, { gain: .45, cd: 80 }); break;
		case "upgrade": sfx_raw(S.buy, { gain: .7, cd: 150, prio: 1 }); break;
		case "maxRank": sfx_raw(S.lvl, { gain: .8, cd: 500, prio: 2, duck: -3, hold: .6 }); break;
	}
}

// ---------- música ----------
function music_fades(from, to) {
	if (from == undefined) return [0, 1.6];
	if (to == "combat") return [1.4, 1.2];
	if (from == "combat") return [3.5, 3];
	if (to == "intro" || from == "intro") return [1.6, 1.6];
	return [2.2, 2.2];
}
function music_danger() {
	var st = global.state, am = st.allyMother, em = st.enemyMother, p = runPlayer();
	var foe = false;
	if (p != undefined) for (var i = 0; i < array_length(st.agents); i++) { var a = st.agents[i]; if (a.team != "ally" && a.respawnTimer <= 0 && point_distance(a.x, a.y, p.x, p.y) < 520) { foe = true; break; } }
	return foe || (p != undefined && p.hp > 0 && p.hp < p.maxHp * .3) || (am != undefined && am.stage >= 4) || (em != undefined && em.stage >= 4);
}
function music_desired() {
	var A = global.aud, m = global.state.mode, now = current_time;
	if (global.portada.on) return [undefined, 0];   // la portada lleva su propia música
	if (m != "gameover") A.overAt = 0;
	if (m == "playing") {
		if (global.tut.active) { A.combat = false; return ["intro", 1]; }
		var d = music_danger(), dwell = now - A.lastSwitch;
		if (d) { A.calmSince = 0; if (A.dangerSince == 0) A.dangerSince = now; } else { A.dangerSince = 0; if (A.calmSince == 0) A.calmSince = now; }
		if (!A.combat && d && now - A.dangerSince > 3000 && dwell > 25000) A.combat = true;
		else if (A.combat && !d && now - A.calmSince > 14000 && dwell > 25000) A.combat = false;
		return [A.combat ? "combat" : "explore", 1];
	}
	A.combat = false; A.dangerSince = 0; A.calmSince = 0;
	if (m == "gameover") { if (A.overAt == 0) A.overAt = now; return (now - A.overAt < 2400) ? [undefined, 0] : ["lobby", .55]; }
	if (m == "intro") return ["intro", 1];
	return [global.state.habitatMode ? "habitat" : "lobby", 1];
}
function music_target_gain(tr) {
	var cfg = global.audio_cfg;
	if (cfg.muted) return 0;
	var dk = (current_time < global.aud.duckUntil) ? dB(global.aud.duckDb) : 1;
	return tr.base * tr.lvl * cfg.music * cfg.master * dk;
}
function audio_paso() {
	var A = global.aud;
	if (A.soft != undefined && current_time >= A.soft.at) { var s = A.soft; A.soft = undefined; sfx_raw(s.snd, s.o); }
	A.tickT -= delta_time / 1000000;
	if (A.tickT > 0) return;
	A.tickT = 0.4;
	var want = music_desired(), key = want[0], lvl = want[1];
	if (key == undefined) { if (A.active != undefined) { audio_sound_gain(A.active.inst, 0, 1200); A.active.dying = true; A.active = undefined; } return; }
	if (A.active == undefined || A.active.key != key) {
		var old = A.active, f = music_fades(old != undefined ? old.key : undefined, key);
		var M = global.MUSIC[$ key];
		var tr = { key: key, base: dB(M.gain), lvl: lvl, inst: -1 };
		tr.inst = audio_play_sound(M.snd, 1, true, 0);
		audio_sound_gain(tr.inst, music_target_gain(tr), f[1] * 1000);
		if (old != undefined) { audio_sound_gain(old.inst, 0, max(10, f[0] * 1000)); array_push(global.aud_dying, { inst: old.inst, t: current_time + f[0] * 1000 + 300 }); }
		A.active = tr; A.lastSwitch = current_time;
		return;
	}
	A.active.lvl = lvl;
	audio_sound_gain(A.active.inst, music_target_gain(A.active), 600);
	// limpiar pistas que terminaron su fundido
	for (var i = array_length(global.aud_dying) - 1; i >= 0; i--) if (current_time > global.aud_dying[i].t) { audio_stop_sound(global.aud_dying[i].inst); array_delete(global.aud_dying, i, 1); }
}
/// Silenciar / activar el sonido (botón del HUD y tecla M), como el botón 🔊 del original
function audio_toggle_mute() {
	var cfg = global.audio_cfg;
	cfg.muted = !cfg.muted;
	audio_master_gain(cfg.muted ? 0 : 1);
	audio_guardar_cfg();
}
