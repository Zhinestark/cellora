/// scr_decor — Decoración del mapa por bioma (no afecta la jugabilidad), manchas de suelo y motas de plancton.

global.decor = undefined;
global.decorPatches = undefined;
global.decorFlow = ["129,212,248", "225,244,253"];
global.motes = undefined;
global.drng = 1;
#macro DECOR_CELL 512
#macro DECOR_LN "rgba(9,24,29,.85)"

function drng_seed(s) { global.drng = (abs(floor(s)) mod 2147483647) + 1; }
function drng() { global.drng = (global.drng * 1103515245 + 12345) & 0x7FFFFFFF; return global.drng / 2147483648; }

function rebuildMapDecor() { global.decor = undefined; global.decorPatches = undefined; }
function decor_blocked(xx, yy, pad) {
	var W = global.WORLD_SIZE;
	if (xx < 150 || yy < 150 || xx > W - 150 || yy > W - 150) return true;
	if (dist(xx, yy, global.ALLY_BASE.x, global.ALLY_BASE.y) < 460 + pad || dist(xx, yy, global.ENEMY_BASE.x, global.ENEMY_BASE.y) < 460 + pad) return true;
	var S = global.MAP_SECTORS;
	for (var i = 0; i < array_length(S); i++) if (dist(xx, yy, S[i].x, S[i].y) < 140 + pad) return true;
	return false;
}
function decor_add(list, type, xx, yy) {
	array_push(list, { type: type, x: xx, y: yy, k: 3 + floor(drng() * 2), ph: drng() * 6.28, rot: (drng() - 0.5) * 0.5 });
}
function decor_build() {
	var th = mapTheme(), list = [], W = global.WORLD_SIZE;
	drng_seed(ST.mapSeed != 0 ? ST.mapSeed : 20261215);
	var L = th[$ "layout"] ?? { clusterCount: [4, 5], clusterSpread: 0.75, objectSpread: 90, globalCount: 170 };
	global.decorFlow = th.flow;
	var sc2 = global.MAP_SCALE * global.MAP_SCALE;
	var S = global.MAP_SECTORS;
	for (var si = 0; si < array_length(S); si++) {
		var sec = S[si];
		if (si >= array_length(th.biome)) continue;
		var types = th.biome[si];
		var clusters = L.clusterCount[0] + floor(drng() * (L.clusterCount[1] - L.clusterCount[0] + 1));
		for (var c = 0; c < clusters; c++) {
			var a = drng() * 6.28, d = sec.r * (0.18 + drng() * (L[$ "clusterSpread"] ?? 0.75));
			var cx = sec.x + cos(a) * d, cy = sec.y + sin(a) * d;
			var n = 3 + floor(drng() * 4);
			for (var i = 0; i < n; i++) {
				var aa = drng() * 6.28, dd = 20 + drng() * (L[$ "objectSpread"] ?? 90), xx = cx + cos(aa) * dd, yy = cy + sin(aa) * dd;
				if (decor_blocked(xx, yy, 0)) continue;
				decor_add(list, types[floor(drng() * array_length(types))], xx, yy);
			}
		}
	}
	var bucket = ds_map_create();
	for (var q = 0; q < array_length(list); q++) bucket[? string(floor(list[q].x / 170)) + "," + string(floor(list[q].y / 170))] = 1;
	var target = round((L[$ "globalCount"] ?? 170) * sc2);
	for (var gi = 0, tries = 0; gi < target && tries < 1500 * sc2; tries++) {
		var gx = 150 + drng() * (W - 300), gy = 150 + drng() * (W - 300);
		if (decor_blocked(gx, gy, 40)) continue;
		var near = false, bx = floor(gx / 170), by = floor(gy / 170);
		for (var dx = -1; dx <= 1 && !near; dx++) for (var dy = -1; dy <= 1; dy++) if (ds_map_exists(bucket, string(bx + dx) + "," + string(by + dy))) { near = true; break; }
		if (near) continue;
		bucket[? string(bx) + "," + string(by)] = 1; gi++;
		decor_add(list, th.global[floor(drng() * array_length(th.global))], gx, gy);
	}
	ds_map_destroy(bucket);
	var grid = {};
	for (var k = 0; k < array_length(list); k++) {
		var o = list[k], key = string(floor(o.x / DECOR_CELL)) + "," + string(floor(o.y / DECOR_CELL));
		if (grid[$ key] == undefined) grid[$ key] = [];
		array_push(grid[$ key], o);
	}
	var pl = [], nP = round(70 * sc2);
	for (var p = 0; p < nP; p++) {
		var px = drng() * W, py = drng() * W, tints = th.patches;
		array_push(pl, { x: px, y: py, r: 180 + drng() * 260, col: tints[floor(drng() * array_length(tints))], a: 0.07 + drng() * 0.05 });
	}
	global.decor = grid; global.decorPatches = pl;
}

