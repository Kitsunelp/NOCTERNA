shader_type spatial;
render_mode specular_schlick_ggx;
uniform float wet = 0.0;
uniform sampler2D blocks : source_color, repeat_enable, filter_linear_mipmap;
uniform vec4 limestone : source_color = vec4(1.0);
varying vec3 world;
varying vec3 axis;
void vertex(){
    world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
    axis = abs(normalize(MODEL_NORMAL_MATRIX * NORMAL));
}
void fragment(){
    vec3 blend = pow(axis,vec3(6.0));
    blend /= max(dot(blend,vec3(1.0)),0.0001);
    vec3 p = world * 0.36;
    vec3 rock = texture(blocks,p.zy).rgb*blend.x + texture(blocks,p.xz).rgb*blend.y + texture(blocks,p.xy).rgb*blend.z;
    float stain = texture(blocks,p.xz*0.26+p.yy*0.17).g;
    float damp = wet * (0.29+0.71*blend.y);
    float moss = smoothstep(0.15,0.28,stain)*smoothstep(0.18,0.8,blend.y);
    rock = mix(rock,rock*vec3(0.47,0.68,0.26),moss);
    ROUGHNESS = mix(0.96,0.25,damp);
    SPECULAR = mix(0.08,0.65,damp);
    ALBEDO = (1.0-0.31*damp)*rock * limestone.rgb * mix(vec3(0.58,0.65,0.49),vec3(1.16),smoothstep(0.04,0.32,stain));
}
