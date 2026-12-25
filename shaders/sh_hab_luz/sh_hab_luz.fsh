// Penumbra del hábitat: luz alrededor de tu célula (u_l = centro x, centro y, radio claro, radio lejano)
varying vec2 v_vTexcoord;
varying vec4 v_vColour;
varying vec2 v_p;
uniform vec4 u_l;
void main() {
	float k = clamp((distance(v_p, u_l.xy) - u_l.z) / (u_l.w - u_l.z), 0.0, 1.0);
	float a = k < 0.55 ? k / 0.55 * 0.45 : 0.45 + (k - 0.55) / 0.45 * 0.41;
	gl_FragColor = vec4(4.0 / 255.0, 7.0 / 255.0, 16.0 / 255.0, a);
}
