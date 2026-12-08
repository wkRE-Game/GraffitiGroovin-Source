package;

import flixel.FlxCamera;
import flixel.FlxSprite;
import flixel.math.FlxPoint;
import flixel.system.FlxAssets.FlxGraphicAsset;
import flixel.util.FlxColor;

/**
 * Multi-pass outlined FlxSprite (base class of AlphaCharacter).
 * Renders tinted outline copies around 8 directional offsets before drawing the main sprite.
 */
class FlxOutlineSprite extends FlxSprite
{
	public var outline:Float = 0;
	public var outlineColor:FlxColor = FlxColor.BLACK;
	public var outlineAlpha:Float = 1;
	public var outlineCameras:Array<FlxCamera> = null;
	public var points:Array<FlxPoint>;

	public function new(?X:Float = 0, ?Y:Float = 0, ?SimpleGraphic:FlxGraphicAsset)
	{
		super(X, Y, SimpleGraphic);
		points = [
			FlxPoint.get(-1, -1),
			FlxPoint.get(0, -1),
			FlxPoint.get(1, -1),
			FlxPoint.get(-1, 0),
			FlxPoint.get(1, 0),
			FlxPoint.get(-1, 1),
			FlxPoint.get(0, 1),
			FlxPoint.get(1, 1)
		];
	}

	override public function draw():Void
	{
		if (outline > 0 && outlineAlpha > 0 && visible && alpha > 0)
		{
			var origX:Float = x;
			var origY:Float = y;
			var origColor:FlxColor = color;
			var origAlpha:Float = alpha;
			var origCameras:Array<FlxCamera> = cameras;

			color = outlineColor;
			alpha = origAlpha * outlineAlpha;
			if (outlineCameras != null)
				cameras = outlineCameras;

			for (p in points)
			{
				x = origX + p.x * outline;
				y = origY + p.y * outline;
				super.draw();
			}

			x = origX;
			y = origY;
			color = origColor;
			alpha = origAlpha;
			cameras = origCameras;
		}

		super.draw();
	}

	override public function destroy():Void
	{
		if (points != null)
		{
			for (p in points)
				if (p != null)
					p.put();
			points = null;
		}
		outlineCameras = null;
		super.destroy();
	}
}
