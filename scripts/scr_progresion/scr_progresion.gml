/// scr_progresion — 1.5.37-1.9.x: nivel de personaje, sinergia personaje + rol, economía central,
/// recompensas de partida (rewards.js), misiones diarias que rotan, logros ampliados y misiones extra de rol.

// ---------- personajes ----------
function kitOf(race) { var r = global.RACES[$ race]; return (r != undefined && r[$ "kit"] != undefined) ? r.kit : race; }
function raceSynergy(raceId, roleId) { var s = global.RACE_SYNERGY[$ raceId]; return (s != undefined) ? s[$ roleId] : undefined; }
function raceSynergyText(raceId, roleId) {
	var sy = raceSynergy(raceId, roleId);
	if (sy == undefined) return "";
	var k = struct_get_names(sy), parts = [];
	for (var i = 0; i < array_length(k); i++) {
		var n = k[i];
		if (n == "cd") array_push(parts, "habilidad racial recarga −" + string(round((1 - sy.cd) * 100)) + "%");
		else if (n == "rate") array_push(parts, "dispara +" + string(round((1 / sy.rate - 1) * 100)) + "% más rápido");
		else array_push(parts, "+" + string(round((sy[$ n] - 1) * 100)) + "% " + global.SYN_NAMES[$ n]);
	}
	return string_join_ext(" · ", parts);
}
function syn_get(sy, k) { return (sy == undefined || sy[$ k] == undefined) ? 1 : sy[$ k]; }
function unlockNeed() {
	var C = global.CARD_UNLOCKS;
	return C[clamp(array_length(PF.unlockedRaces) - 1, 0, array_length(C) - 1)];
}
function raceCardsOf(rid) { return sget(PF.raceCards, rid, 0); }
function raceLevel(rid) {
	var v = (PF != undefined && is_struct(PF.raceLv)) ? sget(PF.raceLv, rid, 1) : 1;
	if (!is_numeric(v)) return 1;
	return clamp(floor(v), 1, global.RACE_LV_MAX);
}
/// Multiplicador acumulado de "hp" | "dmg" | "cargo" para un personaje a cierto nivel
function raceLvMult(rid, stat, lvl = undefined) {
	if (lvl == undefined) lvl = raceLevel(rid);
	var t = global.RACE_LV_STATS[$ rid] ?? ["hp", "dmg"], m = 1;
	for (var l = 3; l <= min(4, lvl); l++) if (t[l - 3] == stat) m += global.RACE_LV_BONUS[$ stat];
	return m;
}
function raceLevelUp(rid) {
	var R = global.RACES[$ rid];
	if (R == undefined) return false;
	var lv = raceLevel(rid);
	if (lv >= global.RACE_LV_MAX) return false;
	var cost = global.RACE_LV_COST[$ string(lv + 1)];
	if (PF.dna < cost) { sfx_play("lose"); pushToast("Te faltan " + string(cost - PF.dna) + " ADN para subir a nivel " + string(lv + 1) + "."); return false; }
	var need = global.RACE_LV_CARDS[$ string(lv + 1)];
	if (raceCardsOf(rid) < need) { sfx_play("lose"); pushToast("Te faltan " + string(need - raceCardsOf(rid)) + " cartas de " + R.name + ". Salen en los cofres de CRIATURAS."); return false; }
	if (!ecoSpend("dna", cost, "race-level")) return false;
	PF.raceCards[$ rid] = raceCardsOf(rid) - need;
	if (lv + 1 >= global.RACE_LV_MAX && PF.raceCards[$ rid] > 0) {
		var extra = PF.raceCards[$ rid] * global.CARD_DNA;
		ecoGrant("dna", extra, "spare-cards"); pushToast("Cartas sobrantes: +" + string(extra) + " ADN."); PF.raceCards[$ rid] = 0;
	}
	PF.raceLv[$ rid] = lv + 1; saveProfile(); sfx_play("win");
	pushToast(R.name + " sube a nivel " + string(lv + 1) + ".");
	return true;
}

