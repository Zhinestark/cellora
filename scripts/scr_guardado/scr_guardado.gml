/// scr_guardado — Seguridad de la partida guardada (src/main/save y versions.js de la 1.9.184, adaptado a GameMaker).
/// perfil.json sigue siendo el mismo archivo de siempre; al lado van su firma, las copias fechadas, la cuarentena y el registro.

#macro GUARD_ESQUEMA 1
#macro GUARD_AUTO_MS 600000
global.guard = { dir: "", ult: "", firma: "", sec: 0, auto: -1, lectura: false, aviso: "", tocado: false, cuadros: -1 };

// ---------- SHA-256 (GML solo trae MD5 y SHA-1) ----------
function sha256_texto(s) {
	static K = [0x428a2f98,0x71374491,0xb5c0fbcf,0xe9b5dba5,0x3956c25b,0x59f111f1,0x923f82a4,0xab1c5ed5,0xd807aa98,0x12835b01,0x243185be,0x550c7dc3,0x72be5d74,0x80deb1fe,0x9bdc06a7,0xc19bf174,
		0xe49b69c1,0xefbe4786,0x0fc19dc6,0x240ca1cc,0x2de92c6f,0x4a7484aa,0x5cb0a9dc,0x76f988da,0x983e5152,0xa831c66d,0xb00327c8,0xbf597fc7,0xc6e00bf3,0xd5a79147,0x06ca6351,0x14292967,
		0x27b70a85,0x2e1b2138,0x4d2c6dfc,0x53380d13,0x650a7354,0x766a0abb,0x81c2c92e,0x92722c85,0xa2bfe8a1,0xa81a664b,0xc24b8b70,0xc76c51a3,0xd192e819,0xd6990624,0xf40e3585,0x106aa070,
		0x19a4c116,0x1e376c08,0x2748774c,0x34b0bcb5,0x391c0cb3,0x4ed8aa4a,0x5b9cca4f,0x682e6ff3,0x748f82ee,0x78a5636f,0x84c87814,0x8cc70208,0x90befffa,0xa4506ceb,0xbef9a3f7,0xc67178f2];
	var n = string_byte_length(s), tot = (((n + 8) div 64) + 1) * 64, b = buffer_create(tot, buffer_fixed, 1), i, j;
	buffer_fill(b, 0, buffer_u8, 0, tot);
	buffer_seek(b, buffer_seek_start, 0); buffer_write(b, buffer_text, s); buffer_poke(b, n, buffer_u8, 0x80);
	var bits = n * 8;
	for (i = 0; i < 4; i++) { buffer_poke(b, tot - 1 - i, buffer_u8, bits mod 256); bits = bits div 256; }
	var H = [0x6a09e667,0xbb67ae85,0x3c6ef372,0xa54ff53a,0x510e527f,0x9b05688c,0x1f83d9ab,0x5be0cd19], W = array_create(64, 0), M = 0xffffffff;
	for (var o = 0; o < tot; o += 64) {
		for (i = 0; i < 16; i++) W[i] = (buffer_peek(b, o + i * 4, buffer_u8) << 24) | (buffer_peek(b, o + i * 4 + 1, buffer_u8) << 16) | (buffer_peek(b, o + i * 4 + 2, buffer_u8) << 8) | buffer_peek(b, o + i * 4 + 3, buffer_u8);
		for (i = 16; i < 64; i++) { var x0 = W[i - 15], x1 = W[i - 2];
			var s0 = ((x0 >> 7) | (x0 << 25)) ^ ((x0 >> 18) | (x0 << 14)) ^ (x0 >> 3), s1 = ((x1 >> 17) | (x1 << 15)) ^ ((x1 >> 19) | (x1 << 13)) ^ (x1 >> 10);
			W[i] = (W[i - 16] + (s0 & M) + W[i - 7] + (s1 & M)) & M; }
		var v0 = H[0], v1 = H[1], v2 = H[2], v3 = H[3], v4 = H[4], v5 = H[5], v6 = H[6], v7 = H[7];
		for (i = 0; i < 64; i++) {
			var r1 = (((v4 >> 6) | (v4 << 26)) ^ ((v4 >> 11) | (v4 << 21)) ^ ((v4 >> 25) | (v4 << 7))) & M, t1 = v7 + r1 + ((v4 & v5) ^ ((M ^ v4) & v6)) + K[i] + W[i];
			var r0 = (((v0 >> 2) | (v0 << 30)) ^ ((v0 >> 13) | (v0 << 19)) ^ ((v0 >> 22) | (v0 << 10))) & M, t2 = r0 + ((v0 & v1) ^ (v0 & v2) ^ (v1 & v2));
			v7 = v6; v6 = v5; v5 = v4; v4 = (v3 + t1) & M; v3 = v2; v2 = v1; v1 = v0; v0 = (t1 + t2) & M;
		}
		var V = [v0, v1, v2, v3, v4, v5, v6, v7];
		for (j = 0; j < 8; j++) H[j] = (H[j] + V[j]) & M;
	}
	buffer_delete(b);
	var hx = "0123456789abcdef", out = "";
	for (i = 0; i < 8; i++) for (j = 28; j >= 0; j -= 4) out += string_char_at(hx, ((H[i] >> j) & 15) + 1);
	return out;
}
/// Firma de una partida: SHA-256 de su tamaño y sus dos resúmenes nativos. Así guardar no da tirones aunque la partida sea grande.
function guard_suma(txt) { return sha256_texto(string(string_byte_length(txt)) + "|" + md5_string_utf8(txt) + "|" + sha1_string_utf8(txt)); }

