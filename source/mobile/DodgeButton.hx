package mobile;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxObject;
import flixel.FlxSprite;
import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.group.FlxSpriteGroup;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import openfl.display.BitmapData;
import openfl.display.Shape;
import openfl.utils.AssetType;

using StringTools;

/**
 * Official-mode centered Dodge button positioned between Down and Up strums.
 * Features a circular translucent white backdrop (`mobile/dodge_btn_bg`) and a centered
 * pure-white Skarlet bunny animated sprite (`mobile/dodge_bunny` Sparrow atlas: idle, dodge, attack)
 * that plays its dodge/attack animation IN ADVANCE as soon as BattleSystem begins a cue.
 */
class DodgeButton extends FlxSpriteGroup
{
	public static inline var CIRCLE_DIAMETER:Float = 164.0;
	public static inline var BUNNY_MAX_SIZE:Float = 132.0;

	public var bgCircle:FlxSprite;
	public var bgPressed:FlxSprite = null;
	public var bunny:FlxSprite;
	public var hitZone:FlxObject;

	public var pressed(default, null):Bool = false;
	public var justPressed(default, null):Bool = false;
	public var justReleased(default, null):Bool = false;

	public var onPress:Void->Void = null;
	public var onRelease:Void->Void = null;
	public var targetCamera:FlxCamera = null;
	public var ignoreZones:Array<FlxObject> = [];

	var _centerX:Float = 640;
	var _centerY:Float = 608;

	var _bgBaseScaleX:Float = 1.0;
	var _bgBaseScaleY:Float = 1.0;
	var _bgPressedBaseScaleX:Float = 1.0;
	var _bgPressedBaseScaleY:Float = 1.0;
	var _bunnyBaseScaleX:Float = 1.0;
	var _bunnyBaseScaleY:Float = 1.0;

	var _hasBunnyAtlas:Bool = false;
	var _hasDodgeAnim:Bool = false;
	var _hasAttackAnim:Bool = false;
	var _hasIdleAnim:Bool = false;

	var _cueActive:Bool = false;
	var _cueIsDodge:Bool = true;
	var _cueTimer:Float = 0.0;
	var _scalePunch:Float = 1.0;
	var _pressFlash:Float = 0.0;
	var _missDimTimer:Float = 0.0;

	var _tmpPoint:FlxPoint = FlxPoint.get();

	public function new(centerX:Float = 640, centerY:Float = 608, ?cam:FlxCamera)
	{
		// Keep group origin at (0, 0) so child coordinates stay exact in camera space
		super(0, 0);
		this._centerX = centerX;
		this._centerY = centerY;
		this.targetCamera = cam;
		this.scrollFactor.set();

		buildBackground();
		buildBunny();

		hitZone = new FlxObject(centerX - 110, 470, 220, 250);
		hitZone.scrollFactor.set();
		if (targetCamera != null)
		{
			hitZone.cameras = [targetCamera];
			this.cameras = [targetCamera];
		}

		setCenter(centerX, centerY);
		resetToIdle();
	}

	function buildBackground():Void
	{
		bgCircle = new FlxSprite();
		var bgLoaded:Bool = false;

		if (Paths.fileExists('images/mobile/dodge_btn_bg.png', AssetType.IMAGE, false, 'shared'))
		{
			var g:FlxGraphic = Paths.image('mobile/dodge_btn_bg', 'shared');
			if (g != null)
			{
				bgCircle.loadGraphic(g);
				bgLoaded = true;
			}
		}

		if (!bgLoaded)
		{
			bgCircle.loadGraphic(createProceduralCircleGraphic(Std.int(CIRCLE_DIAMETER), 0.34, 0.88));
		}

		var maxBg:Float = Math.max(bgCircle.frameWidth, bgCircle.frameHeight);
		var bgScale:Float = maxBg > 0 ? (CIRCLE_DIAMETER / maxBg) : 1.0;
		_bgBaseScaleX = bgScale;
		_bgBaseScaleY = bgScale;
		bgCircle.scale.set(bgScale, bgScale);
		bgCircle.origin.set(bgCircle.frameWidth * 0.5, bgCircle.frameHeight * 0.5);
		bgCircle.offset.set(0, 0);
		bgCircle.antialiasing = true;
		bgCircle.scrollFactor.set();
		if (targetCamera != null)
			bgCircle.cameras = [targetCamera];
		add(bgCircle);

		// Optional pressed backdrop variant if generated
		if (Paths.fileExists('images/mobile/dodge_btn_bg_pressed.png', AssetType.IMAGE, false, 'shared'))
		{
			var pg:FlxGraphic = Paths.image('mobile/dodge_btn_bg_pressed', 'shared');
			if (pg != null)
			{
				bgPressed = new FlxSprite();
				bgPressed.loadGraphic(pg);
				var maxP:Float = Math.max(bgPressed.frameWidth, bgPressed.frameHeight);
				var ps:Float = maxP > 0 ? (CIRCLE_DIAMETER / maxP) : 1.0;
				_bgPressedBaseScaleX = ps;
				_bgPressedBaseScaleY = ps;
				bgPressed.scale.set(ps, ps);
				bgPressed.origin.set(bgPressed.frameWidth * 0.5, bgPressed.frameHeight * 0.5);
				bgPressed.offset.set(0, 0);
				bgPressed.antialiasing = true;
				bgPressed.scrollFactor.set();
				bgPressed.alpha = 0.0;
				if (targetCamera != null)
					bgPressed.cameras = [targetCamera];
				add(bgPressed);
			}
		}
	}

