package;

import animateatlas.AtlasFrameMaker;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.graphics.frames.FlxFrame.FlxFrameAngle;
import flixel.math.FlxPoint;
import flixel.math.FlxRect;
import haxe.io.Bytes;
import haxe.xml.Access;
import lime.utils.Assets;
import openfl.display.BitmapData;
import openfl.geom.Rectangle;
import openfl.media.Sound;
import openfl.system.System;
import openfl.utils.AssetType;
import openfl.utils.Assets as OpenFlAssets;
#if sys
import sys.FileSystem;
import sys.io.File;
#end

using StringTools;

class Paths
{
	inline public static var SOUND_EXT = #if web "mp3" #else "ogg" #end;
	inline public static var VIDEO_EXT = "mp4";
	inline public static var IMAGE_EXT = "png";

	#if MODS_ALLOWED
	public static var ignoreModFolders:Array<String> = [
		'characters',
		'custom_events',
		'custom_notetypes',
		'data',
		'songs',
		'music',
		'sounds',
		'shaders',
		'videos',
		'images',
		'stages',
		'weeks',
		'fonts',
		'scripts',
		'achievements'
	];
	#end

	public static function excludeAsset(key:String)
	{
		if (!dumpExclusions.contains(key))
			dumpExclusions.push(key);
	}

	public static var dumpExclusions:Array<String> = [
		'assets/music/freakyMenu.$SOUND_EXT',
		'assets/shared/music/breakfast.$SOUND_EXT',
		'assets/shared/music/tea-time.$SOUND_EXT',
	];

	@:access(openfl.display.BitmapData)
	inline static function destroyGraphic(graphic:FlxGraphic):Void
	{
		// Free GPU texture safely without double-disposing BitmapData (FlxG.bitmap.remove handles cleanup)
		if (graphic != null)
		{
			if (graphic.bitmap != null && graphic.bitmap.__texture != null)
			{
				graphic.bitmap.__texture.dispose();
				graphic.bitmap.__texture = null;
			}
			FlxG.bitmap.remove(graphic);
		}
	}

	/// haya I love you for the base cache dump I took to the max
	public static function clearUnusedMemory()
	{
		// clear non local assets in the tracked assets list
		for (key in currentTrackedAssets.keys())
		{
			// if it is not currently contained within the used local assets
			if (!localTrackedAssets.contains(key) && !dumpExclusions.contains(key))
			{
				// get rid of it
				var obj = currentTrackedAssets.get(key);
				@:privateAccess
				if (obj != null)
				{
					openfl.Assets.cache.removeBitmapData(key);
					destroyGraphic(obj);
					currentTrackedAssets.remove(key);
				}
			}
		}
		// run the garbage collector for good measure lmfao
		System.gc();
		#if cpp
		cpp.NativeGc.run(true);
		#end
	}

	// define the locally tracked assets
	public static var localTrackedAssets:Array<String> = [];

	public static function clearStoredMemory(?cleanUnused:Bool = false)
	{
		// clear anything not in the tracked assets list (preserve Flixel internal assets and live references)
		@:privateAccess
		for (key in FlxG.bitmap._cache.keys())
		{
			if (key == null || key.startsWith('flixel/') || dumpExclusions.contains(key))
				continue;
			var obj = FlxG.bitmap._cache.get(key);
			if (obj != null && !currentTrackedAssets.exists(key) && obj.useCount <= 0)
			{
				openfl.Assets.cache.removeBitmapData(key);
				destroyGraphic(obj);
			}
		}

		// clear all sounds that are cached
		for (key in currentTrackedSounds.keys())
		{
			if (!localTrackedAssets.contains(key) && !dumpExclusions.contains(key) && key != null)
			{
				Assets.cache.clear(key);
				currentTrackedSounds.remove(key);
			}
		}
		// flags everything to be cleared out next unused memory clear
		localTrackedAssets = [];
		#if !html5
		openfl.Assets.cache.clear("songs");
		#end
	}

