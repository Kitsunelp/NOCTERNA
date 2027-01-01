shader_type spatial;
render_mode specular_schlick_ggx;
void fragment() {
    float ripple = sin(UV.x*1.8-TIME*2.+sin(UV.y*4.)) + sin(UV.x*3.1+UV.y*6.-TIME*3.);
    float foam = smoothstep(1.56,1.97,ripple);
    ALBEDO = mix(vec3(0.035,0.21,0.23),vec3(0.21,0.53,0.46),abs(UV.y)/7.) + foam*0.28;
    ROUGHNESS = 0.32;
}
