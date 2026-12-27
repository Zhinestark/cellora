// Cúpula de burbujas (cupula.js): cristal, meridianos, huecos, poros, ondas y desgarro. Un píxel = 3 unidades. Sale premultiplicado.
varying vec2 v_p;
uniform vec4 u_s;        // radio horizontal, arriba, abajo, alto de la cúpula
uniform vec4 u_o;        // celda (0,0) respecto al centro, 1 = capa delantera, tiempo
uniform vec4 u_c;        // color y fuerza (vida)
uniform vec4 u_h[32];    // huecos: dirección y radio
uniform float u_hn;
uniform vec4 u_w[4];     // ondas: dirección y edad (0..1; 9 = ninguna)
uniform vec4 u_f;        // desgarro: dirección del origen y avance (-1 = ninguno)
vec4 sal;
void pinta(vec3 c, float a) { sal = vec4(c * a, a) + sal * (1.0 - a); }
float resuelve(float d, float dy, float u, float h, float sg) { float q = d * d + h * h; return (d * dy + sg * h * sqrt(max(0.0, q * (1.0 - u * u) - dy * dy))) / q; }
vec3 superficie(vec2 p) {
	float u = clamp(p.x / u_s.x, -1.0, 1.0), h = sqrt(max(1.0, u_s.w * u_s.w - u_s.y * u_s.y)), v;
	if (u_o.z > 0.5) { v = resuelve(u_s.z, p.y, u, h, 1.0); if (v < 0.0) v = resuelve(u_s.y, p.y, u, h, 1.0); }
	else { v = resuelve(u_s.y, p.y, u, h, -1.0); if (v > 0.0) v = resuelve(u_s.z, p.y, u, h, -1.0); }
	return vec3(u, v, sqrt(max(0.0, 1.0 - u * u - v * v)));
}
float forma(vec2 p) { return length(vec2(p.x / u_s.x, p.y / (p.y < 0.0 ? (u_o.z > 0.5 ? u_s.w : u_s.y) : (u_o.z > 0.5 ? u_s.z : u_s.y)))); }
float angulo(vec3 a, vec3 b) { return acos(clamp(dot(a, b), -1.0, 1.0)); }
float gajo(vec3 s) { return floor((atan(s.y, s.x) - 0.39) / 0.7853982); }
void main() {
	vec2 p = floor(v_p) * 3.0 + u_o.xy + 1.5;
	vec3 C = u_c.rgb;
	float k = u_c.a, t = u_o.w, del = u_o.z, r = forma(p);
	if (length(vec2(p.x / (u_s.x + 6.0), p.y / ((p.y < 0.0 ? u_s.w : u_s.z) + 6.0))) > 1.0) discard;
	vec3 s = superficie(p);
	sal = vec4(0.0);
	float dentro = r <= 1.0 ? 1.0 : 0.0, paso = p.y > 0.0 && del > 0.5 ? 4.6 : 2.9;
	float linea = dentro > 0.5 && (forma(p + vec2(sign(p.x) * paso, 0.0)) > 1.0 || forma(p + vec2(0.0, sign(p.y) * paso)) > 1.0) ? 1.0 : 0.0;
	if (dentro > 0.5) {
		if (del > 0.5) {
			float g = clamp((length(p - vec2(-u_s.x * 0.15, -u_s.w * 0.32)) - 10.0) / (u_s.x * 1.05), 0.0, 1.0);
			pinta(C, g < 0.7 ? mix(0.02, 0.07 * k, g / 0.7) : mix(0.07 * k, 0.3 * k, (g - 0.7) / 0.3));
		} else pinta(C, 0.09 * k);
		float m = gajo(s);
		if (s.z < 0.985 && (gajo(superficie(p + vec2(3.0, 0.0))) != m || gajo(superficie(p + vec2(0.0, 3.0))) != m) && fract(asin(s.z) / 0.045) < 0.5)
			pinta(C, (del > 0.5 ? 0.4 : 0.22) * k * (1.0 - 0.4 * s.z));
	}
	if (linea > 0.5) {
		if (del < 0.5) { if (p.y < 0.0) pinta(C, 0.35 * k); }
		else if (p.y < 0.0) pinta(C, (0.6 + 0.4 * max(0.0, sin(atan(p.y / u_s.w, p.x / u_s.x) * 2.0 - t * 1.6))) * k);
		else pinta(C, 0.85 * k);
	}
	if (del > 0.5) {
		float br = length(vec2(p.x / u_s.x, p.y / u_s.w)), a = atan(p.y / u_s.w, p.x / u_s.x) + 6.2831853;   // brillo
		if (p.y < 0.0 && a > 3.6 && a < 4.35 && br <= 0.9 && length(vec2((p.x - 5.0) / u_s.x, (p.y - 3.0) / u_s.w)) > 0.9) pinta(vec3(1.0), 0.8 * sin((a - 3.6) / 0.75 * 3.14159) * k);
	}
	// membrana rota y su borde grueso
	float d = 9.0;
	for (int j = 0; j < 32; j++) {
		if (float(j) >= u_hn) break;
		float an = angulo(s, u_h[j].xyz);
		if (an < u_h[j].w * 1.1 + 0.05) d = min(d, an - u_h[j].w * (1.0 + 0.09 * sin(s.x * 19.0 + dot(u_h[j].xyz, vec3(41.0, 67.0, 29.0))) * sin(s.y * 17.0 + s.z * 13.0)));
	}
	if (u_f.w >= 0.0) d = min(d, angulo(s, u_f.xyz) - u_f.w * (1.0 + 0.07 * sin(s.x * 13.0 + s.z * 9.0) * sin(s.y * 11.0)));
	if (d < 0.0) discard;
	float borde = del > 0.5 ? 1.0 : 0.4;
	if (d < 0.015) pinta(C, 0.9 * borde);
	else if (d < 0.034) pinta(C, 0.3 * borde);
	else if (del > 0.5) for (int q = 0; q < 4; q++) if (u_w[q].w < 1.0) {
		float off = abs(angulo(s, u_w[q].xyz) - u_w[q].w * 0.5);
		if (off < 0.022) pinta(off < 0.01 ? vec3(1.0) : C, (1.0 - u_w[q].w) * 0.9);
	}
	if (sal.a <= 0.0) discard;
	gl_FragColor = sal;
}
