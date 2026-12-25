/// scr_voces — 1.5.28: voces de la fauna salvaje y de los invasores (modules/creature-voices.js).
/// No toca la lógica: observa los mobs cada 0,1 s (vida, disparo, evolución, entrada al mapa) y decide qué voz suena.
/// Las voces son las 42 grabaciones OGG del original. GameMaker no aplica aquí el paneo ni el filtro de distancia:
/// solo el volumen según lo lejos que esté la criatura del centro de la pantalla.

global.CV = {
	hearing: { wild: 850, invader: 1100 },
	priority: { idle: 0, hurt: 1, attack: 1, alert: 2, death: 3 },
	cooldown: { idle: 900, hurt: 350, attack: 420, alert: 1400, death: 180 },
	gain: { idle: 0.3, hurt: 0.38, attack: 0.42, alert: 0.55, death: 0.6 },
	maxVoices: 4, idleMin: 1300, idleMax: 2800, sameMobIdle: 6000, invaderIdleGap: 4000
};
function cv_voice_reset() { global.cv_dir = { tracked: [], lastAt: {}, nextIdle: 0, lastInvIdle: -4000, clock: -1, acc: 0, voices: [] }; }
function cv_is_invader(m) { return m.type == "invader"; }
function cv_family(m) {
	if (cv_is_invader(m)) return sget(m, "boss", false) ? "inv_boss" : (m.radius >= 56 ? "inv_big" : "inv_small");
	if (m.behavior == "boss") return "wild_boss";
	return m.radius >= 25 ? "wild_big" : (m.radius >= 18 ? "wild_mid" : "wild_small");
}
/// Volumen según la distancia al centro de la pantalla. -1 = no se oye.
function cv_place(m) {
	var range = global.CV.hearing[$ cv_is_invader(m) ? "invader" : "wild"], d = dist(m.x, m.y, ST.camera.x, ST.camera.y);
	if (d >= range) return -1;
	return power(1 - d / range, 1.3);
}
function cv_hunting(m, p) {
	var ar = sget(m, "aggroRange", 0);
	if (p == undefined || m.behavior == "neutral" || ar == 0) return false;
	return dist(m.x, m.y, p.x, p.y) < ar * 0.8;
}
function cv_snap(m, hunting) { return { hp: m.hp, fire: sget(m, "fireTimer", 0), evo: sget(m, "evo", 0), entering: sget(m, "entering", false), hunting: hunting, idleAt: 0 }; }
function cv_event(prev, m, hunting) {
	if (m.hp <= 0) return "death";
	if (sget(m, "entering", false)) return undefined;
	if (prev.entering || sget(m, "evo", 0) > prev.evo || (hunting && !prev.hunting)) return "alert";
	if (sget(m, "fireTimer", 0) > prev.fire + 0.2) return "attack";
	if (m.hp < prev.hp - 0.5) return "hurt";
	return undefined;
}
function cv_play(fam, ev, vol, prio) {
	var D = global.cv_dir, cfg = global.audio_cfg, vv = [];
	for (var i = 0; i < array_length(D.voices); i++) if (audio_is_playing(D.voices[i])) array_push(vv, D.voices[i]);
	D.voices = vv;
	if (array_length(vv) >= global.CV.maxVoices + (prio >= 2 ? 1 : 0)) return false;
	var name = (ev == "idle" && random(1) < 0.5) ? "idle2" : ev;
	var snd = asset_get_index("snd_cv_" + fam + "_" + name);
	if (snd < 0) return false;
	array_push(D.voices, audio_play_sound(snd, 5 + prio, false, vol * cfg.sfx * cfg.master, 0, 0.94 + random(0.12)));
	return true;
}
function cv_emit(m, ev, now) {
	var D = global.cv_dir, C = global.CV, near = cv_place(m);
	if (near < 0) return false;
	var key = (cv_is_invader(m) ? "i:" : "w:") + ev;
	if (now - (D.lastAt[$ key] ?? -1000000000) < C.cooldown[$ ev]) return false;
	if (!cv_play(cv_family(m), ev, C.gain[$ ev] * near, C.priority[$ ev])) return false;
	D.lastAt[$ key] = now;
	return true;
}
function cv_idle(mobs, now) {
	var D = global.cv_dir, C = global.CV;
	if (now < D.nextIdle) return;
	D.nextIdle = now + C.idleMin + random(C.idleMax - C.idleMin);
	var resting = now - D.lastInvIdle < C.invaderIdleGap, near = [];
	for (var i = 0; i < array_length(mobs); i++) { var m = mobs[i], tr = m[$ "_cv"];
		if (m.hp > 0 && !sget(m, "entering", false) && tr != undefined && cv_place(m) >= 0 && now - tr.idleAt >= C.sameMobIdle && !(resting && cv_is_invader(m))) array_push(near, m); }
	if (array_length(near) == 0) return;
	var pick = near[irandom(array_length(near) - 1)];
	if (!cv_emit(pick, "idle", now)) return;
	pick._cv.idleAt = max(1, now);
	if (cv_is_invader(pick)) D.lastInvIdle = now;
}
/// Se llama cada fotograma desde el bucle de juego; decide cada 0,1 s.
function updateCreatureVoices(dt) {
	if (!variable_global_exists("cv_dir")) cv_voice_reset();
	var D = global.cv_dir;
	if (ST.mode != "playing" || global.audio_cfg.muted || global.selftest >= 0) { D.tracked = []; return; }
	D.acc += dt;
	if (D.acc < 0.1) return;
	D.acc = 0;
	if (ST.timeElapsed == D.clock) return;   // partida detenida: las criaturas también callan
	D.clock = ST.timeElapsed;
	var now = current_time, mobs = ST.mobs, p = runPlayer();
	if (p != undefined && p.respawnTimer > 0) p = undefined;
	var events = [], keep = [];
	for (var i = 0; i < array_length(D.tracked); i++) {
		var m = D.tracked[i], prev = m[$ "_cv"];
		if (prev == undefined) continue;
		var hunting = cv_hunting(m, p), ev = cv_event(prev, m, hunting);
		if (ev != undefined) array_push(events, { m: m, ev: ev });
		if (m.hp <= 0 || !arr_includes(mobs, m)) { m._cv = undefined; continue; }
		var ns = cv_snap(m, hunting); ns.idleAt = prev.idleAt;
		m._cv = ns; array_push(keep, m);
	}
	for (var j = 0; j < array_length(mobs); j++) if (mobs[j].hp > 0 && mobs[j][$ "_cv"] == undefined) { mobs[j]._cv = cv_snap(mobs[j], cv_hunting(mobs[j], p)); array_push(keep, mobs[j]); }
	D.tracked = keep;
	array_sort(events, function(a, b) { return global.CV.priority[$ b.ev] - global.CV.priority[$ a.ev]; });
	for (var e = 0; e < array_length(events); e++) cv_emit(events[e].m, events[e].ev, now);
	if (array_length(events) == 0 && !music_danger()) cv_idle(mobs, now);
}
