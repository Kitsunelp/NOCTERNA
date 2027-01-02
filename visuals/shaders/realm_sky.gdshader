shader_type sky;
uniform float storm = 0.0;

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

float wash(vec2 p) {
    vec2 a = floor(p);
    vec2 f = smoothstep(vec2(0.0),vec2(1.0),fract(p));
    return mix(mix(hash(a), hash(a+vec2(1.,0.)), f.x),
               mix(hash(a+vec2(0.,1.)),hash(a+vec2(1.)),f.x),f.y);
}

vec3 satellite(vec3 sky_col, vec3 ray, vec3 axis, float radius, vec3 tint) {
    vec3 delta = (ray-normalize(axis))/radius;
    float r = length(delta);
    vec3 halo = sky_col + tint*0.16*exp(-2.8*abs(r-1.0));
    if (r>1.01) { return halo; }
    float light = clamp(0.53 - delta.x*0.56 + delta.y*0.4,0.,1.);
    float pigment = floor(5.*wash(delta.xy*3.6))/5.;
    vec3 disc = mix(sky_col*0.62, tint, light*(0.68+pigment*0.29));
    disc += tint*0.25*smoothstep(0.92,1.,r);
    return mix(disc,halo,smoothstep(0.986,1.01,r));
}

uniform float night_fall = 0.0;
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
    color = satellite(color,dir,vec3(0.37,0.32,-1.),0.153,vec3(1.,0.80,0.60));
    color = satellite(color,dir,vec3(0.12,0.42,-1.),0.044,vec3(0.67,0.9,1.));
    if (h > 0.015) {
        vec2 wind = dir.xz/(h+0.16)*1.8 + vec2(TIME*0.012,0.);
        float dye = wash(wind)*0.68 + wash(wind*2.9)*0.32;
        float cloud = smoothstep(0.54,0.71,dye)*smoothstep(0.02,0.18,h);
        color = mix(color,mix(horizon.rgb,sun_tint.rgb,0.35),cloud*(0.52-0.30*aurora_strength));
    }
    vec2 sparks = uv*vec2(208.,104.);
    vec2 offset = abs(fract(sparks)-0.5);
    float glimmer = exp(-length(offset)*23.) + 0.32*exp(-min(offset.x,offset.y)*90.-max(offset.x,offset.y)*9.);
    color += vec3(1.,0.86,0.76)*glimmer*step(0.966,hash(floor(sparks)))*mask*star_strength;
    float bearing = uv.x*6.2831853;
    float peak = 0.065+0.033*sin(9.*bearing)+0.021*sin(21.*bearing)+0.013*sin(53.*bearing);
    peak += 0.075*wash(vec2(uv.x*39.,0.7))+0.018*wash(vec2(uv.x*170.,0.5));
    float snow = smoothstep(0.092,0.137,h+0.04*wash(vec2(uv.x*155.,h*14.)));
    float ridge = (1.-smoothstep(peak,peak+0.003,h))*smoothstep(-0.04,0.03,h);
    vec3 distant = mix(zenith.rgb,horizon.rgb,0.52)+vec3(0.22)*snow*(1.-night_fall);
    color = mix(color,distant,ridge*0.76);
    float crags = 0.022+0.018*sin(13.*bearing)+0.01*sin(39.*bearing)+0.004*sin(91.*bearing);
    float foothills = (1.-smoothstep(crags,crags+0.002,h))*smoothstep(-0.07,0.01,h);
    color = mix(color,mix(nadir.rgb,zenith.rgb,0.68)*mix(0.58,0.09,night_fall),foothills*0.72);
    COLOR = mix(color,horizon.rgb*0.72,storm*0.72);
}
