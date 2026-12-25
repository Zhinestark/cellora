/// scr_fauna_arte — Arte de las mascotas: domésticas, variantes domésticas, crías y etapas de crecimiento
/// (drawDomestic, drawDomesticVariant, drawCub y drawStageLook del original). Se dibuja centrado en (0,0) mirando a +x.

global.fa = { r: 14, lw: 1, line: "#071618", g: "#ffffff" };
/// Óvalo, trazo curvo y polígono en unidades de radio
function fa_o(xx, yy, rx, ry, fill = undefined, w = undefined) {
	var F = global.fa, r = F.r;
	artOval(fill ?? F.g, F.line, xx * r, yy * r, rx * r, (ry == 0 ? rx : ry) * r, w ?? F.lw);
}
function fa_s(col, w, x0, y0, x1, y1, x2, y2) { var r = global.fa.r; artStroke(col, max(1.4, r * w), x0 * r, y0 * r, x1 * r, y1 * r, x2 * r, y2 * r); }
function fa_p(fill, pts, w = undefined) { var F = global.fa; artPolyShape(fill ?? F.g, F.line, pts, F.r, w ?? F.lw); }
function fa_ring(n, a, b, rot = 0) { var P = []; for (var i = 0; i < n; i++) { var q = i * TAU / n + rot, m = (i mod 2) ? b : a; array_push(P, [cos(q) * m, sin(q) * m]); } return P; }
function fa_arc(col, w, xx, yy, rad, a0, a1, ccw = false) { cv_stroke_style(col); cv_line_width(w); cv_begin(); cv_arc(xx, yy, rad, a0, a1, ccw); cv_stroke(); }

function drawDomestic(type, r, color, accent, hit, t) {
	var g = cv_radial(r * 0.2, -r * 0.35, r * 0.1, 0, 0, r * 1.3).add(0, "#ffffff").add(0.3, hit ? "#fff" : accent).add(1, hit ? "#fff" : color);
	var line = "rgba(10,35,42,.75)", sway = sin(t * 6), ex = r * 0.55, ey = r * 0.3, s, i, a;
	if (type == "tardigrade") {
		var lx = [-0.65, -0.15, 0.35];
		for (s = -1; s <= 1; s += 2) for (i = 0; i < 3; i++) artOval(color, line, lx[i] * r + sway * ((i mod 2) ? 2 : -2), s * r * 0.68, r * 0.2, r * 0.26);
		var sg = [[-0.65, 0.58], [-0.1, 0.72], [0.45, 0.66]];
		for (i = 0; i < 3; i++) artOval(g, line, sg[i][0] * r, 0, r * 0.55, r * sg[i][1]);
		artOval(g, line, r * 0.95, 0, r * 0.3, r * 0.34);
		ex = r * 0.68; ey = r * 0.27;
	} else if (type == "paramecium") {
		for (i = 0; i < 18; i++) {
			a = i / 18 * TAU; var px = cos(a) * r * 1.2, py = sin(a) * r * 0.64;
			artStroke(accent, 1.2, px, py, px * 1.12, py * 1.2, px * 1.12 - 3 + sin(t * 9 + i) * 2, py * 1.28);
		}
		artOval(g, line, 0, 0, r * 1.22, r * 0.66);
		artStroke("rgba(255,255,255,.55)", 2, -r * 0.8, -r * 0.25, 0, -r * 0.55, r * 0.55, -r * 0.4);
	} else if (type == "diatom") {
		for (i = 0; i < 8; i++) {
			cv_save(); cv_rotate(i * TAU / 8);
			cv_begin(); cv_move(r * 0.3, -r * 0.24); cv_quad(r * 1.5, 0, r * 0.3, r * 0.24); art_end(g, line, 1.2);
			cv_restore();
		}
		artOval(g, line, 0, 0, r * 0.72, r * 0.72);
		fa_arc("rgba(255,255,255,.6)", 1, 0, 0, r * 0.54, 0, TAU);
		ex = r * 0.22; ey = r * 0.24;
	} else if (type == "rotifer") {
		for (s = -1; s <= 1; s += 2) artStroke(color, r * 0.22, -r * 0.8, 0, -r * 1.2, s * r * 0.15, -r * 1.5, s * r * 0.4 + sway * 3);
		cv_begin(); cv_move(-r, 0); cv_bezier(-r * 0.5, -r * 0.8, r * 0.3, -r * 0.45, r * 0.8, -r * 0.7); cv_quad(r * 1.05, 0, r * 0.8, r * 0.7); cv_bezier(r * 0.3, r * 0.45, -r * 0.5, r * 0.8, -r, 0); art_end(g, line);
		cv_line_dash([2, 3]);
		for (s = -1; s <= 1; s += 2) fa_arc(accent, 2, r * 0.95, s * r * 0.55, r * 0.34, -t * 18 / (r * 0.34), TAU - t * 18 / (r * 0.34));
		cv_line_dash([]);
	} else {
		cv_begin();
		for (i = 0; i <= 8; i++) {
			a = i / 8 * TAU; var m = (i - 0.5) / 8 * TAU, k = r * (1 + sin(t * 3 + (i mod 8) * 2) * 0.08);
			if (i == 0) cv_move(k, 0); else cv_quad(cos(m) * r * 1.22, sin(m) * r * 1.22, cos(a) * k, sin(a) * k);
		}
		art_end(g, line);
		artOval("rgba(255,255,255,.3)", line, -r * 0.35, 0, r * 0.36, r * 0.32, 1);
	}
	var small = type == "diatom" ? 0.7 : 1;
	cv_stroke_style("rgba(255,255,255,.7)"); cv_line_width(r * 0.1);
	cv_begin(); cv_ellipse(-r * 0.05, 0, r * 0.78 * small, r * 0.46 * small, 0, 0, TAU); cv_stroke();
	artOval(hit ? "#fff" : shadeHex(color, -0.3), "rgba(10,35,42,.6)", -r * 0.42 * small, 0, r * 0.27, r * 0.27, 1);
	artOval("#ffffff", "#ffffff", -r * 0.36 * small, -r * 0.08, r * 0.09, r * 0.09, 0.5);
	for (i = 0; i < 3; i++) { a = t * 1.5 + i * 2.1; artOval(hit ? "#fff" : accent, "rgba(10,35,42,.35)", cos(a) * r * 0.2, sin(a) * r * 0.34, r * 0.11, r * 0.11, 0.5); }
	artStroke("#ffffff", r * 0.13, -r * 0.45, -r * 0.45, r * 0.05, -r * 0.65, r * 0.45, -r * 0.42);
	for (s = -1; s <= 1; s += 2) {
		artOval("#11262d", "#11262d", ex, s * ey, r * 0.13, r * 0.15, 1);
		artOval("#fff", "#fff", ex + r * 0.04, s * ey - r * 0.05, r * 0.045, r * 0.045, 0.5);
	}
	fa_arc("#f3c349", max(2, r * 0.13), -r * 0.15, 0, r * 0.52, -0.9, 0.9);   // collar dorado: marca de domesticación
}

