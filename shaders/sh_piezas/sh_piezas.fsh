// Tipos: 0 mineral, 1 planta, 2 árbol, 3 seta, 4 tubo, 5 bolsa que respira, 6 pólipo (base fija, tallos que se encogen)
varying vec2 v_loc;
varying vec4 v_src;
varying vec4 v_inf;
varying float v_push;
uniform vec4 u_uv;     // u0, v0 y tamaño de un píxel del atlas
uniform float u_t;
void main() {
	float w = v_src.z, h = v_src.w, k = v_inf.z, sd = v_inf.w;
	vec2 p = v_loc;
	if (k > 5.5) {
		float bh = floor(h * 0.22 + 0.5), top = h - bh;
		if (p.y < top) {
			float kk = 1.0 - 0.42 * v_push + sin(u_t * 2.3 + v_inf.x) * 0.025 * (1.0 - v_push);
			p.y = top - (top - p.y) / kk;
			if (p.y < 0.0) discard;
			float y0 = floor(p.y / 3.0) * 3.0, n = min(3.0, top - y0), f = 1.0 - (y0 + n * 0.5) / top;
			p.x -= floor(pow(f, 1.4) * 5.0 * sin(u_t * 1.9 + v_inf.x - f * 2.4) * (1.0 - 0.7 * v_push) + 0.5) * sd;
		}
	} else if (k > 4.5) {
		float q = sin(u_t * 2.1 + v_inf.x) * 0.045;
		p = vec2(w * 0.5 + (p.x - w * 0.5) / (1.0 - q), h + (p.y - h) / (1.0 + q));
	} else if (k > 0.5) {
		float amp = 5.0, spd = 1.9, pw = 1.6;
		if (k > 3.5) { amp = 1.6; spd = 1.6; } else if (k > 2.5) { amp = 2.2; spd = 1.4; } else if (k > 1.5) { amp = 4.0; spd = 1.05; pw = 2.2; }
		amp = min(amp, h * 0.09);
		float band = h > 90.0 ? 3.0 : 2.0;
		float yb = floor(max(p.y, 0.0) / band) * band;
		float f = 1.0 - min(h, yb + band * 0.5) / h;
		p.x -= floor(pow(max(f, 0.0), pw) * (amp * sin(u_t * spd + v_inf.x - f * 2.4 - v_inf.y * 0.004) + sin(u_t * 11.0 + v_inf.x) * v_push * 3.0) + 0.5) * sd;
	}
	if (p.x < 0.0 || p.y < 0.0 || p.x >= w || p.y >= h) discard;
	gl_FragColor = texture2D(gm_BaseTexture, u_uv.xy + (v_src.xy + floor(p) + 0.5) * u_uv.zw);
}
