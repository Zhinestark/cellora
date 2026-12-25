// Piezas del escenario en una sola malla; el vaivén se calcula por fila de píxeles en el fragmento.
attribute vec3 in_Position;      // posición en el mundo; z = índice de la pieza
attribute vec2 in_TextureCoord0; // píxel local (x desde el borde izquierdo, y desde arriba)
attribute vec4 in_TextureCoord1; // origen en el atlas (px), ancho, alto
attribute vec4 in_TextureCoord2; // fase, x del mundo, tipo, volteada
uniform vec4 u_push[8];          // índice, empuje
varying vec2 v_loc;
varying vec4 v_src;
varying vec4 v_inf;
varying float v_push;
void main() {
	gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * vec4(in_Position.xy, 0.0, 1.0);
	v_loc = in_TextureCoord0; v_src = in_TextureCoord1; v_inf = in_TextureCoord2;
	v_push = 0.0;
	for (int i = 0; i < 8; i++) if (abs(u_push[i].x - in_Position.z) < 0.5) v_push = u_push[i].y;
}
