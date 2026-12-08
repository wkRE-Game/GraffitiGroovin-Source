package;

import Section.SwagSection;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.addons.effects.FlxTrail;
import flixel.animation.FlxBaseAnimation;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.tweens.FlxTween;
import flixel.util.FlxSort;
import FlxAtlasableSprite.FlxAtlasableAnimate;
import flxanimate.FlxAnimate;
import haxe.Json;
import haxe.format.JsonParser;
import openfl.utils.AssetType;
import openfl.utils.Assets;
#if MODS_ALLOWED
import sys.FileSystem;
import sys.io.File;
#end

using StringTools;

typedef CharacterFile =
{
	var animations:Array<AnimArray>;
	var image:String;
	var scale:Float;
	var sing_duration:Float;
	var healthicon:String;

	var position:Array<Float>;
	var camera_position:Array<Float>;

	var flip_x:Bool;
	var no_antialiasing:Bool;
	var healthbar_colors:Array<Int>;

	@:optional var extraImages:Array<String>;
	@:optional var vocal_name:Null<String>;
	@:optional var scale_fixed:Null<Bool>;
}

typedef AnimArray =
{
	var anim:String;
	var name:String;
	var fps:Int;
	var loop:Bool;
	var indices:Array<Int>;
	var offsets:Array<Int>;
}

class Character extends FlxAtlasableSprite
{
	public var animOffsets:Map<String, Array<Dynamic>>;
	public var debugMode:Bool = false;

	public var isGF:Bool = false;
	public var isPlayer:Bool = false;
	public var curCharacter:String = DEFAULT_CHARACTER;
	public var holdAnim:Bool = false;
	public var animFinishCallback:String->Void = null;

	public var colorTween:FlxTween;
	public var holdTimer:Float = 0;
	public var heyTimer:Float = 0;
	public var specialAnim:Bool = false;
	public var animationNotes:Array<Dynamic> = [];
	public var stunned:Bool = false;
	public var singDuration:Float = 4; // Multiplier of how long a character holds the sing pose
	public var idleSuffix:String = '';
	public var danceIdle:Bool = false; // Character use "danceLeft" and "danceRight" instead of "idle"
	public var skipDance:Bool = false;

	public var healthIcon:String = 'face';
	public var animationsArray:Array<AnimArray> = [];

	public var positionArray:Array<Float> = [0, 0];
	public var cameraPosition:Array<Float> = [0, 0];

	public var hasMissAnimations:Bool = false;

	// Used on Character Editor
	public var imageFile:String = '';
	public var extraImages:Array<String> = null;
	public var jsonScale:Float = 1;
	public var noAntialiasing:Bool = false;
	public var vocalName:Null<String> = null;
	public var originalFlipX:Bool = false;
	public var healthColorArray:Array<Int> = [255, 0, 0];

	public var danced:Bool = false;
	public var danceEveryNumBeats:Int = 2;
	private var settingCharacterUp:Bool = true;

	public static var DEFAULT_CHARACTER:String = 'bf'; // In case a character is missing, it will use BF on its place

