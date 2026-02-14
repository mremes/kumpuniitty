shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform vec3 grass_color_base : source_color = vec3(0.15, 0.35, 0.1);
uniform vec3 grass_color_tip : source_color = vec3(0.4, 0.6, 0.2);
uniform float wind_strength : hint_range(0.0, 2.0) = 0.5;
uniform float wind_speed : hint_range(0.0, 10.0) = 3.0;
uniform float wind_scale : hint_range(0.01, 1.0) = 0.08;

// Wind gust parameters
uniform float gust_strength : hint_range(0.0, 2.0) = 1.2;
uniform float gust_speed : hint_range(0.0, 20.0) = 8.0;
uniform float gust_frequency : hint_range(0.01, 0.5) = 0.15;

varying float height_factor;
varying vec3 world_pos;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);

    float a = hash(i);
    float b = hash(i + vec2(1.0, 0.0));
    float c = hash(i + vec2(0.0, 1.0));
    float d = hash(i + vec2(1.0, 1.0));

    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// Fractal brownian motion for more natural wind
float fbm(vec2 p) {
    float value = 0.0;
    float amplitude = 0.5;
    for (int i = 0; i < 3; i++) {
        value += amplitude * noise(p);
        p *= 2.0;
        amplitude *= 0.5;
    }
    return value;
}

void vertex() {
    world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    height_factor = UV.y;

    // Base wind movement
    float wind_time = TIME * wind_speed;
    vec2 wind_uv = world_pos.xz * wind_scale + vec2(wind_time * 0.5, wind_time * 0.3);
    float base_wind = fbm(wind_uv) * 2.0 - 1.0;

    // Wind gusts - waves that sweep across the field
    float gust_time = TIME * gust_speed;

    // Multiple gust waves at different angles
    float gust1 = sin((world_pos.x + world_pos.z * 0.5) * gust_frequency + gust_time);
    float gust2 = sin((world_pos.x * 0.7 - world_pos.z * 0.3) * gust_frequency * 1.3 + gust_time * 0.8 + 2.0);
    float gust3 = sin((world_pos.z + world_pos.x * 0.2) * gust_frequency * 0.7 + gust_time * 1.2 + 4.0);

    // Combine gusts with smooth peaks
    float combined_gust = max(0.0, gust1) * 0.5 + max(0.0, gust2) * 0.3 + max(0.0, gust3) * 0.2;
    combined_gust = pow(combined_gust, 1.5); // Sharpen the peaks

    // Total wind effect
    float wind_factor = height_factor * height_factor;
    float total_wind = (base_wind * wind_strength + combined_gust * gust_strength) * wind_factor;

    // Apply displacement - gusts push grass in a consistent direction
    vec2 gust_dir = normalize(vec2(1.0, 0.6));
    VERTEX.x += total_wind * gust_dir.x;
    VERTEX.z += total_wind * gust_dir.y * 0.7;

    // Add some vertical compression when bent
    VERTEX.y -= abs(total_wind) * 0.1 * height_factor;
}

void fragment() {
    vec3 color = mix(grass_color_base, grass_color_tip, height_factor);

    // Variation based on position
    float variation = noise(world_pos.xz * 0.5) * 0.15;
    color = mix(color, color * 1.2, variation);

    // Subsurface scattering
    float backlight = max(0.0, dot(NORMAL, VIEW));
    color += vec3(0.1, 0.15, 0.05) * backlight * height_factor;

    ALBEDO = color;
    ROUGHNESS = 0.8;

    float alpha = smoothstep(0.0, 0.1, abs(UV.x - 0.5) * 2.0);
    alpha = 1.0 - alpha * 0.3;
    alpha *= smoothstep(1.0, 0.9, height_factor);

    ALPHA = alpha;
    ALPHA_SCISSOR_THRESHOLD = 0.1;
}
