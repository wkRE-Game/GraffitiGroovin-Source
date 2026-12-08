package;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxSubState;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxPoint;
import flixel.text.FlxText;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxSort;
import mobile.SwipeUtil;
import mobile.TouchUtil;
import openfl.utils.AssetType;
import openfl.utils.Assets as OpenFlAssets;
#if sys
import sys.FileSystem;
#end

using StringTools;

/**
 * Interactive Art Gallery carousel viewer substate
 * (exact 1:1 layout, wrap-around duplication, dynamic plaque/arrow positioning,
 * white-tinted Alphabet labels, fullscreen arrow z-swap, and controls match to GraffitiGroovin.exe).
 */
class ArtSubState extends MusicBeatSubstate
{
	public static var exclude:Array<String> = ['og look by rechi'];
	public static var arrowIdleScale:Float = 0.75;
	public static var arrowPressedScale:Float = 0.65;

	public static function byZ(Order:Int, Obj1:ArtImage, Obj2:ArtImage):Int
	{
		var a1:Float = Math.abs(Obj1.targetItem);
		var a2:Float = Math.abs(Obj2.targetItem);
		if (a2 > a1)
			return Order;
		if (a1 > a2)
			return -Order;
		return 0;
	}

	var scoreText:FlxText;
	var txtWeekTitle:FlxText;
	public var curSelection:Int = 0;
	var txtTracklist:FlxText;

	public var grpImages:FlxTypedGroup<ArtImage>;
	public var grpVisualImages:FlxTypedGroup<ArtImage>;
	public var grpArrowsBelow:FlxTypedGroup<FlxSprite>;
	public var grpArrowsAbove:FlxTypedGroup<FlxSprite>;

	var difficultySelectors:FlxTypedGroup<FlxSprite>;
	var sprDifficulty:FlxSprite;
	var upArrow:FlxSprite;
	var downArrow:FlxSprite;

	var loadedImages:Array<String> = [];
	var origImages:Array<String> = [];
	var totalImages:Int = 0;
	var totalFakeImages:Int = 0;
	var realTotal:Int = 0;
	var wrapAround:Int = 0;
	var realSelected:Int = 0;
	var wrappedSelected:Int = 0;

	var imageCounter:FlxText;
	var credit:Alphabet;
	var support:Alphabet;
	var disableSelect:Float = 0.5;

	var arrowLeft:FlxSprite;
	var arrowRight:FlxSprite;

	public var isFullscreen:Bool = false;
	var movedBack:Bool = false;
	var _pointerPos:FlxPoint = new FlxPoint();

	public function new()
	{
		super();
	}

	static inline function tintAlphabetWhite(alphaText:Alphabet):Void
	{
		if (alphaText == null)
			return;
		for (letter in alphaText.lettersArray)
		{
			if (letter != null)
				letter.setColorTransform(0, 0, 0, 1, 255, 255, 255, 0);
		}
	}

