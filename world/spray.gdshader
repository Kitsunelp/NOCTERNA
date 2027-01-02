shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D noise_map : source_color, repeat_enable, filter_linear_mipmap;
uniform float daylight = 1.0;
void fragment(){
    vec2 p = (UV-vec2(0.49,0.97))*vec2(1.75,1.0);
    float mist = texture(noise_map,UV*vec2(2.,1.)+vec2(TIME*0.027,TIME*0.06)).g;
    float fade = smoothstep(0.,0.14,UV.y)*(1.-smoothstep(0.82,1.,UV.y));
    float arc = clamp((length(p)-0.74)*14.,-1.,1.);
    vec3 tint = mix(vec3(0.42,0.55,1.),vec3(0.42,1.,0.74),smoothstep(-1.,0.,arc));
    tint = mix(tint,vec3(1.,0.52,0.30),smoothstep(0.,1.,arc));
    float veil = (1.-arc*arc)*daylight;
    float spray = smoothstep(0.43,0.94,UV.y)*mist*1.6;
    ALBEDO = mix(vec3(0.68,0.88,0.98),tint,veil)*mix(0.12,1.,daylight);
    ALPHA = (veil*0.21+spray)*fade*(1.-smoothstep(0.63,0.86,abs(p.x)));
}
