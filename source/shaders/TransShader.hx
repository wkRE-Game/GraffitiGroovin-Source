package shaders;

import flixel.FlxG;
import flixel.graphics.tile.FlxGraphicsShader;

/**
 * Animated halftone polka-dot wipe transition shader used by CustomFadeTransition.
 */
class TransShader extends FlxGraphicsShader
{
	public var curr(get, set):Float;

	@:glFragmentHeader('
uniform vec4 _camSize;

float map(float value, float min1, float max1, float min2, float max2) {
	return min2 + (value - min1) * (max2 - min2) / (max1 - min1);
}

vec2 getCamPos(vec2 pos) {
	vec4 size = _camSize / vec4(openfl_TextureSize, openfl_TextureSize);
	return vec2(map(pos.x, size.x, size.x + size.z, 0.0, 1.0), map(pos.y, size.y, size.y + size.w, 0.0, 1.0));
}
vec2 camToOg(vec2 pos) {
	vec4 size = _camSize / vec4(openfl_TextureSize, openfl_TextureSize);
	return vec2(map(pos.x, 0.0, 1.0, size.x, size.x + size.z), map(pos.y, 0.0, 1.0, size.y, size.y + size.w));
}
vec4 textureCam(sampler2D bitmap, vec2 pos) {
	return flixel_texture2D(bitmap, camToOg(pos));
}


uniform float ucurr;
uniform bool visible;

#define iResolution openfl_TextureSize
#define iChannel0 bitmap
#define iChannel1 bitmap
	')
	@:glFragmentSource('
		#pragma header

#define PI 3.141592
#define STROKE 0.1

void mainImage( out vec4 fragColor, in vec2 fragCoord )
{
	vec2 resolution = vec2(1280.0, 720.0);
	vec2 uv = 27.0* ((fragCoord.xy / resolution.xy)-0.5);
	uv.x *= resolution.x / resolution.y;
	float freq1 =  2.6 * sin(.5 * ucurr + uv.x*.02) + 0.5;
	float circle = smoothstep(freq1-STROKE, freq1, cos(uv.x * 2.0 *PI) * cos(uv.y * 2.0 *PI)); 

	vec2 ogRes = fragCoord / iResolution.xy;
	vec4 Color1 = texture2D(iChannel0, ogRes);

	if(!visible) circle = 1.0;

	fragColor = mix(vec4(0.0,0.0,0.0,1.0), Color1, circle);
}

void main(){
	gl_FragColor = flixel_texture2D(bitmap, openfl_TextureCoordv);
	vec2 coord = openfl_TextureCoordv;
	vec2 fragCoord = (coord * openfl_TextureSize);
	mainImage(gl_FragColor, fragCoord);
}
	')
	public function new()
	{
		super();
		ucurr.value = [0.0];
		visible.value = [false];
		_camSize.value = [0.0, 0.0, FlxG.width, FlxG.height];
	}

	private function get_curr():Float
	{
		return ucurr.value[0];
	}

	private function set_curr(v:Float):Float
	{
		ucurr.value[0] = v;
		return v;
	}
}
