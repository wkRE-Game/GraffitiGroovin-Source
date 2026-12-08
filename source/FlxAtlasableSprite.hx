package;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.animation.FlxAnimation;
import flixel.animation.FlxAnimationController;
import flixel.graphics.frames.FlxFrame;
import flixel.graphics.frames.FlxFrame.FlxFrameAngle;
import flixel.math.FlxMatrix;
import flixel.math.FlxPoint;
import flixel.system.FlxAssets.FlxGraphicAsset;
import flixel.util.FlxDestroyUtil;
import flxanimate.FlxAnimate;
import flxanimate.animate.FlxElement;
import openfl.display.BlendMode;
import openfl.geom.ColorTransform;

using StringTools;

/**
 * Animation controller bridging Flixel's `FlxAnimationController` API transparently to
 * an optional `flxanimate.FlxAnimate` texture atlas so `animation.curAnim`, `finished`,
 * `curFrame`, `exists()`, `getByName()`, `play()`, `finish()`, `stop()`, `pause()`,
 * and `resume()` behave identically for both Sparrow spritesheets and Animate atlases.
 */
class FlxAtlasableAnimationController extends FlxAnimationController
{
	var _atlasSprite:FlxAtlasableSprite;
	var _syncingFromAtlas:Bool = false;
	var _lastKnownPaused:Bool = true;

	public function new(sprite:FlxAtlasableSprite)
	{
		super(sprite);
		_atlasSprite = sprite;
	}

	function resolveSymbolName(prefix:String):String
	{
		if (_atlasSprite == null || _atlasSprite.animateAtlas == null || _atlasSprite.animateAtlas.anim == null)
			return prefix;

		var symName:String = prefix;
		var dict = _atlasSprite.animateAtlas.anim.symbolDictionary;
		if (dict != null)
		{
			if (!dict.exists(symName) && symName.endsWith('0'))
			{
				var stripped:String = symName.substr(0, symName.length - 1);
				if (dict.exists(stripped))
					symName = stripped;
			}
		}
		return symName;
	}

	function getSymbolFrameCount(symName:String):Int
	{
		if (_atlasSprite != null && _atlasSprite.animateAtlas != null && _atlasSprite.animateAtlas.anim != null)
		{
			var dict = _atlasSprite.animateAtlas.anim.symbolDictionary;
			if (dict != null && dict.exists(symName))
			{
				var sym = dict.get(symName);
				if (sym != null && sym.length > 0)
					return sym.length;
			}
		}
		return 1;
	}

	override public function addByPrefix(name:String, prefix:String, frameRate:Float = 30.0, looped:Bool = true, flipX:Bool = false,
			flipY:Bool = false):Void
	{
		if (_atlasSprite != null && _atlasSprite.animateAtlas != null && _atlasSprite.animateAtlas.anim != null)
		{
			var symName:String = resolveSymbolName(prefix);
			var dict = _atlasSprite.animateAtlas.anim.symbolDictionary;
			var exactSym:String = (dict != null && dict.exists(symName)) ? (symName + '\\') : symName;
			_atlasSprite.animateAtlas.anim.addBySymbol(name, exactSym, frameRate, looped);

			var count:Int = getSymbolFrameCount(symName);
			var dummyFrames:Array<Int> = [for (i in 0...count) i];
			var anim:FlxAnimation = new FlxAnimation(this, name, dummyFrames, frameRate, looped, flipX, flipY);
			_animations.set(name, anim);
		}
		else
		{
			super.addByPrefix(name, prefix, frameRate, looped, flipX, flipY);
		}
	}

	override public function addByIndices(Name:String, Prefix:String, Indices:Array<Int>, Postfix:String, FrameRate:Float = 30, Looped:Bool = true,
			FlipX:Bool = false, FlipY:Bool = false):Void
	{
		if (_atlasSprite != null && _atlasSprite.animateAtlas != null && _atlasSprite.animateAtlas.anim != null)
		{
			var symName:String = resolveSymbolName(Prefix);
			_atlasSprite.animateAtlas.anim.addBySymbolIndices(Name, symName, Indices, FrameRate, Looped);

			var count:Int = (Indices != null && Indices.length > 0) ? Indices.length : getSymbolFrameCount(symName);
			var dummyFrames:Array<Int> = [for (i in 0...count) i];
			var anim:FlxAnimation = new FlxAnimation(this, Name, dummyFrames, FrameRate, Looped, FlipX, FlipY);
			_animations.set(Name, anim);
		}
		else
		{
			super.addByIndices(Name, Prefix, Indices, Postfix, FrameRate, Looped, FlipX, FlipY);
		}
	}

