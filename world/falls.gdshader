shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D noise_map : source_color, repeat_enable, filter_linear_mipmap;
uniform bool pool = false;
varying vec3 point;
varying vec3 local;
void vertex(){
    point = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
    local = VERTEX;
}
void fragment(){
    if (pool) {
        vec2 p = point.xz;
        float ripples = texture(noise_map,p*vec2(0.064,0.36)+vec2(TIME*0.009,TIME*0.053)).g;
        float edge = smoothstep(0.28,0.51,length(local.xz)+ripples*0.14);
        float impact = length(local.xz-vec2(0.,-0.25));
        float rings = sin(140.*impact-TIME*4.0+ripples*7.);
        float foam = (1.-smoothstep(0.05,0.26,impact))*(0.5+0.45*rings);
        vec3 pool_color = mix(vec3(0.018,0.14,0.17),vec3(0.068,0.29,0.24),edge);
        ALBEDO = pool_color*(0.74+ripples*1.54)+vec3(0.52,0.75,0.72)*(foam+smoothstep(0.24,0.38,ripples));
        ALPHA = 1.0;
    } else {
        float t = UV.y-TIME*0.46;
        float a = texture(noise_map,vec2(point.x*0.33,t*0.83)).g;
        float b = texture(noise_map,vec2(point.x*0.105,t*0.34)).g;
        float white = smoothstep(0.105,0.39,a+b*0.65);
        float edge = smoothstep(0.0,0.20,min(UV.x,1.0-UV.x)+0.16*(a-0.14));
        ALBEDO = mix(vec3(0.20,0.39,0.41),vec3(0.83,0.92,0.89),white);
        ALPHA = edge*(0.36+0.6*white);
    }
    EMISSION = vec3(0.012,0.032,0.044);
}
