package mobile;

import BattleState;
import StrumNote;
import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxObject;
import flixel.FlxSprite;
import flixel.graphics.FlxGraphic;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import openfl.display.BitmapData;
import openfl.display.Shape;
import openfl.geom.Matrix;

using StringTools;

/**
 * Unified gameplay touch manager supporting both:
 *  - 'Hitbox': 4 vertical lanes + optional Top (y=0..180) or Bottom (y=540..720) horizontal Dodge bar,
 *              with Gradient / No Gradient / No Gradient (Old) / Hidden styles and dynamic arrowHSV colors.
 *  - 'Official': 4 forgiving bottom touch zones synced to playerStrums + centered pure-white bunny DodgeButton.
 * Supports simultaneous multi-touch (FlxG.touches) and desktop mouse testing (FlxG.mouse when !mobile).
 */
class MobileHitbox extends FlxTypedGroup<FlxBasic>
{
	static final DEFAULT_LANE_COLORS:Array<FlxColor> = [
		0xFFC24B99, // Left (purple)
		0xFF00FFFF, // Down (cyan)
		0xFF12FA05, // Up (green)
		0xFFF9393F  // Right (red)
	];

	public var layoutMode:String; // 'Official' | 'Hitbox'
	public var showDodge:Bool;
	public var dodgeButton:DodgeButton = null;

	public var onLaneDown:Int->Void = null;
	public var onLaneUp:Int->Void = null;
	public var onDodgeDown:Void->Void = null;

	public var dodgePressed(default, null):Bool = false;
	public var dodgeJustPressed(default, null):Bool = false;
	public var dodgeJustReleased(default, null):Bool = false;

	public var targetCamera:FlxCamera = null;

	var _laneHints:Array<FlxSprite> = [];
	var _lanePressed:Array<Bool> = [false, false, false, false];
	var _laneJustPressed:Array<Bool> = [false, false, false, false];
	var _laneJustReleased:Array<Bool> = [false, false, false, false];

	var _dodgeHint:FlxSprite = null;
	var _dodgeLabel:FlxText = null;
	var _hitboxCueActive:Bool = false;
	var _hitboxCueIsDodge:Bool = true;
	var _hitboxCueUrgent:Bool = false;
	var _hitboxCueTimer:Float = 0.0;
	var _hitboxCuePulse:Float = 0.0;

	var _ignoreZones:Array<FlxObject> = [];
	var _activePointers:Array<FlxPoint> = [];

	var _layoutWidth:Int = 0;
	var _layoutHeight:Int = 0;

	public function new(layout:String, showDodge:Bool, ?cam:FlxCamera)
	{
		super();
		this.layoutMode = (layout != null && layout.toLowerCase() == 'official') ? 'Official' : 'Hitbox';
		this.showDodge = showDodge;
		this.targetCamera = cam;

		buildLayout();
	}

	inline function isOfficial():Bool
	{
		return layoutMode == 'Official';
	}

	inline function isHitboxHidden():Bool
	{
		return ClientPrefs.hitboxStyle == 'Hidden';
	}

	inline function getHitboxIdleAlpha():Float
	{
		if (isHitboxHidden())
			return 0.00001;
		return Math.max(0.05, ClientPrefs.controlsAlpha * 0.16);
	}

	inline function getHitboxPressedAlpha():Float
	{
		if (isHitboxHidden())
			return 0.00001;
		return Math.max(0.18, ClientPrefs.controlsAlpha);
	}

	static function applyArrowHSV(base:FlxColor, idx:Int):FlxColor
	{
		if (!ClientPrefs.dynamicColors || ClientPrefs.arrowHSV == null || idx < 0 || idx >= ClientPrefs.arrowHSV.length)
			return base;
		var hsv:Array<Int> = ClientPrefs.arrowHSV[idx];
		if (hsv == null || hsv.length < 3 || (hsv[0] == 0 && hsv[1] == 0 && hsv[2] == 0))
			return base;

		var h:Float = (base.hue + hsv[0]) % 360;
		if (h < 0)
			h += 360;
		var s:Float = FlxMath.bound(base.saturation + hsv[1] / 100.0, 0.0, 1.0);
		var b:Float = FlxMath.bound(base.brightness + hsv[2] / 100.0, 0.0, 1.0);
		return FlxColor.fromHSB(h, s, b, 1.0);
	}

