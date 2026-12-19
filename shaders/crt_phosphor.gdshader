shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float scanline_intensity : hint_range(0.0, 0.6) = 0.22;
uniform float vignette_strength : hint_range(0.0, 0.8) = 0.35;
uniform float glow_strength : hint_range(0.0, 0.6) = 0.25;

void fragment() {
    vec2 uv = SCREEN_UV;
    vec2 px = SCREEN_PIXEL_SIZE;

    vec3 base_col = texture(screen_texture, uv).rgb;
    vec3 blur_col = (
        texture(screen_texture, uv + vec2(px.x * 1.8, 0.0)).rgb +
        texture(screen_texture, uv - vec2(px.x * 1.8, 0.0)).rgb +
        texture(screen_texture, uv + vec2(0.0, px.y * 1.8)).rgb +
        texture(screen_texture, uv - vec2(0.0, px.y * 1.8)).rgb
    ) * 0.25;

    vec3 combined = base_col + blur_col * glow_strength;

    float lum = dot(combined, vec3(0.299, 0.587, 0.114));
    vec3 phosphor = vec3(0.20, 1.0, 0.40) * lum * 1.18;
    vec3 col = mix(combined, phosphor, 0.72);

    float scan = 1.0 - scanline_intensity * (0.5 + 0.5 * sin(FRAGCOORD.y * 2.1));
    col *= scan;

    vec2 centered = uv * 2.0 - 1.0;
    float vig = 1.0 - dot(centered, centered) * (vignette_strength * 0.45);
    col *= clamp(vig, 0.45, 1.0);

    COLOR = vec4(col, 1.0);
}