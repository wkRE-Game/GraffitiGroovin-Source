package mobile;

import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxObject;
import flixel.FlxSprite;
import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxMath;
import openfl.display.BitmapData;
import openfl.display.Shape;
import openfl.utils.AssetType;

using StringTools;

/**
 * Always-on top-right Pause button overlay for gameplay.
 * Shown and clickable/tappable across ALL platforms (Windows + Android)
 * and ALL control modes (Touch Controls Off, Hitbox, Official).
 */
class PauseButtonOverlay extends FlxTypedGroup<FlxBasic>
{
	public var pauseBtn:FlxSprite;
	public var pauseCircle:FlxSprite = null;
	public var onPause:Void->Void;
	public var targetCamera:FlxCamera;
	public var shown:Bool = true;

	var _baseScaleX:Float = 1.0;
	var _baseScaleY:Float = 1.0;
	var _curScaleMult:Float = 1.0;
	var _hasAnim:Bool = false;
	var _hasHoldAnim:Bool = false;
	var _hasPressedAnim:Bool = false;

	var _lastWidth:Int = -1;
	var _lastHeight:Int = -1;

	#if !mobile
	var _lastMouseX:Int = -9999;
	var _lastMouseY:Int = -9999;
	var _mouseIdleTimer:Float = 0.0;
	#end

	public function new(cam:FlxCamera, ?onPause:Void->Void)
	{
		super();
		this.targetCamera = cam;
		this.onPause = onPause;

		buildPauseVisuals();
		reposition();
	}

	function buildPauseVisuals():Void
	{
		pauseBtn = new FlxSprite();
		var loaded:Bool = false;

		// 1. Primary custom asset: mobile/pause_btn (Sparrow atlas or static PNG)
		var hasPauseBtnPng:Bool = Paths.fileExists('images/mobile/pause_btn.png', AssetType.IMAGE, false, 'shared');
		var hasPauseBtnXml:Bool = Paths.fileExists('images/mobile/pause_btn.xml', AssetType.TEXT, false, 'shared');

		if (hasPauseBtnPng && hasPauseBtnXml)
		{
			var atlas:FlxAtlasFrames = Paths.getSparrowAtlas('mobile/pause_btn', 'shared');
			if (atlas != null && atlas.frames != null && atlas.frames.length > 0)
			{
				pauseBtn.frames = atlas;
				var idlePrefix:String = findPrefix(atlas, ['idle', 'pause_idle', 'pause idle', 'normal', 'pause']);
				var pressPrefix:String = findPrefix(atlas, ['pressed', 'press', 'confirm', 'hold', 'pause_press', 'pause press']);
				if (idlePrefix != null)
				{
					pauseBtn.animation.addByPrefix('idle', idlePrefix, 24, true);
					_hasAnim = true;
				}
				if (pressPrefix != null && pressPrefix != idlePrefix)
				{
					pauseBtn.animation.addByPrefix('pressed', pressPrefix, 24, false);
					_hasPressedAnim = true;
				}
				if (_hasAnim)
					pauseBtn.animation.play('idle');
				loaded = true;
			}
		}
		else if (hasPauseBtnPng)
		{
			var g:FlxGraphic = Paths.image('mobile/pause_btn', 'shared');
			if (g != null)
			{
				pauseBtn.loadGraphic(g);
				loaded = true;
			}
		}

		// 2. Fallback: PARevamped / V-Slice mobile/pauseButton + optional mobile/pauseCircle
		if (!loaded)
		{
			var hasVSlicePng:Bool = Paths.fileExists('images/mobile/pauseButton.png', AssetType.IMAGE, false, 'shared');
			var hasVSliceXml:Bool = Paths.fileExists('images/mobile/pauseButton.xml', AssetType.TEXT, false, 'shared');
			if (hasVSlicePng && hasVSliceXml)
			{
				if (Paths.fileExists('images/mobile/pauseCircle.png', AssetType.IMAGE, false, 'shared'))
				{
					var circleGraphic:FlxGraphic = Paths.image('mobile/pauseCircle', 'shared');
					if (circleGraphic != null)
					{
						pauseCircle = new FlxSprite();
						pauseCircle.loadGraphic(circleGraphic);
						pauseCircle.antialiasing = true;
						pauseCircle.scrollFactor.set();
						pauseCircle.alpha = 0.78;
						if (targetCamera != null)
							pauseCircle.cameras = [targetCamera];
						add(pauseCircle);
					}
				}

				var atlas:FlxAtlasFrames = Paths.getSparrowAtlas('mobile/pauseButton', 'shared');
				if (atlas != null && atlas.frames != null && atlas.frames.length > 0)
				{
					pauseBtn.frames = atlas;
					pauseBtn.animation.addByIndices('idle', 'pause', [0], '', 24, false);
					pauseBtn.animation.addByIndices('hold', 'pause', [5], '', 24, false);
					pauseBtn.animation.addByIndices('pressed', 'pause', [6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20], '', 24, false);
					if (pauseBtn.animation.exists('idle'))
					{
						pauseBtn.animation.play('idle');
						_hasAnim = true;
						_hasHoldAnim = pauseBtn.animation.exists('hold');
						_hasPressedAnim = pauseBtn.animation.exists('pressed');
					}
					loaded = true;
				}
			}
		}

		// 3. Procedural crisp Graffiti pause badge fallback (92x92)
		if (!loaded)
		{
			pauseBtn.loadGraphic(createProceduralPauseGraphic(92));
		}

		// Normalize rendered size to ~88-96px at 1280x720
		var maxDim:Float = Math.max(pauseBtn.frameWidth, pauseBtn.frameHeight);
		if (maxDim > 0)
		{
			var targetSize:Float = 90.0;
			var s:Float = (maxDim > 96 || maxDim < 68) ? (targetSize / maxDim) : 1.0;
			pauseBtn.scale.set(s, s);
			pauseBtn.updateHitbox();
		}
		_baseScaleX = pauseBtn.scale.x;
		_baseScaleY = pauseBtn.scale.y;

		if (pauseCircle != null && pauseCircle.frameWidth > 0)
		{
			var circleTarget:Float = Math.max(pauseBtn.width, pauseBtn.height) * 1.12;
			var cs:Float = circleTarget / Math.max(pauseCircle.frameWidth, pauseCircle.frameHeight);
			pauseCircle.scale.set(cs, cs);
			pauseCircle.updateHitbox();
		}

		pauseBtn.antialiasing = true;
		pauseBtn.scrollFactor.set();
		pauseBtn.alpha = 0.78;
		if (targetCamera != null)
			pauseBtn.cameras = [targetCamera];
		add(pauseBtn);
	}