	function buildLayout():Void
	{
		_layoutWidth = FlxG.width;
		_layoutHeight = FlxG.height;

		var W:Int = _layoutWidth;
		var H:Int = _layoutHeight;

		if (isOfficial())
		{
			var zoneY:Float = Math.max(0, H - 290);
			var zoneH:Float = H - zoneY;

			if (showDodge)
			{
				// Exact non-overlapping zones matching Section 5.2 on 1280x720
				var scaleX:Float = W / 1280.0;
				var x0:Float = 0;
				var w0:Float = Math.round(269 * scaleX);
				var x1:Float = w0;
				var w1:Float = Math.round(261 * scaleX);
				var dodgeLeft:Float = x1 + w1;
				var dodgeW:Float = Math.round(220 * scaleX);
				var x2:Float = dodgeLeft + dodgeW;
				var w2:Float = Math.round(261 * scaleX);
				var x3:Float = x2 + w2;
				var w3:Float = Math.max(1, W - x3);

				var xs:Array<Float> = [x0, x1, x2, x3];
				var ws:Array<Float> = [w0, w1, w2, w3];

				for (i in 0...4)
				{
					var hint:FlxSprite = createOfficialZone(xs[i], zoneY, ws[i], zoneH);
					_laneHints.push(hint);
					add(hint);
				}

				var dodgeCenterX:Float = W * 0.5;
				var dodgeCenterY:Float = (H - 175) + 63; // 608 on 720p
				dodgeButton = new DodgeButton(dodgeCenterX, dodgeCenterY, targetCamera);
				dodgeButton.ignoreZones = _ignoreZones;
				add(dodgeButton);
			}
			else
			{
				var qW:Float = W / 4.0;
				for (i in 0...4)
				{
					var hint:FlxSprite = createOfficialZone(i * qW, zoneY, qW, zoneH);
					_laneHints.push(hint);
					add(hint);
				}
			}
		}
		else
		{
			// Hitbox layout (4 vertical lanes + optional Top or Bottom horizontal Dodge bar)
			var laneW:Int = Math.ceil(W / 4);
			var barH:Int = Std.int(H / 4);
			var laneH:Int = showDodge ? (H - barH) : H;
			var dodgeAtTop:Bool = showDodge && (ClientPrefs.hitboxDodgePos == 'Top');
			var laneY:Int = dodgeAtTop ? barH : 0;
			var dodgeY:Int = dodgeAtTop ? 0 : laneH;

			for (i in 0...4)
			{
				var col:FlxColor = applyArrowHSV(DEFAULT_LANE_COLORS[i], i);
				var w:Int = (i == 3) ? Std.int(Math.max(1, W - laneW * 3)) : laneW;
				var hint:FlxSprite = createHitboxHint(i * laneW, laneY, w, laneH, col);
				_laneHints.push(hint);
				add(hint);
			}

			if (showDodge)
			{
				_dodgeHint = createHitboxHint(0, dodgeY, W, barH, FlxColor.WHITE);
				add(_dodgeHint);

				_dodgeLabel = new FlxText(0, dodgeY + barH * 0.5 - 20, W, 'DODGE', 34);
				_dodgeLabel.setFormat(Paths.font('vcr.ttf'), 34, FlxColor.WHITE, FlxTextAlign.CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
				_dodgeLabel.borderSize = 2.5;
				_dodgeLabel.scrollFactor.set();
				_dodgeLabel.alpha = isHitboxHidden() ? 0.00001 : Math.max(0.22, ClientPrefs.controlsAlpha * 0.45);
				if (targetCamera != null)
					_dodgeLabel.cameras = [targetCamera];
				add(_dodgeLabel);
			}
		}
	}

	function createOfficialZone(x:Float, y:Float, w:Float, h:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y);
		spr.makeGraphic(1, 1, FlxColor.TRANSPARENT);
		spr.setSize(Math.max(1, w), Math.max(1, h));
		spr.scrollFactor.set();
		spr.visible = false;
		spr.active = true;
		if (targetCamera != null)
			spr.cameras = [targetCamera];
		return spr;
	}

