/// scr_habitat — Hábitat (laboratorio de mascotas). Arte de las mascotas en batalla.

/// Arte provisional de mascotas en batalla (el hábitat completo llega en la fase 4).
function drawFaunaBase(type, art, r, col, acc, hit, t, wild, dom) {
	if (wild) { drawWildBeast(art, r, col, hit, t); return; }
	var dark = "#12101a", body = hit ? "#fff" : col;
	var g = cv_radial(-r * 0.3, -r * 0.35, r * 0.1, 0, 0, r * 1.2).add(0, hit ? "#fff" : mixHex(col, "#ffffff", 0.45)).add(1, hit ? "#fff" : shadeHex(col, 0.55));
	for (var s = -1; s <= 1; s += 2) artStroke(body, r * 0.14, -r * 0.7, s * r * 0.3, -r * 1.2, s * r * (0.5 + 0.15 * sin(t * 8)), -r * 1.5, s * r * 0.2);
	cv_begin();
	for (var i = 0; i < 18; i++) { var a = i / 18 * TAU, k = r * (1 + 0.06 * sin(t * 3 + i * 1.7)); cv_line(cos(a) * k * 1.08, sin(a) * k * 0.92); }
	cv_close(); art_end(g, dark, 2.2);
	artOval(hit ? "#fff" : acc, "rgba(0,0,0,.25)", -r * 0.25, r * 0.2, r * 0.22, r * 0.18, 1);
	for (var e = -1; e <= 1; e += 2) { artOval("#fef5d7", dark, r * 0.42, e * r * 0.3, r * 0.17, r * 0.17, 1); artOval("#11262d", "#11262d", r * 0.48, e * r * 0.3, r * 0.08, r * 0.09, 0.5); }
	artOval("rgba(255,255,255,.55)", "rgba(255,255,255,0)", -r * 0.35, -r * 0.45, r * 0.22, r * 0.12, 0.1);
}

// ---------- pendientes de la fase 4b (hábitat, recorrido, tutorial y manual) ----------
function habitat_open() { pushToast("Hábitat: en construcción."); }
function habitat_draw(vw, vh) { ST.habitatMode = false; }
function habitat_action(parts) {}
function decor_icon_draw(item, cx, cy, S) { cv_draw_sprite(pixIconSprite("decor_" + item.id, item.color, item.accent), 0, cx - S / 2, cy - S / 2, S, S); }
function lab_tour_start() {}
function lab_tour_draw(vw, vh) {}
function lab_tour_action(parts) {}
function tutorial_start() { startMatch(); }
function guide_open() {}
