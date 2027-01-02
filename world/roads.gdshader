shader_type spatial;
render_mode specular_disabled;
uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 ground_tint : source_color;
uniform vec4 paving : source_color;
void fragment(){
    vec3 grain = texture(paint, UV * 30.0).rgb;
    float mottling = texture(paint,UV*4.0).g;
    float edge = UV2.x + 1.15*(grain.r-0.71) + 1.48*(mottling-0.66);
    float track = 1.0 - smoothstep(1.76, 2.48, edge);
    vec3 stone = mix(paving.rgb, vec3(0.14,0.12,0.15), 0.56);
    ALBEDO = mix(ground_tint.rgb,stone,track)*grain*(0.57+0.59*mottling);
    ROUGHNESS = 0.92;
}
