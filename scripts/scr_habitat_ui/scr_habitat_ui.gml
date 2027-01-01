/// scr_habitat_ui — Menús del hábitat: barra superior, estado, muelle de iconos, bandeja (siembra, crianza, huevos, defensa,
/// decoración y sustrato), panel de domesticación y menú contextual junto a lo que se toca. Las acciones empiezan por "hab:".

global.HAB_RAIL = [
	{ id: "crops", spr: "spr_ri_crops", name: "Siembra", tip: "Siembra" }, { id: "fauna", spr: "spr_ri_fauna", name: "Crianza", tip: "Crianza" },
	{ id: "eggs", spr: "spr_ri_eggs", name: "Huevos", tip: "Huevos" }, { id: "enclosure", spr: "spr_ri_enclosure", name: "Corral", tip: "Corral" },
	{ id: "decor", spr: "spr_ri_decor", name: "Decorar", tip: "Decoración" }, { id: "theme", spr: "spr_ri_theme", name: "Sustrato", tip: "Sustrato" },
	{ id: "", spr: "", name: "", tip: "" },
	{ id: "shop", spr: "spr_ri_shop", name: "Tienda", tip: "Tienda" }, { id: "feed", spr: "spr_ri_feed", name: "Comida", tip: "Alimentar [F]" },
	{ id: "raid", spr: "spr_ri_raid", name: "Oleada", tip: "Llamar oleada (2 núcleos)" }, { id: "erase", spr: "spr_ri_erase", name: "Quitar", tip: "Quitar" }
];
global.HAB_TRAY = { crops: "SIEMBRA", fauna: "CRIANZA", eggs: "HUEVOS", enclosure: "DEFENSA", decor: "DECORACIÓN", theme: "SUSTRATO" };

function habitat_draw(vw, vh) {
	hab_scene(vw, vh);
	cv_reset_transform();
	hab_topbar(vw);
	hab_status(vw);
	var ficha = ST.habitatTrayOpen && ST.habitatCat == "fauna", hy = ((hab_wild_pet() != undefined && !ficha && ST.tameOff != hab_wild_ids()) || global.tour.tame) ? hab_tame_panel(vw) : (ficha ? 80 : hab_hint(vw));
	hab_rail(vh);
	if (ST.habitatTrayOpen) hab_tray(vw, vh);
	hab_ctx_draw(vw, vh);
	hab_win_draw(vw, vh);
	perf("h:menús");
	if (global.hab.win != undefined) hy = 8;   // los avisos, por encima de la ventana
	return hy;
}
/// Icono cuadrado: conserva la proporción de los iconos pixel del muelle
function hab_icon(spr, cx, cy, S) {
	var s = lab_ui_sprite(spr); if (s < 0) return;
	var w = sprite_get_width(s), h = sprite_get_height(s), k = S / max(w, h);
	cv_draw_sprite(s, 0, round(cx - w * k / 2), round(cy - h * k / 2), round(w * k), round(h * k));
}
function hab_item_art(name, cx, cy, S) {
	var A = global.ITEM_ART[$ name];
	if (is_array(A)) { var u = S / array_length(A); draw_char_rows(A, round(cx - string_length(A[0]) * u / 2), round(cy - S / 2), u, global.ITEM_PAL); }
}