	static public var currentModDirectory:String = '';
	static public var currentLevel:String;

	static public function setCurrentLevel(name:String)
	{
		currentLevel = name != null ? name.toLowerCase() : null;
	}

	public static function getPath(file:String, type:AssetType = TEXT, ?library:Null<String> = null):String
	{
		if (library != null)
			return getLibraryPath(file, library);

		if (currentLevel != null)
		{
			var levelPath:String = '';
			if (currentLevel != 'shared' && currentLevel != '')
			{
				levelPath = getLibraryPathForce(file, currentLevel);
				if (OpenFlAssets.exists(levelPath, type))
					return levelPath;
			}

			levelPath = getLibraryPathForce(file, "shared");
			if (OpenFlAssets.exists(levelPath, type))
				return levelPath;
		}

		return getPreloadPath(file);
	}

	static public function getLibraryPath(file:String, library = "preload"):String
	{
		return if (library == "preload" || library == "default" || library == "") getPreloadPath(file); else getLibraryPathForce(file, library);
	}

	inline static function getLibraryPathForce(file:String, library:String):String
	{
		var returnPath = '$library:assets/$library/$file';
		return returnPath;
	}

	inline public static function getPreloadPath(file:String = ''):String
	{
		return 'assets/$file';
	}

	inline static public function file(file:String, type:AssetType = TEXT, ?library:String):String
	{
		return getPath(file, type, library);
	}

	inline static public function txt(key:String, ?library:String):String
	{
		return getPath('data/$key.txt', TEXT, library);
	}

	inline static public function xml(key:String, ?library:String):String
	{
		return getPath('data/$key.xml', TEXT, library);
	}

	inline static public function jsonSong(key:String, ?library:String):String
	{
		return getLibraryPathForce('$key.json', library != null ? library : 'songs');
	}

	inline static public function jsonData(key:String, ?library:String):String
	{
		return getPath('data/$key.json', TEXT, library);
	}

	static public function json(key:String, ?library:String):String
	{
		var dataPath:String = jsonData(key, library);
		if (exists(dataPath, TEXT))
			return dataPath;
		var songPath:String = jsonSong(key, library);
		if (exists(songPath, TEXT))
			return songPath;
		return dataPath;
	}

	static public function shaderFragment(key:String, ?library:String):String
	{
		#if MODS_ALLOWED
		var modFile:String = modsShaderFragment(key);
		if (FileSystem.exists(modFile))
			return modFile;
		#end
		if (library != null)
			return getPath('shaders/$key.frag', TEXT, library);
		var libPath:String = getLibraryPathForce('$key.frag', 'shaders');
		if (OpenFlAssets.exists(libPath, TEXT))
			return libPath;
		return getPreloadPath('shaders/$key.frag');
	}

	static public function shaderVertex(key:String, ?library:String):String
	{
		#if MODS_ALLOWED
		var modFile:String = modsShaderVertex(key);
		if (FileSystem.exists(modFile))
			return modFile;
		#end
		if (library != null)
			return getPath('shaders/$key.vert', TEXT, library);
		var libPath:String = getLibraryPathForce('$key.vert', 'shaders');
		if (OpenFlAssets.exists(libPath, TEXT))
			return libPath;
		return getPreloadPath('shaders/$key.vert');
	}

	static public function shader(key:String, ?library:String):Dynamic
	{
		var fragPath:String = shaderFragment(key, library);
		var vertPath:String = shaderVertex(key, library);
		return {
			fragmentsrc: exists(fragPath, TEXT) ? getText(fragPath) : null,
			vertexsrc: exists(vertPath, TEXT) ? getText(vertPath) : null
		};
	}

	inline static public function lua(key:String, ?library:String):String
	{
		return getPath('$key.lua', TEXT, library);
	}