	function buildBunny():Void
	{
		bunny = new FlxSprite();
		var hasAtlas:Bool = Paths.fileExists('images/mobile/dodge_bunny.png', AssetType.IMAGE, false, 'shared')
			&& Paths.fileExists('images/mobile/dodge_bunny.xml', AssetType.TEXT, false, 'shared');

		if (hasAtlas)
		{
			var atlas:FlxAtlasFrames = Paths.getSparrowAtlas('mobile/dodge_bunny', 'shared');
			if (atlas != null && atlas.frames != null && atlas.frames.length > 0)
			{
				bunny.frames = atlas;

				var idlePrefix:String = findAtlasPrefix(atlas, ['idle', 'bunny_idle', 'bunny idle', 'skarlet_idle', 'skarlet idle']);
				var dodgePrefix:String = findAtlasPrefix(atlas, ['dodge', 'pre_dodge', 'predodge', 'bunny_dodge', 'bunny dodge', 'skarlet_dodge', 'skarlet dodge']);
				var attackPrefix:String = findAtlasPrefix(atlas, ['attack', 'punch', 'pre_attack', 'preattack', 'bunny_attack', 'bunny attack', 'skarlet_attack', 'skarlet attack']);

				if (idlePrefix != null)
				{
					bunny.animation.addByPrefix('idle', idlePrefix, 24, true);
					_hasIdleAnim = bunny.animation.exists('idle');
				}
				if (dodgePrefix != null)
				{
					bunny.animation.addByPrefix('dodge', dodgePrefix, 24, true);
					_hasDodgeAnim = bunny.animation.exists('dodge');
				}
				if (attackPrefix != null)
				{
					bunny.animation.addByPrefix('attack', attackPrefix, 24, true);
					_hasAttackAnim = bunny.animation.exists('attack');
				}

				if (_hasIdleAnim)
					bunny.animation.play('idle', true);
				else if (_hasDodgeAnim)
					bunny.animation.play('dodge', true);
				else if (_hasAttackAnim)
					bunny.animation.play('attack', true);

				// Normalize scale from max atlas frame size:
				// If dodge_bunny's logical canvas matches bgCircle (e.g. both 220x220 with built-in circle padding),
				// scale 1:1 with CIRCLE_DIAMETER so Skarlet fills ~82% of the circle as designed.
				var maxDim:Float = 0;
				for (f in atlas.frames)
				{
					if (f == null || f.sourceSize == null) continue;
					if (f.sourceSize.x > maxDim) maxDim = f.sourceSize.x;
					if (f.sourceSize.y > maxDim) maxDim = f.sourceSize.y;
				}
				if (maxDim <= 0)
					maxDim = Math.max(bunny.frameWidth, bunny.frameHeight);
				var bgMaxDim:Float = bgCircle != null ? Math.max(bgCircle.frameWidth, bgCircle.frameHeight) : 0;
				var targetCanvas:Float = (bgMaxDim > 0 && Math.abs(maxDim - bgMaxDim) <= 4) ? CIRCLE_DIAMETER : BUNNY_MAX_SIZE;
				var bScale:Float = maxDim > 0 ? (targetCanvas / maxDim) : 1.0;
				_bunnyBaseScaleX = bScale;
				_bunnyBaseScaleY = bScale;
				_hasBunnyAtlas = true;
			}
		}

		if (!_hasBunnyAtlas)
		{
			bunny.loadGraphic(createProceduralBunnyGraphic(128));
			var maxDim:Float = Math.max(bunny.frameWidth, bunny.frameHeight);
			var bScale:Float = maxDim > 0 ? (BUNNY_MAX_SIZE / maxDim) : 1.0;
			_bunnyBaseScaleX = bScale;
			_bunnyBaseScaleY = bScale;
		}

		bunny.color = 0xFFFFFFFF;
		bunny.antialiasing = true;
		bunny.scrollFactor.set();
		if (targetCamera != null)
			bunny.cameras = [targetCamera];
		add(bunny);
	}

