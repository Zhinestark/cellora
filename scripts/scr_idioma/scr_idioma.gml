/// scr_idioma — Idiomas del juego. El español es el original: cada texto se traduce justo al medirlo o dibujarlo.
/// datafiles/idiomas/<id>.json: { "TEXTO EN MAYÚSCULAS": [traducción, traducción en mayúsculas] }; # es una cifra o un nombre.
/// datafiles/idiomas/frases.json: textos con # de más largo a más corto. Lo que no está en las tablas se ve en español.

global.LANGS = [["es", "Español"], ["en", "English"], ["pt", "Português"], ["fr", "Français"], ["de", "Deutsch"], ["it", "Italiano"], ["ru", "Русский"], ["zh", "中文"], ["ja", "日本語"], ["ko", "한국어"], ["id", "Indonesia"], ["tr", "Türkçe"], ["nl", "Nederlands"], ["pl", "Polski"]];
global.lang = "es";
global.tr_off = 0;           // > 0 mientras se dibuja texto ya traducido
global.tr_dic = undefined;
global.tr_cache = ds_map_create();
global.tr_plant = ds_map_create();
global.tr_frases = undefined;
global.fb_cache = ds_map_create();
global.fb_lista = false;     // la lista de idiomas mezcla alfabetos aunque el juego esté en español

#macro TR_N 57344            // cada cifra se cambia por un carácter privado (0xE000 + orden) para conservar su sitio

function idioma_existe(l) { for (var i = 0; i < array_length(global.LANGS); i++) if (global.LANGS[i][0] == l) return true; return false; }
/// Idioma guardado o, la primera vez, el del sistema (si no está en la lista, inglés)
function idioma_iniciar() {
	var l = sget(ayudas(), "lang", "");
	if (l == "") l = string_lower(string_copy(os_get_language(), 1, 2));
	idioma_poner(idioma_existe(l) ? l : "en", false);
}
function idioma_poner(l, guardar = true) {
	global.lang = l; global.tr_dic = undefined;
	ds_map_clear(global.tr_cache); ds_map_clear(global.tr_plant); ds_map_clear(global.fb_cache); ds_map_clear(global.txt_lineas);
	if (l != "es") {
		var raw = archivo_leer_texto("idiomas/" + l + ".json");
		if (raw == "") global.lang = "es"; else global.tr_dic = json_parse(raw);
		if (global.tr_frases == undefined) {   // agrupadas por su primera letra para no recorrerlas todas
			var F = json_parse(archivo_leer_texto("idiomas/frases.json")), G = {}, C = [];
			for (var i = 0; i < array_length(F); i++) {
				var P = [string_split(F[i], "#"), F[i]], a = P[0][0] == "" ? "#" : string_char_at(P[0][0], 1);
				if (string_digits(F[i]) != "") { array_push(C, P); continue; }
				if (G[$ a] == undefined) G[$ a] = [];
				array_push(G[$ a], P);
			}
			global.tr_frases = G; global.tr_frases_n = C;
		}
	}
	if (guardar) ayuda_guardar("lang", l);
}

/// Mayúsculas, también con acentos
function tr_up(s) {
	s = string_upper(s);
	if (string_byte_length(s) != string_length(s)) {
		var A = "áéíóúüñçàèìòùâêîôûãõ", B = "ÁÉÍÓÚÜÑÇÀÈÌÒÙÂÊÎÔÛÃÕ";
		for (var i = 1; i <= 20; i++) s = string_replace_all(s, string_char_at(A, i), string_char_at(B, i));
	}
	return s;
}
function tr_letra(o) { return (o >= 65 && o <= 90) || (o >= 97 && o <= 122) || (o >= 0xC0 && o != 0xD7 && o != 0xF7 && o < 0x2000) || (o >= 0x3040 && o < TR_N) || o == 0xAA || o == 0xBA; }
function tr_esp(o) { return o == 32 || (o >= 9 && o <= 13) || o == 0xA0; }

