// Tierra arada y líquidos del hábitat: hornea un bloque de 96 x 96 píxeles de arte a partir del plano de casillas.
// Mismo píxel que el suelo, borde irregular y tramado. Se pinta una vez por bloque, no en cada fotograma.
varying vec2 v_p;
uniform vec2 u_org;       // esquina del bloque en píxeles de arte
uniform vec3 u_pal[36];   // por tipo: orilla, línea, espuma y tres tonos
uniform sampler2D u_plano;
const float T = 13.3333333;   // casilla de 40 unidades
float azar(vec2 p) { return fract(sin(p.x * 127.1 + p.y * 311.7) * 43758.5453); }
void main() {
	vec2 p = floor(v_p), g = p + u_org, c = floor(g / T + 0.5);
	float ti[9]; float ds[9]; int n = 0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 k = c + vec2(float(i), float(j)), a = abs(g + 0.5 - k * T) - T * 0.5;
		float w = length(max(a, 0.0)), t = floor(texture2D(u_plano, (k + 64.5) / 128.0).r * 255.0 / 20.0 + 0.5);
		if (n == 0) { ti[0] = t; ds[0] = w; } else if (n == 1) { ti[1] = t; ds[1] = w; } else if (n == 2) { ti[2] = t; ds[2] = w; }
		else if (n == 3) { ti[3] = t; ds[3] = w; } else if (n == 4) { ti[4] = t; ds[4] = w; } else if (n == 5) { ti[5] = t; ds[5] = w; }
		else if (n == 6) { ti[6] = t; ds[6] = w; } else if (n == 7) { ti[7] = t; ds[7] = w; } else { ti[8] = t; ds[8] = w; }
		n++;
	}
	float ola = sin(g.x * 0.45 + sin(g.y * 0.31) * 2.0) * 1.1 + sin(g.y * 0.52 + g.x * 0.17) * 0.8;
	float dit = mod(p.x + p.y, 2.0) * 0.9, r = azar(mod(g, 512.0));
	vec4 sale = vec4(0.0);
	for (int q = 1; q <= 6; q++) {
		float t = float(q), din = 99.0, dout = 99.0, d;
		for (int k = 0; k < 9; k++) { if (abs(ti[k] - t) < 0.5) dout = min(dout, ds[k]); else din = min(din, ds[k]); }
		if (dout > 90.0) continue;
		d = (abs(ti[4] - t) < 0.5 ? din + 0.5 : -dout - 0.5) + ola;
		if (d < -4.0) continue;
		if (d < 0.0) { if (r < (d + 4.5) / 5.0) sale = vec4(u_pal[(q - 1) * 6], 1.0); continue; }
		if (d < 1.4) { sale = vec4(u_pal[(q - 1) * 6 + 1], 1.0); continue; }
		if (d < 2.6) { sale = vec4(u_pal[(q - 1) * 6 + 2], 1.0); continue; }
		if (q > 1) sale = vec4(d + dit < 5.5 ? u_pal[(q - 1) * 6 + 3] : (d + dit < 10.0 ? u_pal[(q - 1) * 6 + 4] : u_pal[(q - 1) * 6 + 5]), 1.0);
		else {
			float f = mod(floor(g.y + sin(g.x * 0.25)), 6.0);
			sale = vec4(f < 0.5 ? u_pal[5] : (f < 1.5 ? (mod(p.x, 2.0) > 0.5 ? u_pal[3] : u_pal[2]) : (r > 0.9 ? u_pal[4] : u_pal[3])), 1.0);
		}
	}
	gl_FragColor = sale;
}