	function createHitboxHint(x:Float, y:Float, width:Int, height:Int, color:FlxColor):FlxSprite
	{
		var hint:FlxSprite = new FlxSprite(x, y);
		var w:Int = Std.int(Math.max(1, width));
		var h:Int = Std.int(Math.max(1, height));

		if (isHitboxHidden())
		{
			hint.makeGraphic(1, 1, FlxColor.TRANSPARENT);
			hint.setSize(w, h);
			hint.alpha = 0.00001;
		}
		else
		{
			hint.loadGraphic(createHintGraphic(w, h, ClientPrefs.hitboxStyle));
			hint.color = color;
			hint.alpha = getHitboxIdleAlpha();
		}

		hint.scrollFactor.set();
		hint.immovable = true;
		hint.solid = false;
		hint.moves = false;
		if (targetCamera != null)
			hint.cameras = [targetCamera];
		return hint;
	}

	static function createHintGraphic(width:Int, height:Int, style:String):FlxGraphic
	{
		var shape:Shape = new Shape();
		var matrix:Matrix = new Matrix();
		matrix.createGradientBox(width, height, 0, 0, 0);

		if (style == 'No Gradient')
		{
			shape.graphics.beginGradientFill(RADIAL, [0xFFFFFF, 0xFFFFFF], [0.0, 1.0], [60, 255], matrix, PAD, RGB, 0);
			shape.graphics.drawRect(0, 0, width, height);
			shape.graphics.endFill();
		}
		else if (style == 'No Gradient (Old)')
		{
			shape.graphics.beginFill(0xFFFFFF, 0.35);
			shape.graphics.lineStyle(10, 0xFFFFFF, 1.0);
			shape.graphics.drawRect(5, 5, Math.max(1, width - 10), Math.max(1, height - 10));
			shape.graphics.endFill();
		}
		else // 'Gradient' (default)
		{
			shape.graphics.lineStyle(3, 0xFFFFFF, 1.0);
			shape.graphics.drawRect(1.5, 1.5, Math.max(1, width - 3), Math.max(1, height - 3));
			shape.graphics.lineStyle(0, 0, 0);
			shape.graphics.beginGradientFill(RADIAL, [0xFFFFFF, 0xFFFFFF], [0.95, 0.0], [0, 255], matrix, PAD, RGB, 0);
			shape.graphics.drawRect(3, 3, Math.max(1, width - 6), Math.max(1, height - 6));
			shape.graphics.endFill();
		}

		var bmp:BitmapData = new BitmapData(width, height, true, 0);
		bmp.draw(shape, null, null, null, null, true);
		return FlxGraphic.fromBitmapData(bmp, false, null, false);
	}