	override public function play(animName:String, force:Bool = false, reversed:Bool = false, frame:Int = 0):Void
	{
		if (_atlasSprite != null && _atlasSprite.animateAtlas != null && _atlasSprite.animateAtlas.anim != null)
		{
			if (animName == null)
			{
				if (_curAnim != null)
					_curAnim.stop();
				_curAnim = null;
				return;
			}

			var anim:FlxAnimation = _animations.get(animName);
			if (anim == null || _atlasSprite.animateAtlas.anim.getByName(animName) == null)
			{
				FlxG.log.warn('No animation called "$animName"');
				return;
			}

			if (_curAnim != null && animName != _curAnim.name)
				_curAnim.stop();

			_curAnim = anim;
			_atlasSprite.atlasPlayingAnim = animName;
			_atlasSprite.animateAtlas.anim.play(animName, force, reversed, frame);

			_syncingFromAtlas = true;
			var curF:Int = _atlasSprite.animateAtlas.anim.curFrame;
			if (curF < 0) curF = 0;
			if (curF >= _curAnim.numFrames) curF = _curAnim.numFrames - 1;
			_curAnim.curFrame = curF;
			_syncingFromAtlas = false;

			@:privateAccess
			{
				_curAnim.finished = _atlasSprite.animateAtlas.anim.finished;
				_curAnim.reversed = reversed;
			}
			_curAnim.paused = !_atlasSprite.animateAtlas.anim.isPlaying;
			_lastKnownPaused = _curAnim.paused;
			fireCallback();
		}
		else
		{
			super.play(animName, force, reversed, frame);
		}
	}

	override public function finish():Void
	{
		if (_atlasSprite != null && _atlasSprite.animateAtlas != null && _atlasSprite.animateAtlas.anim != null)
		{
			_atlasSprite.animateAtlas.anim.finish();
			if (_curAnim != null)
			{
				_syncingFromAtlas = true;
				var curF:Int = _atlasSprite.animateAtlas.anim.curFrame;
				if (curF < 0) curF = 0;
				if (curF >= _curAnim.numFrames) curF = _curAnim.numFrames - 1;
				_curAnim.curFrame = curF;
				_syncingFromAtlas = false;
				@:privateAccess _curAnim.finished = true;
				_curAnim.paused = true;
				_lastKnownPaused = true;
			}
		}
		else
		{
			super.finish();
		}
	}

	override public function stop():Void
	{
		if (_atlasSprite != null && _atlasSprite.animateAtlas != null && _atlasSprite.animateAtlas.anim != null)
		{
			_atlasSprite.animateAtlas.anim.pause();
			if (_curAnim != null)
			{
				_curAnim.stop();
				_lastKnownPaused = true;
			}
		}
		else
		{
			super.stop();
		}
	}

	override public function update(elapsed:Float):Void
	{
		if (_atlasSprite != null && _atlasSprite.animateAtlas != null && _atlasSprite.animateAtlas.anim != null)
		{
			var animObj = _atlasSprite.animateAtlas.anim;

			// Sync inline pause()/resume() calls on FlxAnimationController / FlxAnimation to the atlas
			if (_curAnim != null && _curAnim.paused != _lastKnownPaused)
			{
				if (_curAnim.paused)
					animObj.pause();
				else
					animObj.resume();
				_lastKnownPaused = _curAnim.paused;
			}

			var wasFinished:Bool = (_curAnim != null) ? _curAnim.finished : true;
			_atlasSprite.animateAtlas.update(elapsed * timeScale);

			if (_curAnim != null)
			{
				_syncingFromAtlas = true;
				var curF:Int = animObj.curFrame;
				if (curF < 0) curF = 0;
				if (curF >= _curAnim.numFrames) curF = _curAnim.numFrames - 1;
				_curAnim.curFrame = curF;
				_syncingFromAtlas = false;

				var isFin:Bool = animObj.finished;
				@:privateAccess _curAnim.finished = isFin;
				_curAnim.paused = !animObj.isPlaying;
				_lastKnownPaused = _curAnim.paused;

				if (!wasFinished && isFin)
				{
					fireFinishCallback(_curAnim.name);
				}
			}
		}
		else
		{
			super.update(elapsed);
		}
	}