	static public function video(key:String):String
	{
		#if MODS_ALLOWED
		var file:String = modsVideo(key);
		if (FileSystem.exists(file))
		{
			return file;
		}
		#end
		if (key.endsWith('.$VIDEO_EXT'))
			return 'assets/videos/$key';
		return 'assets/videos/$key.$VIDEO_EXT';
	}

	static public function sound(key:String, ?library:String):Sound
	{
		var sound:Sound = returnSound('sounds', key, library);
		return sound;
	}

	inline static public function soundRandom(key:String, min:Int, max:Int, ?library:String):Sound
	{
		return sound(key + FlxG.random.int(min, max), library);
	}

	inline static public function music(key:String, ?library:String):Sound
	{
		var file:Sound = returnSound('music', key, library);
		return file;
	}

	inline static public function voicesNoChar(song:String):Sound
	{
		var songKey:String = '${formatToSongPath(song)}/Voices';
		return returnSound('songs', songKey);
	}

	static public function voices(song:String, ?char:String = null):Sound
	{
		var suffix:String = (char != null && char.length > 0) ? '-$char' : '';
		var songKey:String = '${formatToSongPath(song)}/Voices$suffix';
		return returnSound('songs', songKey);
	}

	inline static public function inst(song:String):Sound
	{
		var songKey:String = '${formatToSongPath(song)}/Inst';
		return returnSound('songs', songKey);
	}

	public static var currentTrackedAssets:Map<String, FlxGraphic> = [];

	static public function image(key:String, ?library:String, ?allowGPU:Bool = true):FlxGraphic
	{
		return returnGraphic(key, library, allowGPU);
	}

	public static function returnGraphic(key:String, ?library:String, ?allowGPU:Bool = true):FlxGraphic
	{
		#if MODS_ALLOWED
		var modKey:String = modsImages(key);
		if (FileSystem.exists(modKey))
		{
			if (!currentTrackedAssets.exists(modKey))
			{
				var newBitmap:BitmapData = BitmapData.fromFile(modKey);
				if (newBitmap != null)
				{
					var newGraphic:FlxGraphic = createGraphic(newBitmap, modKey, allowGPU);
					currentTrackedAssets.set(modKey, newGraphic);
				}
			}
			localTrackedAssets.push(modKey);
			return currentTrackedAssets.get(modKey);
		}
		#end

		var hasExt:Bool = key.endsWith('.png') || key.endsWith('.jpg') || key.endsWith('.jpeg');
		var imagePath:String = hasExt ? 'images/$key' : 'images/$key.$IMAGE_EXT';
		var path:String = getPath(imagePath, IMAGE, library);

		var resolvedImage:String = resolveOpenFlAssetPath(path, IMAGE);
		if (resolvedImage == null && !hasExt)
		{
			var jpgPath:String = getPath('images/$key.jpg', IMAGE, library);
			resolvedImage = resolveOpenFlAssetPath(jpgPath, IMAGE);
		}

		if (resolvedImage != null)
		{
			if (!currentTrackedAssets.exists(resolvedImage))
			{
				var bitmap:BitmapData = OpenFlAssets.getBitmapData(resolvedImage, false);
				if (bitmap != null)
				{
					var newGraphic:FlxGraphic = createGraphic(bitmap, resolvedImage, allowGPU);
					currentTrackedAssets.set(resolvedImage, newGraphic);
				}
			}
			localTrackedAssets.push(resolvedImage);
			return currentTrackedAssets.get(resolvedImage);
		}

		#if sys
		var rawPath:String = stripLibraryPrefix(path);
		if (FileSystem.exists(rawPath))
		{
			if (!currentTrackedAssets.exists(rawPath))
			{
				var bitmap:BitmapData = BitmapData.fromFile(rawPath);
				if (bitmap != null)
				{
					var newGraphic:FlxGraphic = createGraphic(bitmap, rawPath, allowGPU);
					currentTrackedAssets.set(rawPath, newGraphic);
				}
			}
			localTrackedAssets.push(rawPath);
			return currentTrackedAssets.get(rawPath);
		}
		if (!hasExt)
		{
			var rawJpg:String = stripLibraryPrefix(getPath('images/$key.jpg', IMAGE, library));
			if (FileSystem.exists(rawJpg))
			{
				if (!currentTrackedAssets.exists(rawJpg))
				{
					var bitmap:BitmapData = BitmapData.fromFile(rawJpg);
					if (bitmap != null)
					{
						var newGraphic:FlxGraphic = createGraphic(bitmap, rawJpg, allowGPU);
						currentTrackedAssets.set(rawJpg, newGraphic);
					}
				}
				localTrackedAssets.push(rawJpg);
				return currentTrackedAssets.get(rawJpg);
			}
		}
		#end

		trace('oh no its returning null NOOOO ($key, lib: $library)');
		return null;
	}