// ---------- barra superior y estado ----------
function hab_topbar(vw) {
	ui_btn(8, 8, vw - 16, 64, "hab:none");
	fill_r(11, 11, vw - 22, 58, "#0a0611"); fill_r(14, 14, vw - 28, 52, "#3a1a6b"); fill_r(17, 17, vw - 34, 46, "#241044"); fill_r(17, 17, vw - 34, 2, "rgba(255,255,255,.08)");
	fill_r(23, 17, 44, 44, "#12081f"); fill_r(26, 20, 38, 38, "#ffb0cf");
	ui_clip_begin(26, 20, 38, 38); drawPolishedPixelCell(45, 42, 16, ST.custom, 0.35, 0); ui_clip_end();
	ui_text_sh("CELLORA", 79, 22, "#ff7ab8", 19);
	ui_text("NV. " + string(PF.level), 79, 46, "#7dffc4", 10);
	fill_r(140, 47, 90, 8, "#0a0611"); fill_r(142, 49, 86, 4, "#0d0618"); fill_r(142, 49, round(86 * clamp(PF.xp / max(1, PF.level * 150), 0, 1)), 4, "#7dffc4");
	var bx = vw - 23 - 121;
	px_button(bx, 20, 121, 38, "? RECORRIDO", "#ffd45e", "#281b04", "lab:tour", true, 9);
	px_button(bx - 48, 20, 38, 38, "", "#46217e", "#f9f7fd", "hud:mute"); lab_speaker(bx - 29, 38, global.audio_cfg.muted);
	px_button(bx - 241, 20, 183, 38, "", "#7dffc4", "#062113", "hab:exit"); ui_text("VOLVER AL LAB", bx - 142, 37, "#062113", 11, "center", "ps2p", "middle");
	cv_fill_style("#062113"); cv_begin(); cv_move(bx - 231, 38); cv_line(bx - 224, 34); cv_line(bx - 224, 42); cv_close(); cv_fill();
	var px = bx - 251, V = [[3, PF.inventory.infectors], [2, array_length(PF.inventory.eggs)], [1, PF.gems], [0, PF.dna]];
	for (var i = 0; i < 4; i++) {
		cv_font("ps2p", 10); var s = string(V[i][1]), w = 56 + cv_measure_text(s);
		px -= w;
		if (px < 236) break;   // en ventanas estrechas primero desaparecen los menos importantes
		fill_r(px, 20, w - 8, 38, "#12081f"); fill_r(px + 3, 23, w - 14, 32, "#190b2d");
		switch (V[i][0]) {
			case 0: lab_spr("spr_cur_dna", px + 10, 27, 24, lab_cur_frame()); break;
			case 1: lab_spr("spr_cur_gem", px + 10, 27, 24, lab_cur_frame()); break;
			case 2: lab_spr("spr_ico_egg", px + 10, 27, 24); break;
			case 3: lab_spr("spr_ico_inject", px + 10, 27, 24); break;
		}
		ui_text(s, px + 41, 40, "#ffffff", 10, "left", "ps2p", "middle");
	}
}
function hab_status(vw) {
	var h = PF.habitat, F = ST.habitatFauna, sum = 0, dep = 0, i, n = array_length(F);
	for (i = 0; i < n; i++) { sum += F[i].happiness; if (F[i].deployed) dep++; }
	var vit = clamp(round((n > 0 ? round(sum / n) : 100) * 0.8 + min(20, array_length(h.decors) * 3)), 0, 100);
	var P = [[string(vit) + "%", ""], [string(dep) + "/4", "spr_ico_swords"], [string(hab_count()) + "/16", "spr_ri_fauna"], [string(array_length(h.crops)), "spr_ri_crops"], [string(array_length(PF.inventory.eggs)), "spr_ri_eggs"]];
	var thr = array_length(ST.habitatParasites) > 0, w = 178 + (thr ? 104 : 0);
	cv_font("ps2p", 8);
	for (i = 0; i < 5; i++) w += cv_measure_text(P[i][0]) + (P[i][1] != "" ? 30 : 0);
	px_box(84, 80, w, 29, "rgba(11,19,33,0.82)"); ui_mark("h_estado", 84, 80, w, 29);
	ui_text("PLACA HOGAR", 97, 91, "#ffd45e", tr_cabe("PLACA HOGAR", "ps2p", 8, 92));
	fill_r(193, 91, 48, 8, "#0a0611"); fill_r(195, 93, round(44 * vit / 100), 4, vit < 40 ? "#ff576d" : (vit < 70 ? "#f3c349" : "#4ddb8f"));
	var px = 252;
	for (i = 0; i < 5; i++) {
		if (P[i][1] != "") { hab_icon(P[i][1], px + 8, 94, 14); px += 18; }
		ui_text(P[i][0], px, 91, i < 2 ? "#7dffc4" : "#c5b4ec", 8); px += cv_measure_text(P[i][0]) + 12;
	}
	if (thr) ui_text("¡PARÁSITOS!", px, 91, (current_time div 300) mod 2 ? "#ff576d" : "#faa7af", tr_cabe("¡PARÁSITOS!", "ps2p", 8, 100));
}
/// Pista según la herramienta (arriba a la derecha). Devuelve hasta dónde llega, para poner debajo los avisos.
function hab_hint(vw) {
	var t = global.IS_TOUCH ? "" : "WASD MOVER · CLIC COSECHAR/ALIMENTAR/VER · [F] COMIDA · [T] DOMESTICAR", c = "#8cd9f8", df;
	if (array_length(ST.habitatParasites) > 0) { t = "¡PARÁSITOS INVASORES! HAZ CLIC PARA DISPARARLES O DEJA QUE TUS DEFENSORES ACTÚEN"; c = "#faa7af"; }
	else switch (ST.habitatTool) {
		case "place_enclosure": t = "MODO CORRAL: CLIC EN LA PLACA PARA COLOCAR BARRERA DE AISLAMIENTO"; c = "#4fc1ee"; break;
		case "place_nest": t = "TOCA EL SUELO DONDE QUIERES EL CORRAL DE APAREAMIENTO"; c = "#ff8fbc"; break;
		case "till": t = "MODO ARAR: ARRASTRA PARA PREPARAR LA TIERRA"; c = "#c58b52"; break;
		case "lake": t = "MODO LÍQUIDO: ARRASTRA PARA PONER " + agua_def(ST.waterKind).name; c = agua_def(ST.waterKind).color; break;
		case "plant": df = habDef(global.HABITAT_CROPS_CATALOG, ST.habitatSelectedCrop); t = "MODO PLANTAR: CLIC EN LA PLACA PARA CULTIVAR " + (df != undefined ? string_upper(df.name) : "ALIMENTO"); c = "#4ddb8f"; break;
		case "place": df = habDef(global.HABITAT_DECORS, ST.habitatSelectedDecor); t = "MODO COLOCAR: CLIC EN LA PLACA PARA PONER " + (df != undefined ? string_upper(df.name) : "DECORACIÓN"); c = "#4ddb8f"; break;
		case "grass": t = "TOCA EL SUELO PARA SEMBRAR O COLOCAR"; c = "#4ddb8f"; break;
		case "wall": t = "MODO MURO: ARRASTRA PARA LEVANTAR BLOQUES (" + string(WALL_COST) + " ADN CADA UNO)"; c = "#4fc1ee"; break;
		case "erase": t = "MODO QUITAR: CLIC SOBRE CORRAL, CULTIVO, PASTO O DECORACIÓN PARA GUARDARLO"; c = "#ff8fa9"; break;
	}
	if (t == "") return 80;
	if (vw < 940) return 116;
	var L = ui_wrap(t, "ps2p", 8, 330), h = array_length(L) * 13 + 16;
	ui_mark("h_pista", vw - 372, 80, 360, h);
	fill_r(vw - 372, 80, 360, h, "#34195d"); fill_r(vw - 370, 82, 356, h - 4, "rgba(8,15,27,0.92)");
	for (var i = 0; i < array_length(L); i++) ui_text(L[i], vw - 192, 90 + i * 13, c, 8, "center");
	return 80 + h + 8;
}

// ---------- muelle lateral ----------
function hab_rail(vh) {
	var R = global.HAB_RAIL, st = min(52, floor((vh - 104 - 16) / 10.4)), S = min(46, st - 6), Y = 88, H = st * 10 + 24, tip = "", ty = 0;
	ui_btn(12, Y, 64, H, "hab:none"); ui_mark("muelle", 12, Y, 64, H);
	fill_r(12, Y, 64, H, "#0a0611"); fill_r(15, Y + 3, 58, H - 6, "rgba(11,19,33,.82)");
	var yy = Y + 9;
	for (var i = 0; i < array_length(R); i++) { var b = R[i];
		if (b.id == "") { fill_r(19, yy + 2, 50, 3, "#251142"); yy += 8; continue; }
		var on = (i < 6 && ST.habitatTrayOpen && ST.habitatCat == b.id) || (b.id == "erase" && ST.habitatTool == "erase");
		var hov = ui_btn(44 - S / 2, yy, S, S, i < 6 ? "hab:cat:" + b.id : "hab:" + b.id), cx = 44 + (hov ? 2 : 0), cy = yy + S / 2;
		cv_fill_style(on ? (b.id == "erase" ? "#ff576d" : "#4ddb8f") : "#0c0616"); cv_circle(cx, cy, S / 2 + 1);
		cv_fill_style(on ? "#241042" : (hov ? "#5a2c9e" : "#4c2389")); cv_circle(cx, cy, S / 2 - 2);
		cv_fill_style(on && b.id == "erase" ? "#4a0715" : "#1f0e38"); cv_circle(cx, cy, S / 2 - 5);
		hab_icon(b.spr, cx, cy - 2, S * 0.62);
		cr_text(b.name, 44, yy + S - 3, "#f9f7fd", 9, "center", "middle");
		if (hov) { tip = b.tip; ty = cy; if (b.id == "eggs") tip += " (" + string(array_length(PF.inventory.eggs)) + ")"; if (b.id == "fauna") tip += " (" + string(hab_count()) + "/16)"; if (on && b.id == "erase") tip = "Quitando (clic para salir)"; }
		yy += st;
	}
	if (tip != "") { cv_font("ps2p", 8); var w = cv_measure_text(tip) + 18; px_box(84, ty - 13, w, 26, "rgba(11,19,33,.96)"); ui_text(tip, 93, ty, "#f9f7fd", 8, "left", "ps2p", "middle"); }
}