// ---------- registro ----------
function guard_fecha() {
	var d = date_current_datetime(), f = function(n) { return (n < 10 ? "0" : "") + string(n); };
	return string(date_get_year(d)) + "-" + f(date_get_month(d)) + "-" + f(date_get_day(d)) + " " + f(date_get_hour(d)) + ":" + f(date_get_minute(d)) + ":" + f(date_get_second(d));
}
/// Añade una línea al registro; al pasar de 200 líneas conserva las 150 últimas
function guard_log(tipo, msg) {
	var R = global.guard.dir + "registro.txt", L = string_split(archivo_leer_texto(R), "\n", true), n = array_length(L);
	array_push(L, guard_fecha() + " [" + tipo + "] " + string_copy(string_replace_all(string_replace_all(string(msg), "\r", ""), "\n", " / "), 1, 1500));
	if (n >= 200) { var C = []; array_copy(C, 0, L, n - 149, 150); L = C; }
	var out = ""; for (var i = 0; i < array_length(L); i++) out += L[i] + "\n";
	archivo_guardar_texto(R, out);
}
/// Un fallo que cierra el juego queda apuntado antes de salir
function guard_fallo(e) {
	try { guard_log("fallo", string(GM_version) + " " + string(e[$ "longMessage"] ?? e)); } catch (e2) {}
	show_debug_message("ERROR " + string(e[$ "longMessage"] ?? e));
	return 1;
}

// ---------- lectura ----------
function guard_json(ruta) {
	var t = archivo_leer_texto(global.guard.dir + ruta), j = undefined;
	if (t != "") { try { j = json_parse(t); } catch (e) { j = undefined; } }
	return is_struct(j) ? j : undefined;
}
/// Perfil legible y con forma de partida, o undefined. Los campos que falten los completa perfil_normalizar.
function guard_perfil(txt) {
	if (txt == "") return undefined;
	var p = undefined;
	try { p = json_parse(txt); } catch (e) { return undefined; }
	if (!is_struct(p)) return undefined;
	var N = ["dna", "gems", "xp", "level"], S = ["inventory", "habitat"], i, v;
	for (i = 0; i < 4; i++) { v = p[$ N[i]]; if (v != undefined && (!is_numeric(v) || is_nan(v) || is_infinity(v))) return undefined; }
	for (i = 0; i < 2; i++) { v = p[$ S[i]]; if (v != undefined && !is_struct(v)) return undefined; }
	if (p[$ "dna"] == undefined && p[$ "inventory"] == undefined) return undefined;
	return p;
}
/// Aparta una partida dañada sin borrarla (las 30 últimas)
function guard_cuarentena(txt, motivo) {
	if (txt == "") return;
	var I = guard_indice("cuarentena/indice.json"), clave = string(epoch_ms()) + "_" + string(array_length(I));
	archivo_guardar_texto(global.guard.dir + "cuarentena/" + clave + ".json", txt);
	array_push(I, { id: clave, t: guard_fecha(), motivo: motivo });
	while (array_length(I) > 30) { guard_borra("cuarentena/" + I[0].id + ".json"); array_delete(I, 0, 1); }
	guard_pon_indice("cuarentena/indice.json", I);
	guard_log("cuarentena", motivo);
}
function guard_borra(ruta) { ruta = global.guard.dir + ruta; if (file_exists(ruta)) file_delete(ruta); }
function guard_indice(ruta) {
	var j = guard_json(ruta), L = j != undefined ? j[$ "L"] : undefined, out = [];
	if (is_array(L)) for (var i = 0; i < array_length(L); i++) if (is_struct(L[i]) && is_string(L[i][$ "id"])) array_push(out, L[i]);
	return out;
}
function guard_pon_indice(ruta, L) { archivo_guardar_texto(global.guard.dir + ruta, json_stringify({ L: L })); }

