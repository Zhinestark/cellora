// Suelo de la colonia ampliada: losa repetible de piedras recortada, piedra a piedra, por la elipse de la base.
varying vec2 v_p;
uniform vec4 u_org;      // esquina del lienzo en píxeles de arte (1 = 2 unidades), arriba, abajo (unidades)
uniform vec3 u_area;     // centro y radio horizontal (unidades)
uniform vec4 u_uv;       // losa de color en su página: u0, v0, ancho, alto
uniform vec4 u_uvd;      // losa de datos: distancia al centro de cada piedra y su azar
uniform sampler2D u_dato;
float borde(vec2 w) { vec2 d = w - u_area.xy; return length(vec2(d.x / u_area.z, d.y / (d.y < 0.0 ? u_org.z : u_org.w))); }
float azar(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void main() {
	vec2 p = floor(v_p) + u_org.xy, w = p * 2.0;
	vec2 t = (mod(p, vec2(320.0, 256.0)) + 0.5) / vec2(320.0, 256.0);
	vec3 d = floor(texture2D(u_dato, u_uvd.xy + t * u_uvd.zw).rgb * 255.0 + 0.5);
	if (d.z > 0.5) {
		float e = borde(w + (d.xy - 128.0) * 2.0);
		if (e < 1.0 || (e < 1.09 && d.z < 77.0)) { gl_FragColor = vec4(texture2D(gm_BaseTexture, u_uv.xy + t * u_uv.zw).rgb, 1.0); return; }
	}
	if (borde(w) + (azar(floor(mod(p, 1024.0) / 8.0)) - 0.5) * 0.2 >= 0.98) discard;
	gl_FragColor = d.z > 0.5 ? vec4(0.137, 0.071, 0.114, 1.0) : vec4(texture2D(gm_BaseTexture, u_uv.xy + t * u_uv.zw).rgb, 1.0);
}
