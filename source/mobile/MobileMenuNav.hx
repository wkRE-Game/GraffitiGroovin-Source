package mobile;

import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.graphics.FlxGraphic;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import openfl.display.BitmapData;
import openfl.display.Shape;
import openfl.utils.AssetType;

using StringTools;

private class CustomPillEntry
{
	public var id:String;
	public var bg:FlxSprite;
	public var label:FlxText;
	public var justPressed:Bool = false;
	public var wantedVisible:Bool = true;

	public function new(id:String, bg:FlxSprite, label:FlxText)
	{
		this.id = id;
		this.bg = bg;
		this.label = label;
	}
}

/**
 * Reusable mobile/touch menu navigation overlay (Back, Confirm, Reset, plus custom action pills).
 */
class MobileMenuNav extends FlxTypedGroup<FlxBasic>
{
	public var backButton:FlxSprite;
	public var backLabel:FlxText;
	public var confirmButton:FlxSprite;
	public var confirmLabel:FlxText;
	public var resetButton:FlxSprite;
	public var resetLabel:FlxText;

	public var showBack:Bool = true;
	public var showConfirm:Bool = false;
	public var showReset:Bool = false;
	public var forceVisible:Bool = false;

	public var backJustPressed:Bool = false;
	public var confirmJustPressed:Bool = false;
	public var resetJustPressed:Bool = false;

	public var targetCamera:FlxCamera;

	var _lastWidth:Int = -1;
	var _lastHeight:Int = -1;
	var _hasBackAtlas:Bool = false;
	var _customPills:Array<CustomPillEntry> = [];

	public function new(?cam:FlxCamera, showBack:Bool = true, showConfirm:Bool = false, showReset:Bool = false)
	{
		super();
		this.targetCamera = cam;
		this.showBack = showBack;
		this.showConfirm = showConfirm;
		this.showReset = showReset;

		buildBackButton();
		buildConfirmButton();
		buildResetButton();
		reposition();
		syncVisibility();
	}

	inline function isNavEnabled():Bool
	{
		return forceVisible || ClientPrefs.mobileControls #if mobile || true #end;
	}

	function buildBackButton():Void
	{
		backButton = new FlxSprite();
		var hasAtlas:Bool = Paths.fileExists('images/mobile/backButton.png', AssetType.IMAGE, false, 'shared')
			&& Paths.fileExists('images/mobile/backButton.xml', AssetType.TEXT, false, 'shared');

		if (hasAtlas)
		{
			var atlas = Paths.getSparrowAtlas('mobile/backButton', 'shared');
			if (atlas != null && atlas.frames != null && atlas.frames.length > 0)
			{
				backButton.frames = atlas;
				backButton.animation.addByIndices('idle', 'back', [0], '', 24, false);
				backButton.animation.addByIndices('hold', 'back', [5], '', 24, false);
				backButton.animation.addByIndices('confirm', 'back', [6, 7, 8, 9, 10], '', 24, false);
				if (backButton.animation.exists('idle'))
				{
					backButton.animation.play('idle');
					_hasBackAtlas = true;
				}
				backButton.scale.set(0.32, 0.32);
				backButton.updateHitbox();
			}
		}

		if (!_hasBackAtlas)
		{
			backButton.loadGraphic(makePillGraphic(116, 46, 0xCC161622, 0xFFFF2A85));
			backLabel = createPillText('BACK', backButton.width, 20);
		}

		backButton.antialiasing = true;
		backButton.scrollFactor.set();
		backButton.alpha = 0.86;
		if (targetCamera != null)
			backButton.cameras = [targetCamera];
		add(backButton);

		if (backLabel != null)
		{
			if (targetCamera != null)
				backLabel.cameras = [targetCamera];
			add(backLabel);
		}
	}

	function buildConfirmButton():Void
	{
		confirmButton = new FlxSprite();
		confirmButton.loadGraphic(makePillGraphic(152, 50, 0xCC12131E, 0xFFFFFFFF));
		confirmButton.antialiasing = true;
		confirmButton.scrollFactor.set();
		confirmButton.alpha = 0.86;
		if (targetCamera != null)
			confirmButton.cameras = [targetCamera];
		add(confirmButton);

		confirmLabel = createPillText('CONFIRM', confirmButton.width, 20);
		if (targetCamera != null)
			confirmLabel.cameras = [targetCamera];
		add(confirmLabel);
	}

	function buildResetButton():Void
	{
		resetButton = new FlxSprite();
		resetButton.loadGraphic(makePillGraphic(128, 46, 0xCC161622, 0xFFFFB020));
		resetButton.antialiasing = true;
		resetButton.scrollFactor.set();
		resetButton.alpha = 0.86;
		if (targetCamera != null)
			resetButton.cameras = [targetCamera];
		add(resetButton);

		resetLabel = createPillText('RESET', resetButton.width, 20);
		if (targetCamera != null)
			resetLabel.cameras = [targetCamera];
		add(resetLabel);
	}