	function rebuildForResize():Void
	{
		_layoutWidth = FlxG.width;
		_layoutHeight = FlxG.height;

		var W:Int = _layoutWidth;
		var H:Int = _layoutHeight;

		if (isOfficial())
		{
			var zoneY:Float = Math.max(0, H - 290);
			var zoneH:Float = H - zoneY;

			if (showDodge && dodgeButton != null)
			{
				var scaleX:Float = W / 1280.0;
				var w0:Float = Math.round(269 * scaleX);
				var w1:Float = Math.round(261 * scaleX);
				var dodgeW:Float = Math.round(220 * scaleX);
				var x2:Float = w0 + w1 + dodgeW;
				var w2:Float = Math.round(261 * scaleX);
				var x3:Float = x2 + w2;
				var w3:Float = Math.max(1, W - x3);

				var xs:Array<Float> = [0, w0, x2, x3];
				var ws:Array<Float> = [w0, w1, w2, w3];
				for (i in 0..._laneHints.length)
				{
					if (_laneHints[i] != null)
					{
						_laneHints[i].setPosition(xs[i], zoneY);
						_laneHints[i].setSize(ws[i], zoneH);
					}
				}
				dodgeButton.setCenter(W * 0.5, (H - 175) + 63);
			}
			else
			{
				var qW:Float = W / 4.0;
				for (i in 0..._laneHints.length)
				{
					if (_laneHints[i] != null)
					{
						_laneHints[i].setPosition(i * qW, zoneY);
						_laneHints[i].setSize(qW, zoneH);
					}
				}
			}
		}
		else
		{
			var laneW:Int = Math.ceil(W / 4);
			var barH:Int = Std.int(H / 4);
			var laneH:Int = showDodge ? (H - barH) : H;
			var dodgeAtTop:Bool = showDodge && (ClientPrefs.hitboxDodgePos == 'Top');
			var laneY:Int = dodgeAtTop ? barH : 0;
			var dodgeY:Int = dodgeAtTop ? 0 : laneH;

			for (i in 0..._laneHints.length)
			{
				var h:FlxSprite = _laneHints[i];
				if (h == null) continue;
				var w:Int = (i == 3) ? Std.int(Math.max(1, W - laneW * 3)) : laneW;
				h.setPosition(i * laneW, laneY);
				if (isHitboxHidden())
					h.setSize(w, laneH);
				else
					h.loadGraphic(createHintGraphic(w, laneH, ClientPrefs.hitboxStyle));
			}

			if (_dodgeHint != null)
			{
				_dodgeHint.setPosition(0, dodgeY);
				if (isHitboxHidden())
					_dodgeHint.setSize(W, barH);
				else
					_dodgeHint.loadGraphic(createHintGraphic(W, barH, ClientPrefs.hitboxStyle));
			}
			if (_dodgeLabel != null)
			{
				_dodgeLabel.fieldWidth = W;
				_dodgeLabel.setPosition(0, dodgeY + barH * 0.5 - _dodgeLabel.height * 0.5);
			}
		}
	}

	public function isLanePressed(i:Int):Bool
	{
		return (i >= 0 && i < _lanePressed.length) ? _lanePressed[i] : false;
	}

	public function isLaneJustPressed(i:Int):Bool
	{
		return (i >= 0 && i < _laneJustPressed.length) ? _laneJustPressed[i] : false;
	}

	public function isLaneJustReleased(i:Int):Bool
	{
		return (i >= 0 && i < _laneJustReleased.length) ? _laneJustReleased[i] : false;
	}

	public function addIgnoreZone(obj:FlxObject):Void
	{
		if (obj != null && !_ignoreZones.contains(obj))
		{
			_ignoreZones.push(obj);
		}
	}

	public function clearIgnoreZones():Void
	{
		_ignoreZones.resize(0);
	}

