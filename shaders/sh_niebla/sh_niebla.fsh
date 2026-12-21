// Niebla de guerra: explorado (textura base) + visible (u_vis) -> color de la capa de niebla del original
varying vec2 v_vTexcoord;
uniform sampler2D u_vis;
void main() {
	float e = texture2D(gm_BaseTexture, v_vTexcoord).r;
	float v = texture2D(u_vis, v_vTexcoord).r;
	if (v > 0.5) gl_FragColor = vec4(0.0);
	else if (e > 0.5) gl_FragColor = vec4(6.0 / 255.0, 15.0 / 255.0, 17.0 / 255.0, 143.0 / 255.0);
	else gl_FragColor = vec4(5.0 / 255.0, 12.0 / 255.0, 14.0 / 255.0, 245.0 / 255.0);
}
