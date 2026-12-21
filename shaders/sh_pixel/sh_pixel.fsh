// Post-proceso pixel art del original (stampPixel): alfa > 100 es sólido, color cuantizado a pasos de 24,
// borde superior iluminado (x1.22), inferior sombreado (x0.68) y contorno negro #080c10 alrededor.
varying vec2 v_vTexcoord;
varying vec4 v_vColour;
uniform vec2 u_texel;
float solidAt(vec2 uv) {
    if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) return 0.0;
    return texture2D(gm_BaseTexture, uv).a * 255.0 > 100.0 ? 1.0 : 0.0;
}
void main() {
    vec4 c = texture2D(gm_BaseTexture, v_vTexcoord);
    if (c.a * 255.0 > 100.0) {
        float up = solidAt(v_vTexcoord - vec2(0.0, u_texel.y));
        float dn = solidAt(v_vTexcoord + vec2(0.0, u_texel.y));
        float lit = up < 0.5 ? 1.22 : (dn < 0.5 ? 0.68 : 1.0);
        vec3 rgb = floor(c.rgb / max(c.a, 0.001) * 255.0 + 0.5);
        rgb = min(vec3(255.0), floor(rgb * lit / 24.0 + 0.5) * 24.0) / 255.0;
        gl_FragColor = vec4(rgb, 1.0);
    } else {
        float n = solidAt(v_vTexcoord - vec2(u_texel.x, 0.0)) + solidAt(v_vTexcoord + vec2(u_texel.x, 0.0))
                + solidAt(v_vTexcoord - vec2(0.0, u_texel.y)) + solidAt(v_vTexcoord + vec2(0.0, u_texel.y));
        if (n > 0.5) gl_FragColor = vec4(8.0 / 255.0, 12.0 / 255.0, 16.0 / 255.0, 1.0);
        else gl_FragColor = vec4(0.0);
    }
}
