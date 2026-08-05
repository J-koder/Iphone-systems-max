#include <metal_stdlib>
using namespace metal;

struct VertexOut {
    float4 position [[position]];
    float2 uv;
};

vertex VertexOut stress_vertex(uint vertexID [[vertex_id]]) {
    float2 positions[4] = {
        float2(-1.0, -1.0),
        float2( 1.0, -1.0),
        float2(-1.0,  1.0),
        float2( 1.0,  1.0)
    };
    float2 p = positions[vertexID];
    VertexOut out;
    out.position = float4(p, 0.0, 1.0);
    out.uv = p * 0.5 + 0.5;
    return out;
}

// Deliberately expensive per-pixel loop to keep the GPU fully occupied.
fragment float4 stress_fragment(VertexOut in [[stage_in]],
                                 constant float &time [[buffer(0)]]) {
    float2 uv = in.uv * 2.0 - 1.0;
    float3 color = float3(0.0);

    for (int i = 0; i < 300; i++) {
        float fi = float(i);
        uv = fabs(uv) / max(dot(uv, uv), 0.0001) - (0.9 + 0.1 * sin(time + fi * 0.01));
        color += 0.003 * float3(
            0.5 + 0.5 * sin(uv.x * 6.0 + time),
            0.5 + 0.5 * sin(uv.y * 6.0 + time + 2.0),
            0.5 + 0.5 * sin((uv.x + uv.y) * 6.0 + time + 4.0)
        );
    }

    return float4(saturate(color), 1.0);
}
