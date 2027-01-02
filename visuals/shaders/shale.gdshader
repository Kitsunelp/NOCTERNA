shader_type spatial;
render_mode specular_disabled;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 point;
varying vec3 axis;
void vertex(){
    point = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    axis = normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
    vec2 strata = vec2(point.x*0.14+point.z*0.11,point.y*0.063);
    float bands = texture(stone,strata).g;
    float fleck = texture(stone,point.xz*0.46+point.yy*0.39).g;
    float shelf = fract(point.y*0.68+bands*0.83+point.x*0.06);
    float seam = smoothstep(0.0,0.09,shelf);
    vec3 rock = mix(vec3(0.055,0.058,0.065),vec3(0.42,0.396,0.34),clamp(bands*1.9+fleck*0.54,0.0,1.0));
    float moss = smoothstep(0.42,0.88,axis.y+bands*1.3);
    ALBEDO = mix(rock*(0.68+0.32*seam),vec3(0.095,0.14,0.049)*(0.47+fleck*3.5),moss);
}
