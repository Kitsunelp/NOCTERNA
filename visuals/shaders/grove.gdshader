shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D spray : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 tint : source_color;
uniform bool skeletal = false;
varying float shade;
void vertex(){
    vec3 center = MODEL_MATRIX[3].xyz;
    float phase = dot(center.xz,vec2(0.62,0.37));
    shade = 0.88 + 0.18*sin(phase);
    VERTEX.x += sin(TIME*1.25+phase)*(1.0-UV.y)*0.012;
}
void fragment(){
    vec4 brush = texture(spray,UV);
    ALPHA = brush.a;
    float far_mix = smoothstep(18.0,120.0,length(VERTEX));
    ALPHA_SCISSOR_THRESHOLD = mix(0.42,skeletal ? 0.035 : 0.19,far_mix);
    vec3 leaf = brush.rgb*tint.rgb*(1.85-UV.y*0.78)*shade;
    ALBEDO = skeletal ? brush.rgb : leaf;
    NORMAL = normalize((VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xyz);
}
