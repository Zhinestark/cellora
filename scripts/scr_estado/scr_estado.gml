/// scr_estado — Estado global del juego (objeto "state" del original) y avisos.

function createCellAnimState() {
	return { blinkTimer: 2.2 + random(2.5), isBlinking: false, hitFlash: 0, bobPhase: random(TAU) };
}
function updateCellAnim(anim, dt) {
	if (anim == undefined) return;
	anim.bobPhase += dt * 4.5;
	if (anim.hitFlash > 0) anim.hitFlash = max(0, anim.hitFlash - dt * 2.4);
	anim.blinkTimer -= dt;
	if (anim.blinkTimer <= 0) {
		if (!anim.isBlinking) { anim.isBlinking = true; anim.blinkTimer = 0.12; }
		else { anim.isBlinking = false; anim.blinkTimer = 2.4 + random(3.0); }
	}
}

function estado_crear() {
	var races = struct_get_names(global.RACES);
	var amb = [];
	for (var i = 0; i < 16; i++) array_push(amb, {
		x: random(1920), y: random(1080), vx: (random(1) - 0.5) * 42, vy: (random(1) - 0.5) * 42,
		r: 22 + (i mod 3) * 6, race: ["amoeba", "virus", "fungus", "parasite", "leukocyte"][i mod 5],
		angle: random(TAU), anim: createCellAnimState()
	});
	global.state = {
		mode: "lobby", timeElapsed: 0, difficulty: "normal",
		hostCode: "BIO-" + string(1000 + irandom(8999)),
		squadBots: [
			{ name: "Beta-02", race: "leukocyte", role: "harvester" },
			{ name: "Gamma-03", race: "virus", role: "scout" },
			{ name: "Delta-04", race: "fungus", role: "engineer" }
		],
		custom: {
			race: "amoeba", role: "hunter", eyeStyle: "classic", mouthStyle: "smile", hatStyle: "none",
			pattern: "solid", trail: "bubbles", colorId: "race",
			morph: { halo: true, spines: false, flagella: false, auraOrbs: false, armor: false }
		},
		inspectRace: "amoeba",
		habitatMode: false, habitatCat: "crops", habitatSow: "crops", habitatTrayOpen: false, habitatTool: "interact",   // interact | place | plant | grass | wall | place_enclosure | erase
		habitatSelectedDecor: "algae", habitatSelectedCrop: "glucose",
		habitatPlayer: { x: 0, y: 0, vx: 0, vy: 0, angle: 0, radius: 26, life: 120, inv: 0, hurt: 0, anim: createCellAnimState() }, waterKind: "lake", petTab: "sum", tameSel: undefined, tameOff: "", habitatCam: { x: 0, y: 0 },
		habitatFauna: [], habitatParasites: [], habitatBolts: [], habitatRaidTimer: 26, habitatFood: [], habitatBubbles: [], habitatHearts: [],
		petSel: undefined, confirmFeed: undefined, habDrag: false,
		camera: { x: global.ALLY_BASE.x, y: global.ALLY_BASE.y, zoom: 1.0 },
		screenShake: 0,
		mouse: { x: 0, y: 0, down: false },
		autoFire: false, autoAim: global.IS_TOUCH,
		placingOrganType: undefined, placingRoleTool: undefined,
		evoCountdown: 75,
		allyMother: undefined, enemyMother: undefined,
		agents: [], battlePets: [], battleEggs: [], mobs: [], beacons: [], collectors: [],
		mobSpawnTimer: 0, minions: [], minionSeq: 0, tacticalMarkers: [], tacticalMarkerMode: undefined,
		organs: [], bullets: [], biomassOrbs: [], sporeClouds: [], particles: [], shockwaves: [],
		trailParticles: [], dashGhosts: [], floatingTexts: [], hazards: [],
		fogExplored: array_create(global.FOG_GRID * global.FOG_GRID, 0),
		fogVisible: array_create(global.FOG_GRID * global.FOG_GRID, 0),
		_fogNew: 0, fogDirty: true,
		stats: { bioDeposited: 0, kills: 0, organsBuilt: 0 },
		touch: { active: false, dx: 0, dy: 0 },
		keys: {},
		ambientCells: amb,
		scopeAnim: createCellAnimState(),
		run: undefined, runPick: undefined,
		threat: 1, waveNum: 0, nextBossThreat: 4, guardTimer: 40, invTimer: 0, invLevel: 1,
		mapTheme: "abismo", mapSeed: 0,
		lockTarget: undefined, squadPending: undefined, squadNearby: undefined,
		toasts: [],
		endInfo: undefined, mapBanner: undefined, tacticalHint: "",
		_lookInit: false
	};
}

/// Avisos emergentes (toasts) — se dibujan arriba a la derecha como en el original
function pushToast(msg) {
	var st = global.state;
	if (sget(st, "_muteToast", false)) return;
	var n = array_length(st.toasts);
	if (global.IS_TOUCH && n > 0 && st.toasts[n - 1].msg == msg) return;
	array_push(st.toasts, { msg: msg, life: global.IS_TOUCH ? 2.0 : 2.8 });
	var mx = global.IS_TOUCH ? 1 : 2;
	while (array_length(st.toasts) > mx) array_delete(st.toasts, 0, 1);
	if (variable_global_exists("audio_cfg")) {
		var lm = string_lower(string(msg));
		if (string_pos("necesit", lm) || string_pos("máxim", lm) || string_pos("no tienes", lm) || string_pos("insuficiente", lm) || string_pos("no puedes", lm) || string_pos("falta", lm)) sfx_play("error");
		else sfx_play("toast");
	}
}
