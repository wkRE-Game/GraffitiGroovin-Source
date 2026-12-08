package;

import flixel.FlxG;
import flixel.graphics.tile.FlxGraphicsShader;

class ColorSwap
{
	public var shader(default, null):ColorSwapShader = new ColorSwapShader();
	public var hue(default, set):Float = 0;
	public var saturation(default, set):Float = 0;
	public var brightness(default, set):Float = 0;

	private function set_hue(value:Float):Float
	{
		hue = value;
		shader.uHsv.value[0] = hue;
		return hue;
	}

	private function set_saturation(value:Float):Float
	{
		saturation = value;
		shader.uHsv.value[1] = saturation;
		return saturation;
	}

	private function set_brightness(value:Float):Float
	{
		brightness = value;
		shader.uHsv.value[2] = brightness;
		return brightness;
	}

	public function new()
	{
		shader.uHsv.value = [0.0, 0.0, 0.0];
	}
}

class ColorSwapShader extends FlxGraphicsShader
{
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
	')
	@:glFragmentSource('
		#pragma header

uniform vec3 uHsv; // [h, s, v]

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));

	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void main() {
	vec4 color = flixel_texture2D(bitmap, openfl_TextureCoordv);

	vec3 swagColor = rgb2hsv(color.rgb);

	swagColor.xy += uHsv.xy;
	swagColor[2] = swagColor[2] * (1.0 + uHsv[2]);

	swagColor[1] = clamp(swagColor[1], 0.0, 1.0);

	gl_FragColor = vec4(hsv2rgb(swagColor), color.a);
}
	')
	public function new()
	{
		super();
		uHsv.value = [0.0, 0.0, 0.0];
		_camSize.value = [0.0, 0.0, FlxG.width, FlxG.height];
	}
}
