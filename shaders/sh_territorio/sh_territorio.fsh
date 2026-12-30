// Territorio de una criatura hostil: suelo teñido y moteado con borde de píxeles. Los círculos vecinos se funden en una sola mancha:
// cada píxel lo pinta solo la primera zona que lo contiene y el borde se omite dentro de otra.
varying vec2 v_p;
uniform vec3 u_me;        // centro y radio
uniform vec3 u_otra[6];   // vecinas (radio 0 = ninguna)
uniform vec2 u_antes;     // cuántas vecinas van antes que esta en la lista
uniform vec3 u_col;
float mota(vec2 p) {      // motas de 4 y 8 unidades sobre una losa de 48
	p = floor(mod(p, 48.0) / 4.0);
	float a = step(abs(p.x - 1.5), 0.6) * step(abs(p.y - 2.0), 0.6) + step(abs(p.x - 9.5), 0.6) * step(abs(p.y - 8.0), 0.6);
	return min(1.0, a + step(abs(p.x - 7.0), 0.1) * step(abs(p.y - 1.0), 0.1) + step(abs(p.x - 4.0), 0.1) * step(abs(p.y - 6.0), 0.1) + step(abs(p.x - 1.0), 0.1) * step(abs(p.y - 9.0), 0.1) + step(abs(p.x - 10.0), 0.1) * step(abs(p.y - 4.0), 0.1));
}
void main() {
	vec2 q = floor(v_p / 6.0) * 6.0 + 3.0, d = q - u_me.xy;
	float r = length(d);
	if (r > u_me.z + 3.0) discard;
	float borde = step(u_me.z - 3.0, r) * step(0.42, fract(atan(d.y, d.x) * u_me.z / 18.0));
	for (int i = 0; i < 6; i++) {
		vec3 o = u_otra[i];
		if (o.z < 1.0) continue;
		float e = length(q - o.xy);
		if (e < o.z - 3.0) { borde = 0.0; if (float(i) < u_antes.x) discard; }
	}
	gl_FragColor = vec4(u_col, max(borde * 0.6, 0.11 + 0.17 * mota(v_p)));
}