	static function findPrefix(atlas:FlxAtlasFrames, candidates:Array<String>):String
	{
		if (atlas == null || atlas.frames == null)
			return null;

		var numSuffix:EReg = ~/\d+$/;

		// Pass 1: exact prefix match before trailing digits
		for (c in candidates)
		{
			var cLow:String = c.toLowerCase();
			for (f in atlas.frames)
			{
				if (f == null || f.name == null) continue;
				var stripped:String = numSuffix.replace(f.name, '').trim();
				if (stripped.toLowerCase() == cLow)
					return stripped;
			}
		}

		// Pass 2: prefix startsWith / contains match
		for (c in candidates)
		{
			var cLow:String = c.toLowerCase();
			for (f in atlas.frames)
			{
				if (f == null || f.name == null) continue;
				var stripped:String = numSuffix.replace(f.name, '').trim();
				if (stripped.toLowerCase().indexOf(cLow) != -1)
					return stripped;
			}
		}

		return null;
	}

	static function createProceduralPauseGraphic(size:Int):FlxGraphic
	{
		var shape:Shape = new Shape();
		var half:Float = size * 0.5;
		var radius:Float = half - 4;

		// Outer dark shadow rim
		shape.graphics.beginFill(0x0D0D16, 0.58);
		shape.graphics.lineStyle(4.5, 0x0A0A12, 0.92);
		shape.graphics.drawCircle(half, half, radius);
		shape.graphics.endFill();

		// Inner translucent white ring & soft fill
		shape.graphics.beginFill(0xFFFFFF, 0.22);
		shape.graphics.lineStyle(3.0, 0xFFFFFF, 0.92);
		shape.graphics.drawCircle(half, half, radius - 3);
		shape.graphics.endFill();

		// Two bold white vertical pause bars with crisp black outlines
		var barW:Float = size * 0.14;
		var barH:Float = size * 0.42;
		var gap:Float = size * 0.12;
		var barY:Float = half - barH * 0.5;
		var leftX:Float = half - gap * 0.5 - barW;
		var rightX:Float = half + gap * 0.5;

		shape.graphics.lineStyle(3.0, 0x0A0A12, 0.95);
		shape.graphics.beginFill(0xFFFFFF, 1.0);
		shape.graphics.drawRoundRect(leftX, barY, barW, barH, 6, 6);
		shape.graphics.drawRoundRect(rightX, barY, barW, barH, 6, 6);
		shape.graphics.endFill();

		var bmp:BitmapData = new BitmapData(size, size, true, 0);
		bmp.draw(shape, null, null, null, null, true);
		return FlxGraphic.fromBitmapData(bmp, false, null, false);
	}

