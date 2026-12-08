package;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxSpriteGroup;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;

/**
 * Skarlet plushie promotional popup with a live DD : HH : MM : SS countdown timer.
 * Displayed over MainMenuState via `MainMenuState.menuAlert()`.
 */
class SkarletPlush extends FlxSpriteGroup
{
	public var alert:FlxSprite;
	public var text:FlxText;
	public var canSkip:Bool = false;

	public var _angle:Float = 0;

	public var onExit:Void->Void = null;

	public function new(x:Float = 0, y:Float = 0)
	{
		super(x, y);

		alert = new FlxSprite();
		alert.frames = Paths.getSparrowAtlas('hud/plush_sign', 'skarlet');
		alert.animation.addByPrefix('loop', 'plush lol instance 1', 24, false);
		alert.offset.x += 10;
		alert.antialiasing = ClientPrefs.globalAntialiasing;
		alert.screenCenter();
		alert.scale.set(0, 0);

		_angle = alert.angle;

		text = new FlxText(alert.x + 470, 360, Std.int(alert.width - 520), '', 31);
		text.font = Paths.font('akira.ttf');
		text.scale.set(0, 0);
		text.antialiasing = ClientPrefs.globalAntialiasing;
		text.alignment = CENTER;

		add(alert);
		add(text);

		visible = false;
	}

	/**
	 * Pops the plushie sign and countdown onto the screen.
	 */
	public function playIntro():Void
	{
		visible = true;
		canSkip = false;
		scale.set(0, 0);
		alert.scale.set(0, 0);
		text.scale.set(0, 0);

		FlxTween.cancelTweensOf(alert.scale);
		FlxTween.cancelTweensOf(text.scale);
		FlxTween.cancelTweensOf(this);

		FlxTween.tween(alert.scale, {x: 0.9, y: 0.9}, 0.7, {
			ease: FlxEase.elasticOut,
			onComplete: function(_)
			{
				FlxTween.tween(text.scale, {x: 1, y: 1}, 0.4, {ease: FlxEase.elasticOut});
				canSkip = true;
			}
		});
	}

	/**
	 * Formats the remaining time from `Main.plush` as `DD : HH : MM : SS` and updates `text.text`.
	 */
	public function getDateGoal():String
	{
		if (Main.plush == null)
		{
			text.text = '00 : 00 : 00 : 00';
			return text.text;
		}

		var timeLeft:Float = Main.plush.getTimeLeft();
		var days:Int = Math.floor(timeLeft / 86400000);
		var hours:Int = Math.floor((timeLeft % 86400000) / 3600000);
		var minutes:Int = Math.floor((timeLeft % 3600000) / 60000);
		var seconds:Int = Math.floor((timeLeft % 60000) / 1000);

		text.text = (days < 10 ? '0' : '') + days + ' : '
			+ (hours < 10 ? '0' : '') + hours + ' : '
			+ (minutes < 10 ? '0' : '') + minutes + ' : '
			+ (seconds < 10 ? '0' : '') + seconds;
		return text.text;
	}

	public function beatHit(curBeat:Int = 0):Void
	{
		if (curBeat % 2 == 0)
		{
			alert.animation.play('loop');
		}
	}

	/**
	 * Slides the plushie alert off-screen and optionally opens the store link.
	 */
	public function exit(openLink:Bool = false):Void
	{
		canSkip = false;

		if (MainMenuState.instance != null)
		{
			@:privateAccess
			if (MainMenuState.instance.black != null)
				FlxTween.tween(MainMenuState.instance.black, {alpha: 0}, 0.3);
		}

		FlxTween.tween(this, {y: y + 600}, 0.5, {
			ease: FlxEase.expoIn,
			onComplete: function(_)
			{
				if (openLink && Main.plush != null && Main.plush.link != null && Main.plush.link.length > 0)
					CoolUtil.browserLoad(Main.plush.link);

				visible = false;
				y -= 600;

				if (MainMenuState.instance != null)
				{
					@:privateAccess
					MainMenuState.instance.selectedSomethin = false;
				}
				if (onExit != null)
					onExit();
			}
		});
	}

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);

		alert.angle = FlxMath.lerp(alert.angle, _angle, CoolUtil.boundTo(elapsed * 10, 0, 1));
		getDateGoal();

		if (canSkip)
		{
			if (FlxG.keys.justPressed.ESCAPE)
			{
				FlxG.sound.play(Paths.sound('cancelMenu'));
				exit(false);
			}
			else if (FlxG.keys.justPressed.ENTER)
			{
				FlxG.sound.play(Paths.sound('confirmMenu'));
				exit(true);
			}
		}
	}
}
