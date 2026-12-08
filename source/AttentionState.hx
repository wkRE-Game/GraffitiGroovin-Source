package;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.addons.display.FlxGridOverlay;
import flixel.math.FlxMath;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxGradient;
import flixel.util.FlxTimer;
import mobile.TouchUtil;

/**
 * Initial flashing-lights & volume warning screen shown on first launch.
 */
class AttentionState extends MusicBeatState
{
	var done:FlxSprite;
	var flash:FlxSprite;
	var grid:FlxSprite;
	var alert:DaText;
	var current:Int = 0;
	var canDone:Bool = false;
	var _sex:Array<String> = [
		"This mod contains flashing lights\nyou can disable this and other visual effects\nin the Options Menu",
		"Make sure to adjust the volume FIRST\nso your ears don't explode"
	];

	override function create():Void
	{
		Main.loadSaveData();
		super.create();

		var bg:FlxSprite = FlxGradient.createGradientFlxSprite(FlxG.width, FlxG.height, [FlxColor.BLACK, 0xFFFF00A8], 5, 90, true);
		bg.alpha = 0.5;
		add(bg);

		grid = new FlxSprite(0, 0, FlxGridOverlay.createGrid(1, 1, 17, 10, true, 0xAAFFFFFF, 0x66000000));
		grid.scale.set(80, 80);
		grid.updateHitbox();
		grid.velocity.set(40, 40);
		grid.alpha = 0.1;
		grid.scrollFactor.set();
		add(grid);

		alert = new DaText(0, 0, _sex[current]);
		alert.screenCenter();
		alert.saveY = alert.y;
		alert.y = FlxG.height;
		alert.antialiasing = ClientPrefs.globalAntialiasing;
		FlxTween.tween(alert, {y: alert.saveY}, 1, {ease: FlxEase.expoOut});
		add(alert);

		done = new FlxSprite();
		done.frames = Paths.getSparrowAtlas('titlemenu/done', 'preload');
		done.animation.addByPrefix('idle', 'button idle', 24);
		done.animation.addByPrefix('press', 'button press', 24, false);
		done.animation.play('idle');
		done.scale.set(0.7, 0.7);
		done.updateHitbox();
		done.screenCenter(X);
		done.y = alert.saveY + 750;
		done.antialiasing = ClientPrefs.globalAntialiasing;
		FlxTween.tween(done, {y: done.y - 500}, 1, {
			ease: FlxEase.expoOut,
			onComplete: function(_)
			{
				canDone = true;
			}
		});
		add(done);

		flash = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFFFF00A8);
		flash.alpha = 0;
		add(flash);

		persistentUpdate = true;
		#if !mobile
		FlxG.mouse.visible = true;
		#end
	}

	override function update(elapsed:Float):Void
	{
		if (grid != null)
		{
			if (grid.x >= 0)
				grid.x -= 80;
			if (grid.y >= 0)
				grid.y -= 80;
		}

		if ((FlxG.keys.justPressed.ENTER || controls.ACCEPT || TouchUtil.pointerJustPressed) && canDone)
		{
			if (ClientPrefs.flashing)
				flash.alpha = 0.3;

			done.animation.play('press');
			FlxG.sound.play(Paths.sound('confirmMenu'));

			if (FlxG.save.data.firstTime)
			{
				alert.text = _sex[1];
				alert.screenCenter();
				FlxG.save.data.firstTime = false;
				FlxG.save.flush();
			}
			else
			{
				FlxTween.tween(done, {y: done.y + 500}, 1, {ease: FlxEase.expoIn});
				FlxTween.tween(alert, {y: FlxG.height}, 1, {ease: FlxEase.expoIn});
				canDone = false;
				new FlxTimer().start(1.5, function(_)
				{
					MusicBeatState.switchState(new TitleState());
				});
			}
		}

		flash.alpha = FlxMath.lerp(flash.alpha, 0, CoolUtil.boundTo(elapsed * 5, 0, 1));
		super.update(elapsed);
	}
}