	override function set_frameIndex(Frame:Int):Int
	{
		if (_atlasSprite != null && _atlasSprite.animateAtlas != null && _atlasSprite.animateAtlas.anim != null)
		{
			frameIndex = Frame;
			if (!_syncingFromAtlas && _curAnim != null)
			{
				_atlasSprite.animateAtlas.anim.curFrame = _curAnim.curFrame;
			}
			fireCallback();
			return frameIndex;
		}
		return super.set_frameIndex(Frame);
	}
}

/**
 * `FlxAnimate` subclass matching GraffitiGroovin.exe's original `flxanimate.FlxAnimate`
 * rendering semantics (`0x1400be830`, `0x1400bfd30`, `0x1400bfe80`, `0x1400bec90`):
 * - Flips `_matrix` around the symbol origin (`a *= -1` / `d *= -1`) WITHOUT adding
 *   previous-frame `_flashRect.width` / `_flashRect.height` to `_matrix.tx` / `_matrix.ty`
 *   (in flxanimate 4.0.0, `_matrix.tx += width` caused flipped atlas characters like Mora
 *   to shift right and foot-slide horizontally as their bounding-box width changed every frame).
 * - Syncs `anim.curInstance` frame state immediately before drawing so animation switches
 *   render frame 0 without a 1-frame stale pose.
 * - Restores GraffitiGroovin.exe's hardcoded per-symbol blend modes (`ADD`, `MULTIPLY`, `SCREEN`).
 */
class FlxAtlasableAnimate extends FlxAnimate
{
	var _curSymbolName:String = null;

	public function new(X:Float = 0, Y:Float = 0, ?Path:String, ?Settings:flxanimate.FlxAnimate.Settings)
	{
		super(X, Y, Path, Settings);
	}

	static function resolveSymbolBlend(symbolName:String):Null<BlendMode>
	{
		return switch (symbolName)
		{
			case '!other/ADD_Tween 1'
				| '!other/ADD_Tween 2'
				| '!other/ADD_jump_overlay'
				| '!other/ADD_overlay'
				| 'ADD_bikelight'
				| 'ADD_hurt1'
				| 'ADD_hurt2'
				| 'ADD_hurt3'
				| 'ADD_hurt4':
				BlendMode.ADD;
			case '!other/MULTIPLY_finalblow_overlay':
				BlendMode.MULTIPLY;
			case '!other/SCREEN_preattack_overlay':
				BlendMode.SCREEN;
			default:
				null;
		}
	}

	override public function draw():Void
	{
		if (alpha == 0 || anim == null || anim.curInstance == null)
			return;

		anim.curInstance.updateRender(0, anim.curFrame, anim.symbolDictionary, anim.swfRender);

		_matrix.identity();
		if (flipX)
			_matrix.a *= -1;
		if (flipY)
			_matrix.d *= -1;

		_flashRect.setEmpty();
		_curSymbolName = null;

		parseElement(anim.curInstance, _matrix, colorTransform, null, cameras, scrollFactor);

		relativeX = _flashRect.x - x;
		relativeY = _flashRect.y - y;

		if (showPivot)
		{
			drawLimb(_pivot, new FlxMatrix(1, 0, 0, 1, origin.x - _pivot.frame.width * 0.5, origin.y - _pivot.frame.height * 0.5), null, false, null, null, cameras);
			drawLimb(_indicator, new FlxMatrix(1, 0, 0, 1, -_indicator.frame.width * 0.5, -_indicator.frame.height * 0.5), null, false, null, null, cameras);
		}
	}

	override function parseElement(instance:FlxElement, m:FlxMatrix, colorFilter:ColorTransform, ?filterInstance:{?instance:FlxElement} = null,
			?cameras:Array<FlxCamera> = null, ?scrollFactor:FlxPoint = null)
	{
		var prevSymbolName:String = _curSymbolName;
		if (instance != null && instance.symbol != null && instance.symbol.name != null)
			_curSymbolName = instance.symbol.name;
		super.parseElement(instance, m, colorFilter, filterInstance, cameras, scrollFactor);
		_curSymbolName = prevSymbolName;
	}