	public function reposition():Void
	{
		_lastWidth = FlxG.width;
		_lastHeight = FlxG.height;

		if (pauseBtn != null)
		{
			pauseBtn.setPosition(FlxG.width - pauseBtn.width - 28, 24);
			if (pauseCircle != null)
			{
				pauseCircle.setPosition(
					pauseBtn.x + (pauseBtn.width - pauseCircle.width) * 0.5,
					pauseBtn.y + (pauseBtn.height - pauseCircle.height) * 0.5
				);
			}
		}
	}

	public function setShown(v:Bool):Void
	{
		shown = v;
		visible = v;
		active = v;
		if (pauseBtn != null)
			pauseBtn.visible = v;
		if (pauseCircle != null)
			pauseCircle.visible = v;
	}

	public function getIgnoreObjects():Array<FlxObject>
	{
		var list:Array<FlxObject> = [];
		if (pauseBtn != null)
			list.push(pauseBtn);
		if (pauseCircle != null)
			list.push(pauseCircle);
		return list;
	}

	public function overlapsPointer():Bool
	{
		if (!shown || !visible)
			return false;
		if (pauseBtn != null && pauseBtn.visible && TouchUtil.overlapsComplex(pauseBtn, targetCamera))
			return true;
		if (pauseCircle != null && pauseCircle.visible && TouchUtil.overlapsComplex(pauseCircle, targetCamera))
			return true;
		return false;
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);

		if (FlxG.width != _lastWidth || FlxG.height != _lastHeight)
			reposition();

		if (!shown || !visible || !active || pauseBtn == null)
			return;

		var hovered:Bool = overlapsPointer();
		var held:Bool = TouchUtil.isHeldOn(pauseBtn, targetCamera)
			|| (pauseCircle != null && TouchUtil.isHeldOn(pauseCircle, targetCamera));
		var tapped:Bool = TouchUtil.pressAction(pauseBtn, targetCamera)
			|| (pauseCircle != null && TouchUtil.pressAction(pauseCircle, targetCamera));

		#if !mobile
		if (FlxG.mouse != null)
		{
			var mx:Int = FlxG.mouse.screenX;
			var my:Int = FlxG.mouse.screenY;
			if (mx != _lastMouseX || my != _lastMouseY || FlxG.mouse.pressed || hovered)
			{
				_lastMouseX = mx;
				_lastMouseY = my;
				_mouseIdleTimer = 2.5;
				FlxG.mouse.visible = true;
			}
			else if (ClientPrefs.mobileControls)
			{
				FlxG.mouse.visible = true;
			}
			else if (_mouseIdleTimer > 0)
			{
				_mouseIdleTimer -= elapsed;
				if (_mouseIdleTimer <= 0)
					FlxG.mouse.visible = false;
			}
		}
		#end

		var targetScaleMult:Float = 1.0;
		var targetAlpha:Float = 0.78;

		if (tapped)
		{
			_curScaleMult = 0.92;
			targetScaleMult = 0.92;
			targetAlpha = 1.0;
			if (_hasPressedAnim)
				pauseBtn.animation.play('pressed', true);
		}
		else if (held)
		{
			targetScaleMult = 1.04;
			targetAlpha = 1.0;
			if (_hasHoldAnim)
				pauseBtn.animation.play('hold');
		}
		else if (hovered)
		{
			targetScaleMult = 1.06;
			targetAlpha = 0.96;
		}
		else
		{
			if (_hasAnim && (pauseBtn.animation.curAnim == null || pauseBtn.animation.curAnim.name != 'pressed' || pauseBtn.animation.curAnim.finished))
				pauseBtn.animation.play('idle');
		}

		var lerpAmt:Float = Math.min(1.0, elapsed * 16.0);
		_curScaleMult = FlxMath.lerp(_curScaleMult, targetScaleMult, lerpAmt);
		pauseBtn.scale.set(_baseScaleX * _curScaleMult, _baseScaleY * _curScaleMult);
		pauseBtn.alpha = FlxMath.lerp(pauseBtn.alpha, targetAlpha, lerpAmt);
		if (pauseCircle != null)
			pauseCircle.alpha = pauseBtn.alpha;

		if (tapped && onPause != null)
		{
			onPause();
		}
	}
}