	/**
	 * Syncs Official-mode touch zones to match playerStrums dynamically without ever overlapping dodgeButton.hitZone.
	 */
	public function followReceptors(strums:Array<StrumNote>):Void
	{
		if (!isOfficial() || strums == null || strums.length < 4 || _laneHints.length < 4)
			return;

		var cx:Array<Float> = [];
		var cy:Array<Float> = [];
		var minY:Float = FlxG.height;

		for (i in 0...4)
		{
			var s:StrumNote = strums[i];
			if (s == null || !s.exists)
				return;
			cx.push(s.x + s.width * 0.5);
			cy.push(s.y + s.height * 0.5);
			if (s.y < minY)
				minY = s.y;
		}

		// Ensure strums are ordered left-to-right before partitioning
		if (cx[0] >= cx[1] || cx[1] >= cx[2] || cx[2] >= cx[3])
			return;

		var zoneTop:Float = Math.max(0, Math.min(430, minY - 115));
		var zoneHeight:Float = Math.max(160, FlxG.height - zoneTop);

		if (dodgeButton != null && showDodge)
		{
			var midCenterX:Float = (cx[1] + cx[2]) * 0.5;
			var midCenterY:Float = (cy[1] + cy[2]) * 0.5;
			dodgeButton.setCenter(midCenterX, midCenterY);

			var dodgeLeft:Float = dodgeButton.hitZone.x;
			var dodgeRight:Float = dodgeButton.hitZone.x + dodgeButton.hitZone.width;
			var mid01:Float = (cx[0] + cx[1]) * 0.5;
			var mid23:Float = (cx[2] + cx[3]) * 0.5;

			var l1Right:Float = Math.max(mid01 + 10, dodgeLeft);
			var l2Left:Float = Math.min(mid23 - 10, dodgeRight);

			_laneHints[0].setPosition(0, zoneTop);
			_laneHints[0].setSize(Math.max(1, mid01), zoneHeight);

			_laneHints[1].setPosition(mid01, zoneTop);
			_laneHints[1].setSize(Math.max(1, l1Right - mid01), zoneHeight);

			_laneHints[2].setPosition(l2Left, zoneTop);
			_laneHints[2].setSize(Math.max(1, mid23 - l2Left), zoneHeight);

			_laneHints[3].setPosition(mid23, zoneTop);
			_laneHints[3].setSize(Math.max(1, FlxG.width - mid23), zoneHeight);
		}
		else
		{
			var mid01:Float = (cx[0] + cx[1]) * 0.5;
			var mid12:Float = (cx[1] + cx[2]) * 0.5;
			var mid23:Float = (cx[2] + cx[3]) * 0.5;

			_laneHints[0].setPosition(0, zoneTop);
			_laneHints[0].setSize(Math.max(1, mid01), zoneHeight);

			_laneHints[1].setPosition(mid01, zoneTop);
			_laneHints[1].setSize(Math.max(1, mid12 - mid01), zoneHeight);

			_laneHints[2].setPosition(mid12, zoneTop);
			_laneHints[2].setSize(Math.max(1, mid23 - mid12), zoneHeight);

			_laneHints[3].setPosition(mid23, zoneTop);
			_laneHints[3].setSize(Math.max(1, FlxG.width - mid23), zoneHeight);
		}
	}

	/**
	 * Hook invoked by BattleSystem on every phase transition.
	 * Plays pure-white bunny dodge/attack animations IN ADVANCE on INTRO, pulses on ONE/TWO/CONFIRM,
	 * and provides clear cue feedback in Hitbox mode as well.
	 */
	public function triggerBattleCue(state:BattleState, isDodge:Bool):Void
	{
		if (dodgeButton != null)
		{
			switch (state)
			{
				case INTRO:
					if (isDodge)
						dodgeButton.cueDodge();
					else
						dodgeButton.cueAttack();
				case ONE | TWO:
					dodgeButton.beatPulse();
				case CONFIRM:
					dodgeButton.cuePulseUrgent();
				case GOOD:
					dodgeButton.cueResult(true);
				case MISS:
					dodgeButton.cueResult(false);
				case NOT_IN_BATTLE:
					dodgeButton.resetToIdle();
			}
		}

		if (_dodgeHint != null)
		{
			switch (state)
			{
				case INTRO:
					_hitboxCueActive = true;
					_hitboxCueIsDodge = isDodge;
					_hitboxCueUrgent = false;
					_hitboxCueTimer = 0.0;
					_hitboxCuePulse = 0.85;
					if (_dodgeLabel != null)
						_dodgeLabel.text = isDodge ? 'DODGE!' : 'ATTACK!';
				case ONE | TWO:
					_hitboxCueActive = true;
					_hitboxCueIsDodge = isDodge;
					_hitboxCuePulse = 0.9;
					if (_dodgeLabel != null)
						_dodgeLabel.text = isDodge ? 'DODGE!' : 'ATTACK!';
				case CONFIRM:
					_hitboxCueActive = true;
					_hitboxCueIsDodge = isDodge;
					_hitboxCueUrgent = true;
					_hitboxCuePulse = 1.0;
					if (_dodgeLabel != null)
						_dodgeLabel.text = isDodge ? 'DODGE NOW!' : 'ATTACK NOW!';
				case GOOD | MISS | NOT_IN_BATTLE:
					_hitboxCueActive = false;
					_hitboxCueUrgent = false;
					_hitboxCuePulse = 0.0;
					if (_dodgeLabel != null)
						_dodgeLabel.text = 'DODGE';
			}
		}
	}