function fa_eyes(xx, yy, sp, k = 1) {
	for (var s = -1; s <= 1; s += 2) { fa_o(xx, s * yy * sp, .105 * k, .13 * k, "#10252c", 1); fa_o(xx + .03, s * yy * sp - .045, .035 * k, .045 * k, "#ffffff", .5); }
}
/// Variante doméstica: la silueta de la especie salvaje, redondeada, sin púas, con ojos amistosos y collar
function drawDomesticVariant(type, r, color, accent, hit, t) {
	var W = "#fff", nm = string_lower(string(type)), F = global.fa, s, i, a;
	var skin = hit ? W : color, soft = hit ? W : accent, dk = hit ? W : shadeHex(color, -0.3), bone = hit ? W : "#d8cbae", boneD = hit ? W : "#a89878", sway = sin(t * 3.8);
	F.r = r; F.line = "rgba(7,22,27,.88)"; F.lw = max(1, r * .05);
	F.g = cv_radial(-r * .22, -r * .34, r * .08, 0, 0, r * 1.25).add(0, "#ffffff").add(.32, soft).add(1, skin);
	var bg = cv_radial(-r * .22, -r * .34, r * .08, 0, 0, r * 1.25).add(0, "#fffaf0").add(.4, bone).add(1, hit ? W : mixHex("#b7a88a", color, 0.45));
	var lw = F.lw;
	cv_save();
	if (string_pos("inv_", nm) == 1) {
		var kind = string_pos("larva", nm) ? "larva" : (string_pos("tick", nm) ? "tick" : ((string_pos("worm", nm) || string_pos("queen", nm)) ? "worm" : (string_pos("spiky", nm) ? "spiky" : "giant")));
		if (kind == "worm") {
			for (i = 3; i >= 0; i--) fa_o(-i * .5 + .05, sin(t * 5 - i) * .04, .5 - i * .05, .46 - i * .06, (i mod 2) ? F.g : bg);
			fav_jaws(bone);
		} else if (kind == "tick") {
			for (s = -1; s <= 1; s += 2) for (i = 0; i < 3; i++) { var tx = -.5 + i * .5; fa_s(boneD, .09, tx, s * .5, tx + .12, s * .95, tx - .1 + sway * .03 * (i - 1), s * 1.08); }
			fa_o(0, 0, .86, .7, bg); fa_o(.1, 0, .5, .5);
		} else if (kind == "larva") {
			for (s = -1; s <= 1; s += 2) fa_s(boneD, .08, -.85, s * .1, -1.15, s * .2, -1.35, s * .45 + sway * .1);
			fav_ribs(boneD, r); fa_o(0, 0, .86, .6, bg);
			fav_plate(bg, -.45, .38, .2); fav_plate(bg, -.05, .38, .2); fav_plate(bg, .35, .38, .2);
			fav_jaws(bone);
		} else {
			fav_ribs(boneD, r);
			for (s = -1; s <= 1; s += 2) {
				if (kind == "spiky") { fa_o(-.55, s * .62, .14, .17, bone); fa_o(0, s * .62, .14, .17, bone); fa_o(.5, s * .62, .14, .17, bone); }
				else fa_s(bone, .13, .35, s * .5, .95, s * .95, 1.15, s * .42);
			}
			fa_o(0, 0, .88, .68, bg);
			fav_plate(bg, -.55, .46, .2); fav_plate(bg, -.1, .46, .2); fav_plate(bg, .35, .46, .2);
			fav_jaws(bone);
		}
		fa_o(-.3, 0, .30, .30, hit ? W : shadeHex(color, -.35), 1.2);
		cv_stroke_style(bone); cv_line_width(max(1, r * .06)); cv_begin();
		for (a = 0; a < TAU * 1.5; a += .4) cv_line(-r * .3 + cos(a) * a * r * .028 * 1.3, sin(a) * a * r * .028 * 1.3);
		cv_stroke();
		fa_eyes(.5, .22, 1);
	} else if (string_pos("euglena", nm)) {
		fa_s(soft, .10, .95, 0, 1.25, sway * .25, 1.5, -sway * .2);
		fa_p(F.g, [[-1, 0], [-.7, -.62], [0, -.78], [.75, -.55], [1.02, -.02], [.75, .55], [0, .78], [-.7, .62]], lw * 1.4);
		fa_o(-.62, -.25, .15, .12, hit ? W : "#15804f", .8); fa_o(-.25, .3, .15, .12, hit ? W : "#15804f", .8); fa_o(.05, -.32, .15, .12, hit ? W : "#15804f", .8);
		fa_o(.62, -.28, .1, .1, hit ? W : "#ef444f", 1);
		fa_s("rgba(255,255,255,.6)", .08, -.7, -.35, 0, -.6, .6, -.4);
		fa_eyes(.42, .2, 1, .9);
	} else if (string_pos("volvox", nm)) {
		fa_o(0, 0, .95, .95);
		for (i = 0; i < 12; i++) { a = i / 12 * TAU + t * .25; fa_o(cos(a) * .83, sin(a) * .83, .075, .075, soft, .6); }
		for (i = 0; i < 2; i++) { a = t * .7 + i * pi; fa_o(cos(a) * .22 - .3, sin(a) * .3 + .05, .19, .19, hit ? W : mixHex(color, "#ffffff", .35), .9); }
		fa_eyes(.42, .24, 1, .95);
	} else if (string_pos("ameba", nm) || string_pos("reina", nm)) {
		var q = string_pos("reina", nm) > 0, n = q ? 9 : 7;
		for (i = 0; i < n; i++) { a = i * TAU / n + sway * .04; var k = .66 + ((i mod 3) == 0 ? .1 : 0); fa_o(cos(a) * k, sin(a) * k, .27, .24); }
		fa_o(0, 0, .78, .72);
		fa_o(-.38, .1, .24, .22, hit ? W : shadeHex(color, -.25), 1.2);
		fa_o(-.44, .02, .07, .05, "rgba(255,255,255,.55)", .1);
		fa_o(-.45, .42, .1, .1, "rgba(255,255,255,.4)", .8); fa_o(.12, .52, .08, .08, "rgba(255,255,255,.4)", .8);
		if (q) for (i = -1; i <= 1; i++) fa_o(i * .4, -.8 - (i == 0 ? .06 : 0), .1, .14, hit ? W : "#f3c349", .9);
		fa_eyes(.42, .2, 1, .95);
	} else if (string_pos("bacteria", nm) || string_pos("bacilo", nm)) {
		for (i = 0; i < 3; i++) { var by = -.28 + i * .28; fa_s(soft, .07, -.85, by * .6, -1.2, by * 1.3 + sway * (i - 1) * .2, -1.5, by * .9 - sway * .15); }
		for (s = -1; s <= 1; s += 2) { fa_o(-.5, s * .52, .13, .1, dk, .8); fa_o(-.05, s * .52, .13, .1, dk, .8); fa_o(.4, s * .52, .13, .1, dk, .8); }
		fa_p(F.g, [[1.0, -.05], [.7, -.5], [-.7, -.48], [-1.0, 0], [-.7, .48], [.7, .5], [1.0, .05]], lw * 1.4);
		fa_eyes(.5, .2, .9, .95);
	} else if (string_pos("protozoa", nm) || string_pos("flagelado", nm)) {
		fa_s(soft, .09, -.95, 0, -1.3, sway * .3, -1.6, -sway * .2);
		for (s = -1; s <= 1; s += 2) fa_p(dk, [[-.1, s * .45], [-.8, s * .95], [-.45, s * .35]], lw);
		fa_p(F.g, [[1.15, -.2], [.55, -.58], [-.3, -.48], [-.95, -.24], [-.95, .24], [-.3, .48], [.55, .58], [1.15, .2]], lw * 1.4);
		fa_s("rgba(255,255,255,.55)", .07, -.5, -.28, 0, -.4, .6, -.3);
		fa_eyes(.5, .2, 1, .9);
	} else if (string_pos("archaea", nm) || string_pos("caldera", nm) || string_pos("coloso", nm)) {
		var hot = string_pos("caldera", nm) > 0 || string_pos("coloso", nm) > 0;
		fa_p(F.g, [[-.9, -.2], [-.7, -.72], [-.05, -.88], [.7, -.7], [.95, -.1], [.8, .6], [.05, .86], [-.7, .62]], lw * 1.5);
		var glow = hit ? W : (hot ? "#ffc15e" : shadeHex(color, -.45));
		fa_s(glow, .11, -.75, -.1, -.35, .15, 0, -.1); fa_s(glow, .11, .05, .2, .3, .55, .62, .45); fa_s(glow, .11, -.3, -.62, -.05, -.45, .35, -.55);
		if (hot) for (s = -1; s <= 1; s += 2) { fa_o(-.35, s * .74, .13, .11, hit ? W : "#f9924d", .9); fa_o(.2, s * .74, .13, .11, hit ? W : "#f9924d", .9); }
		fa_eyes(.46, .22, 1, .95);
	} else {
		for (i = 0; i < 5; i++) { a = i * TAU / 5 + .6 + sway * .05; fa_s(skin, .17, cos(a) * .55, sin(a) * .55, cos(a + .3) * .8, sin(a + .3) * .8, cos(a) * 1.05, sin(a) * 1.05); }
		fa_o(0, 0, .85, .75);
		fa_o(-.28, 0, .26, .24, hit ? W : "#c0505e", 1);
		fa_eyes(.42, .22, 1, .95);
	}
	fa_arc("#f3c349", max(2, r * .11), -r * .1, 0, r * .62, 2.2, 4.1);
	cv_restore();
}
function fav_plate(bg, xx, h, w) { fa_p(bg, [[xx + w, 0], [xx + w * .5, h * .6], [xx, h], [xx - w, h * .7], [xx - w, -h * .7], [xx, -h], [xx + w * .5, -h * .6]]); }
function fav_jaws(bone) { for (var s = -1; s <= 1; s += 2) fa_s(bone, .09, .72, s * .22, 1.05, s * .42, 1.0, s * .16); }
function fav_ribs(boneD, r) { for (var s = -1; s <= 1; s += 2) { fa_arc(boneD, max(1.4, r * .09), -r * .1, 0, r * .98, s * .35, s * .9, s < 0); fa_arc(boneD, max(1.4, r * .09), -r * .1, 0, r * .98, s * 1.2, s * 1.75, s < 0); } }

