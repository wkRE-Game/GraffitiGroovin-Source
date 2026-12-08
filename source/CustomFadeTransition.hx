package;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxSubState;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxGradient;
import openfl.filters.BitmapFilter;
import openfl.filters.ShaderFilter;
import shaders.TransShader;

class CustomFadeTransition extends MusicBeatSubstate
{
	public static var finishCallback:Void->Void;
	public static var nextCamera:FlxCamera;

	private var leTween:FlxTween = null;
	var isTransIn:Bool = false;
	var transBlack:FlxSprite;
	var transGradient:FlxSprite;

	var shdr:TransShader;
	var shdrf:ShaderFilter;
	var toUseCamera:FlxCamera;
	var useShaders:Bool = true;

	public function new(duration:Float, isTransIn:Bool, ?useShaders:Bool = true)
	{
		super();

		this.isTransIn = isTransIn;
		this.useShaders = useShaders && ClientPrefs.shaders;

		toUseCamera = nextCamera;
		if (toUseCamera == null && FlxG.cameras.list.length > 0)
		{
			toUseCamera = FlxG.cameras.list[FlxG.cameras.list.length - 1];
		}

		if (this.useShaders && toUseCamera != null)
		{
			shdr = new TransShader();
			shdr.visible.value = [true];
			shdr.curr = isTransIn ? 15.0 : 9.0;
			shdrf = new ShaderFilter(shdr);

			if (toUseCamera.filters == null)
				toUseCamera.filters = [];
			toUseCamera.filters.push(shdrf);

			var targetCurr:Float = isTransIn ? 21.0 : 15.0;
			if (isTransIn)
			{
				leTween = FlxTween.tween(shdr, {curr: targetCurr}, duration, {
					onComplete: function(twn:FlxTween)
					{
						leTween = null;
						close();
					},
					ease: FlxEase.linear
				});
			}
			else
			{
				leTween = FlxTween.tween(shdr, {curr: targetCurr}, duration, {
					onComplete: function(twn:FlxTween)
					{
						leTween = null;
						if (finishCallback != null)
						{
							var cb = finishCallback;
							finishCallback = null;
							cb();
						}
					},
					ease: FlxEase.linear
				});
			}
		}
		else
		{
			this.useShaders = false;
			var zoom:Float = CoolUtil.boundTo(FlxG.camera.zoom, 0.05, 1);
			var width:Int = Std.int(FlxG.width / zoom);
			var height:Int = Std.int(FlxG.height / zoom);
			transGradient = FlxGradient.createGradientFlxSprite(width, height, (isTransIn ? [0x0, FlxColor.BLACK] : [FlxColor.BLACK, 0x0]));
			transGradient.scrollFactor.set();
			add(transGradient);

			transBlack = new FlxSprite().makeGraphic(width, height + 400, FlxColor.BLACK);
			transBlack.scrollFactor.set();
			add(transBlack);

			transGradient.x -= (width - FlxG.width) / 2;
			transBlack.x = transGradient.x;

			if (isTransIn)
			{
				transGradient.y = transBlack.y - transBlack.height;
				FlxTween.tween(transGradient, {y: transGradient.height + 50}, duration, {
					onComplete: function(twn:FlxTween)
					{
						close();
					},
					ease: FlxEase.linear
				});
			}
			else
			{
				transGradient.y = -transGradient.height;
				transBlack.y = transGradient.y - transBlack.height + 50;
				leTween = FlxTween.tween(transGradient, {y: transGradient.height + 50}, duration, {
					onComplete: function(twn:FlxTween)
					{
						leTween = null;
						if (finishCallback != null)
						{
							var cb = finishCallback;
							finishCallback = null;
							cb();
						}
					},
					ease: FlxEase.linear
				});
			}

			if (nextCamera != null)
			{
				transBlack.cameras = [nextCamera];
				transGradient.cameras = [nextCamera];
			}
		}

		nextCamera = null;
	}

	override function update(elapsed:Float)
	{
		if (!useShaders && transBlack != null && transGradient != null)
		{
			if (isTransIn)
				transBlack.y = transGradient.y + transGradient.height;
			else
				transBlack.y = transGradient.y - transBlack.height;
		}
		super.update(elapsed);
		if (!useShaders && transBlack != null && transGradient != null)
		{
			if (isTransIn)
				transBlack.y = transGradient.y + transGradient.height;
			else
				transBlack.y = transGradient.y - transBlack.height;
		}
	}

	override function destroy()
	{
		if (toUseCamera != null && shdrf != null && toUseCamera.filters != null)
		{
			toUseCamera.filters.remove(shdrf);
		}
		if (leTween != null)
		{
			leTween.cancel();
			leTween = null;
			if (!isTransIn && finishCallback != null)
			{
				var cb = finishCallback;
				finishCallback = null;
				cb();
			}
		}
		super.destroy();
	}
}
