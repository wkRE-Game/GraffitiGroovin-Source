package shaders;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.graphics.tile.FlxGraphicsShader;

/**
 * Camera-to-sprite alpha masking shader used by MoraBikeCutscene.
 * Pure-red mask pixels expose the underlying camera feed inside the comic bubble frame.
 */
class MaskShader extends FlxGraphicsShader implements IDrawShader
{
	public var sprite:FlxSprite;
	public var camera:FlxCamera;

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

uniform sampler2D maskTexture;

uniform vec4 fs; // frame size
uniform vec2 sc; // mask size
uniform vec4 ts; // xy translate info, zw camera size
uniform float zoom;
uniform vec2 scroll;

vec2 remap(vec2 uv) {
	uv -= vec2(0.5);
	uv.xy /= vec2(zoom);
	uv += vec2(0.5);

	uv += scroll / ts.zw;

	uv.x /= sc.x / ts.z;
	uv.y /= sc.y / ts.w;

	uv.x += (fs.x/sc.x) - (ts.x/sc.x);
	uv.y += (fs.y/sc.y) - (ts.y/sc.y);

	// Comment these to disable drawing past the border
	if(uv.x > (((fs.x+fs.z))/sc.x) || uv.x < fs.x / sc.x)
		uv = vec2(-1.0);
	if(uv.y > ((fs.y+fs.w))/sc.y || uv.y < fs.y / sc.y)
		uv = vec2(-1.0);

	return uv;
}

void main()
{
	vec2 uv = openfl_TextureCoordv.xy;
	vec2 fragCoord = uv * openfl_TextureSize.xy;

	vec4 col = texture2D(bitmap, uv);
	vec2 remapped = remap(uv);
	vec4 mask = vec4(0.0);
	if(remapped.x > -1.0) {
		mask = texture2D(maskTexture, remapped);
	}

	float val = 1.0;
	if(mask.r > 0.0 && mask.g+mask.b < 2.0/255.0) { // can be replaced with == 0.0
		val = 1.0-mask.r;
		mask.r = 0.0; // hacky fix
	}

	gl_FragColor = mix(vec4(0.0), mix(col, mask, val), mask.a);
}
	')
	public function new(?sprite:FlxSprite, ?camera:FlxCamera)
	{
		super();
		this.sprite = sprite;
		this.camera = camera;
		fs.value = [0.0, 0.0, 1.0, 1.0];
		sc.value = [1.0, 1.0];
		ts.value = [0.0, 0.0, FlxG.width, FlxG.height];
		zoom.value = [1.0];
		scroll.value = [0.0, 0.0];
		_camSize.value = [0.0, 0.0, FlxG.width, FlxG.height];
		draw();
	}

	public function draw():Void
	{
		if (sprite == null || sprite.graphic == null || sprite.frame == null || camera == null)
			return;

		var bmp = sprite.graphic.bitmap;
		if (bmp == null)
			return;

		maskTexture.input = bmp;
		var rect = sprite.frame.frame;
		fs.value = [rect.x, rect.y, rect.width, rect.height];
		sc.value = [bmp.width, bmp.height];
		ts.value = [sprite.x + sprite.offset.x, sprite.y + sprite.offset.y, camera.width, camera.height];
		zoom.value = [camera.zoom];
		scroll.value = [camera.scroll.x, camera.scroll.y];
		_camSize.value = [0.0, 0.0, camera.width, camera.height];
	}
}