/// Lee la partida: la actual si su firma coincide; si no, la copia más reciente que esté sana. Devuelve el perfil sin normalizar o undefined.
function guard_cargar() {
	var G = global.guard, raw = archivo_leer_texto(G.dir + PERFIL_ARCHIVO), F = guard_json("perfil_firma.json"), p = guard_perfil(raw), s, i;
	G.lectura = false; G.aviso = ""; G.tocado = false; G.ult = ""; G.firma = ""; G.auto = -1; G.sec = F != undefined && is_numeric(F[$ "sec"]) ? F.sec : 0;
	if (F != undefined && is_numeric(F[$ "esquema"]) && F.esquema > GUARD_ESQUEMA) {   // la escribió una versión más nueva: se mira, pero no se pisa
		G.lectura = true; G.aviso = "Esta partida es de una versión más nueva. Actualiza el juego: aquí no se guardará nada.";
		guard_log("version", "Partida con esquema " + string(F.esquema) + "; esta versión entiende hasta " + string(GUARD_ESQUEMA));
		return p;
	}
	var firmada = F != undefined && is_string(F[$ "suma"]);
	if (p != undefined) {
		s = guard_suma(raw);
		if (!firmada || s == F.suma || s == F[$ "previa"]) { G.ult = raw; G.firma = s; return p; }   // sin firma: partida anterior a este sistema
	}
	var bk = archivo_leer_texto(G.dir + PERFIL_COPIA), pb = guard_perfil(bk), sb = pb != undefined ? guard_suma(bk) : "";
	if (raw == "" && bk == "" && !firmada) return undefined;   // primera vez
	if (raw != "") guard_cuarentena(raw, p == undefined ? "perfil.json ilegible" : "perfil.json no coincide con su firma");
	G.tocado = true;
	G.aviso = "Tu partida estaba dañada. Se ha recuperado la última copia sana.";
	if (pb != undefined && (!firmada || sb == F.suma || sb == F[$ "previa"])) { G.ult = bk; G.firma = sb; guard_log("recuperada", PERFIL_COPIA); return pb; }
	var L = guard_indice("copias/indice.json");
	for (i = array_length(L) - 1; i >= 0; i--) {
		var t = archivo_leer_texto(G.dir + "copias/" + L[i].id + ".json"), q = guard_perfil(t);
		if (q != undefined && guard_suma(t) == L[i][$ "suma"]) { G.ult = t; G.firma = L[i].suma; guard_log("recuperada", "copias/" + L[i].id); return q; }
	}
	// ninguna copia firmada: antes que empezar de cero, lo que aún se pueda leer
	if (pb != undefined) { G.ult = bk; G.firma = sb; guard_log("recuperada", PERFIL_COPIA + " sin firma válida"); return pb; }
	if (p != undefined) { G.ult = raw; G.firma = guard_suma(raw); guard_log("recuperada", "perfil.json sin firma válida"); return p; }
	if (bk != "") guard_cuarentena(bk, "perfil_backup.json ilegible");
	G.aviso = "No se pudo leer tu partida ni sus copias. Los archivos dañados se han conservado.";
	guard_log("perdida", "Ninguna copia se pudo leer");
	return undefined;
}

