shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D paint : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec4 base_color : source_color = vec4(1.0);
uniform vec4 realm_tint : source_color = vec4(1.0);
uniform vec2 tile = vec2(1.0);
uniform float realm_mix : hint_range(0.0, 1.0) = 0.2;
uniform float color_steps : hint_range(0.0, 64.0, 1.0) = 0.0;
// The PS2-inspired default leaves geometry stable. Optional screen-space snapping
// is deliberately subtle and does not change the actual render resolution.
uniform float snap_amount : hint_range(0.0, 1.0) = 0.0;
uniform float snap_height : hint_range(120.0, 1080.0) = 540.0;

void vertex() {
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
    vec3 col = texture(paint, UV * tile).rgb * base_color.rgb;
    col *= mix(vec3(1.0), realm_tint.rgb, realm_mix);
    if (color_steps >= 2.0) {
        col = round(col * (color_steps - 1.0)) / (color_steps - 1.0);
    }
    ALBEDO = col;
    ROUGHNESS = 1.0;
}
