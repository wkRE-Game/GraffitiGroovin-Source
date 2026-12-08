package;

import flixel.graphics.frames.FlxAtlasFrames;
import flixel.group.FlxSpriteGroup;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.math.FlxRect;

/**
 * Graffiti Groovin' animated spray-paint health bar with clipped left/right fill masks,
 * camera-space 180-degree downscroll rotation, smooth displayHealth lerp, and animated Icon pair.
 * Matches GraffitiGroovin.exe 1:1.
 */
class HealthBar extends FlxSpriteGroup
{
	public var leftBar:CameraRotationSprite;
	public var rightBar:CameraRotationSprite;
	public var bg:CameraRotationSprite;
	public var iconP1:Icon;
	public var iconP2:Icon;

	public var barWidth:Float = 1;
	public var barHeight:Float = 1;
	public var barOffset:FlxPoint = new FlxPoint(0, 0);
	public var posOffset:FlxPoint = new FlxPoint(0, 37);
	public var displayHealth:Float = 1;

	public function new(x:Float, y:Float, charP1:String, charP2:String, ?upsideDown:Bool = false)
	{
		super(x, y);

		var hpAtlas:FlxAtlasFrames = Paths.fileExists('images/hpBar.png', IMAGE)
			? Paths.getSparrowAtlas('hpBar')
			: Paths.getSparrowAtlas('hpBar', 'shared');

		leftBar = new CameraRotationSprite(0, 580);
		rightBar = new CameraRotationSprite(0, 580);

		rightBar.frames = hpAtlas;
		rightBar.animation.addByPrefix('idle', 'mask', 24, true);
		rightBar.animation.play('idle');
		rightBar.scale.set(0.668, 0.69);
		rightBar.updateHitbox();
		rightBar.screenCenter(X);
		rightBar.scrollFactor.set(0, 0);
		rightBar.flipX = true;
		rightBar.clipRect = new FlxRect(0, 0, rightBar.frameWidth, rightBar.frameHeight);
		add(rightBar);

		leftBar.frames = hpAtlas;
		leftBar.animation.addByPrefix('idle', 'mask', 24, true);
		leftBar.animation.play('idle');
		leftBar.scale.set(0.668, 0.69);
		leftBar.updateHitbox();
		leftBar.screenCenter(X);
		leftBar.scrollFactor.set(0, 0);
		leftBar.flipX = true;
		leftBar.clipRect = new FlxRect(0, 0, leftBar.frameWidth, leftBar.frameHeight);
		add(leftBar);

		bg = new CameraRotationSprite(0, 580);
		bg.frames = hpAtlas;
		bg.animation.addByPrefix('idle', 'front', 24, true);
		bg.animation.play('idle');
		bg.scale.set(2 / 3, 2 / 3);
		bg.updateHitbox();
		bg.screenCenter(X);
		bg.scrollFactor.set(0, 0);
		add(bg);

		bg.antialiasing = leftBar.antialiasing = rightBar.antialiasing = ClientPrefs.globalAntialiasing;

		barWidth = rightBar.frameWidth;
		barHeight = rightBar.frameHeight;

		var iconY:Float = ClientPrefs.effectiveDownScroll() ? -95 : 465;
		iconP1 = new Icon(900, iconY, charP1, ['icon neutral', 'icon losing', 'neutral to losing', 'losing to neutral'], true);
		iconP2 = new Icon(300, iconY, charP2, ['icon neutral', 'icon losing', 'neutral to losing', 'losing to neutral'], false);
		iconP1.centerX = true;
		iconP2.centerX = true;
		add(iconP1);
		add(iconP2);

		if (upsideDown)
		{
			bg.camAngle = 180;
			leftBar.camAngle = 180;
			rightBar.camAngle = 180;
		}
	}

	public function updateIcons(health:Float):Void
	{
		var percent:Float = FlxMath.bound(1 - health * 0.5, 0, 1);
		iconP2.setHealth(1 - percent);
		iconP1.setHealth(percent);
	}

	public function beatHit(curBeat:Int = 0):Void
	{
	}

	override function update(elapsed:Float):Void
	{
		var isDownScroll:Bool = ClientPrefs.effectiveDownScroll();
		var bar1:CameraRotationSprite = isDownScroll ? leftBar : rightBar;
		var bar2:CameraRotationSprite = isDownScroll ? rightBar : leftBar;

		bar1.y = bg.y + posOffset.y;
		bar2.y = bg.y + posOffset.y;
		bar1.screenCenter(X);
		bar2.screenCenter(X);
		bar1.x += posOffset.x;
		bar2.x += posOffset.x;

		displayHealth = FlxMath.lerp(displayHealth, PlayState.instance.health, CoolUtil.boundTo(elapsed * 12, 0, 1));
		if (Math.abs(displayHealth - PlayState.instance.health) < 0.01)
			displayHealth = PlayState.instance.health;

		var percent:Float = FlxMath.bound(1 - displayHealth * 0.5, 0, 1);
		var splitW:Float = barWidth * percent;
		if (!isDownScroll)
			splitW = barWidth - splitW;

		bar1.clipRect.width = splitW;
		bar1.clipRect.height = barHeight;
		bar1.clipRect.x = barOffset.x;
		bar1.clipRect.y = barOffset.y;

		bar2.clipRect.width = barWidth - splitW;
		bar2.clipRect.height = barHeight;
		bar2.clipRect.x = splitW + barOffset.x;
		bar2.clipRect.y = barOffset.y;

		bar1.clipRect = bar1.clipRect;
		bar2.clipRect = bar2.clipRect;

		var barPos:Float = leftBar.x + rightBar.width * percent + barOffset.x;

		super.update(elapsed);

		if (!iconP2.swapAnim)
			iconP2.setHealth(1 - percent);
		if (!iconP1.swapAnim)
			iconP1.setHealth(percent);

		iconP2.x = barPos - 57.5 - 13;
		iconP1.x = barPos + 57.5 + 13;

		iconP1.updateAnim();
		iconP2.updateAnim();
	}
}