	/**
	 * Forces all lanes and dodge released immediately (call on pause, cutscenes, or song end).
	 */
	public function releaseAll():Void
	{
		for (i in 0...4)
		{
			if (_lanePressed[i])
			{
				_lanePressed[i] = false;
				_laneJustReleased[i] = true;
				if (onLaneUp != null)
					onLaneUp(i);
			}
			_laneJustPressed[i] = false;
		}

		if (dodgeButton != null)
			dodgeButton.forceRelease();

		if (dodgePressed)
		{
			dodgePressed = false;
			dodgeJustReleased = true;
		}
		dodgeJustPressed = false;
	}

	function isInIgnoreZone(pt:FlxPoint, cam:FlxCamera):Bool
	{
		if (_ignoreZones == null || _ignoreZones.length == 0)
			return false;
		for (obj in _ignoreZones)
		{
			if (obj == null || !obj.exists || !obj.visible)
				continue;
			if (Std.isOfType(obj, FlxSprite) && cast(obj, FlxSprite).alpha <= 0.001)
				continue;
			var objCam:FlxCamera = obj.camera != null ? obj.camera : cam;
			if (objCam != null && obj.overlapsPoint(pt, true, objCam))
				return true;
		}
		return false;
	}

	function collectActivePointers(cam:FlxCamera):Void
	{
		for (pt in _activePointers)
			pt.put();
		_activePointers.resize(0);

		#if !FLX_NO_TOUCH
		if (FlxG.touches != null && FlxG.touches.list != null)
		{
			for (t in FlxG.touches.list)
			{
				if (t == null || !t.pressed)
					continue;
				var wp:FlxPoint = t.getWorldPosition(cam, FlxPoint.get());
				if (isInIgnoreZone(wp, cam))
				{
					wp.put();
					continue;
				}
				_activePointers.push(wp);
			}
		}
		#end

		#if !mobile
		if (FlxG.mouse != null && FlxG.mouse.pressed)
		{
			var wp:FlxPoint = FlxG.mouse.getWorldPosition(cam, FlxPoint.get());
			if (isInIgnoreZone(wp, cam))
				wp.put();
			else
				_activePointers.push(wp);
		}
		#end
	}

	inline function rectContains(spr:FlxSprite, pt:FlxPoint, cam:FlxCamera):Bool
	{
		if (spr == null || pt == null)
			return false;
		var sx:Float = pt.x - (cam != null ? cam.scroll.x : 0);
		var sy:Float = pt.y - (cam != null ? cam.scroll.y : 0);
		return sx >= spr.x && sx <= spr.x + spr.width && sy >= spr.y && sy <= spr.y + spr.height;
	}