	public function new(x:Float, y:Float, ?character:String = 'bf', ?isPlayer:Bool = false)
	{
		super(x, y);

		animOffsets = new Map();
		curCharacter = character;
		this.isPlayer = isPlayer;
		isGF = curCharacter.startsWith('gf');
		antialiasing = ClientPrefs.globalAntialiasing;

		switch (curCharacter)
		{
			default:
				var characterPath:String = 'characters/' + curCharacter + '.json';

				#if MODS_ALLOWED
				var path:String = Paths.modFolders(characterPath);
				if (!FileSystem.exists(path))
				{
					path = Paths.getPreloadPath(characterPath);
				}

				if (!FileSystem.exists(path))
				#else
				var path:String = Paths.getPreloadPath(characterPath);
				if (!Assets.exists(path))
				#end
				{
					// Fallback for missing/alias characters (e.g. "bf funky2" -> "bf")
					path = Paths.getPreloadPath('characters/' + DEFAULT_CHARACTER + '.json');
				}

				#if MODS_ALLOWED
				var rawJson:String = File.getContent(path);
				#else
				var rawJson:String = Assets.getText(path);
				#end

				var json:CharacterFile = cast Json.parse(rawJson);

				imageFile = json.image;
				extraImages = json.extraImages;
				vocalName = json.vocal_name;
				if (json.scale_fixed != null)
					scaledOffset = json.scale_fixed;

				reloadImage();

				if (json.scale != 1)
				{
					jsonScale = json.scale;
					if (animateAtlas != null)
					{
						scale.set(jsonScale, jsonScale);
						animateAtlas.scale.set(jsonScale, jsonScale);
					}
					else
					{
						setGraphicSize(Std.int(width * jsonScale));
						updateHitbox();
					}
				}

				positionArray = json.position;
				cameraPosition = json.camera_position;

				healthIcon = json.healthicon;
				singDuration = json.sing_duration;
				flipX = !!json.flip_x;
				if (json.no_antialiasing)
				{
					antialiasing = false;
					noAntialiasing = true;
				}

				if (json.healthbar_colors != null && json.healthbar_colors.length > 2)
					healthColorArray = json.healthbar_colors;

				antialiasing = !noAntialiasing;
				if (!ClientPrefs.globalAntialiasing)
					antialiasing = false;
				if (animateAtlas != null)
					animateAtlas.antialiasing = antialiasing;

				animationsArray = json.animations;
				if (animationsArray != null && animationsArray.length > 0)
				{
					for (anim in animationsArray)
					{
						var animAnim:String = '' + anim.anim;
						var animName:String = '' + anim.name;
						var animFps:Int = anim.fps;
						var animLoop:Bool = !!anim.loop;
						var animIndices:Array<Int> = anim.indices;

						if (animIndices != null && animIndices.length > 0)
						{
							animation.addByIndices(animAnim, animName, animIndices, "", animFps, animLoop);
						}
						else
						{
							animation.addByPrefix(animAnim, animName, animFps, animLoop);
						}

						if (anim.offsets != null && anim.offsets.length > 1)
						{
							addOffset(anim.anim, anim.offsets[0], anim.offsets[1]);
						}
					}
				}
				else if (animateAtlas == null)
				{
					quickAnimAdd('idle', 'BF idle dance');
				}
		}
		originalFlipX = flipX;

		if (animOffsets.exists('singLEFTmiss') || animOffsets.exists('singDOWNmiss') || animOffsets.exists('singUPmiss') || animOffsets.exists('singRIGHTmiss'))
			hasMissAnimations = true;
		recalculateDanceIdle();
		dance();

		if (isPlayer)
		{
			flipX = !flipX;
		}
	}

	public function reloadImage():Void
	{
		if (animateAtlas != null)
		{
			animateAtlas.destroy();
			animateAtlas = null;
			atlasPath = null;
		}

		// Auto-detect Adobe Animate texture atlas (images/<imageFile>/Animation.json)
		var detectedAtlasPath:String = null;
		#if MODS_ALLOWED
		var modAnimToFind:String = Paths.modFolders('images/' + imageFile + '/Animation.json');
		if (FileSystem.exists(modAnimToFind))
			detectedAtlasPath = Paths.modFolders('images/' + imageFile);
		#end

		if (detectedAtlasPath == null)
		{
			var animToFind:String = Paths.getPath('images/' + imageFile + '/Animation.json', TEXT);
			var resolvedAnim:String = Paths.resolveOpenFlAssetPath(animToFind, TEXT);
			if (resolvedAnim != null)
			{
				detectedAtlasPath = resolvedAnim.substr(0, resolvedAnim.length - '/Animation.json'.length);
			}
			else if (Paths.exists(animToFind, TEXT))
			{
				detectedAtlasPath = animToFind.substr(0, animToFind.length - '/Animation.json'.length);
			}
		}

		if (detectedAtlasPath != null)
		{
			atlasPath = detectedAtlasPath;
			animateAtlas = new FlxAtlasableAnimate(x, y, atlasPath);
			animateAtlas.showPivot = false;
			return;
		}

		frames = getImage(imageFile);

		if (extraImages != null && extraImages.length > 0)
		{
			for (extraImg in extraImages)
			{
				if (extraImg != null && extraImg.length > 0)
					addFrames(extraImg);
			}
		}
	}

	public function getImage(image:String):FlxAtlasFrames
	{
		var isPacker:Bool = false;
		#if MODS_ALLOWED
		var modTxtToFind:String = Paths.modsTxt(image);
		var txtToFind:String = Paths.getPath('images/' + image + '.txt', TEXT);
		if (FileSystem.exists(modTxtToFind) || Paths.exists(txtToFind, TEXT))
			isPacker = true;
		#else
		if (Assets.exists(Paths.getPath('images/' + image + '.txt', TEXT)))
			isPacker = true;
		#end

		if (isPacker)
			return Paths.getPackerAtlas(image);

		return Paths.getSparrowAtlas(image);
	}