	private static function createGraphic(bitmap:BitmapData, key:String, allowGPU:Bool = true):FlxGraphic
	{
		#if !html5
		if (allowGPU && ClientPrefs.cacheOnGPU && bitmap.image != null && FlxG.stage != null && FlxG.stage.context3D != null)
		{
			@:privateAccess
			{
				if (bitmap.__texture == null)
				{
					bitmap.image.premultiplied = true;
					bitmap.disposeImage();
					bitmap.getTexture(FlxG.stage.context3D);
				}
			}
		}
		#end
		var newGraphic:FlxGraphic = FlxGraphic.fromBitmapData(bitmap, false, key);
		newGraphic.persist = true;
		newGraphic.destroyOnNoUse = false;
		return newGraphic;
	}

	static public function getTextFromFile(key:String, ?ignoreMods:Bool = false):String
	{
		#if sys
		#if MODS_ALLOWED
		if (!ignoreMods && FileSystem.exists(modFolders(key)))
			return File.getContent(modFolders(key));
		#end

		if (FileSystem.exists(getPreloadPath(key)))
			return File.getContent(getPreloadPath(key));

		if (currentLevel != null)
		{
			var levelPath:String = '';
			if (currentLevel != 'shared' && currentLevel != '')
			{
				levelPath = stripLibraryPrefix(getLibraryPathForce(key, currentLevel));
				if (FileSystem.exists(levelPath))
					return File.getContent(levelPath);
			}

			levelPath = stripLibraryPrefix(getLibraryPathForce(key, 'shared'));
			if (FileSystem.exists(levelPath))
				return File.getContent(levelPath);
		}
		#end
		var assetPath:String = getPath(key, TEXT);
		var resolvedAsset:String = resolveOpenFlAssetPath(assetPath, TEXT);
		if (resolvedAsset != null)
			return OpenFlAssets.getText(resolvedAsset);
		return null;
	}

	inline static public function font(key:String):String
	{
		#if MODS_ALLOWED
		var file:String = modsFont(key);
		if (FileSystem.exists(file))
		{
			return file;
		}
		#end
		return 'assets/fonts/$key';
	}

	static public function fileExists(key:String, type:AssetType, ?ignoreMods:Bool = false, ?library:String):Bool
	{
		#if MODS_ALLOWED
		if (!ignoreMods && (FileSystem.exists(mods(currentModDirectory + '/' + key)) || FileSystem.exists(mods(key))))
		{
			return true;
		}
		#end

		var path:String = getPath(key, type, library);
		if (resolveOpenFlAssetPath(path, type) != null)
		{
			return true;
		}
		#if sys
		if (FileSystem.exists(stripLibraryPrefix(path)))
		{
			return true;
		}
		#end
		return false;
	}