	static function findAtlasPrefix(atlas:FlxAtlasFrames, candidates:Array<String>):String
	{
		if (atlas == null || atlas.frames == null)
			return null;

		var trailingDigits:EReg = ~/\d+$/;

		// Pass 1: exact prefix match before trailing digits
		for (c in candidates)
		{
			var cLow:String = c.toLowerCase();
			for (f in atlas.frames)
			{
				if (f == null || f.name == null) continue;
				var prefix:String = trailingDigits.replace(f.name, '').trim();
				if (prefix.toLowerCase() == cLow)
					return prefix;
			}
		}

		// Pass 2: prefix starts with candidate
		for (c in candidates)
		{
			var cLow:String = c.toLowerCase();
			for (f in atlas.frames)
			{
				if (f == null || f.name == null) continue;
				var prefix:String = trailingDigits.replace(f.name, '').trim();
				if (prefix.toLowerCase().startsWith(cLow))
					return prefix;
			}
		}

		// Pass 3: substring match
		for (c in candidates)
		{
			var cLow:String = c.toLowerCase();
			for (f in atlas.frames)
			{
				if (f == null || f.name == null) continue;
				var prefix:String = trailingDigits.replace(f.name, '').trim();
				if (prefix.toLowerCase().indexOf(cLow) != -1)
					return prefix;
			}
		}

		return null;
	}

	static function createProceduralCircleGraphic(diameter:Int, fillAlpha:Float, borderAlpha:Float):FlxGraphic
	{
		var shape:Shape = new Shape();
		var half:Float = diameter * 0.5;
		var radius:Float = half - 4;

		shape.graphics.beginFill(0xFFFFFF, fillAlpha);
		shape.graphics.lineStyle(4.0, 0xFFFFFF, borderAlpha);
		shape.graphics.drawCircle(half, half, radius);
		shape.graphics.endFill();

		var bmp:BitmapData = new BitmapData(diameter, diameter, true, 0);
		bmp.draw(shape, null, null, null, null, true);
		return FlxGraphic.fromBitmapData(bmp, false, null, false);
	}

	static function createProceduralBunnyGraphic(size:Int):FlxGraphic
	{
		var shape:Shape = new Shape();
		var cx:Float = size * 0.5;
		var cy:Float = size * 0.62;

		shape.graphics.beginFill(0xFFFFFF, 1.0);
		// Left & right stylized bunny ears
		shape.graphics.drawEllipse(cx - 26, size * 0.12, 18, 52);
		shape.graphics.drawEllipse(cx + 8, size * 0.12, 18, 52);
		// Bunny head silhouette
		shape.graphics.drawEllipse(cx - 32, cy - 26, 64, 52);
		// Shoulders
		shape.graphics.drawRoundRect(cx - 24, cy + 16, 48, 22, 16, 16);
		shape.graphics.endFill();

		var bmp:BitmapData = new BitmapData(size, size, true, 0);
		bmp.draw(shape, null, null, null, null, true);
		return FlxGraphic.fromBitmapData(bmp, false, null, false);
	}

	public function setCenter(cx:Float, cy:Float):Void
	{
		_centerX = cx;
		_centerY = cy;
		syncSpriteCenters();

		if (hitZone != null)
		{
			var hzW:Float = 220;
			var hzTop:Float = Math.max(0, Math.min(470, cy - 138));
			var hzH:Float = Math.max(220, FlxG.height - hzTop);
			hitZone.setPosition(cx - hzW * 0.5, hzTop);
			hitZone.setSize(hzW, hzH);
		}
	}