function fac_eyes(L, xx, yy, rx, ry, iris) {
	for (var m = -1; m <= 1; m += 2) { var z = L ? 1.5 : 1.15;
		fa_o(xx, m * yy, rx * z, ry * z, iris, 1);
		fa_o(xx + 0.03, m * yy, rx * z * 0.55, ry * z * 0.6, "#10252c", 0.5);
		if (L) fa_o(xx + 0.06, m * yy - 0.05, 0.04, 0.04, "#fff", 0.3); }
}
/// Crías de salvajes e invasores: anticipan los rasgos del adulto. L = larva (si no, joven)
function drawCub(L, inv, nm, r, color, hit, t) {
	var W = "#fff", F = global.fa, k = L ? 0.5 : 0.8, sway = sin(t * (L ? 4 : 7)), i, m, a, n;
	var skin = hit ? W : (inv ? "#b7a88a" : color), lite = hit ? W : mixHex(inv ? "#d8cbae" : color, "#ffffff", L ? 0.45 : 0.2);
	var deep = hit ? W : (inv ? "#6f6250" : mixHex(color, "#2a1620", L ? 0.25 : 0.55)), bone = hit ? W : "#d8cbae";
	F.r = r; F.line = "#12101a"; F.lw = max(1, r * 0.06);
	F.g = cv_radial(r * 0.2, -r * 0.3, r * 0.05, 0, 0, r * 1.1).add(0, lite).add(0.5, skin).add(1, deep);
	var lw = F.lw, cream = hit ? W : "#fef5d7";
	cv_save(); cv_scale(L ? 0.82 : 0.92, L ? 0.82 : 0.92);
	if (!inv && string_pos("euglena", nm)) {
		fa_s(lite, 0.12, 1, 0, 1.2 + k * 0.4, sway * k * 0.7, 1.3 + k * 0.9, -sway * k * 0.4);
		cv_begin(); cv_move(-1.15 * r, 0); cv_bezier(-0.6 * r, -r, 0.6 * r, -0.95 * r, 1.1 * r, 0); cv_bezier(0.6 * r, 0.95 * r, -0.6 * r, r, -1.15 * r, 0); art_end(F.g, F.line, lw * 1.4);
		var cl = L ? [[-0.6, 0], [-0.15, 0.3]] : [[-0.7, -0.25], [-0.3, 0.3], [0, -0.3], [-0.4, 0]];
		for (i = 0; i < array_length(cl); i++) fa_o(cl[i][0], cl[i][1], 0.15, 0.12, hit ? W : "#15804f", 0.8);
		if (L) fac_eyes(L, 0.5, 0.26, 0.13, 0.14, cream); else { fa_o(0.72, -0.2, 0.14, 0, hit ? W : "#ef444f", 1); fa_o(0.7, -0.25, 0.05, 0, W, 0.4); }
		cv_restore(); return;
	}
	if (!inv && string_pos("volvox", nm)) {
		fa_o(0, 0, L ? 0.95 : 1.1, 0);
		n = L ? 9 : 13;
		for (i = 0; i < n; i++) { a = i * TAU / n + t * 0.4; fa_o(cos(a) * (L ? 0.78 : 0.92), sin(a) * (L ? 0.78 : 0.92), 0.085, 0, lite, 0.6); }
		var dau = hit ? W : shadeHex(color, 0.75);
		if (L) fa_o(-0.3, 0, 0.3, 0, dau, 1.2); else { fa_o(-0.35, -0.3, 0.26, 0, dau, 1.2); fa_o(-0.2, 0.35, 0.26, 0, dau, 1.2); }
		fac_eyes(L, 0.55, 0.28, 0.12, 0.14, cream);
		cv_restore(); return;
	}
	if (!inv && string_pos("reina", nm)) {
		n = L ? 6 : 9;
		cv_begin();
		for (i = 0; i <= n; i++) {
			a = i / n * TAU; var mm = (i - 0.5) / n * TAU, v = 0.85, tip = (L ? 1.12 : 1.3) * (((i mod 3) == 0 && !L) ? 1.3 : 1);
			if (i == 0) cv_move(r * v, 0); else cv_quad(cos(mm) * r * tip, sin(mm) * r * tip, cos(a) * r * v, sin(a) * r * v);
		}
		art_end(F.g, F.line, lw * 1.4);
		fa_o(-0.3, 0, L ? 0.22 : 0.32, L ? 0.2 : 0.29, hit ? W : shadeHex(color, 0.5), 1.2);
		fa_o(-0.38, -0.08, 0.07, 0, hit ? W : "#e2d6fe", 0.3);
		if (L) fac_eyes(L, 0.42, 0.27, 0.14, 0.15, cream);
		else for (m = -1; m <= 1; m += 2) fa_p(hit ? W : "#f8c626", [[0.35, m * 0.42], [0.82, m * 0.18], [0.66, m * 0.44]], 1);
		cv_restore(); return;
	}
	if (!inv && (string_pos("archaea", nm) || string_pos("caldera", nm))) {
		var hot = string_pos("caldera", nm) > 0 && !string_pos("archaea", nm), R = [1.05, 0.88, 1.12, 0.92, 1.08, 0.88, 1.1, 0.94, 1.04, 0.9], pts = [];
		if (hot) { var pk = L ? [2.2, 3.9] : [0.4, 2.2, 3.9, 5.4];
			for (i = 0; i < array_length(pk); i++) { a = pk[i]; fa_p(hit ? W : "#150c0a", [[cos(a - 0.22) * 0.9, sin(a - 0.22) * 0.9], [cos(a) * (1.1 + k * 0.4), sin(a) * (1.1 + k * 0.4)], [cos(a + 0.22) * 0.9, sin(a + 0.22) * 0.9]], 1); } }
		for (i = 0; i < 10; i++) { a = i / 10 * TAU; var qq = L ? 0.5 + R[i] * 0.45 : R[i]; array_push(pts, [cos(a) * qq, sin(a) * qq]); }
		fa_p(F.g, pts);
		var gl = hit ? W : "#ffc45a";
		fa_s(gl, 0.1, -0.7, -0.2, -0.2, 0.1, 0.2, -0.15);
		if (!L) { fa_s(gl, 0.1, 0, -0.7, 0.2, -0.45, 0.5, -0.5); fa_s(gl, 0.1, -0.5, 0.5, -0.2, 0.3, 0, 0.45); }
		fac_eyes(L, 0.52, 0.28, 0.13, (hot && !L) ? 0.09 : 0.13, hot ? (hit ? W : "#f8d54c") : cream);
		cv_restore(); return;
	}
	var ex = 0.42, ey = 0.27, xs;
	if (inv) {
		var rb = L ? [1.15] : [0.2, 1.15, 2.1], shell = hit ? W : "#8d7f68";
		for (m = -1; m <= 1; m += 2) for (i = 0; i < array_length(rb); i++) fa_arc(shell, r * (L ? 0.11 : 0.15), -r * 0.1, 0, r * (L ? 0.98 : 1.1), m * rb[i], m * (rb[i] + 0.6), m < 0);
		if (!L || nm == "larva") { xs = L ? [-0.3, 0.25] : [-0.55, -0.1, 0.35];
			for (m = -1; m <= 1; m += 2) for (i = 0; i < array_length(xs); i++) fa_s(deep, 0.11, xs[i], m * 0.5, xs[i] + 0.1, m * 0.9, xs[i] - 0.15, m * (0.95 + k * 0.2) + sway * 0.04); }
		if (nm == "worm") for (i = L ? 2 : 3; i > 0; i--) fa_o(-i * 0.45, sin(t * 5 - i) * 0.07, 0.48 - i * 0.07, 0.48 - i * 0.07, (i mod 2) ? bone : F.g);
		if (nm == "spiky") { xs = L ? [-0.2] : [-0.55, 0, 0.4];
			for (m = -1; m <= 1; m += 2) for (i = 0; i < array_length(xs); i++) fa_p(bone, [[xs[i] + 0.22, m * 0.5], [xs[i] - k * 0.4, m * (0.6 + k)], [xs[i] - 0.22, m * 0.5]]); }
		for (m = -1; m <= 1; m += 2) {
			if (nm == "giant") fa_s(bone, 0.12 + k * 0.08, 0.3, m * 0.65, 0.7 + k * 0.4, m * (0.8 + k * 0.6), 0.8 + k * 0.7, m * 0.55);
			fa_s(bone, 0.13, 0.65, m * 0.4, 0.9 + k * 0.5, m * (0.45 + k * 0.3), 0.8 + k * 0.6, m * 0.12);
		}
		fa_o(0, 0, 0.85, nm == "tick" ? 0.8 : 0.7);
		xs = L ? [-0.45] : [-0.65, -0.25, 0.15];
		for (i = 0; i < array_length(xs); i++) { var q = xs[i]; fa_p(bone, [[q + 0.2, 0], [q, 0.55], [q - 0.2, 0.3], [q - 0.08, 0], [q - 0.2, -0.3], [q, -0.55]]); }
	} else if (string_pos("ameba", nm)) {
		n = L ? 4 : 7;
		for (i = 0; i < n; i++) { a = i * TAU / n + 0.5 + sway * 0.08; fa_o(cos(a) * 0.72, sin(a) * 0.72, 0.15 + k * 0.12, 0); }
		fa_o(0, 0, 0.78, 0.74); fa_o(-0.45, 0.3, 0.15, 0, hit ? W : "#d9ff8a", 1);
	} else if (string_pos("bacteria", nm)) {
		xs = L ? [0] : [-0.3, 0, 0.3];
		for (i = 0; i < array_length(xs); i++) fa_s(skin, 0.09, -0.8, xs[i], -1.2, xs[i] * 2 + sway * 0.25, -1.2 - k * 0.9, xs[i] - sway * 0.2);
		if (!L) for (m = -1; m <= 1; m += 2) { fa_p(deep, [[-0.5, m * 0.45], [-0.75, m * 0.9], [-0.25, m * 0.45]]); fa_p(deep, [[0.1, m * 0.45], [-0.15, m * 0.9], [0.35, m * 0.45]]); }
		fa_p(F.g, [[1.05, -0.2], [0.7, -0.58], [-0.65, -0.55], [-1, 0], [-0.65, 0.55], [0.7, 0.58], [1.05, 0.2]]);
	} else if (string_pos("protozoa", nm)) {
		fa_s(skin, 0.14, -0.9, 0, -1.3, sway * 0.5, -1.1 - k, -sway * 0.3);
		for (m = -1; m <= 1; m += 2) fa_p(deep, [[-0.2, m * 0.45], [-0.6 - k * 0.7, m * (0.6 + k * 0.5)], [-0.7, m * 0.3]]);
		fa_p(F.g, [[0.95 + k * 0.4, -0.25], [0.6, -0.65], [-0.5, -0.5], [-1, 0], [-0.5, 0.5], [0.6, 0.65], [0.95 + k * 0.4, 0.25]]);
	} else {
		for (m = -1; m <= 1; m += 2) fa_s(skin, 0.2, 0.3, m * 0.65, 0.9, m * (0.8 + k * 0.4), 0.8 + k * 0.5, m * (0.5 + sway * 0.08));
		fa_p(F.g, L ? fa_ring(16, 0.9, 0.8) : fa_ring(18, 1.1, 0.85));
	}
	fa_o(-0.32, 0, 0.1 + k * 0.28, 0, hit ? W : (inv ? "#103a36" : "#7a101f")); fa_o(-0.32, 0, 0.04 + k * 0.09, 0, hit ? W : (inv ? "#f96031" : "#fa5262"), 0.5);
	for (m = -1; m <= 1; m += 2) {
		if (L) { fa_o(ex, m * ey, 0.22, 0.23, W); fa_o(ex + 0.06, m * ey, 0.14, 0.15, "#10252c", 0.5); fa_o(ex + 0.1, m * ey - 0.07, 0.05, 0.05, W, 0.3); }
		else {
			fa_p(hit ? W : (inv ? "#a98af2" : "#f8c626"), [[0.2, m * 0.45], [0.75, m * 0.1], [0.68, m * 0.44]], 1);
			fa_o(0.6, m * 0.31, 0.05, 0.09, F.line, 0.5);
			if (!inv) fa_p(hit ? W : "#f8f3e8", [[0.95, m * 0.24], [1.22, m * 0.08], [1.08, m * 0.32]], 1);
		}
	}
	cv_restore();
}