	static public function getSparrowAtlas(key:String, ?library:String):FlxAtlasFrames
	{
		#if MODS_ALLOWED
		var imageLoaded:FlxGraphic = image(key, library);
		var xmlExists:Bool = FileSystem.exists(modsXml(key));
		if (xmlExists)
		{
			return FlxAtlasFrames.fromSparrow(imageLoaded, File.getContent(modsXml(key)));
		}
		var xmlPath:String = file('images/$key.xml', TEXT, library);
		return FlxAtlasFrames.fromSparrow(imageLoaded, OpenFlAssets.exists(xmlPath, TEXT) ? xmlPath : getText(xmlPath));
		#else
		return FlxAtlasFrames.fromSparrow(image(key, library), file('images/$key.xml', TEXT, library));
		#end
	}

	static public function getPackerAtlas(key:String, ?library:String):FlxAtlasFrames
	{
		#if MODS_ALLOWED
		var imageLoaded:FlxGraphic = image(key, library);
		var txtExists:Bool = FileSystem.exists(modsTxt(key));
		if (txtExists)
		{
			return FlxAtlasFrames.fromSpriteSheetPacker(imageLoaded, File.getContent(modsTxt(key)));
		}
		var txtPath:String = file('images/$key.txt', TEXT, library);
		return FlxAtlasFrames.fromSpriteSheetPacker(imageLoaded, OpenFlAssets.exists(txtPath, TEXT) ? txtPath : getText(txtPath));
		#else
		return FlxAtlasFrames.fromSpriteSheetPacker(image(key, library), file('images/$key.txt', TEXT, library));
		#end
	}

	inline static public function formatToSongPath(path:String):String
	{
		return path != null ? path.toLowerCase().replace(' ', '-') : '';
	}

	public static function cacheSound(key:String, ?library:String, ?folder:String = 'sounds'):Sound
	{
		return returnSound(folder, key, library);
	}

	public static var currentTrackedSounds:Map<String, Sound> = [];

	public static function returnSound(path:String, key:String, ?library:String):Sound
	{
		#if MODS_ALLOWED
		var file:String = modsSounds(path, key);
		if (FileSystem.exists(file))
		{
			if (!currentTrackedSounds.exists(file))
			{
				currentTrackedSounds.set(file, Sound.fromFile(file));
			}
			localTrackedAssets.push(file);
			return currentTrackedSounds.get(file);
		}
		#end

		var gottenPath:String = getPath('$path/$key.$SOUND_EXT', SOUND, library);
		var strippedPath:String = stripLibraryPrefix(gottenPath);

		if (!currentTrackedSounds.exists(strippedPath))
		{
			var loaded:Sound = null;
			#if sys
			if (FileSystem.exists(strippedPath))
			{
				loaded = Sound.fromFile(strippedPath);
			}
			#end
			if (loaded == null)
			{
				var resolvedSnd:String = resolveOpenFlAssetPath(gottenPath, SOUND);
				if (resolvedSnd == null)
					resolvedSnd = resolveOpenFlAssetPath(gottenPath, MUSIC);
				if (resolvedSnd != null)
					loaded = OpenFlAssets.getSound(resolvedSnd, false);
			}
			if (loaded == null && path == 'songs')
			{
				var songsLibPath:String = getLibraryPathForce('$key.$SOUND_EXT', 'songs');
				if (OpenFlAssets.exists(songsLibPath, MUSIC) || OpenFlAssets.exists(songsLibPath, SOUND))
				{
					loaded = OpenFlAssets.getSound(songsLibPath, false);
				}
			}
			if (loaded == null)
				return null;

			currentTrackedSounds.set(strippedPath, loaded);
		}
		localTrackedAssets.push(strippedPath);
		return currentTrackedSounds.get(strippedPath);
	}

	private static function stripLibraryPrefix(path:String):String
	{
		if (path == null)
			return '';
		var idx:Int = path.indexOf(':');
		// Preserve Windows drive letters like C:\ or E:/
		if (idx > 1)
			return path.substr(idx + 1);
		return path;
	}