// ---------- economía central (1.6.0) ----------
function ecoGrant(c, a, source = "") { if (!(a > 0)) return; PF[$ c] = min(1000000000, PF[$ c] + round(a)); }
function ecoSpend(c, a, source = "") {
	if (!(a > 0)) return true;
	if (PF[$ c] < a) return false;
	PF[$ c] -= a; return true;
}

// ---------- recompensas (modules/rewards.js) ----------
global.REWARD_DIFF = {
	normal: { mult: 1, gems: 5, chest: 0 }, hard: { mult: 1.5, gems: 8, chest: 0 },
	nightmare: { mult: 2.2, gems: 12, chest: 2 }, extinction: { mult: 3, gems: 17, chest: 2 }
};
#macro HABITAT_DAILY_DNA 300
function matchReward(outcome, difficulty, kills, biomass, bounty) {
	var tier = global.REWARD_DIFF[$ difficulty] ?? global.REWARD_DIFF.normal;
	var share = outcome == "win" ? 1 : (outcome == "draw" ? 1 / 3 : 0);
	var perf = min(100, kills * 6 + biomass * 0.1 + bounty);
	return { dna: round((150 + perf) * tier.mult * share), gems: round(tier.gems * share), xp: round(100 * tier.mult * share),
		chest: outcome == "win" ? tier.chest : undefined };
}
function dayKey() {
	var d = date_current_datetime();
	var f = function(n) { return (n < 10 ? "0" : "") + string(n); };
	return string(date_get_year(d)) + "-" + f(date_get_month(d)) + "-" + f(date_get_day(d));
}
global.DAILY_SLOTS = [
	[{ id: "q_bio", title: "Deposita 250 de biomasa", target: 250 }, { id: "q_pick", title: "Recoge 200 de biomasa del suelo", target: 200 }],
	[{ id: "q_kills", title: "Elimina 10 microbios rivales", target: 10 }, { id: "q_defend", title: "Derrota 6 amenazas cerca de un aliado o tu Madre", target: 6 }],
	[{ id: "q_organs", title: "Usa 3 veces las habilidades de tu rol", target: 3 }, { id: "q_explore", title: "Descubre 150 zonas del mapa", target: 150 }]
];
function rotateQuest(q, today) {
	var S = global.DAILY_SLOTS, slot = -1;
	for (var i = 0; i < array_length(S) && slot < 0; i++) for (var j = 0; j < 2; j++) if (S[i][j].id == q.id) slot = i;
	if (slot < 0) return;
	var yy = real(string_copy(today, 1, 4)), m = real(string_copy(today, 6, 2)), dd = real(string_copy(today, 9, 2));
	var day = round(date_create_datetime(yy, m, dd, 0, 0, 0)) - 25569;   // días desde 1970-01-01 (como Date.UTC / 86400000)
	var v = S[slot][(day + slot) mod 2];
	q.id = v.id; q.title = v.title; q.target = v.target;
}
function resetDailyQuests(p, today = undefined) {
	if (today == undefined) today = dayKey();
	if (!is_array(p.quests)) return false;
	var qd = sget(p, "questDay", "");
	if (is_string(qd) && qd != "" && qd >= today) return false;
	for (var i = 0; i < array_length(p.quests); i++) { var q = p.quests[i];
		if (q.claimed || q.progress < q.target) { rotateQuest(q, today); q.progress = 0; q.claimed = false; } }
	p.questDay = today;
	return true;
}
function refreshDailyQuests() { if (resetDailyQuests(PF)) saveProfile(); }
function habitatBounty(amount) {
	var today = dayKey(), s = sget(PF, "habitatLoot", undefined);
	if (!is_struct(s) || !is_string(s.day) || s.day < today) { s = { day: today, dna: 0 }; PF.habitatLoot = s; }
	var paid = max(0, min(floor(amount), HABITAT_DAILY_DNA - s.dna));
	s.dna += paid;
	return paid;
}