	override public function create():Void
	{
		persistentUpdate = true;
		persistentDraw = true;

		var category:String = (ArtGalleryState.selectedCategory != null && ArtGalleryState.selectedCategory.length > 0)
			? ArtGalleryState.selectedCategory
			: 'illustrations';
		var categoryTitle:String = (ArtGalleryState.selectedCategoryName != null && ArtGalleryState.selectedCategoryName.length > 0)
			? ArtGalleryState.selectedCategoryName
			: 'Illustrations';

		// Layer 1: Background stretched to FlxG.width + 100 and centered
		var bg:FlxSprite = new FlxSprite().loadGraphic(Paths.image('freeplay/bg'));
		bg.setGraphicSize(FlxG.width + 100);
		bg.updateHitbox();
		bg.antialiasing = ClientPrefs.globalAntialiasing;
		bg.active = false;
		add(bg);
		bg.screenCenter();

		// Layer 2: Tilted freeplay bars
		var bars:FlxSprite = new FlxSprite().loadGraphic(Paths.image('freeplay/bars'));
		bars.scale.set(0.66, 0.66);
		bars.updateHitbox();
		bars.antialiasing = ClientPrefs.globalAntialiasing;
		add(bars);
		bars.angle = -2;
		bars.screenCenter();

		// Layer 3: Graffiti title banner behind category header (intentionally no updateHitbox so scale.x stretches symmetrically)
		var title:FlxSprite = new FlxSprite().loadGraphic(Paths.image('title', 'artgallery'));
		title.scale.set(0.66, 0.66);
		title.antialiasing = ClientPrefs.globalAntialiasing;
		title.screenCenter(X);
		title.y -= 100;
		add(title);

		// Layer 4: Category title Alphabet tinted solid white
		var categoryText:Alphabet = new Alphabet(0, 0, categoryTitle, false, false);
		categoryText.screenCenter(X);
		tintAlphabetWhite(categoryText);
		categoryText.y -= 30;
		add(categoryText);

		// Stretch title banner horizontally to fit categoryText width
		if (categoryTitle.indexOf(' ') != -1)
			title.scale.x = categoryText.width / Math.max(1, title.frameWidth - 350);
		else
			title.scale.x = categoryText.width / Math.max(1, title.frameWidth - 400);

		// Layer 5: Artist credit Alphabet
		credit = new Alphabet(0, 0, "", false, false, 0.05, 0.6);
		add(credit);

		// Layer 6: Enter key icon attached to support text
		var enter:AttachedSprite = new AttachedSprite();
		enter.loadGraphic(Paths.image('enter', 'artgallery'));
		enter.scale.set(0.4, 0.4);
		enter.updateHitbox();
		enter.antialiasing = ClientPrefs.globalAntialiasing;
		enter.xAdd = -60;
		enter.yAdd = 60;
		add(enter);

		// Layer 7: "Support the artist" Alphabet (slides between y = height - 20 and height - 120)
		support = new Alphabet(0, 0, "Support the artist", false, false, 0.05, 0.6);
		support.screenCenter(X);
		support.y = FlxG.height - 20;
		enter.sprTracker = support;
		add(support);
		tintAlphabetWhite(support);

		// Layer 8: "Press F to Fullscreen" Alphabet in bottom-left
		var fullscreen:Alphabet = new Alphabet(0, 0, "Press F to Fullscreen", false, false, 0.05, 0.3);
		fullscreen.x = 10;
		fullscreen.y = FlxG.height - 120;
		add(fullscreen);

		// Layers 9-11: Below-arrows group (shown in fullscreen), visual artwork group, above-arrows group
		grpArrowsBelow = new FlxTypedGroup<FlxSprite>();
		grpArrowsAbove = new FlxTypedGroup<FlxSprite>();
		grpArrowsBelow.active = false;
		grpArrowsBelow.visible = false;
		add(grpArrowsBelow);

		grpImages = new FlxTypedGroup<ArtImage>();
		grpVisualImages = new FlxTypedGroup<ArtImage>();
		add(grpVisualImages);
		add(grpArrowsAbove);

		// Scan directory for .png/.jpg images
		var dirPath:String = 'assets/artgallery/images/' + category + '/';
		loadedImages = [];
		trace(dirPath);

		#if sys
		if (FileSystem.exists(dirPath))
		{
			for (file in FileSystem.readDirectory(dirPath))
			{
				var low:String = file.toLowerCase();
				if (low.endsWith('.png') || low.endsWith('.jpg'))
				{
					if (!loadedImages.contains(file))
					{
						var stem:String = low.replace('.jpg', '').replace('.png', '');
						if (!exclude.contains(stem))
							loadedImages.push(file);
					}
				}
			}
		}
		#end

		// Android / APK OpenFL Assets fallback when FileSystem directory is inside APK
		if (loadedImages.length == 0)
		{
			for (id in OpenFlAssets.list(AssetType.IMAGE))
			{
				var normalized:String = id;
				var colonIdx:Int = normalized.indexOf(':');
				if (colonIdx != -1)
					normalized = normalized.substr(colonIdx + 1);
				if (normalized.startsWith(dirPath))
				{
					var file:String = normalized.substr(dirPath.length);
					if (file.indexOf('/') != -1)
						continue;
					var low:String = file.toLowerCase();
					if (low.endsWith('.png') || low.endsWith('.jpg'))
					{
						if (!loadedImages.contains(file))
						{
							var stem:String = low.replace('.jpg', '').replace('.png', '');
							if (!exclude.contains(stem))
								loadedImages.push(file);
						}
					}
				}
			}
		}

		// Parse pipe-delimited credits.txt (stem|artist|url)
		var creditsLines:Array<String> = CoolUtil.coolTextFile('assets/artgallery/images/' + category + '/credits.txt');
		if (creditsLines.length == 0)
		{
			creditsLines = CoolUtil.coolTextFile(Paths.getPath('images/' + category + '/credits.txt', AssetType.TEXT, 'artgallery'));
		}
		var creditsMap:Map<String, {artist:String, url:String}> = new Map();
		for (rawLine in creditsLines)
		{
			var line:String = rawLine;
			if (!line.endsWith('|'))
				line += '|';
			var split:Array<String> = line.split('|');
			if (split.length > 0 && split[0].length > 0)
			{
				var artistStr:String = (split.length > 1 && split[1] != null) ? split[1] : '';
				var urlStr:String = (split.length > 2 && split[2] != null) ? split[2] : '';
				creditsMap.set(split[0].toLowerCase(), {artist: artistStr, url: urlStr});
			}
		}

		realTotal = loadedImages.length;

		// Case-insensitive alphabetical sort
		loadedImages.sort(function(a:String, b:String):Int
		{
			var al:String = a.toLowerCase();
			var bl:String = b.toLowerCase();
			if (al < bl) return -1;
			if (al > bl) return 1;
			return 0;
		});

		// Seamless wrap-around duplication matching binary exactly
		if (loadedImages.length > 0)
		{
			if (loadedImages.length <= 2)
			{
				var copySmall:Array<String> = loadedImages.copy();
				for (f in copySmall) loadedImages.push(f);
				for (f in copySmall) loadedImages.push(f);
			}
			if (loadedImages.length <= 4)
			{
				var copyMed:Array<String> = loadedImages.copy();
				for (f in copyMed) loadedImages.push(f);
			}

			origImages = loadedImages.copy();
			totalImages = origImages.length;

			for (f in origImages) loadedImages.push(f);
			for (f in origImages) loadedImages.push(f);
			totalFakeImages = loadedImages.length;

			for (i in 0...loadedImages.length)
			{
				var fileName:String = loadedImages[i];
				var isJpg:Bool = fileName.toLowerCase().endsWith('.jpg');
				var rawName:String = fileName.substr(0, fileName.length - 4);

				var art:ArtImage = new ArtImage(0, 0, rawName, category, isJpg);
				art.screenCenter();
				art.y -= 15;
				art.x += 250 * i;
				art.targetItem = i;
				art.index = i;
				art.parent = this;

				if (creditsMap.exists(rawName.toLowerCase()))
				{
					var info = creditsMap.get(rawName.toLowerCase());
					art.url = info.url;
					art.artist = info.artist;
				}

				grpVisualImages.add(art);
				grpImages.add(art);
				art.defaultY = art.imageSpr.y;
				art.antialiasing = ClientPrefs.globalAntialiasing;
			}
		}

		// Left navigation arrow (shared between grpArrowsBelow and grpArrowsAbove for fullscreen z-ordering)
		arrowLeft = new FlxSprite();
		arrowLeft.frames = Paths.getSparrowAtlas('arrows', 'artgallery');
		arrowLeft.animation.addByPrefix('idle', 'arrow0', 24, true);
		arrowLeft.animation.addByPrefix('press', 'arrow press0', 24, false);
		arrowLeft.animation.play('idle');
		arrowLeft.updateHitbox();
		arrowLeft.screenCenter();
		arrowLeft.x -= 300;
		arrowLeft.scale.set(0.6, 0.6);
		arrowLeft.antialiasing = ClientPrefs.globalAntialiasing;
		arrowLeft.flipX = true;
		grpArrowsBelow.add(arrowLeft);
		grpArrowsAbove.add(arrowLeft);

		// Right navigation arrow
		arrowRight = new FlxSprite();
		arrowRight.frames = Paths.getSparrowAtlas('arrows', 'artgallery');
		arrowRight.animation.addByPrefix('idle', 'arrow0', 24, true);
		arrowRight.animation.addByPrefix('press', 'arrow press0', 24, false);
		arrowRight.animation.play('idle');
		arrowRight.updateHitbox();
		arrowRight.screenCenter();
		arrowRight.x += 300;
		arrowRight.scale.set(0.6, 0.6);
		arrowRight.antialiasing = ClientPrefs.globalAntialiasing;
		arrowRight.flipX = false;
		grpArrowsBelow.add(arrowRight);
		grpArrowsAbove.add(arrowRight);

		// Layer 12: Bottom-right image counter (0/0)
		imageCounter = new FlxText(0, 0, 100, "0/0");
		imageCounter.setFormat(Paths.font("vcr.ttf"), 32, FlxColor.WHITE, RIGHT);
		imageCounter.y = FlxG.height - imageCounter.height - 10;
		add(imageCounter);

		changeSelection(0);

		#if !mobile
		FlxG.mouse.visible = true;
		#end
		addMobileNav(null, true, false, false);
		if (mobileNav != null)
		{
			mobileNav.addCustomPill('fullscreen', 'FULLSCREEN', FlxG.width - 176, 14, 156, 46, 0xFFFF2A85);
		}

		super.create();
	}