/// Traducción de un texto en español al idioma elegido
function tr(str) {
	if (global.tr_dic == undefined || global.tr_off > 0) return str;
	var c = global.tr_cache[? str];
	if (c != undefined) return c;
	if (ds_map_size(global.tr_cache) > 6000) { ds_map_clear(global.tr_cache); ds_map_clear(global.txt_lineas); }   // las líneas ya traducidas están apuntadas en tr_cache
	var s = string_replace_all(str, "−", "-"), n = string_length(s), i, o, let = false, T = "", N = [], num = false;
	for (i = 1; i <= n; i++) {
		o = string_ord_at(s, i);
		if (o >= 48 && o <= 57) { if (!num) { array_push(N, ""); T += chr(TR_N + array_length(N) - 1); num = true; } N[array_length(N) - 1] += chr(o); }
		else { num = false; T += chr(o); if (!let && tr_letra(o)) let = true; }
	}
	var out = str;
	if (let) {
		if (array_length(N) == 0) out = tr_in(s);
		else {
			var U = tr_up(s), e = global.tr_dic[$ U];
			if (e != undefined) out = (U == s && array_length(e) > 1) ? e[1] : e[0];
			else {
				var f = tr_frase(s, global.tr_frases_n);
				if (f != s) out = f;
				else {
					var t = global.tr_plant[? T];
					if (t == undefined) { t = tr_in(T); if (ds_map_size(global.tr_plant) > 4000) ds_map_clear(global.tr_plant); global.tr_plant[? T] = t; }
					if (t != T) { out = t; for (i = 0; i < array_length(N); i++) out = string_replace_all(out, chr(TR_N + i), N[i]); }
				}
			}
		}
	}
	global.tr_cache[? str] = out;
	if (let && out == str && global.selftest >= 0) show_debug_message("SIN " + str);
	if (let && out != str && global.selftest >= 0 && global.lang == "ru") { var lr = 0; for (i = 1; i <= string_length(out); i++) { o = string_ord_at(out, i); lr = (o >= 65 && o < 0x250 && o != 91 && o != 93) ? lr + 1 : 0; if (lr >= 4) { show_debug_message("SIN MEZCLA " + str + " => " + out); break; } } }
	return out;
}
/// Marca un trozo de texto ya traducido (una línea de un párrafo) para que no se vuelva a buscar
function tr_hecho(s) { if (global.tr_dic != undefined && global.tr_dic[$ tr_up(s)] == undefined) global.tr_cache[? s] = s; }

