attribute vec3 in_Position;
varying vec2 v_p;
uniform vec3 u_o;      // origen y escala de las coordenadas del degradado
void main() { v_p = (in_Position.xy - u_o.xy) * u_o.z; gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * vec4(in_Position, 1.0); }
