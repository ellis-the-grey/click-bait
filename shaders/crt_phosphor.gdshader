shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;

uniform vec4 primary_color : source_color = vec4(0.2, 1.0, 0.4, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.2, 1.0, 0.4, 1.0);

uniform float crt_strength : hint_range(0.0, 1.0) = 0.65;
uniform float glitch_strength : hint_range(0.0, 1.0) = 0.35;
uniform float pulse_strength : hint_range(0.0, 1.0) = 0.80;
uniform float active_impulse : hint_range(0.0, 1.5) = 0.0;

uniform bool enable_scanline = true;
uniform bool enable_radiation = true;
uniform bool enable_chromatic = true;
uniform bool enable_jitter = false;

float hash12(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
    vec2 uv = SCREEN_UV;
    float fx_gate = glitch_strength * active_impulse;

    // 4. Vector Jitter: horizontal scanline micro-tear
    if (enable_jitter && fx_gate > 0.001) {
        float band = floor(uv.y * 90.0 + TIME * 24.0);
        float noise = hash12(vec2(band, floor(TIME * 30.0))) - 0.5;
        float tear = step(0.82, abs(noise) * 2.0) * noise * 0.018 * fx_gate;
        uv.x = clamp(uv.x + tear, 0.0, 1.0);
    }

    vec4 base_col = texture(screen_tex, uv);

    // 3. Chromatic Split: offset sample tinted toward secondary_color
    if (enable_chromatic && fx_gate > 0.001) {
        float offset = 0.0035 * fx_gate;
        vec4 split_sample = texture(screen_tex, clamp(uv + vec2(offset, 0.0), 0.0, 1.0));
        float split_luma = max(split_sample.r, max(split_sample.g, split_sample.b));
        base_col.rgb = mix(base_col.rgb, secondary_color.rgb * split_luma, 0.45 * fx_gate);
    }

    // 1. Scanline Sweep: CRT raster lines + slow rolling beam
    if (enable_scanline && crt_strength > 0.001) {
        float raster = sin(uv.y * 720.0) * 0.5 + 0.5;
        float beam = smoothstep(0.92, 1.0, sin((uv.y - TIME * 0.18) * 6.28318));
        float scan_mask = mix(1.0, 0.84 + 0.16 * raster, crt_strength);
        base_col.rgb *= scan_mask;
        base_col.rgb += mix(primary_color.rgb, secondary_color.rgb, 0.5) * beam * 0.04 * crt_strength * (0.4 + 0.6 * active_impulse);
    }

    // 2. Phosphor Radiation: low-cost radial background glow
    if (enable_radiation && crt_strength > 0.001) {
        vec2 centered = uv - vec2(0.5);
        float radial = max(0.0, 1.0 - dot(centered, centered) * 2.2);
        vec3 rad_tint = mix(primary_color.rgb, secondary_color.rgb, 0.35 + 0.35 * active_impulse);
        base_col.rgb += rad_tint * radial * (0.025 * crt_strength + 0.035 * fx_gate * pulse_strength);
    }

    COLOR = base_col;
}