/// Quita espacios de los bordes y repetidos si el texto tal cual no está
function tr_in(T) {
	var out = tr_core(T);
	if (out != T) return out;
	var a = 1, b = string_length(T);
	while (a <= b && tr_esp(string_ord_at(T, a))) a++;
	while (b >= a && tr_esp(string_ord_at(T, b))) b--;
	if (b < a) return T;
	var pre = string_copy(T, 1, a - 1), post = string_delete(T, 1, b), body = string_copy(T, a, b - a + 1), k = body;
	if (body != T) { out = tr_core(body); if (out != body) return pre + out + post; }
	k = string_replace_all(string_replace_all(k, chr(0xA0), " "), "\n", " ");
	while (string_pos("  ", k) > 0) k = string_replace_all(k, "  ", " ");
	if (k != body) { out = tr_core(k); if (out != k) return pre + out + post; }
	return T;
}
function tr_core(T) {
	var r = tr_base(T); if (r != T) return r;
	r = tr_partes(T, 0); if (r != T) return r;
	r = tr_frase(T, undefined); if (r != T) return r;
	// "[CAZ] Célula"
	var a = 1, n = string_length(T);
	while (a <= n && tr_esp(string_ord_at(T, a))) a++;
	if (string_char_at(T, a) == "[") {
		var c = string_pos_ext("]", T, a);
		if (c > a + 1 && c <= a + 9) {
			var q = c + 1; while (q <= n && tr_esp(string_ord_at(T, q))) q++;
			var rest = string_delete(T, 1, q - 1);
			r = string_copy(T, 1, a) + tr_in(string_copy(T, a + 1, c - a - 1)) + string_copy(T, c, q - c) + (rest == "" ? "" : tr_in(rest));
			if (r != T) return r;
		}
	}
	r = tr_partes(T, 1); if (r != T) return r;
	return tr_partes(T, 2);
}
/// Parte el texto y traduce cada trozo. Modos: 0 saltos y · ▸ • |; 1 frases; 2 dos puntos, paréntesis y sumas
function tr_partes(T, modo) {
	var n = string_length(T), out = "", ini = 1, i = 1, hay = false;
	while (i <= n) {
		var o = string_ord_at(T, i), corte = 0, a = i;   // corte: fin del separador que empieza en a
		if (modo == 0) {
			var j = i; while (j <= n && tr_esp(string_ord_at(T, j))) j++;
			if (j <= n) { var oj = string_ord_at(T, j); if (oj == 0xB7 || oj == 0x25B8 || oj == 0x2022 || oj == 124) { j++; while (j <= n && tr_esp(string_ord_at(T, j))) j++; corte = j; } }
			if (corte == 0 && j > i) { if (string_pos("\n", string_copy(T, i, j - i)) > 0) corte = j; else { i = j; continue; } }
		} else if (tr_esp(o) || (modo == 2 && o == 44)) {
			var j2 = i; while (j2 <= n && tr_esp(string_ord_at(T, j2))) j2++;
			var pv = i > 1 ? string_char_at(T, i - 1) : "";
			if (j2 > i && (pv == "." || pv == "!" || pv == "?" || (modo == 2 && (pv == ":" || string_char_at(T, j2) == "(")))) corte = j2;
			else if (modo == 2 && string_char_at(T, j2) == ",") { var j3 = j2 + 1; while (j3 <= n && tr_esp(string_ord_at(T, j3))) j3++; if (j3 > j2 + 1 && string_char_at(T, j3) == "+") corte = j3; }
			if (corte == 0) { i = max(j2, i + 1); continue; }
		}
		if (corte > 0) {
			if (a > ini) out += tr_in(string_copy(T, ini, a - ini));
			out += string_copy(T, a, corte - a); ini = corte; i = corte; hay = true;
		} else i++;
	}
	if (!hay) return T;
	if (ini <= n) out += tr_in(string_copy(T, ini, n - ini + 1));
	return out;
}
/// Busca el texto conservando iconos, signos y teclas de alrededor, y las mayúsculas
function tr_base(T) {
	var U = tr_up(T), r = tr_fila(T, U);
	if (r != undefined) return r;
	var n = string_length(T), a = 1, b = n, o;
	while (a <= n) { o = string_ord_at(T, a); if (o != 62 && !tr_esp(o) && (o < 0x2000 || o >= 0x3000)) break; a++; }   // solo el icono: "✚ +5 vida máxima"
	if (a > 1 && a <= n) { r = tr_fila(string_delete(T, 1, a - 1), string_delete(U, 1, a - 1)); if (r != undefined) return string_copy(T, 1, a - 1) + r; }
	a = 1;
	while (a <= n) { o = string_ord_at(T, a); if (tr_letra(o) || o == 0xBF || o == 0xA1) break; a++; }
	while (b >= a) { o = string_ord_at(T, b); if (tr_letra(o) || o == 63 || o == 33 || o == 93) break; b--; }
	if (b - 2 >= a && string_char_at(T, b) == "]" && string_char_at(T, b - 2) == "[") { b -= 3; while (b >= a && tr_esp(string_ord_at(T, b))) b--; }
	if (b < a || (a == 1 && b == n)) return T;
	r = tr_fila(string_copy(T, a, b - a + 1), string_copy(U, a, b - a + 1));
	return r == undefined ? T : string_copy(T, 1, a - 1) + r + string_delete(T, 1, b);
}
function tr_fila(T, U) {
	var L = [], k = "", n = string_length(U), i, o;
	for (i = 1; i <= n; i++) { o = string_ord_at(U, i); if (o >= TR_N && o < TR_N + 256) { array_push(L, chr(o)); k += "#"; } else k += chr(o); }
	var e = global.tr_dic[$ k];
	if (e == undefined) return undefined;
	return tr_rellena((T == U && array_length(e) > 1) ? e[1] : e[0], L, false);
}
/// Pone en cada # (o ‹n› si el idioma cambia el orden) lo que había en el español
function tr_rellena(t, L, traducir) {
	if (array_length(L) == 0) return t;
	var out = "", n = string_length(t), k = 0, v;
	for (var i = 1; i <= n; i++) {
		var c = string_char_at(t, i), q = -1;
		if (c == "#") q = k++;
		else if (c == "‹") { q = real(string_char_at(t, i + 1)) - 1; i += 2; }
		if (q < 0) { out += c; continue; }
		v = q < array_length(L) ? L[q] : "#";
		out += traducir ? tr_in(v) : v;
	}
	return out;
}
/// Frases con nombres: cada # admite cualquier texto, que se traduce aparte
function tr_frase(T, lista) {
	if (string_length(T) > 300) return T;
	var U = tr_up(T), F, vuelta, i, j;
	for (vuelta = 0; vuelta < 2; vuelta++) {
		F = lista ?? (global.tr_frases[$ vuelta == 0 ? string_char_at(U, 1) : "#"] ?? []);
		for (i = 0; i < array_length(F); i++) {
			var P = F[i][0], m = array_length(P), at = string_length(P[0]) + 1, L = [], ok = P[0] == "" || string_pos(P[0], U) == 1;
			for (j = 1; ok && j < m; j++) {
				var p2 = P[j], z = string_length(p2), e;
				if (j == m - 1) { e = string_length(U) - z + 1; ok = e > at && (z == 0 || string_copy(U, e, z) == p2); }
				else { e = string_pos_ext(p2, U, at); ok = e > at; }
				if (ok) { array_push(L, string_copy(T, at, e - at)); at = e + z; }
			}
			if (ok) { var fila = global.tr_dic[$ F[i][1]]; if (fila != undefined) return tr_rellena(fila[0], L, true); }
		}
		if (lista != undefined) break;
	}
	return T;
}