// ---------- escritura ----------
/// Guarda la partida: copia de la anterior, firma nueva y archivo. Cada 10 minutos deja además una copia fechada.
function guard_guardar(raw) {
	var G = global.guard;
	if (G.lectura) return false;
	if (raw == G.ult && file_exists(G.dir + PERFIL_ARCHIVO) && file_exists(G.dir + "perfil_firma.json") && !G.tocado) return true;
	var s = guard_suma(raw);
	if (G.ult != "") archivo_guardar_texto(G.dir + PERFIL_COPIA, G.ult);
	G.sec++;
	archivo_guardar_texto(G.dir + "perfil_firma.json", json_stringify({ esquema: GUARD_ESQUEMA, version: GM_version, fecha: guard_fecha(), sec: G.sec, suma: s, previa: G.firma }));   // con las dos sumas, un corte a mitad se reconoce
	archivo_guardar_texto(G.dir + PERFIL_ARCHIVO, raw);
	if (archivo_leer_texto(G.dir + PERFIL_ARCHIVO) != raw) {
		archivo_guardar_texto(G.dir + PERFIL_ARCHIVO, raw);
		if (archivo_leer_texto(G.dir + PERFIL_ARCHIVO) != raw) { guard_log("guardado", "No se pudo escribir perfil.json"); return false; }
	}
	G.ult = raw; G.firma = s; G.tocado = false;
	if (G.auto < 0 || current_time - G.auto >= GUARD_AUTO_MS) guard_copia("auto");
	return true;
}
/// Copia fechada de la última partida buena. Quedan 15 automáticas, 1 por día durante 14 días y 50 especiales.
function guard_copia(motivo) {
	var G = global.guard;
	if (G.ult == "") return false;
	var I = guard_indice("copias/indice.json"), n = array_length(I), dia = string_copy(guard_fecha(), 1, 10);
	if (motivo == "auto") { G.auto = current_time; if (n > 0 && I[n - 1][$ "suma"] == G.firma) return true; }
	var clave = string(epoch_ms()) + "_" + motivo + "_" + string(n);
	archivo_guardar_texto(G.dir + "copias/" + clave + ".json", G.ult);
	array_push(I, { id: clave, dia: dia, motivo: motivo, version: GM_version, suma: G.firma });
	guard_pon_indice("copias/indice.json", guard_rota(I));
	return true;
}
function guard_rota(I) {
	var out = [], autos = 0, esp = 0, dias = [];
	for (var i = array_length(I) - 1; i >= 0; i--) {
		var c = I[i], queda = false, d = c[$ "dia"] ?? "";
		if (c[$ "motivo"] != "auto") { esp++; queda = esp <= 50; }
		else { autos++; queda = autos <= 15;
			if (!arr_includes(dias, d)) { array_push(dias, d); if (array_length(dias) <= 14) queda = true; } }   // la última de cada día
		if (queda) array_insert(out, 0, c); else guard_borra("copias/" + c.id + ".json");
	}
	return out;
}

// ---------- versión y arranques ----------
/// Apunta el arranque. Si cambió la versión, guarda antes una copia de la partida tal como estaba.
function guard_arranque() {
	var A = guard_json("arranque.json") ?? {}, v = string(GM_version), antes = A[$ "version"];
	if (!is_numeric(A[$ "intentos"])) A.intentos = 0;
	if (!is_array(A[$ "historial"])) A.historial = [];
	if (antes != v) {
		if (global.guard.ult != "") guard_copia("actualizacion");
		array_push(A.historial, { version: v, desde: antes ?? "", fecha: guard_fecha() });
		while (array_length(A.historial) > 30) array_delete(A.historial, 0, 1);
		A.version = v; A.intentos = 0;
		guard_log("version", (antes ?? "primera vez") + " > " + v);
	}
	A.intentos++;
	archivo_guardar_texto(global.guard.dir + "arranque.json", json_stringify(A));
	global.guard.cuadros = 0;
	if (A.intentos > 3) {
		guard_log("arranque", string(A.intentos - 1) + " arranques seguidos sin llegar a pantalla");
		if (global.guard.aviso == "") global.guard.aviso = "El juego se cerró varias veces al abrirse. Tu partida y sus copias están a salvo.";
		return true;
	}
	return false;
}
/// A los 60 fotogramas el arranque se da por bueno, y el aviso pendiente se enseña al llegar al laboratorio
function guard_paso() {
	var G = global.guard;
	if (G.cuadros >= 0 && ++G.cuadros >= 60) {
		G.cuadros = -1;
		var A = guard_json("arranque.json") ?? {};
		A.intentos = 0; archivo_guardar_texto(G.dir + "arranque.json", json_stringify(A));
	}
	if (G.aviso != "" && !global.portada.on && ST.mode == "lobby") { pushToast(G.aviso); G.aviso = ""; }
}