// ---------- bandeja ----------
/// Tarjeta de la bandeja; ico(cx, cy) pinta el icono. Devuelve el ancho usado.
function hab_card(X, Y, W, H, act, on, dim, l1, l2, c2, border = undefined) {
	var hov = ui_btn(X, Y, W, H, act), dy = hov ? -2 : 0;
	cv_alpha(1);
	fill_r(X, Y + dy, W, H, on ? "#7dffc4" : (border ?? (hov ? "#4ddb8f" : "#12081f"))); fill_r(X + 3, Y + 3 + dy, W - 6, H - 6, on ? "#241042" : "#0d0618");
	cv_alpha(dim ? 0.55 : 1);
	var A = ui_wrap(l1, "ps2p", 7, W - 12), B = ui_wrap(l2, "ps2p", 7, W - 10), n = array_length(A) + array_length(B), y0 = Y + dy + H - 7 - n * 9, i;
	for (i = 0; i < array_length(A); i++) ui_text(A[i], X + W / 2, y0 + i * 9, "#f9f7fd", 7, "center");
	for (i = 0; i < array_length(B); i++) ui_text(B[i], X + W / 2, y0 + (array_length(A) + i) * 9, c2, 7, "center");
	return (Y + dy + 4 + y0) / 2;   // centro vertical para el icono
}
function hab_tray(vw, vh) {
	var cat = ST.habitatCat, inv = PF.inventory, C = [], i, o, q, own;
	if (cat == "fauna" && array_length(ST.habitatFauna) > 0) { hab_tray_pets(vw, vh); return; }
	// cada tarjeta: [ancho, acción, activa, apagada, título, detalle, color, tipo de icono, dato, borde]
	if (cat == "crops" || cat == "decor") array_push(C, [112, "hab:tool:interact", ST.habitatTool == "interact", false, "EXPLORAR", cat == "crops" ? "COSECHAR/DEF" : "ACARICIAR", "#7dffc4", "art", "hand", undefined]);
	switch (cat) {
		case "crops":
			if (ST.habitatSow == "tree") {
				q = inv.treeSeeds;
				array_push(C, [132, "hab:tree", ST.habitatTool == "grass" && global.hab.color == -3 && global.hab.moving == undefined, false, "Sembrar árbol", q > 0 ? "SEMILLAS: " + string(q) : "COFRE LEGENDARIO", q > 0 ? "#4ddb8f" : "#f3c349", "art", "seed", undefined]);
			} else if (ST.habitatSow == "grass") {
				for (i = 0; i < 6; i++) { own = arr_includes(PF.habitat.grass.owned, i);
					array_push(C, [104, "hab:grass:" + string(i), ST.habitatTool == "grass" && global.hab.color == i, false, global.GRASS[i][0], own ? "TUYO · SEMBRAR" : string(GRASS_PRICE) + " ADN", own ? "#4ddb8f" : "#f3c349", "col", global.GRASS[i][1], undefined]); }
			} else for (i = -6; i < array_length(global.HABITAT_CROPS_CATALOG); i++) {
				if (i < 0) { var ag = i == -6 ? undefined : global.HAB_WATERS[i + 5], bk = ag == undefined ? "soil" : ag.id, st = parc_hay(bk);   // arar y los cinco líquidos
					array_push(C, [104, "hab:block:" + bk, ag == undefined ? ST.habitatTool == "till" : (ST.habitatTool == "lake" && ST.waterKind == bk), false, ag == undefined ? "ARAR" : ag.name, st > 0 ? "QUEDAN " + string(st) : "+" + string(HAB_PACK) + " · " + string(global.HAB_BLOCK_PRICE[$ bk]) + " ADN", "#7dffc4", "tool", [bk, ag == undefined ? "#8a6444" : ag.color], undefined]); continue; }
				o = global.HABITAT_CROPS_CATALOG[i];
				q = sget(inv.crops, o.id, 0) * TILES_PER_SEED + sget(PF.habitat.tilePool, o.id, 0);
				if (q <= 0 && (o.id == "lipid" || o.id == "vacuole" || o.id == "berry" || o.id == "ribocol" || o.id == "memb" || o.id == "enzi" || o.id == "flag")) continue;   // aparecen al comprarlos
				array_push(C, [132, "hab:crop:" + o.id, ST.habitatTool == "plant" && ST.habitatSelectedCrop == o.id, q <= 0, o.name, q > 0 ? string(q) + " CASILLAS · ARRASTRA" : "SIN STOCK (COFRES)", q > 0 ? "#4ddb8f" : "#ff8fa9", "food", o.id, undefined]); }
			break;
		case "decor":
			for (i = 0; i < array_length(global.HABITAT_DECORS); i++) { o = global.HABITAT_DECORS[i]; q = sget(inv.decors, o.id, 0); if (q <= 0) continue;
				array_push(C, [118, "hab:decor:" + o.id, ST.habitatTool == "place" && ST.habitatSelectedDecor == o.id, q <= 0, o.name, q > 0 ? "EN BOLSA: " + string(q) : "SIN STOCK (COFRES)", q > 0 ? "#4fc1ee" : "#ff8fa9", "decor", o, undefined]); }
			break;
		case "enclosure":
			q = inv.enclosures;
			array_push(C, [150, "hab:encl", ST.habitatTool == "place_enclosure", q <= 0, global.HABITAT_ENCLOSURE_DEF.name, q > 0 ? "EN BOLSA: " + string(q) + " · CLIC COLOCAR" : "CONSÍGUELO EN COFRES", q > 0 ? "#4ddb8f" : "#f3c349", "encl", 0, undefined]);
			array_push(C, [175, "hab:nest", ST.habitatTool == "place_nest", false, "Corral Apareamiento", PF.habitat[$ "nido"] != undefined ? "NV." + string(nido_nivel()) + "/3 · CLIC ABRIR" : "GRATIS · CLIC COLOCAR", PF.habitat[$ "nido"] != undefined ? "#f3c349" : "#4ddb8f", "nest", 0, undefined]);
			array_push(C, [132, "hab:wall", ST.habitatTool == "wall", false, "Muro", string(WALL_COST) + " ADN · ARRASTRA", "#7dffc4", "wall", 0, undefined]);
			break;
		case "eggs":
			for (i = 0; i < array_length(inv.eggs); i++) { o = inv.eggs[i]; var df = getFaunaDef(o.species); if (df == undefined) continue;
				var wl = !sget(o, "domesticVariant", false) && (sget(df, "wild", false) || sget(o, "isWild", false));
				array_push(C, [132, "hab:egg:" + string(i), false, false, sget(o, "name", "Huevo " + df.name), wl ? "SALVAJE (MÁX 15)" : "DOMÉSTICA (MÁX 10)", wl ? "#f3c349" : "#4ddb8f", "egg", [sget(o, "color", df.color), sget(o, "accent", df.accent), o.species, sget(o, "domesticVariant", false)], wl ? "#f3c349" : undefined]); }
			break;
		case "theme":
			for (i = 0; i < array_length(global.HABITAT_THEMES); i++) { o = global.HABITAT_THEMES[i]; own = arr_includes(PF.habitat.unlockedThemes, o.id); q = PF.habitat.theme == o.id;
				array_push(C, [124, "hab:theme:" + o.id, q, !own, o.name, q ? "ACTIVO" : (own ? "USAR" : "EN COFRES"), q ? "#4ddb8f" : (own ? "#4fc1ee" : "#f3c349"), "theme", o, undefined]); }
			break;
	}
	var note = "", noteW = 0;
	if (cat == "eggs" && array_length(C) == 0) note = "Sin huevos en incubación. Consigue huevos en los cofres de la TIENDA o infecta mobs salvajes con [Q] en batalla.";
	if (cat == "fauna") note = "No tienes criaturas aún. Eclosiona huevos en la pestaña HUEVOS o captura mobs salvajes con [Q] en batalla.";
	if (cat == "enclosure") note = "Corrales activos: " + string(array_length(PF.habitat.enclosures)) + ". Al eclosionar un huevo salvaje, nacerá automáticamente dentro de tu Corral para aislarlo de tus mascotas.";
	if (note != "") noteW = 380;
	var cw = noteW, CH = 84;
	for (i = 0; i < array_length(C); i++) cw += C[i][0] + 6;
	var W = clamp(cw + 26, cat == "crops" ? 380 : 300, vw - 200), H = CH + 50 + (cw + 26 > W ? 10 : 0), X = round(max(84, vw / 2 - W / 2)), Y = vh - 10 - H;
	hab_tray_frame(X, Y, W, H, cat);
	var ix = X + 13, iy = Y + 42, iw = W - 26;
	ui_clip_begin(ix, iy - 4, iw, CH + 6);
	var sx = ix - ui_scroll_get("hab_" + cat);
	for (i = 0; i < array_length(C); i++) { var c = C[i], cx = sx + c[0] / 2;
		if (sx + c[0] > ix && sx < ix + iw) {
			var cy = hab_card(sx, iy, c[0], CH, c[1], c[2], c[3], c[4], c[5], c[6], c[9]), d = c[8];
			switch (c[7]) {
				case "art": hab_item_art(d, cx, cy, 24); break;
				case "col": fill_r(cx - 9, cy - 9, 18, 18, "#0a0611"); fill_r(cx - 7, cy - 7, 14, 14, d); break;
				case "decor": decor_icon_draw(d, cx, cy, 44); break;
				case "encl": cv_draw_sprite(pixIconSprite("enclosure", "#4fc1ee", "#c4e9fa"), 0, cx - 12, cy - 12, 24, 24); break;
				case "wall": fill_r(cx - 9, cy - 7, 18, 14, "#0a0611"); fill_r(cx - 7, cy - 5, 14, 10, "#a586d3"); break;
				case "egg": huevo_dibujar(d[2], d[3], cx, cy, 46, d[0], d[1]); break;
				case "food": comida_icono(d, cx, cy, 40); break;
				case "tool": parc_icono(d[0], d[1], cx, cy, 2); break;
				case "nest": cv_draw_sprite(spr_hab_corral_amor, nido_nivel() - 1, cx - 22, cy - 22, 44, 44); break;
				case "theme": theme_icon_draw(d, round(cx - 20), round(cy - 20), 40); break;
			}
			cv_alpha(1);
		}
		sx += c[0] + 6; }
	if (note != "") { var L = ui_wrap(note, "ps2p", 7, noteW - 24); for (i = 0; i < array_length(L); i++) ui_text(L[i], sx + 10, iy + CH / 2 - array_length(L) * 6 + i * 12, "#a586d3", 7); }
	ui_clip_end();
	hab_hscroll("hab_" + cat, ix, iy, iw, CH + 12, cw);
}
/// Desplazamiento horizontal con la rueda
function hab_hscroll(key, X, Y, W, H, cw) {
	var s = ui_scroll_get(key), M = ST.mouse, mx = max(0, cw - W);
	if (point_in_rectangle(M.x, M.y, X, Y - 40, X + W, Y + H)) { if (mouse_wheel_down()) s += 90; if (mouse_wheel_up()) s -= 90; s -= global.tac.ddx; }
	s = clamp(s, 0, mx);
	global.ui_scroll[$ key] = s;
	if (mx > 0) { var tw = max(40, W * W / cw); fill_r(X, Y + H - 6, W, 6, "#0a0611"); fill_r(X + (W - tw) * s / mx, Y + H - 5, tw, 4, "#532991"); }
}
function hab_tray_frame(X, Y, W, H, cat) {
	ui_btn(X, Y, W, H, "hab:none"); ui_mark("bandeja", X, Y, W, H);
	px_box(X, Y, W, H, "rgba(11,19,33,0.92)");
	ui_text(global.HAB_TRAY[$ cat], X + 13, Y + 18, "#ffd45e", 8);
	if (cat == "crops") { var N = [["crops", "Cultivos", 88], ["grass", "Pasto", 64], ["tree", "Árbol", 64]], px = X + 79;
		for (var i = 0; i < 3; i++) { var on = ST.habitatSow == N[i][0], hov = ui_btn(px, Y + 8, N[i][2], 28, "hab:sow:" + N[i][0]);
			fill_r(px, Y + 8, N[i][2], 28, on ? "#7dffc4" : "#0a0611"); fill_r(px + 2, Y + 10, N[i][2] - 4, 24, hov ? "#2a1250" : "#1a0c30");
			ui_text(N[i][1], px + N[i][2] / 2, Y + 22, on ? "#7dffc4" : "#e7ddf5", 8, "center", "ps2p", "middle"); px += N[i][2] + 4; } }
	hab_close_x(X + W - 34, Y + 8, "hab:close");
}
function hab_close_x(xx, yy, act) {
	var c = ui_btn(xx, yy, 26, 26, act) ? "#ff7ab8" : "#a586d3";
	cv_stroke_style(c); cv_line_width(2); cv_begin(); cv_move(xx + 8, yy + 8); cv_line(xx + 18, yy + 18); cv_move(xx + 18, yy + 8); cv_line(xx + 8, yy + 18); cv_stroke();
}
function hab_sel_pet() { return arr_find_by(ST.habitatFauna, "id", ST.petSel) ?? (array_length(ST.habitatFauna) > 0 ? ST.habitatFauna[0] : undefined); }
function hab_pet_icon(f, cx, cy, S) {
	var d = getFaunaDef(f.type), sz = f.domesticVariant ? min(16, round(d.size * 0.72)) : d.size, sc = S / (max(10, d.size) * 3.9);
	cv_save(); cv_translate(cx, cy); cv_scale(sc, sc);
	drawHabitatFauna({ type: f.type, x: 0, y: 0, angle: 0, size: sz, color: f[$ "color"] ?? d.color, accent: f[$ "accent"] ?? d.accent, domesticVariant: f.domesticVariant, anim: undefined, level: f.level, maxLevel: f.maxLevel }, 0);
	cv_restore();
}