// ---------- letras de otros alfabetos ----------
/// Las fuentes pixel del juego solo traen el alfabeto latino. Lo demás usa fuentes libres recortadas a las letras de las tablas
/// (Noto Sans CJK y Open Sans; ver datafiles/fonts/LICENCIAS.txt).
global.FB_FONTS = [undefined, "fonts/idioma_lat.ttf", "fonts/idioma_zh.otf", "fonts/idioma_ja.otf", "fonts/idioma_ko.otf"];
/// 0: la fuente del juego sirve; 1 latino ampliado y cirílico; 2 chino; 3 japonés; 4 coreano
function fb_clase(str, key) {
	if (global.lang == "es" && !global.fb_lista) return 0;
	if (string_byte_length(str) == string_length(str)) return 0;
	var k = key + str, c = global.fb_cache[? k];
	if (c != undefined) return c;
	c = 0;
	var lat = key == "ps2p" ? "" : (key == "lilita" ? "İğĞşŞżŻćĆęĘŁźŹńŃśŚłąĄ" : "İğĞışŞżŻćĆęĘŁźŹńŃśŚłąĄ");
	for (var i = 1; i <= string_length(str); i++) { var o = string_ord_at(str, i);
		if (o >= 0xAC00 && o <= 0xD7A3) { c = 4; break; }
		if (o >= 0x3040 && o <= 0x30FF) { c = 3; break; }
		if (o >= 0x3000 && o < 0xAC00 || (o >= 0xFF00 && o < 0xFFF0)) c = global.lang == "ja" || str == "日本語" ? 3 : 2;
		else if (c == 0 && ((o >= 0x400 && o < 0x530) || (o >= 0x100 && o < 0x250 && string_pos(chr(o), lat) > 0))) c = 1;
	}
	if (ds_map_size(global.fb_cache) > 6000) ds_map_clear(global.fb_cache);
	global.fb_cache[? k] = c;
	return c;
}
/// Fuente para esa clase; las letras pixel son mucho más anchas, así que estas van algo más grandes
function fb_font(clase, key, px) {
	var z = round(px * (key == "lilita" ? 1 : 1.25)), fid = "fb" + string(clase) + "_" + string(z), f = global.cv_fonts[? fid];
	if (f == undefined) {
		f = font_add(global.FB_FONTS[clase], z * 0.75 * global.GUI_K, false, false, 32, 0xFFFF);
		if (f == -1) f = cv_get_font(key, px);
		global.cv_fonts[? fid] = f;
	}
	return f;
}
/// Trozos en los que se puede cortar una línea: palabras o, en chino y japonés, letras sueltas
function tr_trozos(s) {
	if (global.lang != "zh" && global.lang != "ja") return undefined;
	if (string_byte_length(s) == string_length(s)) return undefined;
	var R = [], cur = "", n = string_length(s);
	for (var i = 1; i <= n; i++) { var c = string_char_at(s, i), o = ord(c);
		if (o >= 0x3000 && o < 0xFFF0) {
			if (cur != "") { array_push(R, cur); cur = ""; }
			if (string_pos(c, "，。！？、：；）」ー") > 0 && array_length(R) > 0) R[array_length(R) - 1] += c; else array_push(R, c);
		} else { cur += c; if (c == " ") { array_push(R, cur); cur = ""; } } }
	if (cur != "") array_push(R, cur);
	return R;
}
/// Tamaño de letra con el que un texto traducido cabe en w (los botones del original parten la línea)
function tr_cabe(label, font, px, w) {
	if (global.lang == "es" || label == "") return px;
	cv_font(font, px);
	var m = cv_measure_text(label);
	return m <= w ? px : max(px * 0.55, px * w / m);
}

