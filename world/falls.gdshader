shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D noise_map : source_color, repeat_enable, filter_linear_mipmap;
uniform bool pool = false;
varying vec3 point;
void vertex(){
    point = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment(){
    vec2 coords = pool ? point.xz*0.18 : point.xy*vec2(0.42,0.042);
    float t = TIME*(pool ? 0.06 : 0.46);
    float streak = texture(noise_map,coords+vec2(0.,t)).g;
    float mist = texture(noise_map,coords*0.37+vec2(0.0,t*0.6)).g;
    float crest = smoothstep(0.17,0.38,streak+mist*0.45);
    vec3 deep = pool ? vec3(0.018,0.18,0.19) : vec3(0.18,0.39,0.41);
    ALBEDO = mix(deep,vec3(0.8,0.92,0.94),crest*(pool ? 0.38 : 1.0));
    EMISSION = vec3(0.02,0.06,0.085)*(0.38+crest);
}