	public function addFrames(image:String):Void
	{
		var extra:FlxAtlasFrames = getImage(image);
		if (extra == null)
			return;

		if (frames == null)
		{
			frames = extra;
		}
		else
		{
			for (frame in extra.frames)
			{
				frames.pushFrame(frame);
			}
		}
	}

	public function victory():Void
	{
		if (hasAnimation('victory'))
			playSpecialAnim('victory', true);
		else if (hasAnimation('hey'))
			playSpecialAnim('hey', true);
	}

	public function finishAnim():Void
	{
		animation.finish();
	}

	public function playSpecialAnim(AnimName:String, Force:Bool = true, Reversed:Bool = false, Frame:Int = 0):Void
	{
		playAnim(AnimName, Force, Reversed, Frame);
		specialAnim = true;
	}

	override function update(elapsed:Float)
	{
		if (!debugMode && animation.curAnim != null)
		{
			if (heyTimer > 0)
			{
				heyTimer -= elapsed;
				if (heyTimer <= 0)
				{
					if (specialAnim && (animation.curAnim.name == 'hey' || animation.curAnim.name == 'cheer'))
					{
						specialAnim = false;
						dance();
					}
					heyTimer = 0;
				}
			}
			else if (specialAnim && animation.curAnim.finished)
			{
				if (animFinishCallback != null)
					animFinishCallback(animation.curAnim.name);
				if (!holdAnim)
				{
					specialAnim = false;
					dance();
				}
			}

			if (!isPlayer && animation.curAnim != null)
			{
				if (animation.curAnim.name.startsWith('sing'))
				{
					holdTimer += elapsed;
				}

				if (holdTimer >= Conductor.stepCrochet * 0.0011 * singDuration)
				{
					dance();
					holdTimer = 0;
				}
			}

			if (animation.curAnim != null && animation.curAnim.finished && hasAnimation(animation.curAnim.name + '-loop'))
			{
				playAnim(animation.curAnim.name + '-loop');
			}
		}
		super.update(elapsed);
	}

	/**
	 * FOR GF DANCING SHIT
	 */
	public function dance()
	{
		if (!debugMode && !skipDance && !specialAnim && !holdAnim)
		{
			if (danceIdle)
			{
				danced = !danced;

				if (danced)
					playAnim('danceRight' + idleSuffix);
				else
					playAnim('danceLeft' + idleSuffix);
			}
			else if (hasAnimation('idle' + idleSuffix))
			{
				playAnim('idle' + idleSuffix);
			}
		}
	}

	public function playAnim(AnimName:String, Force:Bool = false, Reversed:Bool = false, Frame:Int = 0):Void
	{
		specialAnim = false;
		animation.play(AnimName, Force, Reversed, Frame);

		var daOffset = animOffsets.get(AnimName);
		if (animOffsets.exists(AnimName))
		{
			offset.set(daOffset[0], daOffset[1]);
		}
		else
			offset.set(0, 0);

		if (curCharacter.startsWith('gf'))
		{
			if (AnimName == 'singLEFT')
			{
				danced = true;
			}
			else if (AnimName == 'singRIGHT')
			{
				danced = false;
			}

			if (AnimName == 'singUP' || AnimName == 'singDOWN')
			{
				danced = !danced;
			}
		}
	}

	public function recalculateDanceIdle()
	{
		var lastDanceIdle:Bool = danceIdle;
		danceIdle = (hasAnimation('danceLeft' + idleSuffix) && hasAnimation('danceRight' + idleSuffix));

		if (settingCharacterUp)
		{
			danceEveryNumBeats = (danceIdle ? 1 : 2);
		}
		else if (lastDanceIdle != danceIdle)
		{
			var calc:Float = danceEveryNumBeats;
			if (danceIdle)
				calc /= 2;
			else
				calc *= 2;

			danceEveryNumBeats = Math.round(Math.max(calc, 1));
		}
		settingCharacterUp = false;
	}

	public function addOffset(name:String, x:Float = 0, y:Float = 0)
	{
		animOffsets[name] = [x, y];
	}

	public function hasAnimation(name:String):Bool
	{
		return animation.getByName(name) != null;
	}

	public function quickAnimAdd(name:String, anim:String)
	{
		animation.addByPrefix(name, anim, 24, false);
	}
}
