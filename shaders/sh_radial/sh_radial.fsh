// Círculo con degradado radial concéntrico de hasta 3 paradas
varying vec2 v_p;
uniform vec4 u_c0;
uniform vec4 u_c1;
uniform vec4 u_c2;
uniform vec3 u_t;      // parada intermedia, radio del círculo / radio del degradado, alfa
void main() {
	float d = length(v_p);
	if (d > 1.0) discard;
	d = min(1.0, d * u_t.y);
	vec4 c = d < u_t.x ? mix(u_c0, u_c1, d / max(u_t.x, 0.0001)) : mix(u_c1, u_c2, (d - u_t.x) / max(1.0 - u_t.x, 0.0001));
	gl_FragColor = vec4(c.rgb, c.a * u_t.z);
}
