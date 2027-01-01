shader_type spatial;
render_mode cull_disabled, specular_disabled;
void vertex() {
    vec3 pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
    VERTEX.x += VERTEX.y * 0.24 * sin(TIME*1.9 + pos.x*0.51 + pos.z*0.39);
}
void fragment() {
    ALBEDO = vec3(0.18,0.30,0.055);
    NORMAL = normalize((VIEW_MATRIX * vec4(0.,1.,0.,0.)).xyz);
}