// ---------- arte celular de la decoración ----------
function dec_R(xx, yy, w, h, col) { cv_fill_style(col); cv_fill_rect(round(xx), round(yy), round(w), round(h)); }
function dec_SH(w, h, a) {
	cv_fill_style("rgba(0,0,0," + string(a) + ")"); cv_fill_rect(round(-w), round(-h / 2), round(w * 2), round(h));
	cv_fill_style("rgba(0,0,0," + string(a * 0.6) + ")"); cv_fill_rect(round(-w * 0.6), round(-h), round(w * 1.2), round(h * 2));
}
function dec_dg(xx, yy, rad, a, b) { return cv_radial(xx - rad * 0.35, yy - rad * 0.4, rad * 0.08, xx, yy, rad * 1.05).add(0, a).add(1, b); }
function dec_cell(xx, yy, rx, ry, a, b, w = 1.5) { artOval(dec_dg(xx, yy, max(rx, ry), a, b), DECOR_LN, xx, yy, rx, ry, w); }
function dec_nuc(xx, yy, rad, col) {
	artOval(col, "rgba(22,8,50,.8)", xx, yy, rad, rad * 0.92, 1);
	artOval("rgba(255,255,255,.85)", "rgba(255,255,255,0)", xx - rad * 0.3, yy - rad * 0.35, rad * 0.3, rad * 0.25, 0.1);
}
function dec_capsule(xx, yy, len, wid, fill) {
	var h = wid / 2;
	cv_begin(); cv_move(xx - len / 2 + h, yy - h); cv_line(xx + len / 2 - h, yy - h);
	cv_arc(xx + len / 2 - h, yy, h, -pi / 2, pi / 2); cv_line(xx - len / 2 + h, yy + h);
	cv_arc(xx - len / 2 + h, yy, h, pi / 2, pi * 1.5); art_end(fill, DECOR_LN, 1.5);
}
function dec_thick(col, w, x1, y1, cx, cy, x2, y2) {
	artStroke(DECOR_LN, w + 2.6, x1, y1, cx, cy, x2, y2); artStroke(col, w, x1, y1, cx, cy, x2, y2);
	artStroke("rgba(255,255,255,.35)", max(1, w * 0.28), x1 - w * 0.2, y1, cx - w * 0.2, cy, x2 - w * 0.2, y2);
}
function dec_hex(rot, k = 1) { var out = []; for (var i = 0; i < 6; i++) array_push(out, [cos(i * TAU / 6 + rot) * k, sin(i * TAU / 6 + rot) * k]); return out; }
function dec_ring_stroke(col, w, xx, yy, rr) { cv_stroke_style(col); cv_line_width(w); cv_begin(); cv_arc(xx, yy, rr, 0, TAU); cv_stroke(); }

global.DEC_PAL = [{ a: "#dafef7", b: "#2a9c9f", n: "#b092f7" }, { a: "#e5fdc2", b: "#3f9b3a", n: "#f076a9" }, { a: "#fee1ee", b: "#a85096", n: "#6be3f5" }, { a: "#d4effe", b: "#3b91c4", n: "#fae08d" }];
global.DEC_VIR = [["#e6ddfe", "#5e3aed", "#cbb6fc"], ["#fedae8", "#be184f", "#f7aacc"], ["#e1fdba", "#487c0f", "#b7f264"], ["#cbeffd", "#156e8a", "#8cd9f8"]];

