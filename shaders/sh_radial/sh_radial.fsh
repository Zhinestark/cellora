// Degradados de canvas por píxel: disco concéntrico recortado (u_k.x = 0), lineal (1) o radial entre dos círculos (2). Hasta 4 paradas.
varying vec2 v_p;
uniform vec4 u_c0;
uniform vec4 u_c1;
uniform vec4 u_c2;
uniform vec4 u_c3;
uniform vec4 u_t;      // posición de cada parada
uniform vec4 u_k;      // modo, alfa, radio del disco / radio del degradado, A de la cuadrática
uniform vec4 u_g;      // vector entre centros (o de la línea), radio inicial, diferencia de radios
void main() {
	float d;
	if (u_k.x < 0.5) {
		d = length(v_p);
		if (d > 1.0) discard;
		d *= u_k.z;
	} else if (u_k.x < 1.5) d = dot(v_p, u_g.xy) / max(dot(u_g.xy, u_g.xy), 0.000001);
	else {
		float B = dot(v_p, u_g.xy) + u_g.z * u_g.w, C = dot(v_p, v_p) - u_g.z * u_g.z, D = B * B - u_k.w * C;
		if (abs(u_k.w) < 0.0001) d = C / (2.0 * B);
		else if (D < 0.0) d = 1.0;
		else {
			float q = sqrt(D), a = (B + q) / u_k.w, b = (B - q) / u_k.w;
			d = max(a, b);
			if (u_g.z + d * u_g.w < 0.0) d = min(a, b);
		}
	}
	d = clamp(d, 0.0, 1.0);
	vec4 c = mix(u_c0, u_c1, clamp((d - u_t.x) / max(u_t.y - u_t.x, 0.0001), 0.0, 1.0));
	c = mix(c, u_c2, clamp((d - u_t.y) / max(u_t.z - u_t.y, 0.0001), 0.0, 1.0));
	c = mix(c, u_c3, clamp((d - u_t.z) / max(u_t.w - u_t.z, 0.0001), 0.0, 1.0));
	gl_FragColor = vec4(c.rgb, c.a * u_k.y);
}
