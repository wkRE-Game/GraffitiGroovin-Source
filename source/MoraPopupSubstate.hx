package;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import mobile.TouchUtil;

/**
 * Tutorial popup substate shown before Freakpunk explaining Mora's battle/dodge mechanic.
 */
class MoraPopupSubstate extends MusicBeatSubstate
{
	var bg:FlxSprite;
	var popup:FlxSprite;
	var animTimer:FlxTimer;
	var canExit:Bool = false;
	var pressedEsc:Bool = false;

	public var onCloseCallback:Void->Void = null;

	public function new(?onClose:Void->Void)
	{
		bg = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		bg.alpha = 0;
		bg.scale.set(FlxG.width, FlxG.height);
		bg.updateHitbox();

		popup = new FlxSprite();
		popup.frames = Paths.getSparrowAtlas('mora_tutorial_pop_up');
		popup.animation.addByPrefix('idle', 'tutorial pop up', 24, false);
		popup.animation.play('idle', true);
		popup.screenCenter();
		popup.antialiasing = ClientPrefs.globalAntialiasing;
		popup.scale.set(0.01, 0.01);

		super();

		this.onCloseCallback = onClose;

		add(bg);
		add(popup);

		FlxTween.tween(bg, {alpha: 0.6}, 1.5, {ease: FlxEase.sineOut});
		FlxTween.tween(popup.scale, {x: 1, y: 1}, 2.0, {
			ease: FlxEase.elasticOut,
			onComplete: function(_)
			{
				canExit = true;
			}
		});

		animTimer = new FlxTimer().start(0.8, function(_)
		{
			if (popup != null)
				popup.animation.play('idle', true);
		}, 0);

		cameras = [FlxG.cameras.list[FlxG.cameras.list.length - 1]];
		addMobileNav(cameras[0], true, false, false);
		FlxG.sound.play(Paths.sound('dialogueEnter'));
		FlxG.save.data.showedMoraPopup = true;
		FlxG.save.flush();
	}

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);

		var tappedAnywhere:Bool = TouchUtil.pointerJustPressed && (mobileNav == null || !mobileNav.overlapsAnyControl());
		var doAccept:Bool = controls.ACCEPT || tappedAnywhere;
		var doBack:Bool = controls.BACK;

		if ((doAccept || doBack) && canExit)
		{
			pressedEsc = !doAccept;
			canExit = false;

			FlxTween.tween(bg, {alpha: 0}, 0.5);
			FlxTween.tween(popup.scale, {x: 0.01, y: 0.01}, 0.5, {
				ease: FlxEase.quadIn,
				onComplete: function(_)
				{
					close();
				}
			});
			FlxG.sound.play(Paths.sound('dialogueClose'));
		}
	}

	override function destroy():Void
	{
		super.destroy();

		if (bg != null)
			bg.destroy();
		if (popup != null)
			popup.destroy();
		if (animTimer != null)
		{
			animTimer.cancel();
			animTimer.destroy();
			animTimer = null;
		}

		if (onCloseCallback != null)
		{
			// In Freeplay, pressing BACK cancels entering the song (matches exe)
			if (!PlayState.isStoryMode && Std.isOfType(FlxG.state, FreeplayState))
			{
				if (!pressedEsc)
					onCloseCallback();
				else
					FlxG.state.persistentUpdate = true;
			}
			else
			{
				onCloseCallback();
			}
		}
	}
}
