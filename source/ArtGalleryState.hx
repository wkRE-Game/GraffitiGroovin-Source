package;

#if desktop
import Discord.DiscordClient;
#end
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxPoint;
import flixel.text.FlxText;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import mobile.SwipeUtil;
import mobile.TouchUtil;

using StringTools;

/**
 * Art Gallery category selector state leading into `ArtSubState`
 * (exact 1:1 layout and behavior match to GraffitiGroovin.exe).
 */
class ArtGalleryState extends MusicBeatState
{
	public static var curSelected:Int = 0;
	public static var selectedCategory:String = '';
	public static var selectedCategoryName:String = '';

	var scoreBG:FlxSprite;
	var scoreText:FlxText;
	var diffText:FlxText;
	var grpCategories:FlxTypedGroup<Alphabet>;
	var categories:Array<String> = [
		'Concept Art',
		'Concept Characters',
		'Concept Backgrounds',
		'Illustrations',
		'Warmup Sketches'
	];
	var holdTime:Float = 0;
	var _trackingTap:Bool = false;
	var _tapStartPos:FlxPoint = new FlxPoint();
	var _tapLastPos:FlxPoint = new FlxPoint();

	override function create():Void
	{
		Paths.clearStoredMemory();
		persistentUpdate = false;

		#if desktop
		DiscordClient.changePresence("In the Art Gallery", null);
		#end

		// Layer 1: Freeplay background stretched to FlxG.width + 100 and centered
		var bg:FlxSprite = new FlxSprite().loadGraphic(Paths.image('freeplay/bg'));
		bg.setGraphicSize(FlxG.width + 100);
		bg.updateHitbox();
		bg.antialiasing = ClientPrefs.globalAntialiasing;
		bg.active = false;
		add(bg);
		bg.screenCenter();

		// Layer 2: Tilted freeplay bars overlay
		var bars:FlxSprite = new FlxSprite().loadGraphic(Paths.image('freeplay/bars'));
		bars.scale.set(0.66, 0.66);
		bars.updateHitbox();
		bars.antialiasing = ClientPrefs.globalAntialiasing;
		add(bars);
		bars.angle = -2;
		bars.screenCenter();

		// Layer 3: Stationary vertically centered category labels (selected slides right via xAdd: 75)
		grpCategories = new FlxTypedGroup<Alphabet>();
		add(grpCategories);

		for (i in 0...categories.length)
		{
			var item:Alphabet = new Alphabet(0, (60 * i) + 20, categories[i], true, false);
			item.isMenuItem = true;
			item.targetY = i - 2;
			item.yMult = 90;
			item.snap();
			grpCategories.add(item);
		}

		// Leftover template scoreText/scoreBG (constructed but not added to state in binary)
		scoreText = new FlxText(FlxG.width * 0.7, 5, 0, "", 32);
		scoreText.setFormat(Paths.font("vcr.ttf"), 32, FlxColor.WHITE, RIGHT);

		scoreBG = new FlxSprite(scoreText.x - 6, 0).makeGraphic(1, 66, 0xFF000000);
		scoreBG.alpha = 0.6;

		if (curSelected >= categories.length)
			curSelected = 0;

		changeSelection();
		#if !mobile
		FlxG.mouse.visible = true;
		#end
		addMobileNav(null, true, false, false);
		super.create();
		Paths.clearUnusedMemory();
	}

	override function closeSubState():Void
	{
		changeSelection(0, false);
		persistentUpdate = false;
		persistentDraw = true;
		super.closeSubState();
		if (mobileNav != null)
			controls.activeMenuNav = mobileNav;
		#if !mobile
		FlxG.mouse.visible = true;
		#end
	}

	override function update(elapsed:Float):Void
	{
		if (FlxG.sound.music != null && FlxG.sound.music.volume < 0.7)
		{
			FlxG.sound.music.volume += 0.5 * elapsed;
		}

		var upP:Bool = controls.UI_UP_P;
		var downP:Bool = controls.UI_DOWN_P;
		var accepted:Bool = controls.ACCEPT;
		var shiftMult:Int = FlxG.keys.pressed.SHIFT ? 3 : 1;

		if (SwipeUtil.swipeUp #if (!mobile && !FLX_NO_MOUSE) || FlxG.mouse.wheel < 0 #end)
			downP = true;
		if (SwipeUtil.swipeDown #if (!mobile && !FLX_NO_MOUSE) || FlxG.mouse.wheel > 0 #end)
			upP = true;

		if (TouchUtil.pointerJustPressed && (mobileNav == null || !mobileNav.overlapsAnyControl()))
		{
			_trackingTap = true;
			TouchUtil.getPointerScreenPos(null, _tapStartPos);
			_tapLastPos.copyFrom(_tapStartPos);
		}
		if (_trackingTap && TouchUtil.pointerPressed)
		{
			TouchUtil.getPointerScreenPos(null, _tapLastPos);
			if (Math.abs(_tapLastPos.x - _tapStartPos.x) > 24 || Math.abs(_tapLastPos.y - _tapStartPos.y) > 24)
				_trackingTap = false;
		}
		if (_trackingTap && TouchUtil.pointerJustReleased)
		{
			_trackingTap = false;
			if (grpCategories != null)
			{
				for (i in 0...grpCategories.members.length)
				{
					var item:Alphabet = grpCategories.members[i];
					if (item == null)
						continue;
					var w:Float = Math.max(item.width, 320);
					var h:Float = Math.max(item.height, 64);
					if (_tapLastPos.x >= item.x - 24 && _tapLastPos.x <= item.x + w + 24
						&& _tapLastPos.y >= item.y - 12 && _tapLastPos.y <= item.y + h + 12)
					{
						if (i != curSelected)
							changeSelection(i - curSelected);
						else
							accepted = true;
						break;
					}
				}
			}
		}

		if (categories.length > 1)
		{
			if (upP)
			{
				changeSelection(-shiftMult);
				holdTime = 0;
			}
			if (downP)
			{
				changeSelection(shiftMult);
				holdTime = 0;
			}

			if (controls.UI_DOWN || controls.UI_UP)
			{
				var checkLastHold:Int = Math.floor((holdTime - 0.5) * 10);
				holdTime += elapsed;
				var checkNewHold:Int = Math.floor((holdTime - 0.5) * 10);

				if (holdTime > 0.5 && checkNewHold - checkLastHold > 0)
				{
					changeSelection((checkNewHold - checkLastHold) * (controls.UI_UP ? -shiftMult : shiftMult));
				}
			}
		}

		if (controls.BACK)
		{
			persistentUpdate = false;
			FlxG.sound.play(Paths.sound('cancelMenu'));
			MusicBeatState.switchState(new MainMenuState());
		}

		if (accepted)
		{
			persistentDraw = false;
			openSubState(new ArtSubState());
		}

		super.update(elapsed);
	}

	function changeSelection(change:Int = 0, playSound:Bool = true):Void
	{
		if (playSound)
			FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);

		curSelected += change;
		if (curSelected < 0)
			curSelected = categories.length - 1;
		if (curSelected >= categories.length)
			curSelected = 0;

		var i:Int = 0;
		for (item in grpCategories.members)
		{
			FlxTween.cancelTweensOf(item);
			if (i == curSelected)
			{
				item.alpha = 1;
				FlxTween.tween(item, {xAdd: 75}, 0.15);
			}
			else
			{
				item.alpha = 0.6;
				FlxTween.tween(item, {xAdd: 0}, 0.15);
			}
			i++;
		}

		selectedCategory = categories[curSelected].toLowerCase().replace(' ', '-');
		selectedCategoryName = categories[curSelected];
	}
}