function aPebble(r, v, f) {
	var P = global.DEC_PAL[v], L = [[-0.55, 0.25, 0.62], [0.5, 0.15, 0.5], [-0.02, -0.5, 0.4]];
	for (var i = 0; i < 3; i++) {
		var xx = L[i][0], yy = L[i][1], rr = r * L[i][2] * (1 + sin(f + i * 2) * 0.05);
		dec_cell(xx * r, yy * r, rr, rr * 0.92, P.a, P.b);
		dec_ring_stroke("rgba(255,255,255,.4)", 1, xx * r, yy * r, rr * 0.68);
		dec_nuc(xx * r + rr * 0.12, yy * r + rr * 0.1, rr * 0.3, P.n);
	}
}
function aBacilli(r, v, f) {
	var w = sin(f);
	artStroke("#9ab84a", max(1.4, r * 0.07), -2 * r, 0.2 * r, -2.5 * r, 0.2 * r + w * 0.5 * r, -2.8 * r, -0.1 * r - w * 0.3 * r);
	artStroke("#9ab84a", max(1.4, r * 0.07), 2 * r, 0.25 * r, 2.4 * r, 0.3 * r - w * 0.5 * r, 2.8 * r, 0.6 * r + w * 0.3 * r);
	var L = [[-1.3, 0.15], [0, -0.1], [1.3, 0.2]];
	for (var i = 0; i < 3; i++) {
		cv_save(); cv_translate(L[i][0] * r, L[i][1] * r); cv_rotate((i - 1) * 0.12 + sin(f + i) * 0.03);
		var gr = cv_linear(0, -r * 0.31, 0, r * 0.31).add(0, (i mod 2) ? "#d5ec88" : "#e8f6aa").add(1, (i mod 2) ? "#729330" : "#84a83a");
		dec_capsule(0, 0, r * 1.3, r * 0.62, gr);
		artStroke("rgba(64,90,20,.55)", r * 0.1, -r * 0.4, 0, 0, r * 0.12 * sin(f + i), r * 0.4, 0);
		artStroke("rgba(255,255,255,.6)", r * 0.1, -r * 0.45, -r * 0.18, 0, -r * 0.22, r * 0.45, -r * 0.18);
		cv_restore();
	}
}
function aVilli(r, v, f) {
	dec_cell(0, 0.95 * r, 1.7 * r, 0.6 * r, "#d98cbc", "#582a5a");
	var L = [[-1, 1.9], [0, 2.5], [1, 1.7]];
	for (var k = 0; k < 3; k++) {
		var i = L[k][0], H = L[k][1];
		var xx = i * 0.85 * r, sx = sin(f + i * 1.4) * 0.22 * r, y0 = 0.85 * r;
		dec_thick("#b46096", r * 0.62, xx, y0, xx + sx * 0.4, y0 - H * r * 0.55, xx + sx, y0 - H * r);
		dec_cell(xx + sx, y0 - H * r, r * 0.38 * (1 + sin(f + k) * 0.08), r * 0.38, "#fff1fe", "#d97df5", 1.3);
	}
}
function aVirus(r, v, f) {
	var P = global.DEC_VIR[v];
	cv_translate(0, sin(f) * 0.07 * r);
	for (var i = 0; i < 10; i++) {
		var a = i * TAU / 10 + f / 10, l = (1.55 + 0.07 * sin(f + i)) * r, x1 = cos(a) * 0.85 * r, y1 = sin(a) * 0.85 * r, x2 = cos(a) * l, y2 = sin(a) * l;
		artStroke(DECOR_LN, max(1.6, r * 0.12) + 2, x1, y1, x1, y1, x2, y2); artStroke(P[2], max(1.6, r * 0.12), x1, y1, x1, y1, x2, y2);
		dec_cell(x2, y2, r * 0.2, r * 0.2, "#fef0ff", "#d97df5", 1.2);
	}
	artPolyShape(dec_dg(0, 0, r, P[0], P[1]), DECOR_LN, dec_hex(f / 6), r, 1.8);
	cv_stroke_style("rgba(255,255,255,.4)"); cv_line_width(1);
	cv_begin(); var hp = dec_hex(f / 6, r * 0.62);
	for (var k = 0; k < 6; k++) { if (k == 0) cv_move(hp[k][0], hp[k][1]); else cv_line(hp[k][0], hp[k][1]); }
	cv_close(); cv_stroke();
	var h1 = dec_hex(f / 6, r);
	for (var j = 0; j < 6; j++) { cv_begin(); cv_move(h1[j][0] * 0.62, h1[j][1] * 0.62); cv_line(h1[j][0], h1[j][1]); cv_stroke(); }
	dec_nuc(0, 0, r * 0.3, "#371d95");
}
function aColony(r, v, f) {
	var P = global.DEC_PAL[v];
	var L = [[0, 0, 0.7, 0], [1.25, 0.15, 0.58, 1], [0.62, -1.0, 0.58, 2], [-0.62, -1.0, 0.58, 3], [-1.25, 0.15, 0.58, 4], [-0.55, 1.0, 0.58, 5], [0.6, 1.05, 0.58, 6]];
	array_sort(L, function(a, b) { return a[1] - b[1]; });
	for (var q = 0; q < 7; q++) {
		var xx = L[q][0], yy = L[q][1], k = L[q][2], i = L[q][3];
		var rr = r * k * (1 + sin(f + i * 1.3) * 0.05);
		dec_cell(xx * r, yy * r, rr, rr * 0.94, (i mod 2) ? P.a : "#ffffff", (i mod 2) ? P.b : shadeHex(P.b, -0.1));
		dec_nuc(xx * r + rr * 0.1, yy * r + rr * 0.1, rr * 0.34, (i mod 3) ? P.n : "#f77584");
	}
}
function aFlagella(r, v, f) {
	var cols = ["#34d3a1", "#86efbf", "#22c57a"], n = 16;
	for (var k = 0; k < 3; k++) {
		var s = k - 1, pts = [];
		for (var i = 0; i <= n; i++) { var u = i / n; array_push(pts, [s * 0.55 * r + s * 0.5 * r * u + sin(f + s * 1.9 + u * 4) * 0.5 * r * u, 1.5 * r - 3.9 * r * u, u]); }
		cv_line_cap("round");
		for (var pass = 0; pass < 2; pass++) {
			cv_stroke_style(pass == 0 ? DECOR_LN : cols[k]);
			for (var j = 1; j <= n; j++) {
				var p = pts[j], qq = pts[j - 1];
				cv_line_width(max(1.2, r * 0.42 * (1 - 0.75 * p[2])) + (pass ? 0 : 2.4));
				cv_begin(); cv_move(qq[0], qq[1]); cv_line(p[0], p[1]); cv_stroke();
			}
		}
		var e = pts[n]; dec_cell(e[0], e[1], r * 0.2, r * 0.2, "#edfef7", "#34d3a1", 1.2);
	}
	dec_cell(0, 1.75 * r, 1.15 * r, 0.7 * r, "#7fe6bd", "#1b6b4e"); dec_nuc(0.1 * r, 1.8 * r, 0.3 * r, "#f076a9");
}
function aCiliate(r, v, f) {
	var P = global.DEC_PAL[v], n = 17;
	for (var i = 0; i < n; i++) {
		var a = -pi + pi * (i + 0.5) / n, x0 = cos(a) * 1.3 * r, y0 = 0.5 * r + sin(a) * 1.05 * r, w = sin(f + i * 0.8) * 0.14 * r;
		var x2 = x0 + cos(a) * 0.75 * r + w, y2 = y0 + sin(a) * 0.75 * r;
		artStroke(DECOR_LN, max(1.4, r * 0.1) + 2, x0, y0, x0 + cos(a) * 0.4 * r + w, y0 + sin(a) * 0.4 * r, x2, y2);
		artStroke(P.a, max(1.4, r * 0.1), x0, y0, x0 + cos(a) * 0.4 * r + w, y0 + sin(a) * 0.4 * r, x2, y2);
	}
	dec_cell(0, 0.5 * r, 1.35 * r, 1.1 * r, P.a, P.b);
	cv_stroke_style("rgba(255,255,255,.4)"); cv_line_width(1); cv_begin(); cv_ellipse(0, 0.5 * r, 1.05 * r, 0.82 * r, 0, 0, TAU); cv_stroke();
	dec_nuc(0.05 * r, 0.55 * r, 0.42 * r, P.n);
	artOval("rgba(255,255,255,.5)", "rgba(255,255,255,0)", 0.75 * r, 0.3 * r, 0.14 * r, 0.1 * r, 0.1);
}
function aMito(r, v, f) {
	cv_rotate(-0.4);
	dec_cell(0, 0, 1.75 * r, 0.95 * r, "#fdeeb2", "#d38f10", 1.8);
	cv_stroke_style("rgba(118,70,4,.55)"); cv_line_width(1.2); cv_begin(); cv_ellipse(0, 0, 1.48 * r, 0.72 * r, 0, 0, TAU); cv_stroke();
	cv_stroke_style("rgba(136,78,4,.8)"); cv_line_width(max(1.2, r * 0.09)); cv_line_join("round"); cv_line_cap("round");
	for (var i = -3; i <= 3; i++) { var xx = i * 0.42 * r, s = (i mod 2 == 0) ? -1 : 1; cv_begin(); cv_move(xx, s * 0.7 * r); cv_line(xx + 0.14 * r, s * 0.3 * r); cv_line(xx - 0.05 * r, -s * 0.05 * r); cv_stroke(); }
	var ga = cv_get_alpha();
	cv_alpha(ga * (0.25 + 0.2 * (0.5 + 0.5 * sin(f)))); artOval("#fef8d1", "rgba(255,255,255,0)", 0, 0, 1.3 * r, 0.55 * r, 0.1); cv_alpha(ga);
	artOval("rgba(255,255,255,.7)", "rgba(255,255,255,0)", -0.9 * r, -0.5 * r, 0.35 * r, 0.14 * r, 0.1);
}
function aPore(r, v, f) {
	artPolyShape(dec_dg(0, 0, 1.5 * r, "#9c8450", "#2a2214"), DECOR_LN, dec_hex(pi / 6, 1.5), r, 2);
	var pu = 0.65 + 0.35 * sin(f);
	var hg = cv_radial(0, 0, 1, 0, 0, 0.9 * r).add(0, "rgba(253,239,178," + string(pu) + ")").add(0.55, "#ee9c12").add(1, "#7c2612");
	artPolyShape(hg, DECOR_LN, dec_hex(pi / 6, 0.88), r, 1.6);
	for (var i = 0; i < 6; i++) { var a = i * TAU / 6; dec_cell(cos(a) * 1.2 * r, sin(a) * 1.2 * r, 0.3 * r, 0.3 * r, "#e6d19b", "#6b582e", 1.2); }
}
function aLily(r, v, f) {
	var G = [["#acf5a8", "#2f8f5d"], ["#d9f8a3", "#487c0f"], ["#a7f3d7", "#0f766e"], ["#d3f6a0", "#3c6212"]][v];
	var a0 = 0.4 + v * 1.4;
	cv_translate(0, sin(f) * 0.04 * r);
	cv_begin(); cv_move(0, 0); cv_arc(0, 0, 1.65 * r, a0, a0 + TAU - 0.7); cv_close(); art_end(dec_dg(0, 0, 1.7 * r, G[0], G[1]), DECOR_LN, 2);
	cv_stroke_style("rgba(255,255,255,.28)"); cv_line_width(1);
	for (var i = 0; i < 6; i++) { var a = a0 + 0.5 + i * 0.85; cv_begin(); cv_move(0, 0); cv_line(cos(a) * 1.4 * r, sin(a) * 1.4 * r); cv_stroke(); }
	var pet = ["#fdced3", "#fbcfe3", "#fbe88d", "#e2d6fe"][v];
	cv_save(); cv_translate(0.15 * r, -0.1 * r);
	for (var k = 0; k < 7; k++) { cv_save(); cv_rotate(k * TAU / 7 + f * 0.04); dec_cell(0.42 * r, 0, 0.36 * r, 0.17 * r, "#ffffff", pet, 1.1); cv_restore(); }
	dec_cell(0, 0, 0.2 * r, 0.2 * r, "#fdf2b0", "#ee9c12", 1);
	cv_restore();
	artOval("rgba(255,255,255,.8)", "rgba(255,255,255,0)", -0.8 * r, 0.5 * r, 0.1 * r, 0.07 * r, 0.1);
}
function aReed(r, v, f) {
	var cols = [["#82b04a", "#5a8a2f"], ["#96c25a", "#659a35"], ["#75a845", "#507f28"], ["#a0c76b", "#6b9a3a"]][v];
	var L = [[-0.95, 2.1], [-0.4, 2.8], [0.1, 3.2], [0.6, 2.5], [1.1, 1.9]];
	for (var i = 0; i < 5; i++) {
		var xx = L[i][0], H = L[i][1], sx = sin(f + i * 1.3) * 0.28 * r, y0 = 1.2 * r;
		dec_thick(cols[i mod 2], r * 0.2, xx * r, y0, xx * r + sx * 0.3, y0 - H * r * 0.55, xx * r + sx, y0 - H * r);
		if (i mod 2 == 0) {
			cv_save(); cv_translate(xx * r + sx, y0 - H * r + 0.2 * r); cv_rotate(-pi / 2 + sx * 0.03);
			dec_capsule(0, 0, 0.95 * r, 0.38 * r, cv_linear(0, -r * 0.2, 0, r * 0.2).add(0, "#b97f4a").add(1, "#6b4223"));
			cv_restore();
		}
	}
}
function aPod(r, v, f) {
	var P = [["#e1fdba", "#487c0f", "#b7f264"], ["#d3f6a0", "#335314", "#9ce635"], ["#c7f9d7", "#145337", "#4ade9a"], ["#eafbbc", "#5f9e12", "#f8d54c"]][v];
	var pulse = 0.5 + 0.5 * sin(f);
	dec_cell(-1.15 * r, 0.5 * r, 0.5 * r, 0.6 * r, P[0], P[1], 1.5);
	dec_cell(1.2 * r, 0.55 * r, 0.45 * r, 0.55 * r, P[0], P[1], 1.5);
	dec_cell(0, 0.1 * r, 1.0 * r, 1.2 * r, P[0], P[1], 1.8);
	var L = [[-0.4, -0.1], [0.35, 0.2], [-0.1, 0.55], [0.45, -0.35]];
	for (var i = 0; i < 4; i++) artOval(P[2], "rgba(13,60,10,.5)", L[i][0] * r, L[i][1] * r, 0.17 * r, 0.15 * r, 0.8);
	var hg = cv_radial(0, -0.95 * r, 1, 0, -0.95 * r, 0.55 * r).add(0, "rgba(233,251,204," + string(0.7 + 0.3 * pulse) + ")").add(1, P[1]);
	artOval(hg, DECOR_LN, 0, -0.95 * r, 0.55 * r, 0.28 * r, 1.5);
	for (var k = 0; k < 3; k++) { var u = frac(f / TAU + k / 3), s = 0.11 * r * (1 - u * 0.5); dec_cell(sin(k * 2 + f * 0.5) * 0.4 * r, -1.1 * r - u * 1.6 * r, s, s, "#fefbe1", "#9ce635", 0.8); }
}
global.DEC_ROCKS = [[[-1.2, 0.3], [-0.8, -0.7], [0.1, -1.0], [1.0, -0.6], [1.3, 0.2], [0.7, 0.8], [-0.4, 0.85]], [[-1.1, 0.5], [-1.0, -0.4], [-0.2, -0.95], [0.9, -0.8], [1.25, 0.0], [0.9, 0.8], [0.0, 0.95]], [[-1.3, 0.1], [-0.6, -0.8], [0.4, -0.9], [1.2, -0.3], [1.1, 0.6], [0.2, 0.95], [-0.7, 0.7]], [[-1.0, 0.6], [-1.2, -0.2], [-0.3, -1.0], [0.8, -0.9], [1.3, 0.1], [0.8, 0.9], [-0.2, 0.8]]];
function aRock(r, v, f) {
	var pu = 0.5 + 0.5 * sin(f), sets = global.DEC_ROCKS;
	artPolyShape(dec_dg(0, 0, 1.6 * r, "#7a6960", "#2a1f1c"), DECOR_LN, sets[v], r, 2);
	var sm = [], src = sets[(v + 1) & 3];
	for (var i = 0; i < array_length(src); i++) array_push(sm, [src[i][0] * 0.45 + 0.9, src[i][1] * 0.45 + 0.75]);
	artPolyShape(dec_dg(0.9 * r, 0.75 * r, 0.8 * r, "#6b5950", "#241916"), DECOR_LN, sm, r, 1.6);
	var al = 0.55 + 0.4 * pu, C = [[-0.7, -0.3, -0.3, 0.0, 0.1, -0.2], [0.1, 0.1, 0.35, 0.5, 0.8, 0.35], [-0.5, 0.4, -0.2, 0.2, -0.05, 0.5]];
	for (var k = 0; k < 3; k++) { var p = C[k];
		artStroke("rgba(248,112,37," + string(al) + ")", r * 0.12, p[0] * r, p[1] * r, p[2] * r, p[3] * r, p[4] * r, p[5] * r);
		artStroke("rgba(251,232,141," + string(al * 0.8) + ")", r * 0.04, p[0] * r, p[1] * r, p[2] * r, p[3] * r, p[4] * r, p[5] * r); }
	artStroke("rgba(255,255,255,.2)", r * 0.1, -0.8 * r, -0.55 * r, -0.3 * r, -0.85 * r, 0.4 * r, -0.8 * r);
}
function aSulfur(r, v, f) {
	var P = [["#fdf7b2", "#ce9a10"], ["#fcf0a3", "#d99e07"], ["#fdf9c6", "#c3910c"], ["#fceeab", "#d39b10"]][v];
	var L = [[-0.9, 0.7, 0.5, 1.7, -0.32], [0.9, 0.6, 0.55, 1.5, 0.35], [0.4, 0.9, 0.5, 1.8, 0.12], [-0.25, 0.9, 0.7, 2.4, -0.06]];
	for (var i = 0; i < 4; i++) {
		var xx = L[i][0], yy = L[i][1], w = L[i][2], h = L[i][3];
		cv_save(); cv_translate(xx * r, yy * r); cv_rotate(L[i][4]);
		artPolyShape(dec_dg(0, -h * r * 0.5, h * r * 0.6, P[0], P[1]), DECOR_LN, [[-w * 0.6, 0], [-w * 0.5, -h * 0.82], [0, -h], [w * 0.5, -h * 0.82], [w * 0.6, 0]], r, 1.6);
		cv_stroke_style("rgba(255,255,255,.55)"); cv_line_width(1); cv_begin(); cv_move(-w * 0.2 * r, -0.05 * r); cv_line(-w * 0.15 * r, -h * 0.8 * r); cv_stroke();
		cv_stroke_style("rgba(136,88,4,.4)"); cv_begin(); cv_move(w * 0.2 * r, 0); cv_line(w * 0.14 * r, -h * 0.85 * r); cv_stroke();
		cv_restore();
	}
	artOval("rgba(255,255,255," + string(0.4 + 0.4 * (0.5 + 0.5 * sin(f * 2))) + ")", "rgba(255,255,255,0)", -0.1 * r, -1.5 * r, 0.1 * r, 0.1 * r, 0.1);
}
function aChimney(r, v, f) {
	var pu = 0.5 + 0.5 * sin(f);
	artPolyShape(dec_dg(0, 0, 2 * r, "#5b4942", "#1c1311"), DECOR_LN, [[-1.1, 1.0], [-0.8, 0.2], [-0.95, -0.7], [-0.62, -1.6], [-0.4, -2.1], [0.4, -2.1], [0.66, -1.5], [0.9, -0.6], [0.8, 0.3], [1.15, 1.0]], r, 2);
	cv_stroke_style("rgba(0,0,0,.35)"); cv_line_width(1.2);
	var Y = [-1.4, -0.6, 0.2];
	for (var i = 0; i < 3; i++) { var yy = Y[i]; cv_begin(); cv_move(-0.85 * r, yy * r); cv_line(-0.1 * r, (yy + 0.12) * r); cv_line(0.85 * r, (yy - 0.05 * ((i mod 2) ? 1 : -1)) * r); cv_stroke(); }
	var hg = cv_radial(0, -2.1 * r, 1, 0, -2.1 * r, 0.6 * r).add(0, "rgba(251,232,141," + string(0.8 + 0.2 * pu) + ")").add(0.5, "rgba(242,108,29,.9)").add(1, "#7c2612");
	artOval(hg, DECOR_LN, 0, -2.1 * r, 0.5 * r, 0.22 * r, 1.4);
	artStroke("rgba(242,108,29," + string(0.35 + 0.3 * pu) + ")", r * 0.1, -0.3 * r, 0.6 * r, -0.2 * r, -0.2 * r, -0.1 * r, -1.2 * r);
}
global.DEC_SPEC = {
	pebble: [17, aPebble], bone: [15, aBacilli], tube: [14, aVilli], mushroom: [14, aVirus], coral: [13, aColony], kelp: [12, aFlagella], anemone: [14, aCiliate], crystal: [15, aMito], vent: [14, aPore],
	lily: [15, aLily], reed: [12, aReed], pod: [13, aPod], rock: [14, aRock], sulfur: [13, aSulfur], chimney: [11, aChimney]
};
function dec_stamp_fn(tt, d) { d.fn(d.r, d.v, tt * 5.99); }
function dec_stamp(name, o, t, rot, baseY) {
	var sp = global.DEC_SPEC[$ name], r = round(sp[0] * (o.k > 3 ? 1.2 : 0.95)), v = floor(o.ph * 0.65) & 3;
	cv_save(); cv_translate(0, baseY * r); dec_SH(r * 1.2, r * 0.38, 0.22); cv_restore();
	stampPixel(name + string(v), r, rot, t * 0.4 + o.ph * 0.7, dec_stamp_fn, { fn: sp[1], r: r, v: v });
	return r;
}
function dec_glow(k, size, rgb, a0, a1, t, sp, ph) {
	var a = 0.5 + 0.5 * sin(t * sp + ph);
	cv_fill_style(cv_radial(0, 0, 0, 0, 0, size * k).add(0, "rgba(" + rgb + "," + string(a0 + a1 * a) + ")").add(1, "rgba(" + rgb + ",0)"));
	cv_fill_rect(-size * k, -size * k, 2 * size * k, 2 * size * k);
}
function decor_draw_one(o, t) {
	var k = o.k, ga = cv_get_alpha();
	switch (o.type) {
		case "lily": dec_stamp("lily", o, t, 0, 0.6); break;
		case "reed": dec_stamp("reed", o, t, 0, 1.2); break;
		case "pod": dec_glow(k, 11, "183,242,100", 0.16, 0.1, t, 1.6, o.ph); dec_stamp("pod", o, t, 0, 1.0); break;
		case "rock": dec_stamp("rock", o, t, 0, 0.8); break;
		case "sulfur": dec_glow(k, 10, "243,191,28", 0.14, 0.1, t, 1.3, o.ph); dec_stamp("sulfur", o, t, 0, 0.9); break;
		case "chimney":
			var r = dec_stamp("chimney", o, t, 0, 1.0);
			for (var i = 0; i < 5; i++) { var f = frac(t * 0.35 + o.ph + i * 0.2); cv_fill_style("rgba(203,218,225," + string(0.34 * (1 - f)) + ")"); var sz = 3 + round(f * 6); cv_fill_rect(round(sin(t + i * 1.6) * 5 + f * 12), round(-r * 2.3 - f * 64), sz, sz); }
			break;
		case "ember":
			cv_alpha(ga * (0.25 + 0.45 * (0.5 + 0.5 * sin(t * 3.4 + o.ph))));
			dec_R(-k * 3, -k * 0.5, k * 6, k, "rgba(249,146,77,.25)"); dec_R(-k * 2, -k * 2, k * 4, k * 4, "rgba(242,108,29,.35)"); dec_R(-k, -k, 2 * k, 2 * k, "#f9924d"); dec_R(-k * 0.5, -k * 0.5, k, k, "#fcf0c9");
			break;
		case "smoke":
			for (var i2 = 0; i2 < 5; i2++) { var f2 = frac(t * 0.22 + o.ph + i2 * 0.2); cv_fill_style("rgba(148,173,184," + string(0.3 * sin(f2 * 3.1416)) + ")"); var sz2 = 4 + round(f2 * 12); cv_fill_rect(round(sin(i2 * 2 + o.ph + t * 0.6) * 8 + f2 * 18), round(-f2 * 78), sz2, sz2); }
			break;
		case "wisp":
			var wx = sin(t * 0.7 + o.ph) * 16, wy = -20 + cos(t * 0.9 + o.ph) * 9, wa = 0.5 + 0.5 * sin(t * 2.3 + o.ph * 2);
			cv_alpha(ga * (0.35 + 0.5 * wa));
			dec_R(wx - 6, wy - 1, 12, 2, "rgba(211,246,160,.3)"); dec_R(wx - 4, wy - 4, 8, 8, "rgba(183,242,100,.4)"); dec_R(wx - 2, wy - 2, 4, 4, "#d3f6a0"); dec_R(wx - 1, wy - 1, 2, 2, "#ffffff");
			break;
		case "bubbles":
			for (var i3 = 0; i3 < 4; i3++) { var f3 = frac(t * 0.3 + o.ph + i3 * 0.25), bx = sin(i3 * 2.1 + o.ph) * 10, by = -f3 * 40, bs = 3 + (i3 mod 2) * 2;
				cv_fill_style("rgba(211,246,160," + string(0.55 * (1 - f3)) + ")"); cv_fill_rect(round(bx), round(by), bs, bs);
				cv_fill_style("rgba(255,255,255," + string(0.5 * (1 - f3)) + ")"); cv_fill_rect(round(bx), round(by), 1, 1); }
			break;
		case "pebble": dec_stamp("pebble", o, t, 0, 0.8); break;
		case "bone": dec_stamp("bone", o, t, o.rot * 2, 0.5); break;
		case "ring":
			var p = 1 + sin(t * 1.4 + o.ph) * 0.06;
			dec_ring_stroke("rgba(140,217,248,.14)", 2, 0, 0, 8 * k * p);
			dec_ring_stroke("rgba(140,217,248,.32)", 2, 0, 0, 6 * k * p);
			dec_ring_stroke("rgba(225,244,253,.35)", 1, 0, 0, 4.2 * k * p);
			var ra = t * 0.8 + o.ph; dec_R(cos(ra) * 6 * k * p - 1, sin(ra) * 6 * k * p - 1, 3, 3, "rgba(240,250,255,.85)");
			break;
		case "tube": dec_stamp("tube", o, t, 0, 0.95); break;
		case "glow":
			cv_alpha(ga * (0.25 + 0.35 * (0.5 + 0.5 * sin(t * 2.2 + o.ph))));
			dec_R(-k * 3, -k * 0.5, k * 6, k, "rgba(153,246,229,.25)"); dec_R(-k * 2, -k * 2, k * 4, k * 4, "rgba(153,246,229,.35)"); dec_R(-k, -k, 2 * k, 2 * k, "#99f6e5"); dec_R(-k * 0.5, -k * 0.5, k, k, "#f0fdfa");
			break;
		case "mushroom": dec_stamp("mushroom", o, t, 0, 1.0); break;
		case "spores":
			for (var i4 = 0; i4 < 5; i4++) { var f4 = frac(t * 0.25 + o.ph + i4 * 0.2), sz4 = (i4 mod 2) ? 3 : 2;
				cv_fill_style("rgba(" + ((i4 mod 2) ? "226,214,254" : "203,182,252") + "," + string(0.55 * sin(f4 * 3.1416)) + ")");
				cv_fill_rect(round(sin(i4 * 2 + o.ph) * 14 + sin(t + i4) * 4), round(-f4 * 44), sz4, sz4); }
			break;
		case "coral": dec_stamp("coral", o, t, 0, 1.2); break;
		case "kelp": dec_stamp("kelp", o, t, 0, 2.0); break;
		case "anemone": dec_stamp("anemone", o, t, 0, 1.4); break;
		case "crystal": dec_glow(k, 12, "243,195,73", 0.2, 0.12, t, 1.5, o.ph); dec_stamp("crystal", o, t, 0, 0.9); break;
		case "vent":
			var r5 = dec_stamp("vent", o, t, 0, 1.2);
			for (var i5 = 0; i5 < 6; i5++) { var f5 = frac(t * 0.5 + o.ph + i5 * 0.17);
				cv_fill_style("rgba(" + (f5 < 0.4 ? "248,213,76" : "245,141,66") + "," + string(0.55 * (1 - f5)) + ")");
				var sz5 = f5 < 0.5 ? 3 : 2; cv_fill_rect(round(sin(t + i5 * 1.7) * 5 * (0.4 + f5)), round(-r5 * 0.4 - f5 * 46), sz5, sz5); }
			break;
		case "flow":
			var FL = global.decorFlow;
			for (var i6 = 0; i6 < 3; i6++) {
				var fx = ((t * 36 + o.ph * 20 + i6 * 22) mod 90) - 45, fa = 0.18 * (1 - abs(fx) / 45);
				cv_fill_style("rgba(" + FL[0] + "," + string(fa) + ")"); cv_fill_rect(round(fx), i6 * 9 - 9, 16 + i6 * 4, 2);
				cv_fill_style("rgba(" + FL[1] + "," + string(fa * 0.8) + ")"); cv_fill_rect(round(fx) + 14 + i6 * 4, i6 * 9 - 9, 4, 2); cv_fill_rect(round(fx) - 6, i6 * 9 - 8, 5, 1);
			}
			break;
	}
}
function drawMapDecor() {
	if (global.decor == undefined) decor_build();
	var t = ST.timeElapsed, z = ST.camera.zoom, hw = view_w() / 2 / z + 90, hh = view_h() / 2 / z + 90;
	var x0 = ST.camera.x - hw, x1 = ST.camera.x + hw, y0 = ST.camera.y - hh, y1 = ST.camera.y + hh;
	var P = global.decorPatches;
	for (var i = 0; i < array_length(P); i++) { var m = P[i];
		if (m.x + m.r < x0 || m.x - m.r > x1 || m.y + m.r < y0 || m.y - m.r > y1) continue;
		cv_fill_style(cv_radial(m.x, m.y, 0, m.x, m.y, m.r).add(0, m.col + string(m.a) + ")").add(1, m.col + "0)"));
		cv_fill_rect(m.x - m.r, m.y - m.r, m.r * 2, m.r * 2); }
	drawMapHazards(x0, x1, y0, y1);
	cv_save();
	cv_alpha(0.95);
	for (var gx = floor(x0 / DECOR_CELL); gx <= floor(x1 / DECOR_CELL); gx++) for (var gy = floor(y0 / DECOR_CELL); gy <= floor(y1 / DECOR_CELL); gy++) {
		var arr = global.decor[$ string(gx) + "," + string(gy)];
		if (arr == undefined) continue;
		for (var k = 0; k < array_length(arr); k++) { var o = arr[k];
			if (o.x < x0 || o.x > x1 || o.y < y0 || o.y > y1) continue;
			cv_save(); cv_translate(round(o.x), round(o.y));
			decor_draw_one(o, t);
			cv_restore();
			cv_alpha(0.95); }
	}
	cv_restore();
}
function drawAmbientMotes() {
	if (global.motes == undefined) {
		drng_seed(77); var n = global.IS_TOUCH ? 14 : 26; global.motes = [];
		for (var i = 0; i < n; i++) array_push(global.motes, { x: drng(), y: drng(), vx: (drng() - 0.5) * 8, vy: -4 - drng() * 8, s: drng() < 0.3 ? 3 : 2, a: 0.12 + drng() * 0.2, par: 0.15 + drng() * 0.3, ph: drng() * 6.28 });
	}
	var t = ST.timeElapsed, mo = mapTheme().motes, vw = view_w(), vh = view_h();
	for (var k = 0; k < array_length(global.motes); k++) { var m = global.motes[k];
		var xx = (((m.x * vw - ST.camera.x * m.par + t * m.vx * mo.vxMul + sin(t * 0.8 + m.ph) * mo.wob) mod vw) + vw) mod vw;
		var yy = (((m.y * vh - ST.camera.y * m.par + t * m.vy * mo.vyMul) mod vh) + vh) mod vh;
		cv_fill_style("rgba(" + mo.rgb + "," + string(min(1, m.a * mo.aMul * (0.6 + 0.4 * sin(t * mo.flick + m.ph)))) + ")");
		cv_fill_rect(round(xx), round(yy), m.s, m.s); }
}
