shader_type spatial;
render_mode specular_schlick_ggx;
uniform float night = 0.0;
void fragment() {
    float ripple = sin(UV.x*1.8-TIME*2.+sin(UV.y*4.)) + sin(UV.x*3.1+UV.y*6.-TIME*3.);
    float foam = smoothstep(1.56,1.97,ripple);
    ALBEDO = mix(vec3(0.035,0.21,0.23),vec3(0.21,0.53,0.46),abs(UV.y)/7.) + foam*0.28;
    float wave = sin(UV.y*15.+sin(UV.x*2.8+TIME)+ripple*2.+TIME*1.4);
    float glint = smoothstep(0.75,1.,wave)*smoothstep(0.2,1.6,ripple);
    float deep = 1.0-smoothstep(2.0,6.8,abs(UV.y));
    ALBEDO = mix(ALBEDO,vec3(0.045,0.06,0.49),night);
    EMISSION = night*(vec3(0.014,0.028,0.34)*(0.34+deep*0.68)+vec3(0.47,0.24,0.76)*(glint+foam*0.38));
    ROUGHNESS = 0.32;
}
