package;

import flixel.FlxCamera;
#if sys
import sys.FileSystem;
#end

using StringTools;

/**
 * Animated Graffiti Groovin' health bar icon extending FlxScaleFixedSprite.
 * Matches GraffitiGroovin.exe 1:1 (constructor scaling order, frameOffset alignment,
 * losing/neutral transition animations, and draw-time horizontal/vertical centering).
 */
class Icon extends FlxScaleFixedSprite
{
	public var iconAnimation(default, set):String = 'idle';
	public var lastAnim:String = 'idle';
	public var swapAnim:Bool = false;
	public var centerX:Bool = false;
	public var centerY:Bool = false;

	public function new(x:Float, y:Float, char:String, anims:Array<String>, ?isPlayer:Bool = true)
	{
		super(x, y);

		if (char.startsWith('skarlet') && char != 'skarlet-spooky')
			char = 'skarlet';
		if (char.startsWith('mora'))
			char = 'mora';
		if (char.startsWith('bf'))
			char = 'bf';

		if (#if sys !FileSystem.exists('assets/skarlet/images/hud/icon/icon-' + char + '.png') && #end
			!Paths.fileExists('images/hud/icon/icon-' + char + '.png', IMAGE, false, 'skarlet'))
		{
			char = 'bf';
		}

		trace(char);

		frames = Paths.getSparrowAtlas('hud/icon/icon-' + char, 'skarlet');
		animation.addByPrefix('idle', anims[0] + '0', 24);
		animation.addByPrefix('hurt', anims[1] + '0', 24);
		animation.addByPrefix('idleToHurt', anims[2] + '0', 24, false);
		animation.addByPrefix('hurtToIdle', anims[3] + '0', 24, false);
		animation.play('idle');

		// CRITICAL ORDER: setGraphicSize MUST run before updateHitbox so `width` reflects
		// the initial atlas frame width while `frameWidth` reflects the active 'idle' frame.
		setGraphicSize(Std.int(width / getSize(char)));
		updateHitbox();

		frameOffset.y -= 378 - frameHeight;
		frameOffset.y -= getOffset(char);

		antialiasing = ClientPrefs.globalAntialiasing;
		flipX = (char == 'whitty' || char == 'mora') ? false : !isPlayer;
	}

	public static function getOffset(char:String):Float
	{
		switch (char)
		{
			case 'bf':
				return 5;
			case 'darnell':
				return -40;
			case 'henchmen':
				return -25;
			case 'hex':
				return -20;
			case 'matt':
				return -20;
			case 'nene':
				return -25;
			case 'nikku':
				return -10;
			case 'skarlet-spooky':
				return 8;
			case 'skid':
				return -10;
			case 'whitty':
				return -58;
			default:
				return 0;
		}
	}

	public function getSize(char:String):Float
	{
		switch (char)
		{
			case 'bf':
				return 1.3;
			case 'mora':
				return 1.4;
			default:
				return 1.6;
		}
	}

	public function setHealth(health:Float):Void
	{
		iconAnimation = (health >= 0.75) ? 'hurt' : 'idle';
		if (lastAnim != iconAnimation)
		{
			var anim:String = '';
			switch (iconAnimation)
			{
				case 'hurt':
					anim = 'idleToHurt';
				case 'idle':
					anim = 'hurtToIdle';
			}
			animation.play(anim);
		}
	}

	public function set_iconAnimation(v:String):String
	{
		if (v != iconAnimation)
		{
			iconAnimation = v;
			animation.play(iconAnimation, false);
			swapAnim = true;
		}
		return iconAnimation;
	}

	public function updateAnim():Void
	{
		if (swapAnim && animation.curAnim != null && animation.curAnim.finished)
		{
			swapAnim = false;
			animation.play(iconAnimation, false);
		}
		lastAnim = iconAnimation;
	}

	override function isOnScreen(?camera:FlxCamera):Bool
	{
		return true;
	}

	override function draw():Void
	{
		var oldX:Float = x;
		var oldY:Float = y;
		if (centerX)
			x = oldX - width * 0.5;
		if (centerY)
			y = y - height * 0.5;
		super.draw();
		x = oldX;
		y = oldY;
	}
}