// ---------- prueba automática (-guardado): todo ocurre en la carpeta prueba_guardado ----------
function guard_prueba() {
	var G = global.guard, antes = G.dir, mal = 0, R = [], i;
	var ok = function(R, nombre, bien) { array_push(R, (bien ? "OK    " : "FALLO ") + nombre); return bien ? 0 : 1; };
	if (directory_exists("prueba_guardado")) directory_destroy("prueba_guardado");
	G.dir = "prueba_guardado/"; G.ult = ""; G.firma = ""; G.sec = 0; G.auto = -1; G.lectura = false;
	mal += ok(R, "SHA-256 de abc", sha256_texto("abc") == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad");
	mal += ok(R, "SHA-256 vacío", sha256_texto("") == "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855");
	mal += ok(R, "SHA-256 de dos bloques", sha256_texto("abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq") == "248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1");
	mal += ok(R, "primera vez sin partida", guard_cargar() == undefined && G.aviso == "");
	var T = function(n) { return json_stringify({ dna: n, gems: 1, inventory: {}, habitat: {} }); };
	archivo_guardar_texto(G.dir + PERFIL_ARCHIVO, T(5));
	var p = guard_cargar();
	mal += ok(R, "partida anterior a la firma", p != undefined && p.dna == 5 && G.aviso == "");
	guard_guardar(T(10)); guard_guardar(T(20));
	p = guard_cargar(); mal += ok(R, "guardar y leer", p != undefined && p.dna == 20 && G.aviso == "");
	archivo_guardar_texto(G.dir + PERFIL_ARCHIVO, string_copy(T(20), 1, 12));
	p = guard_cargar(); mal += ok(R, "archivo cortado: vuelve la copia", p != undefined && p.dna == 10 && G.aviso != "");
	mal += ok(R, "el dañado va a cuarentena", array_length(guard_indice("cuarentena/indice.json")) == 1);
	guard_guardar(T(30)); archivo_guardar_texto(G.dir + PERFIL_ARCHIVO, T(99999));
	p = guard_cargar(); mal += ok(R, "archivo cambiado: no se acepta", p != undefined && p.dna == 10);
	guard_guardar(T(40)); archivo_guardar_texto(G.dir + PERFIL_ARCHIVO, "x"); archivo_guardar_texto(G.dir + PERFIL_COPIA, "x");
	p = guard_cargar(); mal += ok(R, "perfil y copia dañados: copia fechada", p != undefined && G.aviso != "");
	G.auto = current_time; guard_guardar(T(50));
	for (i = 0; i < 70; i++) { G.ult = T(100 + i); G.firma = guard_suma(G.ult); guard_copia(i < 40 ? "auto" : "actualizacion"); }
	var I = guard_indice("copias/indice.json"), a = 0;
	for (i = 0; i < array_length(I); i++) if (I[i].motivo == "auto") a++;
	mal += ok(R, "rotación: 15 automáticas", a == 15);
	archivo_guardar_texto(G.dir + "perfil_firma.json", json_stringify({ esquema: GUARD_ESQUEMA + 1, suma: "" }));
	guard_cargar(); var ant = archivo_leer_texto(G.dir + PERFIL_ARCHIVO);
	mal += ok(R, "versión futura: no se pisa", G.lectura && !guard_guardar(T(1)) && archivo_leer_texto(G.dir + PERFIL_ARCHIVO) == ant);
	G.lectura = false; G.aviso = "";
	for (i = 0; i < 3; i++) guard_arranque();
	mal += ok(R, "cuarto arranque fallido: avisa", guard_arranque());
	G.cuadros = 59; guard_paso(); mal += ok(R, "arranque bueno: contador a cero", !guard_arranque());
	guard_log("prueba", "línea"); mal += ok(R, "registro", string_pos("[prueba] línea", archivo_leer_texto(G.dir + "registro.txt")) > 0);
	G.dir = antes; G.ult = ""; G.firma = ""; G.aviso = ""; G.cuadros = -1; G.auto = -1;
	var out = ""; for (i = 0; i < array_length(R); i++) { out += R[i] + "\n"; show_debug_message("GUARDADO " + R[i]); }
	show_debug_message("GUARDADO fallos: " + string(mal));
	archivo_guardar_texto("prueba_guardado.txt", out + "Fallos: " + string(mal) + "\n");
	return mal;
}
