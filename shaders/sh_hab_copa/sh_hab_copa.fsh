// Copa del Árbol por delante de quien está detrás: dentro de los círculos (x, y, radio) se vuelve translúcida para no perderlo de vista
varying vec2 v_vTexcoord;
varying vec4 v_vColour;
varying vec2 v_p;
uniform vec3 u_c[12];
void main() {
	vec4 c = texture2D(gm_BaseTexture, v_vTexcoord) * v_vColour;
	float dentro = 0.0;
	for (int i = 0; i < 12; i++) if (distance(v_p, u_c[i].xy) < u_c[i].z) dentro = 1.0;
	c.a *= mix(1.0, 0.72, dentro);
	gl_FragColor = c;
}