	override function drawLimb(limb:FlxFrame, _matrix:FlxMatrix, ?colorTransform:ColorTransform = null, filterin:Bool = false, ?blendMode:BlendMode,
			?scrollFactor:FlxPoint = null, cameras:Array<FlxCamera> = null)
	{
		var symBlend:Null<BlendMode> = resolveSymbolBlend(_curSymbolName);
		var finalBlend:BlendMode = symBlend != null ? symBlend : (blendMode != null ? blendMode : this.blend);
		var prevWidth:Float = width;
		var prevHeight:Float = height;
		var prevFrameWidth:Int = frameWidth;
		var prevFrameHeight:Int = frameHeight;
		super.drawLimb(limb, _matrix, colorTransform, filterin, finalBlend, scrollFactor, cameras);
		width = prevWidth;
		height = prevHeight;
		frameWidth = prevFrameWidth;
		frameHeight = prevFrameHeight;
	}
}

/**
 * FlxScaleFixedSprite subclass seamlessly wrapping an optional flxanimate.FlxAnimate texture atlas
 * (base class of Character and MoraBikeCutscene's cutscene sprite).
 * Note: flxanimate 4.0.0's FlxAnimateFrames.fromSpriteMap automatically strips UTF-8 BOMs from spritemap1.json.
 */
class FlxAtlasableSprite extends FlxScaleFixedSprite
{
	public var shaderEnabled:Bool = true;
	public var animateAtlas:FlxAnimate = null;
	public var atlasPlayingAnim:String = '';
	public var atlasPath:String = null;

	public function new(?X:Float = 0, ?Y:Float = 0, ?SimpleGraphic:FlxGraphicAsset)
	{
		super(X, Y, SimpleGraphic);
		if (animation != null)
			animation.destroy();
		animation = new FlxAtlasableAnimationController(this);
	}

	public function copyAtlasValues():Void
	{
		if (animateAtlas == null)
			return;

		@:privateAccess
		{
			animateAtlas.cameras = cameras;
			animateAtlas.scrollFactor = scrollFactor;
			animateAtlas.scale = scale;
			animateAtlas.offset = offset;
			animateAtlas.origin = origin;
			animateAtlas.x = x;
			animateAtlas.y = y;
			animateAtlas.angle = angle;
			animateAtlas.alpha = alpha;
			animateAtlas.visible = visible;
			animateAtlas.flipX = flipX;
			animateAtlas.flipY = flipY;
			animateAtlas.antialiasing = antialiasing;
			animateAtlas.shader = shaderEnabled ? shader : null;
			animateAtlas.color = color;
			animateAtlas.colorTransform = colorTransform;
			animateAtlas.blend = blend;
		}
	}

	override public function draw():Void
	{
		if (animateAtlas != null)
		{
			copyAtlasValues();
			animateAtlas.draw();
		}
		else
		{
			super.draw();
		}
	}

	override function drawComplex(camera:FlxCamera):Void
	{
		_frame.prepareMatrix(_matrix, FlxFrameAngle.ANGLE_0, checkFlipX(), checkFlipY());
		_matrix.translate(-origin.x, -origin.y);
		_matrix.translate(-frameOffset.x, -frameOffset.y);
		if (scaledOffset)
			_matrix.translate(-offset.x, -offset.y);
		_matrix.scale(scale.x, scale.y);

		if (bakedRotationAngle <= 0)
		{
			updateTrig();

			if (angle != 0)
				_matrix.rotateWithTrig(_cosAngle, _sinAngle);
		}

		_point.add(origin.x, origin.y);
		_matrix.translate(_point.x, _point.y);

		if (isPixelPerfectRender(camera))
		{
			_matrix.tx = Math.floor(_matrix.tx);
			_matrix.ty = Math.floor(_matrix.ty);
		}

		camera.drawPixels(_frame, framePixels, _matrix, colorTransform, blend, antialiasing, shaderEnabled ? shader : null);
	}

	override public function destroy():Void
	{
		super.destroy();
		if (animateAtlas != null)
			animateAtlas = FlxDestroyUtil.destroy(animateAtlas);
	}
}