	inline function syncSpriteCenters():Void
	{
		if (bgCircle != null)
		{
			bgCircle.origin.set(bgCircle.frameWidth * 0.5, bgCircle.frameHeight * 0.5);
			bgCircle.offset.set(0, 0);
			bgCircle.x = _centerX - bgCircle.frameWidth * 0.5;
			bgCircle.y = _centerY - bgCircle.frameHeight * 0.5;
		}
		if (bgPressed != null)
		{
			bgPressed.origin.set(bgPressed.frameWidth * 0.5, bgPressed.frameHeight * 0.5);
			bgPressed.offset.set(0, 0);
			bgPressed.x = _centerX - bgPressed.frameWidth * 0.5;
			bgPressed.y = _centerY - bgPressed.frameHeight * 0.5;
		}
		if (bunny != null)
		{
			bunny.origin.set(bunny.frameWidth * 0.5, bunny.frameHeight * 0.5);
			bunny.offset.set(0, 0);
			bunny.x = _centerX - bunny.frameWidth * 0.5;
			bunny.y = _centerY - bunny.frameHeight * 0.5;
		}
	}

	/**
	 * Called IN ADVANCE on BattleState.INTRO when Mora attacks (player must Dodge).
	 * Immediately switches the pure-white bunny to its dodge animation!
	 */
	public function cueDodge():Void
	{
		_cueActive = true;
		_cueIsDodge = true;
		_cueTimer = 0.0;
		_missDimTimer = 0.0;
		_scalePunch = 1.09;
		if (_hasDodgeAnim && bunny != null)
			bunny.animation.play('dodge', true);
	}

	/**
	 * Called IN ADVANCE on BattleState.INTRO when Skarlet attacks (player must Attack).
	 * Immediately switches the pure-white bunny to its attack animation!
	 */
	public function cueAttack():Void
	{
		_cueActive = true;
		_cueIsDodge = false;
		_cueTimer = 0.0;
		_missDimTimer = 0.0;
		_scalePunch = 1.09;
		if (_hasAttackAnim && bunny != null)
			bunny.animation.play('attack', true);
	}

	/**
	 * Reinforces beat pulse on BattleState.ONE / BattleState.TWO while keeping the advance animation playing.
	 */
	public function beatPulse():Void
	{
		_scalePunch = Math.max(_scalePunch, 1.07);
		if (_cueActive && bunny != null)
		{
			var wantAnim:String = _cueIsDodge ? 'dodge' : 'attack';
			if (bunny.animation.exists(wantAnim) && (bunny.animation.curAnim == null || bunny.animation.curAnim.name != wantAnim))
				bunny.animation.play(wantAnim, true);
		}
	}

	/**
	 * Called on BattleState.CONFIRM ("PRESS NOW!") for crisp peak brightness & scale pop.
	 */
	public function cuePulseUrgent():Void
	{
		_cueActive = true;
		_scalePunch = 1.15;
		_pressFlash = 1.0;
	}

	/**
	 * Visual feedback on BattleState.GOOD / BattleState.MISS.
	 */
	public function cueResult(success:Bool):Void
	{
		_cueActive = false;
		if (success)
		{
			_scalePunch = 1.14;
			_pressFlash = 0.9;
		}
		else
		{
			_missDimTimer = 0.28;
		}
	}

	/**
	 * Returns button to resting idle bunny pose & controlsAlpha-weighted opacity.
	 */
	public function resetToIdle():Void
	{
		_cueActive = false;
		_cueTimer = 0.0;
		_missDimTimer = 0.0;
		if (_hasIdleAnim && bunny != null)
			bunny.animation.play('idle', true);
	}

	public function forceRelease():Void
	{
		if (pressed)
		{
			pressed = false;
			justReleased = true;
			if (onRelease != null)
				onRelease();
		}
	}

	function isInIgnoreZone(worldX:Float, worldY:Float, cam:FlxCamera):Bool
	{
		if (ignoreZones == null || ignoreZones.length == 0)
			return false;
		var pt:FlxPoint = FlxPoint.get(worldX, worldY);
		for (obj in ignoreZones)
		{
			if (obj == null || !obj.exists || !obj.visible)
				continue;
			var objCam:FlxCamera = obj.camera != null ? obj.camera : cam;
			if (objCam != null && obj.overlapsPoint(pt, true, objCam))
			{
				pt.put();
				return true;
			}
		}
		pt.put();
		return false;
	}