	public static function resolveOpenFlAssetPath(path:String, ?type:AssetType):String
	{
		if (path == null || path.length == 0)
			return null;
		if (OpenFlAssets.exists(path, type))
			return path;
		if (path.indexOf(':') < 0 && path.startsWith('assets/'))
		{
			var rest:String = path.substr(7);
			var slash:Int = rest.indexOf('/');
			if (slash > 0)
			{
				var lib:String = rest.substr(0, slash);
				var prefixed:String = lib + ':' + path;
				if (OpenFlAssets.exists(prefixed, type))
					return prefixed;
			}
		}
		return null;
	}

	public static function exists(path:String, ?type:AssetType):Bool
	{
		if (path == null || path.length == 0)
			return false;
		if (resolveOpenFlAssetPath(path, type) != null)
			return true;
		#if sys
		var stripped:String = stripLibraryPrefix(path);
		if (FileSystem.exists(stripped))
			return true;
		#end
		return false;
	}

	public static function getText(path:String):String
	{
		if (path == null || path.length == 0)
			return null;
		#if sys
		var stripped:String = stripLibraryPrefix(path);
		if (FileSystem.exists(stripped))
			return File.getContent(stripped);
		#end
		var resolved:String = resolveOpenFlAssetPath(path, TEXT);
		if (resolved != null)
			return OpenFlAssets.getText(resolved);
		return null;
	}

	public static function getBytes(path:String):Bytes
	{
		if (path == null || path.length == 0)
			return null;
		#if sys
		var stripped:String = stripLibraryPrefix(path);
		if (FileSystem.exists(stripped))
			return File.getBytes(stripped);
		#end
		var resolved:String = resolveOpenFlAssetPath(path, BINARY);
		if (resolved != null)
			return OpenFlAssets.getBytes(resolved);
		return null;
	}

	#if MODS_ALLOWED
	inline static public function mods(key:String = ''):String
	{
		return 'mods/' + key;
	}

	inline static public function modsFont(key:String):String
	{
		return modFolders('fonts/' + key);
	}

	inline static public function modsSongJson(key:String):String
	{
		return modFolders('songs/' + key + '.json');
	}

	inline static public function modsJson(key:String):String
	{
		return modFolders('data/' + key + '.json');
	}

	inline static public function modsVideo(key:String):String
	{
		return modFolders('videos/' + key + '.' + VIDEO_EXT);
	}

	inline static public function modsSounds(path:String, key:String):String
	{
		return modFolders(path + '/' + key + '.' + SOUND_EXT);
	}

	inline static public function modsImages(key:String):String
	{
		return modFolders('images/' + key + '.' + IMAGE_EXT);
	}

	inline static public function modsXml(key:String):String
	{
		return modFolders('images/' + key + '.xml');
	}

	inline static public function modsTxt(key:String):String
	{
		return modFolders('images/' + key + '.txt');
	}

	inline static public function modsShaderFragment(key:String, ?library:String):String
	{
		return modFolders('shaders/' + key + '.frag');
	}

	inline static public function modsShaderVertex(key:String, ?library:String):String
	{
		return modFolders('shaders/' + key + '.vert');
	}

	inline static public function modsAchievements(key:String):String
	{
		return modFolders('achievements/' + key + '.json');
	}

	static public function modFolders(key:String):String
	{
		if (currentModDirectory != null && currentModDirectory.length > 0)
		{
			var fileToCheck:String = mods(currentModDirectory + '/' + key);
			if (FileSystem.exists(fileToCheck))
			{
				return fileToCheck;
			}
		}
		return 'mods/' + key;
	}

	static public function getModDirectories():Array<String>
	{
		var list:Array<String> = [];
		var modsFolder:String = mods();
		if (FileSystem.exists(modsFolder))
		{
			for (folder in FileSystem.readDirectory(modsFolder))
			{
				var path = haxe.io.Path.join([modsFolder, folder]);
				if (FileSystem.isDirectory(path) && !ignoreModFolders.contains(folder) && !list.contains(folder))
				{
					list.push(folder);
				}
			}
		}
		return list;
	}
	#end
}