	override public function update(elapsed:Float):Void
	{
		if (FlxG.width != _layoutWidth || FlxG.height != _layoutHeight)
			rebuildForResize();

		for (i in 0...4)
		{
			_laneJustPressed[i] = false;
			_laneJustReleased[i] = false;
		}
		dodgeJustPressed = false;
		dodgeJustReleased = false;

		if (!visible || !active)
		{
			var anyHeld:Bool = dodgePressed;
			if (!anyHeld)
			{
				for (p in _lanePressed)
				{
					if (p)
					{
						anyHeld = true;
						break;
					}
				}
			}
			if (anyHeld)
				releaseAll();
			return;
		}

		// Update children (including DodgeButton in Official mode)
		super.update(elapsed);

		var cam:FlxCamera = targetCamera != null ? targetCamera : FlxG.camera;
		collectActivePointers(cam);

		// Sync DodgeButton state in Official mode
		if (dodgeButton != null && showDodge)
		{
			dodgePressed = dodgeButton.pressed;
			dodgeJustPressed = dodgeButton.justPressed;
			dodgeJustReleased = dodgeButton.justReleased;
			if (dodgeJustPressed && onDodgeDown != null)
				onDodgeDown();
		}

		// Update 4 note lanes (excluding DodgeButton hitZone in Official mode)
		var lerpAmt:Float = Math.min(1.0, elapsed * 20.0);
		for (i in 0...4)
		{
			var hint:FlxSprite = i < _laneHints.length ? _laneHints[i] : null;
			var nowPressed:Bool = false;

			if (hint != null)
			{
				for (pt in _activePointers)
				{
					if (dodgeButton != null && dodgeButton.visible && dodgeButton.hitZone != null && dodgeButton.hitZone.overlapsPoint(pt, true, cam))
						continue;
					if (rectContains(hint, pt, cam))
					{
						nowPressed = true;
						break;
					}
				}
			}

			if (nowPressed && !_lanePressed[i])
			{
				_lanePressed[i] = true;
				_laneJustPressed[i] = true;
				if (onLaneDown != null)
					onLaneDown(i);
			}
			else if (!nowPressed && _lanePressed[i])
			{
				_lanePressed[i] = false;
				_laneJustReleased[i] = true;
				if (onLaneUp != null)
					onLaneUp(i);
			}

			if (!isOfficial() && hint != null && !isHitboxHidden())
			{
				var targetAlpha:Float = _lanePressed[i] ? getHitboxPressedAlpha() : getHitboxIdleAlpha();
				hint.alpha = FlxMath.lerp(hint.alpha, targetAlpha, lerpAmt);
			}
		}

		// Update horizontal Dodge bar in Hitbox mode
		if (!isOfficial() && showDodge && _dodgeHint != null)
		{
			var nowDodge:Bool = false;
			for (pt in _activePointers)
			{
				if (rectContains(_dodgeHint, pt, cam))
				{
					nowDodge = true;
					break;
				}
			}

			if (nowDodge && !dodgePressed)
			{
				dodgePressed = true;
				dodgeJustPressed = true;
				if (onDodgeDown != null)
					onDodgeDown();
			}
			else if (!nowDodge && dodgePressed)
			{
				dodgePressed = false;
				dodgeJustReleased = true;
			}

			if (!isHitboxHidden())
			{
				var targetAlpha:Float = dodgePressed ? getHitboxPressedAlpha() : getHitboxIdleAlpha();
				var targetColor:FlxColor = FlxColor.WHITE;

				if (_hitboxCueActive)
				{
					_hitboxCueTimer += elapsed;
					if (_hitboxCuePulse > 0)
						_hitboxCuePulse = Math.max(0.0, _hitboxCuePulse - elapsed * 3.0);

					var wave:Float = 0.5 + 0.5 * Math.sin(_hitboxCueTimer * 12.0);
					var cueAlpha:Float = Math.min(0.95, ClientPrefs.controlsAlpha * (0.45 + 0.45 * wave) + (_hitboxCueUrgent ? 0.25 : 0.0));
					targetAlpha = Math.max(targetAlpha, cueAlpha);
					targetColor = _hitboxCueIsDodge ? 0xFFFF2A6D : 0xFFFFCC22;
				}

				_dodgeHint.color = targetColor;
				_dodgeHint.alpha = FlxMath.lerp(_dodgeHint.alpha, targetAlpha, lerpAmt);

				if (_dodgeLabel != null)
				{
					var lblAlpha:Float = _hitboxCueActive ? 0.96 : (dodgePressed ? 0.92 : Math.max(0.24, ClientPrefs.controlsAlpha * 0.48));
					_dodgeLabel.alpha = FlxMath.lerp(_dodgeLabel.alpha, lblAlpha, lerpAmt);
					_dodgeLabel.color = _hitboxCueActive ? (_hitboxCueIsDodge ? 0xFFFFB0C8 : 0xFFFFEE88) : FlxColor.WHITE;
				}
			}
		}
	}

	override public function destroy():Void
	{
		for (pt in _activePointers)
			pt.put();
		_activePointers = [];
		_ignoreZones = [];
		_laneHints = [];
		dodgeButton = null;
		_dodgeHint = null;
		_dodgeLabel = null;
		super.destroy();
	}
}