	static function createPillText(text:String, fieldWidth:Float, size:Int):FlxText
	{
		var txt:FlxText = new FlxText(0, 0, fieldWidth, text, size);
		txt.setFormat(Paths.font('vcr.ttf'), size, FlxColor.WHITE, FlxTextAlign.CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		txt.borderSize = 1.6;
		txt.antialiasing = true;
		txt.scrollFactor.set();
		return txt;
	}

	public static function makePillGraphic(w:Int, h:Int, fillColor:Int, borderColor:Int):FlxGraphic
	{
		var rw:Int = Std.int(Math.max(8, w));
		var rh:Int = Std.int(Math.max(8, h));
		var shape:Shape = new Shape();
		shape.graphics.beginFill(fillColor & 0xFFFFFF, ((fillColor >>> 24) & 0xFF) / 255.0);
		shape.graphics.lineStyle(2.5, borderColor & 0xFFFFFF, ((borderColor >>> 24) & 0xFF) / 255.0);
		shape.graphics.drawRoundRect(2, 2, rw - 4, rh - 4, 18, 18);
		shape.graphics.endFill();

		var bmp:BitmapData = new BitmapData(rw, rh, true, 0);
		bmp.draw(shape, null, null, null, null, true);
		return FlxGraphic.fromBitmapData(bmp, false, null, false);
	}

	/**
	 * Adds a custom touchable action pill (e.g. PREVIEW, MODIFIERS, FULLSCREEN) to the nav overlay.
	 */
	public function addCustomPill(id:String, label:String, x:Float, y:Float, ?w:Float = 136, ?h:Float = 46, ?borderColor:FlxColor = 0xFFFFFFFF):FlxSprite
	{
		var pw:Int = Std.int(Math.max(40, w));
		var ph:Int = Std.int(Math.max(24, h));

		var bg:FlxSprite = new FlxSprite(x, y);
		bg.loadGraphic(makePillGraphic(pw, ph, 0xCC161622, borderColor));
		bg.antialiasing = true;
		bg.scrollFactor.set();
		bg.alpha = 0.86;
		if (targetCamera != null)
			bg.cameras = [targetCamera];
		add(bg);

		var txt:FlxText = createPillText(label, pw, 18);
		txt.setPosition(bg.x, bg.y + (bg.height - txt.height) * 0.5);
		if (targetCamera != null)
			txt.cameras = [targetCamera];
		add(txt);

		var entry = new CustomPillEntry(id, bg, txt);
		_customPills.push(entry);
		syncVisibility();
		return bg;
	}

	public function pillJustPressed(id:String):Bool
	{
		for (p in _customPills)
		{
			if (p != null && p.id == id)
				return p.justPressed;
		}
		return false;
	}

	public function setPillVisible(id:String, v:Bool):Void
	{
		for (p in _customPills)
		{
			if (p != null && p.id == id)
			{
				p.wantedVisible = v;
				break;
			}
		}
		syncVisibility();
	}

	public function setCamera(cam:FlxCamera):Void
	{
		targetCamera = cam;
		if (cam == null)
			return;
		var camArr:Array<FlxCamera> = [cam];
		if (backButton != null) backButton.cameras = camArr;
		if (backLabel != null) backLabel.cameras = camArr;
		if (confirmButton != null) confirmButton.cameras = camArr;
		if (confirmLabel != null) confirmLabel.cameras = camArr;
		if (resetButton != null) resetButton.cameras = camArr;
		if (resetLabel != null) resetLabel.cameras = camArr;
		for (p in _customPills)
		{
			if (p == null) continue;
			if (p.bg != null) p.bg.cameras = camArr;
			if (p.label != null) p.label.cameras = camArr;
		}
	}

	public function setVisibility(showBack:Bool, showConfirm:Bool = false, showReset:Bool = false):Void
	{
		this.showBack = showBack;
		this.showConfirm = showConfirm;
		this.showReset = showReset;
		syncVisibility();
	}

	public function reposition():Void
	{
		_lastWidth = FlxG.width;
		_lastHeight = FlxG.height;

		if (backButton != null)
		{
			backButton.setPosition(20, 14);
			if (backLabel != null)
			{
				backLabel.fieldWidth = backButton.width;
				backLabel.setPosition(backButton.x, backButton.y + (backButton.height - backLabel.height) * 0.5);
			}
		}

		if (confirmButton != null)
		{
			confirmButton.setPosition(FlxG.width - confirmButton.width - 20, FlxG.height - confirmButton.height - 16);
			if (confirmLabel != null)
			{
				confirmLabel.fieldWidth = confirmButton.width;
				confirmLabel.setPosition(confirmButton.x, confirmButton.y + (confirmButton.height - confirmLabel.height) * 0.5);
			}
		}

		if (resetButton != null)
		{
			resetButton.setPosition(FlxG.width - resetButton.width - 20, 14);
			if (resetLabel != null)
			{
				resetLabel.fieldWidth = resetButton.width;
				resetLabel.setPosition(resetButton.x, resetButton.y + (resetButton.height - resetLabel.height) * 0.5);
			}
		}
	}

	function syncVisibility():Void
	{
		var enabled:Bool = visible && isNavEnabled();
		if (backButton != null) backButton.visible = enabled && showBack;
		if (backLabel != null) backLabel.visible = enabled && showBack;
		if (confirmButton != null) confirmButton.visible = enabled && showConfirm;
		if (confirmLabel != null) confirmLabel.visible = enabled && showConfirm;
		if (resetButton != null) resetButton.visible = enabled && showReset;
		if (resetLabel != null) resetLabel.visible = enabled && showReset;
		for (p in _customPills)
		{
			if (p == null) continue;
			var vis:Bool = enabled && p.wantedVisible;
			if (p.bg != null) p.bg.visible = vis;
			if (p.label != null) p.label.visible = vis;
		}
	}

	/**
	 * Returns true if any active pointer is currently over any visible nav button or custom pill,
	 * so menus can ignore background tap actions on the same frame.
	 */
	public function overlapsAnyControl():Bool
	{
		if (!visible || !isNavEnabled())
			return false;

		var cam:FlxCamera = targetCamera;
		if (backButton != null && backButton.visible && TouchUtil.overlapsComplex(backButton, cam))
			return true;
		if (confirmButton != null && confirmButton.visible && TouchUtil.overlapsComplex(confirmButton, cam))
			return true;
		if (resetButton != null && resetButton.visible && TouchUtil.overlapsComplex(resetButton, cam))
			return true;

		for (p in _customPills)
		{
			if (p != null && p.bg != null && p.bg.visible && TouchUtil.overlapsComplex(p.bg, cam))
				return true;
		}
		return false;
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);

		backJustPressed = TouchUtil.backJustPressed();
		confirmJustPressed = false;
		resetJustPressed = false;
		for (p in _customPills)
		{
			if (p != null)
				p.justPressed = false;
		}

		if (FlxG.width != _lastWidth || FlxG.height != _lastHeight)
			reposition();

		syncVisibility();

		if (!visible || !active || !isNavEnabled())
			return;

		var cam:FlxCamera = targetCamera;

		if (backButton != null && backButton.visible)
		{
			if (TouchUtil.pressAction(backButton, cam))
			{
				backJustPressed = true;
				if (_hasBackAtlas && backButton.animation.exists('confirm'))
					backButton.animation.play('confirm', true);
				else
					backButton.scale.set(0.94, 0.94);
				backButton.alpha = 1.0;
			}
			else if (TouchUtil.isHeldOn(backButton, cam))
			{
				if (_hasBackAtlas && backButton.animation.exists('hold'))
					backButton.animation.play('hold');
				else
					backButton.scale.set(0.96, 0.96);
				backButton.alpha = 1.0;
			}
			else
			{
				if (_hasBackAtlas)
				{
					if (backButton.animation.curAnim == null || backButton.animation.curAnim.name != 'confirm' || backButton.animation.curAnim.finished)
						backButton.animation.play('idle');
				}
				else
				{
					backButton.scale.set(1.0, 1.0);
				}
				backButton.alpha = 0.86;
			}
			if (backLabel != null)
				backLabel.alpha = backButton.alpha;
		}

		if (confirmButton != null && confirmButton.visible)
		{
			if (TouchUtil.pressAction(confirmButton, cam))
			{
				confirmJustPressed = true;
				confirmButton.alpha = 1.0;
				confirmButton.scale.set(0.94, 0.94);
			}
			else if (TouchUtil.isHeldOn(confirmButton, cam))
			{
				confirmButton.alpha = 1.0;
				confirmButton.scale.set(0.96, 0.96);
			}
			else
			{
				confirmButton.alpha = 0.86;
				confirmButton.scale.set(1.0, 1.0);
			}
			if (confirmLabel != null)
				confirmLabel.alpha = confirmButton.alpha;
		}

		if (resetButton != null && resetButton.visible)
		{
			if (TouchUtil.pressAction(resetButton, cam))
			{
				resetJustPressed = true;
				resetButton.alpha = 1.0;
				resetButton.scale.set(0.94, 0.94);
			}
			else if (TouchUtil.isHeldOn(resetButton, cam))
			{
				resetButton.alpha = 1.0;
				resetButton.scale.set(0.96, 0.96);
			}
			else
			{
				resetButton.alpha = 0.86;
				resetButton.scale.set(1.0, 1.0);
			}
			if (resetLabel != null)
				resetLabel.alpha = resetButton.alpha;
		}

		for (p in _customPills)
		{
			if (p == null || p.bg == null || !p.bg.visible)
				continue;

			if (TouchUtil.pressAction(p.bg, cam))
			{
				p.justPressed = true;
				p.bg.alpha = 1.0;
				p.bg.scale.set(0.94, 0.94);
			}
			else if (TouchUtil.isHeldOn(p.bg, cam))
			{
				p.bg.alpha = 1.0;
				p.bg.scale.set(0.96, 0.96);
			}
			else
			{
				p.bg.alpha = 0.86;
				p.bg.scale.set(1.0, 1.0);
			}
			if (p.label != null)
			{
				p.label.alpha = p.bg.alpha;
				p.label.setPosition(p.bg.x, p.bg.y + (p.bg.height - p.label.height) * 0.5);
			}
		}
	}
}