	function changeSelection(change:Int = 0):Void
	{
		if (origImages.length == 0 || totalFakeImages == 0 || realTotal == 0)
		{
			imageCounter.text = "0/0";
			imageCounter.x = (FlxG.width - 10) - imageCounter.width;
			credit.visible = false;
			return;
		}

		curSelection += change;
		var total:Int = origImages.length;

		var wrappedDiff:Int = curSelection - ((wrapAround + 1) * total);
		if (wrappedDiff >= total)
			wrapAround++;
		if (wrappedDiff < 0)
			wrapAround--;

		realSelected = CoolUtil.mod(curSelection, total);
		wrappedSelected = CoolUtil.mod(curSelection, totalFakeImages);

		imageCounter.text = (CoolUtil.mod(realSelected, realTotal) + 1) + '/' + realTotal;
		imageCounter.x = (FlxG.width - 10) - imageCounter.width;

		var len:Int = loadedImages.length;
		for (img in grpImages.members)
		{
			var diff:Int = CoolUtil.mod(img.index - curSelection + total, len) - total;
			img.targetItem = diff;
			img.visible = (Math.abs(diff) <= 4);
		}

		var cur:ArtImage = grpImages.members[realSelected];
		if (cur != null)
		{
			// Dynamically position arrows around the active image's selected width
			var offset:Float = (cur.imageSpr.frameWidth * cur.selectedScale * 0.5) + 150.0;
			FlxTween.cancelTweensOf(arrowLeft);
			FlxTween.cancelTweensOf(arrowRight);
			FlxTween.tween(arrowLeft, {x: ((FlxG.width - arrowLeft.width) * 0.5) - offset}, 0.3);
			FlxTween.tween(arrowRight, {x: ((FlxG.width - arrowRight.width) * 0.5) + offset}, 0.3);

			// Update and pop in artist credit Alphabet below artwork
			if (cur.artist != null && cur.artist != '')
			{
				credit.visible = true;
				credit.changeText(cur.artist);
				credit.screenCenter();
				tintAlphabetWhite(credit);
				credit.y += (cur.imageSpr.frameHeight * cur.selectedScale * 0.5) - 50.0;
				credit.y -= 40.0;
				FlxTween.cancelTweensOf(credit);
				FlxTween.tween(credit, {y: credit.y + 40.0}, 0.15);
			}
			else
			{
				credit.visible = false;
			}

			// Slide "Support the artist" up if this artwork has a URL, down off-edge if not
			FlxTween.cancelTweensOf(support);
			if (cur.url != null && cur.url != '')
				FlxTween.tween(support, {y: FlxG.height - 120}, 0.15);
			else
				FlxTween.tween(support, {y: FlxG.height - 20}, 0.15);
		}

		grpVisualImages.sort(byZ, FlxSort.DESCENDING);
	}

