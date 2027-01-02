shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform sampler2D pavers : source_color, repeat_enable, filter_linear_mipmap;
uniform float wet = 0.0;

uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 base_color : source_color = vec4(1.0);
uniform vec4 realm_tint : source_color = vec4(1.0);
uniform bool meadow = false;
uniform vec2 tile = vec2(1.0);
uniform float realm_mix : hint_range(0.0, 1.0) = 0.2;
uniform float color_steps : hint_range(0.0, 64.0, 1.0) = 0.0;
// The PS2-inspired default leaves geometry stable. Optional screen-space snapping
// is deliberately subtle and does not change the actual render resolution.
uniform float snap_amount : hint_range(0.0, 1.0) = 0.0;
uniform float snap_height : hint_range(120.0, 1080.0) = 540.0;

varying float slope;
void vertex() {
    slope = 1.0 - clamp(NORMAL.y,0.0,1.0);
    vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
    if (snap_amount > 0.001 && clip.w > 0.01) {
        vec2 grid = vec2(snap_height * VIEWPORT_SIZE.x / max(VIEWPORT_SIZE.y, 1.0), snap_height);
        vec2 ndc = clip.xy / clip.w;
        vec2 snapped = round(ndc * grid * 0.5) / (grid * 0.5);
        clip.xy = mix(ndc, snapped, snap_amount) * clip.w;
    }
    POSITION = clip;
}

void fragment() {
    float sheen = 0.0;
    vec3 col = texture(paint, UV * tile).rgb * base_color.rgb;
    if (meadow) {
        float grain = texture(paint, UV * 54.0).g;
        float mottling = texture(paint, UV * 4.0).g;
        float patches = texture(paint,UV*1.8+vec2(0.18,0.4)).r;
        float edge = abs(UV2.x) + (grain-0.35)*0.78 + 0.22*sin(UV.y*114.) + (mottling-0.35)*1.4;
        float track = 1.0 - smoothstep(0.94, 1.96, edge);
        float rut = 1.0-smoothstep(0.06,0.31,abs(abs(UV2.x)-0.83));
        col *= 0.72 + 1.23*mottling;
        float exposed = smoothstep(0.055,0.19,slope+0.09*(grain-0.15));
        vec3 scree = mix(vec3(0.085,0.073,0.061),vec3(0.38,0.37,0.34),clamp(1.8*grain+mottling,0.0,1.0));
        col = mix(col,scree,exposed);
        col = mix(col,vec3(0.21,0.15,0.078)*(0.68+grain),smoothstep(0.12,0.26,patches)*0.56);
        col = mix(col, vec3(0.29,0.24,0.19)*(0.65+grain), smoothstep(35.,68.,UV2.y));
        col = mix(col, vec3(0.31,0.226,0.14)*(0.52+1.56*grain+0.46*mottling-0.18*rut), track*0.86);
        vec3 worn = texture(pavers,UV*39.0+vec2(grain,mottling)*0.045).rgb;
        float cobbles = smoothstep(0.08,0.21,mottling+0.23*grain)*track;
        col = mix(col,worn*vec3(1.0,0.91,0.78),cobbles*0.79);
        sheen = wet*track*smoothstep(0.06,0.19,grain);
        col *= 1.0 - 0.28*wet;
        float verge = smoothstep(1.2,1.8,edge)*(1.0-smoothstep(1.8,2.54,edge));
        col *= 1.0 - 0.25*verge;
        col += vec3(0.12,0.108,0.083)*smoothstep(0.235,0.34,grain)*track;
    }
    col *= mix(vec3(1.0), realm_tint.rgb, realm_mix);
    if (color_steps >= 2.0) {
        col = round(col * (color_steps - 1.0)) / (color_steps - 1.0);
    }
    ALBEDO = col;
    ROUGHNESS = 1.0-0.74*sheen;
    SPECULAR = 0.56*sheen;
}
