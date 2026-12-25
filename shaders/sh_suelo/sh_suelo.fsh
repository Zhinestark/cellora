// Suelo de un trozo del escenario (128x128 píxeles de arte): relieve, celdas, territorios y zanjas.
// La textura base guarda el ruido (celosías precalculadas) y las paletas de cada bioma.
varying vec2 v_pos;
uniform vec4 u_tex;        // u0, v0, tamaño de un píxel en u y v
uniform vec4 u_org;        // origen del trozo (px), tamaño del mundo (px), fila de paletas
uniform float u_lava;
uniform vec4 u_haz[6];     // x, y, r + 34
uniform vec4 u_can[4];     // zanjas: x0, y0, x1, y1
uniform vec4 u_canw;       // ancho de cada una
uniform vec4 u_bases;
uniform vec4 u_zone[8];    // x, y, r, fila de paleta (2-4)
uniform vec4 u_rel[10];    // lomas: x, y, rx, ry (mundo)
uniform float u_relh[10];
uniform float u_reln;

vec3 at(vec2 p) { return texture2D(gm_BaseTexture, u_tex.xy + p * u_tex.zw).rgb; }
vec3 nz(vec2 p, float c, vec2 org) {
	vec2 q = max(p, vec2(0.0)) / c, g = floor(q), f = q - g;
	f = f * f * (3.0 - 2.0 * f);
	return at(org + g + f + 0.5);
}
float hgt(vec2 p) {
	float h = 0.0;
	for (int i = 0; i < 10; i++) {
		vec2 d = (p - u_rel[i].xy) / u_rel[i].zw;
		float q = max(0.0, 1.0 - dot(d, d));
		h += u_relh[i] * q * q;
	}
	return h;
}
vec3 pal(float row, float n, float v, float b) {
	float k = clamp(floor(v * n + b), 0.0, n - 1.0);
	return at(vec2(960.5 + k, 264.5 + row)) * 255.0;
}
float trench(vec2 p) {
	float N = u_org.z;
	vec2 w = p + vec2((nz(p, 56.0, vec2(768.0, 256.0)).b - 0.5) * 44.0, (nz(p, 56.0, vec2(880.0, 256.0)).r - 0.5) * 34.0);
	float e = min(min(w.x, N - w.x), min(w.y, N - w.y));
	float k = max(0.0, (26.0 - e) / 26.0);
	for (int i = 0; i < 4; i++) {
		vec2 a = u_can[i].xy, d = u_can[i].zw - a;
		float t = clamp(dot(w - a, d) / dot(d, d), 0.0, 1.0);
		float cw = (i == 0) ? u_canw.x : ((i == 1) ? u_canw.y : ((i == 2) ? u_canw.z : u_canw.w));
		k = max(k, 1.0 - length(w - a - t * d) / (cw * 1.25));
	}
	for (int j = 0; j < 6; j++) if (distance(p, u_haz[j].xy) < u_haz[j].z) k = 0.0;
	if (distance(p, u_bases.xy) < 170.0 || distance(p, u_bases.zw) < 170.0) k = 0.0;
	return k;
}
void main() {
	vec2 loc = floor(v_pos), g = u_org.xy + loc;
	float b = (at(vec2(960.5 + mod(loc.x, 4.0), 256.5 + mod(loc.y, 4.0))).r * 255.0 / 256.0 - 0.5) * 0.35;
	float shade = 1.0;
	if (u_reln > 0.5) {
		vec2 w = g * 3.0;
		float sy = w.y;
		for (int i = 0; i < 4; i++) w.y = sy + hgt(w);
		g.y = w.y / 3.0;
		float h = hgt(w);
		float hx = (hgt(w + vec2(4.0, 0.0)) - hgt(w - vec2(4.0, 0.0))) / 8.0;
		float hd = hgt(w + vec2(0.0, 4.0));
		float hy = (hd - hgt(w - vec2(0.0, 4.0))) / 8.0;
		float lit = (hx * 0.45 + hy * 0.65 + 0.62) / sqrt(hx * hx + hy * hy + 1.0) - 0.62;
		float sombra = clamp((hgt(w - vec2(30.0, 36.0)) - h - 5.0) / 18.0, 0.0, 1.0);
		shade = 1.0 + floor((max(-0.2, lit * 1.7) + h / 160.0 - sombra * 0.2) * 11.0 + b + 0.5) / 11.0;
		float jag = (nz(g, 9.0, vec2(0.0, 0.0)).b - 0.5) * 5.0;
		float lv = floor((h + jag) / 19.0), below = floor((hd + jag) / 19.0);
		if (lv > below) shade *= 1.5; else if (lv < below) shade *= 0.68;
	}
	float n3 = nz(g, 6.0, vec2(0.0, 0.0)).r;
	float d1 = 100000.0, d2 = 100000.0;
	vec2 c0 = floor(g / 30.0);
	for (int i = -1; i <= 1; i++) for (int j = -1; j <= 1; j++) {
		vec2 k = c0 + vec2(float(i), float(j));
		vec2 q = (k + at(vec2(577.5, 257.5) + k).gb) * 30.0;
		float d = length(vec2(g.x - q.x + (n3 - 0.5) * 7.0, (g.y - q.y) * 1.2));
		if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) d2 = d;
	}
	vec3 n16 = nz(g, 16.0, vec2(576.0, 0.0));
	float edge = (d2 - d1 < 1.7 && n16.g > 0.4) ? 1.0 : 0.0;
	float light = clamp(0.15 + nz(g, 80.0, vec2(880.0, 256.0)).g * 0.75 + (n16.b - 0.5) * 0.25, 0.0, 0.99);
	float th = u_org.w;
	vec3 c = pal(th, 5.0, light * 0.8 + edge * 0.14, b);
	// territorio de criaturas
	vec2 zp = vec2(g.x + (nz(g, 48.0, vec2(768.0, 256.0)).r - 0.5) * 90.0 + (nz(g, 14.0, vec2(576.0, 0.0)).r - 0.5) * 26.0, g.y + (nz(g, 40.0, vec2(768.0, 256.0)).g - 0.5) * 70.0);
	float best = 0.0, zr = 2.0;
	for (int m = 0; m < 8; m++) {
		float zw = (u_zone[m].z * 1.18 - distance(zp, u_zone[m].xy)) / (u_zone[m].z * 0.7);
		if (zw > best) { best = zw; zr = u_zone[m].w; }
	}
	best = min(1.0, best); best = best * best * (3.0 - 2.0 * best);
	c = mix(c, pal(th + zr, 3.0, light * 0.8 + edge * 0.2, b), clamp(floor(best * 9.0 + b * 2.0 + 0.5) / 9.0, 0.0, 1.0) * 0.72);
	// zanja hundida con laderas suaves
	float tr = trench(g);
	if (tr > 0.0) c = mix(c, at(vec2(960.5, 269.5 + th)) * 255.0, min(1.0, floor(tr * 7.0 + b + 0.5) / 7.0) * 0.85);
	vec3 wat = pal(th + 1.0, 4.0, 0.1 + nz(g, 20.0, vec2(576.0, 256.0)).r * 0.75, b);
	vec3 lav = pal(24.0, 5.0, (tr - 0.62) * 1.6 + nz(g, 9.0, vec2(0.0, 0.0)).g * 0.55, b);
	if (tr > 0.42) c = wat;
	if (u_lava > 0.5 && tr > 0.62) c = lav;
	gl_FragColor = vec4(clamp(c * shade / 255.0, 0.0, 1.0), 1.0);
}
