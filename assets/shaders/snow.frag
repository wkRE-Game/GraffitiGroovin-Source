// SnowScreen (superposition of blobs in displaced-grid voronoi-cells) by Jakob Thomsen
// License Creative Commons Attribution-NonCommercial-ShareAlike 3.0 Unported License.

#define pi 3.1415926

// iq's hash function from https://www.shadertoy.com/view/MslGD8
vec2 hash( vec2 p ) { p=vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3))); return fract(sin(p)*18.5453); }

float simplegridnoise(vec2 v, float T)
{
    vec2 fl = floor(v), fr = fract(v);
    float mindist = 1000.0;
    for(int y = -1; y <= 1; y++)
        for(int x = -1; x <= 1; x++)
        {
            vec2 offset = vec2(float(x), float(y));
            vec2 pos = 0.5 + 0.5 * cos(2.0 * pi * (T * 0.1 + hash(fl + offset)) + vec2(0.0, 1.6));
            mindist = min(mindist, length(pos + offset - fr));
        }
    
    return mindist;
}

float blobnoise(vec2 v, float s, float T)
{
    return pow(0.5 + 0.5 * cos(pi * clamp(simplegridnoise(v, T) * 2.0, 0.0, 1.0)), s);
}

float fractalblobnoise(vec2 v, float s, float T)
{
    float val = 0.0;
    for(int ii = 0; ii < 1; ii++)
    {
        float i = float(ii);
        val += pow(0.2, i + 1.0) * blobnoise(exp2(i) * v + vec2(0.0, T), s, T);
    }

    return val;
}

void mainImage( out vec4 fragColor, in vec2 fragCoord )
{
    float T = iTime;

    vec2 r = vec2(1.0, (1.0 - iResolution.y) / iResolution.x);
    vec2 uv = fragCoord.xy / iResolution.xy;
    float val = fractalblobnoise(r * uv * 30.0, 8.0, T);
    fragColor = mix(texture2D(iChannel0, uv), vec4(1.0), vec4(val));
}
