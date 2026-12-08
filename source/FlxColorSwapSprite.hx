package;

import ColorSwap.ColorSwapShader;
import flixel.FlxCamera;
import flixel.system.FlxAssets.FlxGraphicAsset;

/**
 * Lightweight HSV parameter container backing FlxColorSwapSprite so sprites share
 * a single ColorSwapShader instance instead of allocating a shader per sprite.
 */
class CSData
{
	public var uHsv:Array<Float> = [0.0, 0.0, 0.0];
	public var hue(default, set):Float = 0;
	public var saturation(default, set):Float = 0;
	public var brightness(default, set):Float = 0;

	public function new() {}

	private function set_hue(value:Float):Float
	{
		hue = value;
		uHsv[0] = hue;
		return hue;
	}

	private function set_saturation(value:Float):Float
	{
		saturation = value;
		uHsv[1] = saturation;
		return saturation;
	}

	private function set_brightness(value:Float):Float
	{
		brightness = value;
		uHsv[2] = brightness;
		return brightness;
	}
}

/**
 * Optimized color-swapped sprite sharing one static ColorSwapShader across all instances
 * (used as the base class of Note, NoteSplash, and StrumNote).
 */
class FlxColorSwapSprite extends FlxClipSprite
{
	public static var staticColorSwap:ColorSwapShader;
	public static var initialized:Bool = false;

	public var colorSwap:CSData;

	public function new(?X:Float = 0, ?Y:Float = 0, ?SimpleGraphic:FlxGraphicAsset)
	{
		super(X, Y, SimpleGraphic);
		colorSwap = new CSData();
		shader = getColorSwap();
	}

	public function getColorSwap():ColorSwapShader
	{
		if (!initialized || staticColorSwap == null)
		{
			staticColorSwap = new ColorSwapShader();
			initialized = true;
		}
		return staticColorSwap;
	}

	override function drawComplex(camera:FlxCamera):Void
	{
		if (shader != null && shader == staticColorSwap && colorSwap != null)
		{
			staticColorSwap.uHsv.value = colorSwap.uHsv;
		}
		super.drawComplex(camera);
	}
}
