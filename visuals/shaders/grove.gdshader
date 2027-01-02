shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap;
uniform vec4 tint : source_color;
varying float height;
void vertex(){
    height = VERTEX.y+0.5;
    VERTEX.x += sin(TIME*1.2+MODEL_MATRIX[3].x)*height*0.027;
}
void fragment(){
    float clump = texture(grain,UV*vec2(3.,1.5)).g;
    float leaf = texture(grain,UV*vec2(8.,4.)).g;
    float cut = mix(clump,leaf,0.45);
    ALPHA = cut;
    ALPHA_SCISSOR_THRESHOLD = mix(0.131,0.06,smoothstep(22.,70.,length(VERTEX)));
    ALBEDO = tint.rgb*(0.25+height*0.47+cut*1.8);
}
