package;

import Section.SwagSection;
import haxe.Json;
import haxe.format.JsonParser;
import lime.utils.Assets;
#if sys
import sys.FileSystem;
import sys.io.File;
#end

using StringTools;

typedef SwagSong =
{
	var song:String;
	var notes:Array<SwagSection>;
	var events:Array<Dynamic>;
	var bpm:Float;
	var needsVoices:Bool;
	var speed:Float;

	var player1:String;
	var player2:String;
	var player3:String; // deprecated, now replaced by gfVersion
	var gfVersion:String;
	var stage:String;

	var arrowSkin:String;
	var splashSkin:String;
	var validScore:Bool;

	@:optional var composer:String;
	@:optional var difficulty:Dynamic;
	@:optional var isRing:Bool;
	@:optional var noteStyle:String;
}

class Song
{
	public var song:String;
	public var notes:Array<SwagSection>;
	public var events:Array<Dynamic>;
	public var bpm:Float;
	public var needsVoices:Bool = true;
	public var arrowSkin:String;
	public var splashSkin:String;
	public var speed:Float = 1;
	public var stage:String;

	public var player1:String = 'bf';
	public var player2:String = 'dad';
	public var player3:String = 'gf'; // deprecated
	public var gfVersion:String = 'gf';

	private static function onLoadJson(songJson:SwagSong) // Convert old charts to newest format
	{
		if (songJson.gfVersion == null)
		{
			songJson.gfVersion = songJson.player3;
			songJson.player3 = null;
		}

		if (songJson.events == null)
		{
			songJson.events = [];
			for (secNum in 0...songJson.notes.length)
			{
				var sec:SwagSection = songJson.notes[secNum];

				var i:Int = 0;
				var notes:Array<Dynamic> = sec.sectionNotes;
				var len:Int = notes.length;
				while (i < len)
				{
					var note:Array<Dynamic> = notes[i];
					if (note[1] < 0)
					{
						songJson.events.push([note[0], [[note[2], note[3], note[4]]]]);
						notes.remove(note);
						len = notes.length;
					}
					else
						i++;
				}
			}
		}
	}

	public function new(song, notes, bpm)
	{
		this.song = song;
		this.notes = notes;
		this.bpm = bpm;
	}

	public static function getChartPath(jsonInput:String, ?folder:String):String
	{
		var formattedFolder:String = Paths.formatToSongPath(folder != null ? folder : jsonInput);
		var formattedSong:String = Paths.formatToSongPath(jsonInput);
		var relPath:String = formattedFolder + '/' + formattedSong;

		#if MODS_ALLOWED
		var modSong:String = Paths.modsSongJson(relPath);
		if (FileSystem.exists(modSong))
			return modSong;
		var modData:String = Paths.modsJson(relPath);
		if (FileSystem.exists(modData))
			return modData;
		#end

		var songPath:String = Paths.jsonSong(relPath);
		if (Paths.exists(songPath, TEXT))
			return songPath;

		var dataPath:String = Paths.jsonData(relPath);
		if (Paths.exists(dataPath, TEXT))
			return dataPath;

		return songPath;
	}

	public static function doesChartExist(jsonInput:String, ?folder:String):Bool
	{
		var path:String = getChartPath(jsonInput, folder);
		return Paths.exists(path, TEXT);
	}

	public static function loadFromJson(jsonInput:String, ?folder:String):SwagSong
	{
		var rawJson:String = null;

		var formattedFolder:String = Paths.formatToSongPath(folder != null ? folder : jsonInput);
		var formattedSong:String = Paths.formatToSongPath(jsonInput);

		var chartPath:String = getChartPath(jsonInput, folder);
		if (!Paths.exists(chartPath, TEXT) && formattedSong != formattedFolder)
		{
			// Fallback to base <song>/<song>.json when difficulty suffix file doesn't exist
			var fallbackPath:String = getChartPath(formattedFolder, formattedFolder);
			if (Paths.exists(fallbackPath, TEXT))
				chartPath = fallbackPath;
		}

		rawJson = Paths.getText(chartPath);
		if (rawJson != null)
		{
			rawJson = rawJson.trim();
			// Strip UTF-8 BOM if present
			if (rawJson.length > 0 && rawJson.charCodeAt(0) == 0xFEFF)
				rawJson = rawJson.substr(1);
			while (rawJson.length > 0 && !rawJson.endsWith("}"))
			{
				rawJson = rawJson.substr(0, rawJson.length - 1);
			}
		}

		var songJson:SwagSong = parseJSONshit(rawJson);
		if (jsonInput != 'events')
			StageData.loadDirectory(songJson);
		onLoadJson(songJson);
		return songJson;
	}

	public static function parseJSONshit(rawJson:String):SwagSong
	{
		var swagShit:SwagSong = cast Json.parse(rawJson).song;
		swagShit.validScore = true;
		return swagShit;
	}
}