/// Diseño adulto de una mascota según su clase
function fauna_base(d, col, acc, t) {
	if (d.dom) drawDomesticVariant(d.art, d.r, col, acc, d.hit, t);
	else if (d.inv) invaderBody({ kind: d.kind, size: d.r, color: col }, t, d.hit);
	else if (d.wild) drawWildBeast(d.art, d.r, col, d.hit, t);
	else drawDomestic(d.type, d.r, col, acc, d.hit, t);
}
/// Etapas visuales: LARVA (cría cabezona), JOVEN (brotes y bandas) y ADULTA (diseño completo)
function drawStageLook(d, t) {
	var line = "rgba(7,22,27,.88)", W = "#fff", sway = sin(t * 4), r = d.r, hit = d.hit, color = d.col, accent = d.acc ?? d.col, s;
	if (d.stage == "adult") { fauna_base(d, color, accent, t); return; }
	if (!d.dom && (d.inv || d.wild)) { drawCub(d.stage == "larva", d.inv, d.inv ? d.kind : d.art, r, color, hit, t); return; }
	if (!d.dom && d.stage == "larva") {
		cv_save(); cv_scale(0.82, 0.82); fauna_base(d, hit ? W : mixHex(color, "#ffffff", 0.3), hit ? W : mixHex(accent, "#ffffff", 0.35), t); cv_restore();
		for (s = -1; s <= 1; s += 2) {
			artOval("#ffffff", line, r * 0.5, s * r * 0.24, r * 0.17, r * 0.19, max(1, r * 0.05));
			artOval("#10252c", "#10252c", r * 0.55, s * r * 0.24, r * 0.1, r * 0.12, 0.5);
			artOval("#ffffff", "#ffffff", r * 0.58, s * r * 0.2, r * 0.035, r * 0.04, 0.3);
		}
		artPolyShape(hit ? W : "#f7ecd0", line, [[-.62, -.5], [-.5, -.3], [-.4, -.55], [-.28, -.3], [-.18, -.5], [-.16, -.12], [-.62, -.1]], r, max(1, r * 0.04));
	} else if (!d.dom) {
		cv_save(); cv_scale(0.94, 0.94); fauna_base(d, hit ? W : mixHex(color, "#ffffff", 0.08), accent, t); cv_restore();
		for (s = -1; s <= 1; s += 2) artOval(hit ? W : accent, line, r * 0.1, s * r * 0.98, r * 0.13, r * 0.11, max(1, r * 0.04));
	} else if (d.stage == "larva") {
		var pale = hit ? W : mixHex(color, "#ffffff", 0.22), pacc = hit ? W : mixHex(accent, "#ffffff", 0.3);
		cv_save(); cv_translate(-r * 0.36, 0); cv_scale(0.68, 0.68); fauna_base(d, pale, pacc, t); cv_restore();
		var hg = cv_radial(r * 0.3, -r * 0.2, r * 0.05, r * 0.4, 0, r * 0.7).add(0, "#ffffff").add(0.35, pacc).add(1, pale);
		artOval(hg, line, r * 0.38, 0, r * 0.58, r * 0.56, max(1, r * 0.05));
		for (s = -1; s <= 1; s += 2) {
			artOval("#ffffff", line, r * 0.52, s * r * 0.26, r * 0.22, r * 0.24, max(1.2, r * 0.06));
			artOval("#10252c", "#10252c", r * 0.58, s * r * 0.26, r * 0.15, r * 0.17, 0.5);
			artOval("#ffffff", "#ffffff", r * 0.64, s * r * 0.19, r * 0.045, r * 0.05, 0.3);
			artOval(hit ? W : "rgba(255,120,140,.55)", "transparent", r * 0.32, s * r * 0.42, r * 0.09, r * 0.06, 0.2);
		}
		artPolyShape(hit ? W : "#f7ecd0", line, [[-.98, -.34], [-.82, -.14], [-.68, -.4], [-.52, -.12], [-.4, -.36], [-.34, .2], [-.98, .24]], r, max(1, r * 0.045));
	} else {
		cv_save(); cv_scale(1.05, 0.95); fauna_base(d, hit ? W : mixHex(color, "#ffffff", 0.12), accent, t); cv_restore();
		var bc = hit ? W : "rgba(255,255,255,.55)", bw = max(1.4, r * 0.09);
		fa_arc(bc, bw, -r * 0.6, 0, r * 0.7, -0.75, 0.75); fa_arc(bc, bw, -r * 0.15, 0, r * 0.7, -0.75, 0.75);
		for (s = -1; s <= 1; s += 2) { artOval(hit ? W : accent, line, -r * 0.5, s * r * (0.8 + sway * 0.03), r * 0.16, r * 0.13, max(1, r * 0.04)); artOval(hit ? W : accent, line, r * 0.1, s * r * (0.8 + sway * 0.03), r * 0.16, r * 0.13, max(1, r * 0.04)); }
	}
}