// ---------- domesticación ----------
function hab_tame_panel(vw) {
	var w = hab_wild_target(), ej = w == undefined;   // sin cría salvaje, el recorrido enseña la ficha con un ejemplo
	if (ej) w = { id: "", type: "wild_protozoa", name: "Protozoo feroz", maxLevel: 15, tameAttemptsLeft: 5 };
	var gold = despensa_hay("dorado") > 0, H = 214 + (gold ? 46 : 0), X = vw - 346, Y = 80, iso = ej || hab_enclosure_at(w.x, w.y) != undefined, n = hab_feeds(w), t = max(0, hab_trust(w).at - epoch_ms()), k = comida_de(w), i;
	ui_btn(X, Y, 330, H, "hab:none"); ui_mark("h_doma", X, Y, 330, H);
	cr_rrect(X - 3, Y - 3, 336, H + 6, 14, "#0a0611"); cr_rrect(X, Y, 330, H, 12, "#ffd45e"); cr_rrect(X + 3, Y + 3, 324, H - 6, 10, "#28124a");
	cr_text("CRÍA SALVAJE", X + 15, Y + 22, "#ffd45e", 15, "left", "middle"); hab_close_x(X + 296, Y + 9, "hab:tameoff");
	cr_rrect(X + 196, Y + 11, 92, 22, 6, iso ? "#084c3c" : "#4a0715"); cr_plain(iso ? "AISLADO" : "SUELTO", X + 242, Y + 22, iso ? "#4ddb8f" : "#faa7af", 12, "center", "middle", "lilita");
	cr_plain(w.name + " (máx nv. " + string(w.maxLevel) + ")", X + 15, Y + 46, "#ffffff", 14, "left", "middle", "lilita", 300);
	for (i = 0; i < TAME_MAX_FEEDS; i++) cr_glyph("♥", X + 15 + i * 24, Y + 60, 18, i < n ? "#ff5c93" : "#4c2389");
	cr_plain(t > 0 ? "Comiendo: " + string(ceil(t / 60000)) + " min" : (n >= TAME_MAX_FEEDS ? "Ya confía en ti" : "Tiene hambre"), X + 315, Y + 70, "#c9b6e6", 12, "right", "middle", "lilita", 160);
	cr_plain("Probabilidad: " + string(ej ? 10 : hab_tame_chance(w)) + "%", X + 15, Y + 96, "#8cd9f8", 14, "left", "middle", "lilita"); cr_plain("Intentos: " + string(w.tameAttemptsLeft) + "/5", X + 315, Y + 96, "#ffd45e", 14, "right", "middle", "lilita");
	comida_icono(k, X + 32, Y + 128, 32); cr_btn(X + 54, Y + 110, 261, 34, "DAR " + string(comida_racion(w)) + " " + comida_nombre(k) + " · TIENES " + string(despensa_hay(k)), "mint", "hab:wfeed", 13);
	if (gold) cr_btn(X + 15, Y + 156, 300, 34, "DAR FRUTO DORADO · TIENES " + string(despensa_hay("dorado")), "violet", "hab:wgold", 13);
	cr_btn(X + 15, Y + H - 56, 300, 40, global.IS_TOUCH ? "DOMESTICAR" : "[T] DOMESTICAR", "gold", "hab:tame", 16);
	return Y + H + 13;
}

