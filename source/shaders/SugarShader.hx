package shaders;

import flixel.FlxG;
import flixel.graphics.tile.FlxGraphicsShader;

typedef SugarShaderData = {
	?fragmentsrc:String,
	?vertexsrc:String
}

/**
 * Dynamic Shadertoy-compatible shader loader for external .frag/.vert files in assets/shaders/.
 * Wraps mainImage(out vec4 fragColor, in vec2 fragCoord) snippets with OpenFL/Flixel camera
 * coordinate helpers (_camSize, getCamPos, camToOg, textureCam) and Shadertoy macros.
 */
class SugarShader extends FlxGraphicsShader implements IUpdateShader
{
	private static inline var MAIN_IMAGE_FOOTER:String = '
void main(){
	gl_FragColor = flixel_texture2D(bitmap, openfl_TextureCoordv);
	vec2 coord = openfl_TextureCoordv;
	vec2 fragCoord = (coord * openfl_TextureSize);
	mainImage(gl_FragColor, fragCoord);
}
';

	private static inline var DEFAULT_PASSTHROUGH_BODY:String = '
void mainImage(out vec4 fragColor, in vec2 fragCoord) {
	fragColor = flixel_texture2D(bitmap, openfl_TextureCoordv);
}
';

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


uniform float iTime;
//uniform vec4 iMouse;
uniform float iFrame;
uniform float iTimeDelta;

#define iResolution openfl_TextureSize
#define iChannel0 bitmap
#define iChannel1 bitmap
#define texture texture2D
	')
	@:glFragmentSource('#pragma header')
	public function new(?shader:Dynamic)
	{
		super();

		var baseHeader:String = glFragmentSource;
		var fragBody:String = null;
		var vertSrc:String = null;

		if (shader != null)
		{
			if (Std.isOfType(shader, String))
			{
				fragBody = cast shader;
			}
			else
			{
				fragBody = Reflect.field(shader, "fragmentsrc");
				vertSrc = Reflect.field(shader, "vertexsrc");
			}
		}

		if (fragBody != null && fragBody.length > 0)
		{
			glFragmentSource = baseHeader + "\n" + sanitizeGLSL(fragBody) + "\n" + MAIN_IMAGE_FOOTER;
		}
		else
		{
			glFragmentSource = baseHeader + "\n" + DEFAULT_PASSTHROUGH_BODY + "\n" + MAIN_IMAGE_FOOTER;
		}

		if (vertSrc != null && vertSrc.length > 0)
		{
			glVertexSource = glVertexSource + "\n" + vertSrc;
		}

		// OpenFL's __processGLData skips any uniform/attribute already present on __data even though
		// __initGL() clears __paramFloat/__paramBool/__paramInt. Reset __data before re-parsing the
		// composed GLSL so openfl_Position, openfl_Matrix, openfl_TextureSize, _camSize, and iTime
		// are all freshly registered into __paramFloat.
		__data = new openfl.display.ShaderData(null);
		__initGL();

		iTime.value = [0.0];
		iFrame.value = [FlxG.game != null ? FlxG.game.ticks : 0];
		iTimeDelta.value = [0.0];
		_camSize.value = [0.0, 0.0, FlxG.width, FlxG.height];
		MusicBeatState.addUpdateShader(this);
	}

	/**
	 * Normalizes external Shadertoy .frag sources for strict OpenGL ES 2.0 / GLSL ES 1.00
	 * (Android) and desktop OpenGL 2.1 / GLSL 1.10 drivers:
	 * - strips any standalone #version directive
	 * - strips float literal 'f' suffixes (0.f -> 0.0)
	 * - rewrites GLSL 1.30+/3.00 texture(...) calls to GLSL ES 1.00 texture2D(...)
	 */
	private static function sanitizeGLSL(src:String):String
	{
		var out:String = ~/^\s*#version\b[^\r\n]*/gm.replace(src, '');
		var floatSuffix:EReg = ~/(\d+\.\d*)f\b/g;
		out = floatSuffix.map(out, function(r:EReg):String
		{
			var num = r.matched(1);
			return StringTools.endsWith(num, ".") ? (num + "0") : num;
		});
		out = ~/\btexture\s*\(/g.replace(out, 'texture2D(');
		return out;
	}

	public function update(elapsed:Float):Void
	{
		iTime.value[0] += elapsed;
		iTimeDelta.value[0] = elapsed;
	}
}