	override public function update(elapsed:Float):Void
	{
		var leftP:Bool = controls.UI_LEFT_P || SwipeUtil.swipeRight;
		var rightP:Bool = controls.UI_RIGHT_P || SwipeUtil.swipeLeft;
		var openUrlTap:Bool = false;
		var toggleFullscreen:Bool = FlxG.keys.justPressed.F || (mobileNav != null && mobileNav.pillJustPressed('fullscreen'));

		if (TouchUtil.pointerJustPressed && (mobileNav == null || !mobileNav.overlapsAnyControl()))
		{
			if (arrowLeft != null && TouchUtil.overlapsVisualSprite(arrowLeft, null, true))
			{
				leftP = true;
			}
			else if (arrowRight != null && TouchUtil.overlapsVisualSprite(arrowRight, null, true))
			{
				rightP = true;
			}
			else if (support != null && support.y < FlxG.height - 60)
			{
				var pt:FlxPoint = TouchUtil.getPointerScreenPos(null, _pointerPos);
				if (pt != null && pt.x >= support.x - 70 && pt.x <= support.x + Math.max(support.width, 320) + 20
					&& pt.y >= support.y - 12 && pt.y <= support.y + Math.max(support.height, 64) + 20)
				{
					openUrlTap = true;
				}
			}
		}

		if (leftP)
		{
			changeSelection(-1);
			arrowLeft.animation.play('press', true);
			FlxG.sound.play(Paths.sound('scrollMenu'));
		}
		if (rightP)
		{
			changeSelection(1);
			arrowRight.animation.play('press', true);
			FlxG.sound.play(Paths.sound('scrollMenu'));
		}

		if (arrowLeft.animation.finished && arrowLeft.animation.name == 'press')
			arrowLeft.animation.play('idle');
		if (arrowRight.animation.finished && arrowRight.animation.name == 'press')
			arrowRight.animation.play('idle');

		if (disableSelect <= 0 && (controls.ACCEPT || openUrlTap))
		{
			var cur:ArtImage = (realSelected >= 0 && realSelected < grpImages.members.length) ? grpImages.members[realSelected] : null;
			if (cur != null && cur.url != null && cur.url != '')
			{
				CoolUtil.browserLoad(cur.url);
			}
		}

		disableSelect -= elapsed;

		if (toggleFullscreen)
		{
			isFullscreen = !isFullscreen;
			grpArrowsBelow.visible = isFullscreen;
			grpArrowsAbove.visible = !isFullscreen;
		}

		if (controls.BACK && !movedBack)
		{
			close();
			movedBack = true;
		}

		super.update(elapsed);
	}

	override public function openSubState(SubState:FlxSubState):Void
	{
		super.openSubState(SubState);
	}
}