// ---------- menú contextual ----------
function hab_ctx_close() { global.hab.ctx = undefined; }
function hab_grow_left(s) { return s < 60 ? string(ceil(s)) + " s" : (s < 3600 ? string(ceil(s / 60)) + " min" : string(ceil(s / 60) div 60) + " h " + string(ceil(s / 60) mod 60) + " min"); }
/// Menú del objeto tocado: devuelve false si ahí no hay nada (entonces el clic alimenta)
function hab_ctx_open(xx, yy) {
	var h = PF.habitat, i, o, q = undefined, sd = PF.inventory.treeSeeds, F = ST.habitatFauna, sX = habSnap(xx), sY = habSnap(yy);
	for (i = 0; i < array_length(F) && q == undefined; i++) if (dist(F[i].x, F[i].y, xx, yy) < F[i].size + 22) q = { kind: "pet", o: F[i], x: F[i].x, y: F[i].y, acts: [] };
	for (i = 0; i < array_length(h.crops) && q == undefined; i++) if (dist(h.crops[i].x, h.crops[i].y, xx, yy) < 28) q = { kind: "crop", o: h.crops[i], x: h.crops[i].x, y: h.crops[i].y, acts: [["Quitar", "del"]] };
	for (i = 0; i < array_length(h.decors) && q == undefined; i++) if (dist(h.decors[i].x, h.decors[i].y, xx, yy) < 34) q = { kind: "decor", o: h.decors[i], x: h.decors[i].x, y: h.decors[i].y, acts: [["Guardar", "save"]] };
	if (q == undefined) { o = habAt(h.walls, sX, sY); if (o != undefined) q = { kind: "wall", o: o, x: o.x, y: o.y, acts: [["Quitar", "save"]] }; }
	if (q == undefined) { var s = hab_seed_at(xx, yy); if (s != undefined) q = { kind: "seed", o: s, x: s.x, y: s.y, acts: [["Quitar", "del"]] }; }
	for (i = 0; i < array_length(h.trees) && q == undefined; i++) { var t = h.trees[i], g = t.growth;
		if (abs(xx - t.x) < (g >= 100 ? 70 : 40) && yy - t.y > (g >= 100 ? -190 : -90) && yy - t.y < 40)
			q = { kind: "tree", o: t, x: xx, y: yy, acts: (g < 100 && sd > 0) ? [["Usar semilla (" + string(sd) + ")", "boost"], ["Mover", "move"]] : [["Mover", "move"]] }; }
	for (i = 0; i < array_length(h.enclosures) && q == undefined; i++) { o = h.enclosures[i]; if (abs(dist(o.x, o.y, xx, yy) - o.radius) < 18) q = { kind: "pen", o: o, x: xx, y: yy, acts: [["Guardar", "save"]] }; }
	if (q == undefined) { o = habAt(h.water, sX, sY); if (o != undefined) q = { kind: "water", o: o, x: sX, y: sY, acts: [["Quitar charco", "plot"]] }; }
	if (q == undefined) { o = habAt(h.soil, sX, sY); if (o != undefined) { q = { kind: "soil", o: o, x: sX, y: sY, acts: [["Cultivo", "crops"], ["Pasto", "grass"]] }; if (sd > 0) array_push(q.acts, ["Árbol", "tree"]); array_push(q.acts, ["Quitar parcela", "plot"]); } }
	if (q == undefined) return false;
	global.hab.ctx = q; ST.habitatTrayOpen = false;
	sfx_play("tab"); return true;
}
function hab_ctx_draw(vw, vh) {
	var C = global.hab.ctx; if (C == undefined) return;
	var o = C.o, pet = C.kind == "pet", i, st = "", ti = "", df, A = C.acts;
	if (pet) { if (array_get_index(ST.habitatFauna, o) < 0) { hab_ctx_close(); return; } C.x = o.x; C.y = o.y; }
	var xx = C.x - ST.habitatCam.x + vw / 2, yy = C.y - ST.habitatCam.y + vh / 2;
	if (ST.habitatTool != "interact" || xx < 0 || yy < 0 || xx > vw || yy > vh) { hab_ctx_close(); return; }
	switch (C.kind) {
		case "pet": ti = o.name; st = o.untamed ? "Cría salvaje · probabilidad " + string(hab_tame_chance(o)) + "% · intentos " + string(o.tameAttemptsLeft) : "Nivel " + string(o.level);
			A = [["DAR " + string(comida_racion(o)) + " " + comida_nombre(comida_de(o)) + " · TIENES " + string(despensa_hay(comida_de(o))), "give"]];
			if (o.untamed) { if (despensa_hay("dorado") > 0) array_push(A, ["Fruto Dorado (" + string(despensa_hay("dorado")) + ")", "gold"]); array_push(A, ["Domesticar", "tame"], ["Ver ficha", "ficha"]); } else array_push(A, ["Acariciar", "pat"], ["Ajustes", "ficha"]);
			break;
		case "crop": df = habDef(global.HABITAT_CROPS_CATALOG, o.type) ?? global.HABITAT_CROPS_CATALOG[0]; ti = df.name;
			st = o.growth >= 100 ? "Listo · tócalo para cosechar" : ((o.growth < 5 && !(o[$ "brotada"] ?? false)) ? "Recién plantado " : "Creciendo ") + string(floor(o.growth)) + "% · " + hab_grow_left((100 - o.growth) * df.growSec / 100); break;
		case "decor": df = habDef(global.HABITAT_DECORS, o.type); ti = df != undefined ? df.name : "Decoración"; break;
		case "wall": ti = "Muro"; break;
		case "pen": ti = "Corral"; break;
		case "water": ti = "Charco"; break;
		case "soil": ti = "Tierra arada"; break;
		case "seed": ti = "Pasto " + global.GRASS[o.c][0]; st = hab_clock() - o.t < GRASS_MATURE ? "Brotando" : "Extendiéndose"; break;
		case "tree": ti = "Árbol"; st = o.growth >= 100 ? "Adulto" : (o.growth < 33.3 ? "Brote " : "Joven ") + string(floor(o.growth)) + "% · " + hab_grow_left((100 - o.growth) * TREE_SEC / 100); break;
	}
	var n = array_length(A), w = 0, wa = [], W, H; cv_font("lilita", 14);
	for (i = 0; i < n; i++) { wa[i] = max(74, cv_measure_text(tr(A[i][0])) + 24); if (!pet || i > 0) w += wa[i] + 8; }
	if (pet) { W = max(310, w + 20); H = o.untamed ? 190 : 236; }
	else { cv_font("lilita", 18); W = cv_measure_text(tr(ti)) + 64; cv_font("lilita", 13); W = max(170, W, st == "" ? 0 : cv_measure_text(tr(st)) + 32, w + 20); H = st == "" ? 92 : 110; }
	W = min(W, vw - 12);
	var X = round(clamp(xx - W / 2, 6, vw - W - 6)), arr = yy - H - (pet ? o.size + 26 : 34), Y = round(arr > 78 ? arr : min(vh - H - 8, yy + (pet ? o.size + 26 : 34))), by = Y + H - 50, px = X + 12;
	if (pet) { cv_stroke_style("#ffd45e"); cv_line_width(3); cv_begin(); cv_ellipse(xx, yy + o.size * .8, o.size + 14, (o.size + 14) * .45, 0, 0, TAU); cv_stroke(); }
	ui_btn(X, Y, W, H, "hab:none"); ui_mark("h_menu", X, Y, W, H);
	cr_rrect(X - 3, Y - 3, W + 6, H + 6, 18, "#08040f"); cr_rrect(X, Y, W, H, 16, "#6b3fb0"); cr_rrect(X + 3, Y + 3, W - 6, H - 6, 13, "#1b1036");
	hab_close_x(X + W - 34, Y + 7, "hab:ctxclose");
	if (pet) {
		cr_rrect(X + 12, Y + 12, 56, 56, 12, "#0c0616"); hab_pet_icon(o, X + 40, Y + 40, 48);
		cr_text(ti, X + 78, Y + 24, "#ffffff", 17, "left", "middle"); cr_para(st, X + 78, Y + 38, "#8cd9f8", 12, W - 92, "lilita", 15);
		var need = o.level * 60, full = o.level >= o.maxLevel, B = [["Vida", o.hp / o.maxHp, "#7dffc4", string(round(o.hp)) + "/" + string(o.maxHp)], ["XP", full ? 1 : o.xp / need, "#ffd45e", full ? "MÁX" : string(floor(o.xp)) + "/" + string(need)], ["Ánimo", o.happiness / 100, "#ff7ab8", string(round(o.happiness)) + "%"]], by0 = Y + 78;
		for (i = 0; i < (o.untamed ? 1 : 3); i++) { cr_plain(B[i][0], X + 14, by0 + i * 19, "#c9b6e6", 12, "left", "middle", "lilita"); cr_bar(X + 66, by0 - 6 + i * 19, W - 142, 12, B[i][1], B[i][2]); cr_plain(B[i][3], X + W - 12, by0 + i * 19, "#c9b6e6", 12, "right", "middle", "lilita"); }
		cr_btn(X + 12, by - 50, W - 24, 38, A[0][0], "mint", "hab:ctx:" + A[0][1], 14);
	} else { cr_text(ti, X + 14, Y + 20, "#ffffff", 18, "left", "middle"); if (st != "") cr_plain(st, X + 14, Y + 43, "#8cd9f8", 13, "left", "middle", "lilita", W - 28); }
	var k = (W - 24 - (w - 8)) / max(1, n - (pet ? 1 : 0));
	for (i = pet ? 1 : 0; i < n; i++) { cr_btn(px, by, wa[i] + k, 36, A[i][0], "violet", "hab:ctx:" + A[i][1], 13); px += wa[i] + k + 8; }
}
function hab_ctx_action(a) {
	var C = global.hab.ctx, h = PF.habitat, i; if (C == undefined) return;
	switch (a) {
		case "give": if (C.o.untamed) { ST.tameSel = C.o.id; hab_feed_wild(); } else hab_give(C.o); break;
		case "gold": ST.tameSel = C.o.id; hab_feed_wild(true); break;
		case "tame": ST.tameSel = C.o.id; hab_tame(); break;
		case "pat": C.o.happiness = min(100, C.o.happiness + 18); C.o.anim.hitFlash = .2; hab_heart(C.o.x, C.o.y - 18, "♥ FELIZ!", "#ff8fa9", 1.1); sfx_play("bounce"); break;
		case "ficha": ST.petSel = C.o.id; hab_ctx_close(); ST.habitatCat = "fauna"; ST.habitatTrayOpen = true; sfx_play("tab"); break;
		case "plot": hab_ctx_close(); parc_quita(C.x, C.y); break;
		case "save":
			hab_ctx_close();
			if (C.kind == "decor") { i = array_get_index(h.decors, C.o); if (i < 0) break; array_delete(h.decors, i, 1); PF.inventory.decors[$ C.o.type] = sget(PF.inventory.decors, C.o.type, 0) + 1; }
			else if (C.kind == "wall") { i = array_get_index(h.walls, C.o); if (i < 0) break; array_delete(h.walls, i, 1); if (C.o.hp >= WALL_HP) ecoGrant("dna", WALL_COST, "wall-refund"); }
			else { if (hab_wild_in(C.o) > 0) { pushToast("No puedes retirar el Corral mientras haya una cría salvaje dentro."); break; } i = array_get_index(h.enclosures, C.o); if (i < 0) break; array_delete(h.enclosures, i, 1); PF.inventory.enclosures++; }
			saveProfile(); hab_changed(); sfx_play("bounce"); break;
		case "del":
			if (C.kind == "seed") hab_remove_seed(C.o);
			else { i = array_get_index(h.crops, C.o); if (i >= 0) array_delete(h.crops, i, 1); saveProfile(); hab_changed(); sfx_play("bounce"); }
			hab_ctx_close(); break;
		case "boost": if (hab_tree_boost(C.o)) hab_ctx_open(C.x, C.y); break;
		case "move": hab_ctx_close(); hab_open_sow("tree"); hab_tree_move_mode(C.o); break;
		case "tree": hab_ctx_close(); hab_open_sow("tree"); hab_tree_plant_mode(); if (ST.habitatTool == "grass") hab_grass_tap(C.x, C.y); break;
		case "crops":   // planta ya con las primeras semillas que haya
			hab_ctx_close(); hab_open_sow("crops");
			var L = [ST.habitatSelectedCrop];
			for (i = 0; i < array_length(global.HABITAT_CROPS_CATALOG); i++) array_push(L, global.HABITAT_CROPS_CATALOG[i].id);
			for (i = 0; i < array_length(L); i++) if (sget(PF.inventory.crops, L[i], 0) > 0 || sget(h.tilePool, L[i], 0) > 0) {
				ST.habitatSelectedCrop = L[i]; ST.habitatTool = "plant"; hab_paint(C.x - ST.habitatCam.x + view_w() / 2, C.y - ST.habitatCam.y + view_h() / 2); break; }
			break;
		case "grass": hab_ctx_close(); hab_open_sow("grass"); if (array_length(h.grass.owned) > 0 && hab_grass_select(h.grass.owned[0])) hab_grass_tap(C.x, C.y); break;
	}
}
function hab_open_sow(kind) { ST.habitatCat = "crops"; ST.habitatSow = kind; ST.habitatTrayOpen = true; }

