package;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxSpriteGroup;
import flixel.math.FlxMath;

/**
 * Single artwork carousel item inside `ArtSubState`
 * (exact 1:1 scaling, spacing, and fullscreen lerp match to GraffitiGroovin.exe).
 */
class ArtImage extends FlxSpriteGroup
{
	public var targetItem:Float = 0;
	public var url:String = '';
	public var artist:String = '';
	public var imageSpr:FlxSprite;
	public var index:Int = 0;
	public var defaultY:Float = 0;
	public var parent:ArtSubState;
	public var force:Bool = true;
	public var selectedScale:Float = 0.75;
	public var defaultScale:Float = 0.65;

	public function new(x:Float, y:Float, image:String, folder:String, ?isJpg:Bool = false)
	{
		super(x, y);

		var path:String = folder + '/' + image + (isJpg ? '.jpg' : '');
		imageSpr = new FlxSprite().loadGraphic(Paths.image(path, 'artgallery'));
		imageSpr.antialiasing = ClientPrefs.globalAntialiasing;
		imageSpr.active = false;

		// Clamp tall artwork to 600px height before computing carousel scales
		if (imageSpr.frameHeight > 600)
		{
			imageSpr.setGraphicSize(0, 600);
			imageSpr.updateHitbox();
		}

		selectedScale = imageSpr.scale.x * 0.75;
		defaultScale = imageSpr.scale.x * 0.45;

		add(imageSpr);
		moves = false;
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);

		var lerpVal:Float = CoolUtil.boundTo(elapsed * 0.17 * 60.0, 0, 1);

		// Horizontal carousel placement: centered + 530px per slot offset
		var targetX:Float = (FlxG.width * 0.5) - (width * 0.5) + (targetItem * 530.0);
		x = FlxMath.lerp(x, targetX, lerpVal);
		if (force)
			x = targetX;

		// Scale interpolation (selected vs unselected vs fullscreen filling screen height)
		var targetScale:Float = (targetItem == 0) ? selectedScale : defaultScale;
		if (parent != null && parent.isFullscreen && targetItem == 0 && imageSpr.frameHeight > 0)
		{
			targetScale = FlxG.height / imageSpr.frameHeight;
		}
		var newScale:Float = force ? targetScale : FlxMath.lerp(scale.x, targetScale, lerpVal);
		scale.set(newScale, newScale);

		// Vertical position interpolation (defaultY vs vertically centered in fullscreen)
		var targetY:Float = defaultY;
		if (parent != null && parent.isFullscreen && targetItem == 0)
		{
			targetY = (FlxG.height - imageSpr.height) * 0.5;
		}
		imageSpr.y = force ? targetY : FlxMath.lerp(imageSpr.y, targetY, lerpVal);

		// Alpha interpolation (1.0 when selected, 0.6 otherwise)
		var targetAlpha:Float = (targetItem == 0) ? 1.0 : 0.6;
		alpha = force ? targetAlpha : FlxMath.lerp(alpha, targetAlpha, lerpVal);

		force = false;
	}
}