/// Prueba automática (-idiomas): comprueba el traductor y guarda el laboratorio y una partida en cada idioma
function idi_prueba_paso() {
	var f = global.selftest++, n = f div 150, k = f mod 150;
	if (n >= array_length(global.LANGS)) { show_debug_message("IDIOMAS FIN"); game_end(); return; }
	var l = global.LANGS[n][0];
	if (k == 0) { PF.starter = "amoeba"; ST.mode = "lobby"; idioma_poner(l, false); lab_modal_close(); global.lab.tab = "play";
		var A = ["¡Contaminado eliminado!", "▶ JUGAR", "Alimentar [F]", "Te faltan 5 cartas de Ameba. Salen en los cofres de CRIATURAS.", "Cofre · 5 objetos", "[CAZ] Célula", "Más velocidad", "Nivel 12"], R = "";
		for (var i = 0; i < array_length(A); i++) R += " | " + tr(A[i]);
		show_debug_message("IDIOMA " + l + R); }
	if (k == 20) screen_save("selftest_i" + l + "_play.png");
	if (k == 22) { lab_modal("more"); global.lab.idiomas = true; }
	if (k == 30) { screen_save("selftest_i" + l + "_mas.png"); lab_modal_close(); global.lab.tab = "shop"; }
	if (k == 45) { screen_save("selftest_i" + l + "_shop.png"); global.lab.tab = "char"; }
	if (k == 60) { screen_save("selftest_i" + l + "_char.png"); startMatch(); }
	if (k == 145) { screen_save("selftest_i" + l + "_run.png"); show_debug_message("fps_real " + string(fps_real)); }
}