// ---------- acciones ----------
function hab_set_tool(t) { ST.habitatTool = t; sfx_play("pickup"); }
function habitat_action(parts) {
	var a = parts[1], v = array_length(parts) > 2 ? parts[2] : "", inv = PF.inventory, p, df;
	if (a == "none") return;
	if (a == "ctx") { hab_ctx_action(v); return; }
	if (string_pos("win", a) == 1 || string_pos("nest", a) == 1 && a != "nest") { hab_win_action(a, v); return; }
	hab_ctx_close();
	switch (a) {
		case "exit": habitat_toggle(false); break;
		case "cat":
			if (ST.habitatCat == v && ST.habitatTrayOpen) { ST.habitatTrayOpen = false; sfx_play("pickup"); break; }
			ST.habitatTrayOpen = true; ST.habitatCat = v;
			var T = ST.habitatTool;
			if ((v != "decor" && T == "place") || (v != "crops" && (T == "plant" || T == "grass" || T == "till" || T == "lake")) || (v != "enclosure" && (T == "place_enclosure" || T == "place_nest" || T == "wall"))) ST.habitatTool = "interact";
			sfx_play("pickup"); break;
		case "close": ST.habitatTrayOpen = false; sfx_play("pickup"); break;
		case "shop": habitat_toggle(false); global.lab.tab = "deco"; break;
		case "feed": hab_drop_food(); break;
		case "raid": hab_call_raid(); break;
		case "erase": hab_set_tool(ST.habitatTool == "erase" ? "interact" : "erase"); break;
		case "sow": ST.habitatSow = v; hab_set_tool("interact"); break;
		case "tool": hab_set_tool(v); break;
		case "crop":
			df = habDef(global.HABITAT_CROPS_CATALOG, v);
			if (sget(inv.crops, v, 0) <= 0 && sget(PF.habitat.tilePool, v, 0) <= 0) { pushToast("No tienes semillas de " + df.name + ". Consíguelas en los cofres de la TIENDA."); sfx_play("lose"); break; }
			ST.habitatSelectedCrop = v; hab_set_tool("plant"); break;
		case "grass": if (hab_grass_select(real(v))) pushToast("Pasto " + global.GRASS[real(v)][0] + ": toca tierra libre. Crece poco a poco."); break;
		case "tree": hab_tree_plant_mode(); break;
		case "encl": if (inv.enclosures <= 0) { pushToast("No tienes Corrales. Consíguelo en los cofres de la TIENDA."); sfx_play("lose"); } else hab_set_tool("place_enclosure"); break;
		case "wall": hab_set_tool("wall"); break;
		case "decor":
			df = habDef(global.HABITAT_DECORS, v);
			if (sget(inv.decors, v, 0) <= 0) { pushToast("No tienes \"" + df.name + "\". Consíguelo en los cofres de la TIENDA."); sfx_play("lose"); break; }
			ST.habitatSelectedDecor = v; hab_set_tool("place"); break;
		case "theme":
			if (arr_includes(PF.habitat.unlockedThemes, v)) { PF.habitat.theme = v; saveProfile(); sfx_play("pickup"); }
			else { pushToast("Sustrato \"" + habDef(global.HABITAT_THEMES, v).name + "\" bloqueado. Consíguelo en los cofres de la TIENDA."); sfx_play("lose"); }
			break;
		case "egg": hab_hatch(real(v)); break;
		case "pet": if (real(v) < array_length(ST.habitatFauna)) ST.petSel = ST.habitatFauna[real(v)].id; sfx_play("pickup"); break;
		case "tame": hab_tame(); break;
		case "tameoff": ST.tameOff = hab_wild_ids(); global.tour.tame = false; sfx_play("tab"); break;
		case "wfeed": hab_feed_wild(); break;
		case "wgold": hab_feed_wild(true); break;
		case "calm": p = hab_wild_target(); if (p != undefined) hab_calm(p); break;
		case "ptab": ST.petTab = v; global.ui_scroll[$ "hab_ficha"] = 0; sfx_play("tab"); break;
		case "give": hab_give(hab_sel_pet()); break;
		case "adapt": hab_adapt(hab_sel_pet(), v); break;
		case "keep": p = hab_sel_pet(); if (p != undefined && !p.untamed) almacen_guarda(p); break;
		case "store": hab_win("store"); break;
		case "breed": if (PF.habitat[$ "nido"] == undefined) pushToast("Coloca primero el Corral de Apareamiento (pestaña DEFENSA)."); else hab_win("breed"); break;
		case "nest": if (PF.habitat[$ "nido"] != undefined) { hab_win("breed"); break; } hab_set_tool("place_nest"); pushToast("Toca el suelo donde quieres el corral."); break;
		case "block":
			if (parc_hay(v) <= 0 && !global.tut.active) {
				if (global.tour.active) break;   // el recorrido guiado nunca gasta ADN
				if (!parc_compra(v)) { pushToast("Necesitas " + string(global.HAB_BLOCK_PRICE[$ v]) + " ADN."); sfx_play("lose"); break; }
				pushToast("+" + string(HAB_PACK) + " bloques de " + parc_nombre(v) + ".");
			}
			if (v != "soil") ST.waterKind = v; hab_set_tool(v == "soil" ? "till" : "lake"); break;
		case "deploy":
			p = hab_sel_pet(); if (p == undefined || p.untamed) break;
			var n = 0; for (var i = 0, _q1 = ST.habitatFauna; i < array_length(_q1); i++) if (_q1[i].deployed) n++;
			if (!p.deployed && n >= 4) { pushToast("Máximo 4 criaturas en batalla."); sfx_play("lose"); break; }
			p.deployed = !p.deployed; syncHabitatFaunaToProfile(); sfx_play("pickup"); break;
		case "boom": p = hab_sel_pet(); if (p != undefined) hab_explode_pet(p); break;
		case "fast": p = hab_sel_pet(); if (p != undefined && !p.untamed) { p.fasting = !p.fasting; syncHabitatFaunaToProfile(); sfx_play("pickup"); } break;
	}
}
/// Teclado y arrastre en el hábitat (los clics llegan por habitat_click cuando no caen en un botón)
function habitat_input() {
	if (keyboard_check_pressed(ord("H"))) { habitat_toggle(!ST.habitatMode); return; }
	if (!ST.habitatMode) return;
	if (global.hab.win != undefined) { if (keyboard_check_pressed(vk_escape)) hab_win_action("winclose", ""); return; }
	if (keyboard_check_pressed(ord("F"))) hab_drop_food();
	if (keyboard_check_pressed(ord("T"))) hab_tame();
	if (keyboard_check_pressed(vk_escape)) {
		if (global.hab.ctx != undefined) hab_ctx_close();
		else if (ST.habitatTrayOpen) ST.habitatTrayOpen = false;
		else if (ST.habitatTool != "interact") ST.habitatTool = "interact";
		else { habitat_toggle(false); return; }
	}
	if (!mouse_check_button(mb_left) || global.IS_TOUCH) ST.habDrag = false;
	else if (ST.habDrag && !mouse_check_button_pressed(mb_left) && ui_hit(ST.mouse.x, ST.mouse.y) == undefined) hab_paint(ST.mouse.x, ST.mouse.y);
}
