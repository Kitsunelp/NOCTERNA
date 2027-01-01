shader_type sky;

uniform vec4 zenith : source_color = vec4(0.18, 0.30, 0.55, 1.0);
uniform vec4 horizon : source_color = vec4(0.93, 0.64, 0.44, 1.0);
uniform vec4 nadir : source_color = vec4(0.34, 0.37, 0.39, 1.0);
uniform vec4 sun_tint : source_color = vec4(1.0, 0.83, 0.54, 1.0);
uniform vec3 sun_direction = vec3(-0.6, 0.28, -0.7);
uniform float star_strength : hint_range(0.0, 1.0) = 0.0;
uniform float aurora_strength : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void sky() {
    vec3 dir = normalize(EYEDIR);
    float h = dir.y;
    vec3 color = mix(horizon.rgb, zenith.rgb, pow(max(h, 0.0), 0.58));
    color = mix(color, nadir.rgb, smoothstep(0.0, 0.65, -h));
    float solar = dot(dir, normalize(sun_direction));
    color += sun_tint.rgb * pow(max(solar, 0.0), 16.0) * 0.18;
    color = mix(color, sun_tint.rgb, smoothstep(0.9982, 0.9991, solar));
    float mask = smoothstep(0.03, 0.55, h);
    vec2 uv = vec2(atan(dir.z, dir.x) / 6.2831853 + 0.5, asin(clamp(h, -1.0, 1.0)) / 3.1415926 + 0.5);
    vec2 star_grid = uv * vec2(720.0, 360.0);
    float seed = hash(floor(star_grid));
    float speck = 1.0 - smoothstep(0.06, 0.25, length(fract(star_grid) - 0.5));
    color += vec3(0.85, 0.9, 1.0) * step(0.996, seed) * speck * mask * star_strength;
    float ribbon = sin(uv.x * 30.0 + sin(uv.x * 12.0) * 2.2 + TIME * 0.025) * 0.055 + 0.67;
    float band = exp(-abs(uv.y - ribbon) * 34.0);
    float fold = 0.45 + 0.55 * sin(uv.x * 65.0 + uv.y * 10.0);
    color += mix(vec3(0.32, 0.12, 0.8), vec3(0.10, 0.74, 0.55), fold) * band * aurora_strength * mask;
    COLOR = color;
}