	function checkPointerOverlap():Bool
	{
		if (hitZone == null)
			return false;
		var cam:FlxCamera = targetCamera != null ? targetCamera : camera;

		#if !FLX_NO_TOUCH
		if (FlxG.touches != null && FlxG.touches.list != null)
		{
			for (t in FlxG.touches.list)
			{
				if (t == null || !t.pressed)
					continue;
				var wp:FlxPoint = t.getWorldPosition(cam, _tmpPoint);
				if (isInIgnoreZone(wp.x, wp.y, cam))
					continue;
				if (hitZone.overlapsPoint(wp, true, cam))
					return true;
			}
		}
		#end

		#if !mobile
		if (FlxG.mouse != null && FlxG.mouse.pressed)
		{
			var wp:FlxPoint = FlxG.mouse.getWorldPosition(cam, _tmpPoint);
			if (!isInIgnoreZone(wp.x, wp.y, cam) && hitZone.overlapsPoint(wp, true, cam))
				return true;
		}
		#end

		return false;
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);

		justPressed = false;
		justReleased = false;

		if (!visible || !active)
		{
			if (pressed)
				forceRelease();
			return;
		}

		var isOver:Bool = checkPointerOverlap();
		if (isOver && !pressed)
		{
			pressed = true;
			justPressed = true;
			_pressFlash = 1.0;
			_scalePunch = 1.12;
			if (onPress != null)
				onPress();
		}
		else if (!isOver && pressed)
		{
			pressed = false;
			justReleased = true;
			if (onRelease != null)
				onRelease();
		}

		// Visual animation & feedback update
		var lerpAmt:Float = Math.min(1.0, elapsed * 14.0);
		_scalePunch = FlxMath.lerp(_scalePunch, 1.0, lerpAmt);
		if (_pressFlash > 0)
			_pressFlash = Math.max(0.0, _pressFlash - elapsed * 4.2);
		if (_missDimTimer > 0)
			_missDimTimer = Math.max(0.0, _missDimTimer - elapsed);

		var baseAlpha:Float = Math.max(0.55, ClientPrefs.controlsAlpha);
		var targetBgAlpha:Float = baseAlpha;

		if (_cueActive)
		{
			_cueTimer += elapsed;
			targetBgAlpha = 0.65 + 0.30 * (0.5 + 0.5 * Math.sin(_cueTimer * 10.5));
		}

		if (pressed || _pressFlash > 0)
			targetBgAlpha = Math.max(targetBgAlpha, FlxMath.lerp(baseAlpha, 1.0, pressed ? 1.0 : _pressFlash));

		if (_missDimTimer > 0)
			targetBgAlpha = 0.36;

		if (bgCircle != null)
		{
			bgCircle.alpha = FlxMath.lerp(bgCircle.alpha, targetBgAlpha, Math.min(1.0, elapsed * 18.0));
			bgCircle.scale.set(_bgBaseScaleX * _scalePunch, _bgBaseScaleY * _scalePunch);
		}
		if (bgPressed != null)
		{
			var pAlpha:Float = pressed ? 1.0 : _pressFlash;
			bgPressed.alpha = pAlpha;
			bgPressed.scale.set(_bgPressedBaseScaleX * _scalePunch, _bgPressedBaseScaleY * _scalePunch);
		}
		if (bunny != null)
		{
			var bunnyAlpha:Float = _missDimTimer > 0 ? 0.55 : Math.max(0.88, targetBgAlpha);
			bunny.alpha = FlxMath.lerp(bunny.alpha, bunnyAlpha, Math.min(1.0, elapsed * 18.0));
			bunny.scale.set(_bunnyBaseScaleX * _scalePunch, _bunnyBaseScaleY * _scalePunch);
		}

		syncSpriteCenters();
	}

	override public function destroy():Void
	{
		if (_tmpPoint != null)
		{
			_tmpPoint.put();
			_tmpPoint = null;
		}
		if (hitZone != null)
		{
			hitZone.destroy();
			hitZone = null;
		}
		ignoreZones = null;
		super.destroy();
	}
}