// ---------- seguimiento de progreso (logros, misiones de rol y diarias) ----------
function addProgressSet(setName, value) {
	if (!is_struct(PF.achievements) || !is_struct(PF.achievements[$ "sets"]) || !arr_includes(global.ACH_SET_KEYS, setName) || !is_string(value) || value == "") return false;
	var arr = PF.achievements.sets[$ setName];
	if (arr_includes(arr, value) || array_length(arr) >= 300) return false;
	array_push(arr, string_copy(value, 1, 48));
	PF.achievements.progress[$ (setName == "combos" ? "combos" : "discovered")] = array_length(arr);
	saveProfile();
	return true;
}
global.progress_save_t = -1;
function flushProgressSave() { if (global.progress_save_t >= 0) { global.progress_save_t = -1; saveProfile(); } }
function progress_save_tick(dt) {
	if (global.progress_save_t < 0) return;
	global.progress_save_t -= dt;
	if (global.progress_save_t <= 0) { global.progress_save_t = -1; saveProfile(); }
}
function trackProgressEvent(ev, amount = 1) {
	if (!(amount > 0)) return;
	var role = ST.custom.role, rq = global.ROLE_QUESTS[$ role];
	if (rq != undefined && rq.event == ev) { var q = PF.roleQuests[$ role]; if (q != undefined && !q.claimed) q.progress = min(rq.target, q.progress + amount); }
	var extras = global.ROLE_QUEST_EXTRA[$ role];
	if (extras != undefined && PF.roleQuests[$ role] != undefined) {
		var R = PF.roleQuests[$ role];
		if (!is_struct(R[$ "extra"])) R.extra = {};
		for (var i = 0; i < array_length(extras); i++) { var df = extras[i];
			if (df.event != ev) continue;
			var xq = R.extra[$ df.id];
			if (xq == undefined) { xq = { progress: 0, claimed: false }; R.extra[$ df.id] = xq; }
			if (!xq.claimed) xq.progress = min(df.target, xq.progress + amount);
		}
	}
	var daily = global.DAILY_VARIANT_BY_EVENT[$ ev];
	if (daily != undefined) updateQuestProgress(daily, amount);
	var key = global.PROGRESS_KEY_BY_EVENT[$ ev];
	var P = PF.achievements.progress;
	if (key != undefined) {
		P[$ key] = min(100000000, sget(P, key, 0) + amount);
		if (ev == "kill" && role == "hunter") P.killsHunter = min(100000000, sget(P, "killsHunter", 0) + amount);
		if (ev == "deposit" && role == "harvester") P.depositHarvester = min(100000000, sget(P, "depositHarvester", 0) + amount);
	}
	if (arr_includes(["pickup", "explore", "holdDefense", "guardZone"], ev)) { if (global.progress_save_t < 0) global.progress_save_t = 6; return; }   // muy frecuentes: por lotes
	saveProfile();
}
function claimRoleExtraQuest(role, qid) {
	var df = arr_find_by(global.ROLE_QUEST_EXTRA[$ role] ?? [], "id", qid);
	var R = PF.roleQuests[$ role], q = (R != undefined && is_struct(R[$ "extra"])) ? R.extra[$ qid] : undefined;
	if (df == undefined || q == undefined || q.claimed || q.progress < df.target) return false;
	q.claimed = true;
	PF.cosmeticShards += df.shards;
	saveProfile(); sfx_play("win"); pushToast("¡Misión completada: " + df.title + "! +" + string(df.shards) + " fragmentos cosméticos");
	return true;
}
function recordStageVictory(difficulty, stage) {
	var tiers = { normal: "Normal", hard: "Hard", nightmare: "Nightmare", extinction: "Extinction" }, tier = tiers[$ difficulty];
	if (tier == undefined || !(stage >= 1 && stage <= 4)) return;
	PF.achievements.progress[$ "win" + tier + (stage <= 2 ? "Early" : "Late")] = 1;
	saveProfile();
}
/// Cazador: una baja cuenta como "defensa" si ocurre cerca de un aliado, de un súbdito aliado o de la Madre aliada.
function trackDefenseKill(attacker, target) {
	if (attacker == undefined || !sget(attacker, "isPlayer", false) || target == undefined || sget(target, "behavior", "") == "neutral") return;
	var R = 420, mom = ST.allyMother, near = false;
	for (var i = 0, _q1 = ST.agents; i < array_length(_q1) && !near; i++) { var al = _q1[i];
		if (al != attacker && al.team == attacker.team && al.respawnTimer <= 0 && dist(al.x, al.y, target.x, target.y) < R) near = true; }
	for (var j = 0, _q2 = ST.minions; j < array_length(_q2) && !near; j++) { var mn = _q2[j];
		if (mn.team == attacker.team && mn.hp > 0 && dist(mn.x, mn.y, target.x, target.y) < R) near = true; }
	if (!near && mom != undefined && dist(mom.x, mom.y, target.x, target.y) < mom.radius + R) near = true;
	if (near) trackProgressEvent("defend", 1);
}
/// Cada 0,5 s: criaturas descubiertas, amenazas mayores avistadas, zonas de recursos y permanencia (defensas / zona DEFENSA).
function updateProgressTracking(dt) {
	var p = runPlayer();
	progress_save_tick(dt);
	if (p == undefined || p.respawnTimer > 0) return;
	if (ST[$ "prog"] == undefined) ST.prog = { seenSectors: [], seenDanger: [], t: 0, holdAcc: 0, guardAcc: 0 };
	var P = ST.prog;
	P.t += dt;
	if (P.t < 0.5) return;
	var stp = P.t; P.t = 0;
	for (var i = 0, _q3 = ST.mobs; i < array_length(_q3); i++) { var m = _q3[i];
		if (m.hp <= 0 || m.entering || !isPointVisibleToAlly(m.x, m.y)) continue;
		var key = string_copy(string(m.species ?? m.kind ?? m.type ?? ""), 1, 40);
		if (key != "") addProgressSet("creatures", key);
		var major = m.behavior == "boss" || (m.type == "invader" && (m.guard || m.boss || m.evo >= 2));
		if (major && !arr_includes(P.seenDanger, m.id)) { array_push(P.seenDanger, m.id); trackProgressEvent("danger", 1); }
	}
	for (var s = 0; s < array_length(global.MAP_SECTORS); s++) { var sc = global.MAP_SECTORS[s];
		if (!arr_includes(P.seenSectors, sc.name) && isPointVisibleToAlly(sc.x, sc.y)) { array_push(P.seenSectors, sc.name); trackProgressEvent("sector", 1); } }
	if (p.role == "engineer") {
		var defenses = 0;
		for (var o = 0, _q4 = ST.organs; o < array_length(_q4); o++) { var og = _q4[o]; if (og.team == "ally" && og.hp > 0 && og.type == "turret") defenses++; }
		if (cup_activa("ally") != undefined) defenses++;
		if (defenses >= 3) P.holdAcc += stp;
		if (P.holdAcc >= 10) { P.holdAcc -= 10; trackProgressEvent("holdDefense", 10); }
	} else if (p.role == "hunter") {
		var inZone = false;
		for (var k = 0, _q5 = ST.tacticalMarkers; k < array_length(_q5); k++) { var mk = _q5[k];
			if (mk.kind == "defend" && mk.team == "ally" && mk.life > 0 && dist(p.x, p.y, mk.x, mk.y) <= 300) inZone = true; }
		if (inZone) P.guardAcc += stp;
		if (P.guardAcc >= 10) { P.guardAcc -= 10; trackProgressEvent("guardZone", 10); }
	}
}
