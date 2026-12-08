package;

import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flxanimate.FlxAnimate;
import openfl.display3D.Context3DTextureFilter;
import openfl.filters.ShaderFilter;
import shaders.MaskShader;

/**
 * Comic-bubble masked Mora bike intro cutscene rendered in its own `FlxCamera`
 * via `shaders.MaskShader` and the `MORA_INTRO` Adobe Animate texture atlas.
 */
class MoraBikeCutscene extends FlxBasic
{
	public var x:Float = 0;
	public var y:Float = 0;
	public var zoom:Float = 1;
	public var alpha(default, set):Float = 1;

	public var bubbleCamera:FlxCamera;
	public var bubbleHelper:FlxSprite;
	public var cutscene:FlxAtlasableSprite;
	public var shader:MaskShader;
	public var addedCamera:Bool = false;

	public function new(x:Float = 0, y:Float = 0)
	{
		super();
		this.x = x;
		this.y = y;

		bubbleHelper = new FlxSprite();
		bubbleHelper.frames = Paths.getSparrowAtlas('MORA_BUBBLE', 'pollo');
		bubbleHelper.animation.addByPrefix('idle', '', 24, false);
		bubbleHelper.animation.play('idle', true);
		bubbleHelper.animation.finishCallback = function(_)
		{
			visible = false;
		};
		if (bubbleHelper.animation.curAnim != null)
			bubbleHelper.animation.curAnim.pause();
		bubbleHelper.visible = false;

		shader = new MaskShader();
		if (bubbleHelper.graphic != null && bubbleHelper.graphic.bitmap != null)
		{
			var bmp = bubbleHelper.graphic.bitmap;
			shader.maskTexture.input = bmp;
			shader.maskTexture.filter = Context3DTextureFilter.LINEAR;
			shader.sc.value = [bmp.width, bmp.height];
		}
		shader.sprite = bubbleHelper;

		bubbleCamera = new FlxCamera();
		bubbleCamera.bgColor.alpha = 0;
		shader.camera = bubbleCamera;

		cutscene = new FlxAtlasableSprite();
		var atlasFolder:String = Paths.getPath('images/MORA_INTRO', TEXT, 'pollo');
		cutscene.animateAtlas = new FlxAnimate(0, 0, atlasFolder);
		if (cutscene.animateAtlas != null)
		{
			cutscene.animateAtlas.showPivot = false;
			cutscene.animation.addByPrefix('attack', 'mora bike camera final0', 24, false);
			cutscene.animation.play('attack', true);
			cutscene.animation.pause();
			if (cutscene.animateAtlas.anim != null)
				cutscene.animateAtlas.anim.pause();
		}

		cutscene.cameras = [bubbleCamera];
		cutscene.antialiasing = ClientPrefs.globalAntialiasing;
		cutscene.updateHitbox();
		cutscene.screenCenter();
		cutscene.setPosition(310, 610);
	}

	/**
	 * Registers `bubbleCamera` into `FlxG.cameras`.
	 */
	public function addCamera():Void
	{
		if (addedCamera || bubbleCamera == null)
			return;

		FlxG.cameras.add(bubbleCamera, false);
		addedCamera = true;
	}

	/**
	 * Applies the comic-bubble mask shader filter and plays the bike attack cutscene.
	 */
	public function play():Void
	{
		if (!addedCamera)
			addCamera();

		visible = true;

		if (bubbleCamera != null && shader != null && ClientPrefs.shaders)
		{
			bubbleCamera.filters = [new ShaderFilter(shader)];
		}

		if (cutscene != null)
		{
			cutscene.animation.play('attack', true);
			cutscene.animation.pause();
			if (cutscene.animateAtlas != null && cutscene.animateAtlas.anim != null)
				cutscene.animateAtlas.anim.pause();
		}

		if (bubbleHelper != null)
		{
			bubbleHelper.animation.play('idle', true);
		}
	}

	override function set_visible(Value:Bool):Bool
	{
		if (bubbleCamera != null)
			bubbleCamera.visible = Value;
		return visible = Value;
	}

	function set_alpha(Value:Float):Float
	{
		if (cutscene != null)
			cutscene.alpha = Value;
		if (bubbleCamera != null)
			bubbleCamera.alpha = Value;
		return alpha = Value;
	}

	override function update(elapsed:Float):Void
	{
		if (bubbleHelper != null)
		{
			bubbleHelper.update(elapsed);
			if (bubbleHelper.animation.curAnim != null
				&& cutscene != null
				&& cutscene.animation.curAnim != null)
			{
				cutscene.animation.curAnim.curFrame = bubbleHelper.animation.curAnim.curFrame;
			}
		}
	}

	override function draw():Void
	{
		if (!visible)
			return;

		if (cutscene != null)
			cutscene.draw();

		if (bubbleCamera != null)
		{
			bubbleCamera.scroll.set(-x, -y);
			bubbleCamera.zoom = zoom;
		}

		if (shader != null)
			shader.draw();
	}

	override function destroy():Void
	{
		if (addedCamera && bubbleCamera != null && FlxG.cameras.list.contains(bubbleCamera))
		{
			FlxG.cameras.remove(bubbleCamera, true);
			addedCamera = false;
		}
		super.destroy();
	}
}
