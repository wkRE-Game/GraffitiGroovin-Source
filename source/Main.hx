package;

import flixel.graphics.FlxGraphic;
import flixel.FlxG;
import flixel.FlxGame;
import flixel.FlxState;
import openfl.Assets;
import openfl.Lib;
import openfl.display.FPS;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.UncaughtErrorEvent;
import openfl.display.StageScaleMode;
import haxe.CallStack;
import haxe.Http;
import haxe.MainLoop;
import lime.app.Application;
#if sys
import sys.thread.Thread;
#end

using StringTools;

class Main extends Sprite
{
	public static var fpsVar:FPS;
	public static var plush(default, set):PlushInfo = null;
	public static var initializedSave:Bool = false;

	public var game:FlxGame;

	public static function main():Void
	{
		Lib.current.addChild(new Main());
	}

	public function new()
	{
		super();

		if (stage != null)
		{
			init();
		}
		else
		{
			addEventListener(Event.ADDED_TO_STAGE, init);
		}
	}

	private function init(?E:Event):Void
	{
		if (hasEventListener(Event.ADDED_TO_STAGE))
		{
			removeEventListener(Event.ADDED_TO_STAGE, init);
		}

		setupGame();
	}

	private function setupGame():Void
	{
		var gameWidth:Int = 1280;
		var gameHeight:Int = 720;
		var framerate:Int = 60;
		var skipSplash:Bool = true;
		var startFullscreen:Bool = false;

		loadSaveData();

		var initialState:Class<FlxState> = TitleState;
		if (FlxG.save.data.firstTime == null || FlxG.save.data.firstTime == true)
		{
			initialState = AttentionState;
		}

		ClientPrefs.loadDefaultKeys();
		FlxGraphic.defaultPersist = #if mobile false #else true #end;

		#if CRASH_HANDLER
		Lib.current.loaderInfo.uncaughtErrorEvents.addEventListener(UncaughtErrorEvent.UNCAUGHT_ERROR, onCrash);
		#else
		#if (cpp && !debug)
		Lib.current.loaderInfo.uncaughtErrorEvents.addEventListener(UncaughtErrorEvent.UNCAUGHT_ERROR, onCrash);
		#end
		#end

		// Flixel 5.x FlxGame constructor (zoom parameter removed)
		game = new FlxGame(gameWidth, gameHeight, initialState, framerate, framerate, skipSplash, startFullscreen);
		addChild(game);

		#if mobile
		FlxG.scaleMode = new mobile.MobileScaleMode();
		lime.system.System.allowScreenTimeout = !ClientPrefs.screensaver;
		#if android
		FlxG.android.preventDefaultKeys = [flixel.input.android.FlxAndroidKey.BACK];
		#end
		#end

		#if !mobile
		fpsVar = new FPS(10, 3, 0xFFFFFF);
		addChild(fpsVar);
		Lib.current.stage.align = "tl";
		Lib.current.stage.scaleMode = StageScaleMode.NO_SCALE;
		if (fpsVar != null)
		{
			fpsVar.visible = ClientPrefs.showFPS;
		}
		#else
		fpsVar = new FPS(10, 3, 0xFFFFFF);
		addChild(fpsVar);
		if (fpsVar != null)
		{
			fpsVar.visible = ClientPrefs.showFPS;
		}
		#end

		#if html5
		FlxG.autoPause = false;
		FlxG.mouse.visible = false;
		#end

		checkPlush();
	}

	private function onCrash(e:UncaughtErrorEvent):Void
	{
		var errMsg:String = "";
		var callStack:Array<StackItem> = CallStack.exceptionStack(true);
		for (stackItem in callStack)
		{
			switch (stackItem)
			{
				case FilePos(s, file, line, column):
					errMsg += file + " (line " + line + ")\n";
				default:
					errMsg += Std.string(stackItem) + "\n";
			}
		}
		errMsg += "\nUncaught Error: " + e.error;
		trace(errMsg);
		try
		{
			if (Application.current != null && Application.current.window != null)
				Application.current.window.alert(errMsg, "Error!");
		}
		catch (_:Dynamic) {}
		#if sys
		Sys.exit(1);
		#end
	}

	public static function loadSaveData():Void
	{
		if (initializedSave)
			return;

		initializedSave = true;
		FlxG.save.bind('funkin', 'ninjamuffin99');
		if (FlxG.save.data.firstTime == null)
			FlxG.save.data.firstTime = true;
		if (FlxG.save.data.plushie == null)
			FlxG.save.data.plushie = false;
	}

	public static function isChristmasTime():Bool
	{
		var now:Date = Date.now();
		// Date.getMonth() is 0-indexed (11 == December)
		return now.getMonth() == 11 && now.getDate() >= 10 && now.getDate() <= 31;
	}

	public static function set_plush(value:PlushInfo):PlushInfo
	{
		plush = value;
		if (value != null && initializedSave && FlxG.save.data != null)
		{
			if (FlxG.save.data.lastPlushiesLink != value.link)
			{
				FlxG.save.data.plushie = false;
			}
		}
		return plush;
	}

	public static function checkPlush():Void
	{
		#if sys
		Thread.create(function()
		{
			try
			{
				var http = new Http('https://raw.githubusercontent.com/NeeEoo/GraffitiGroovin-Internet/main/plush.txt');
				http.onData = function(data:String)
				{
					var lines:Array<String> = data.trim().split('\n');
					if (lines.length >= 2)
					{
						var timestamp:Float = Std.parseFloat(lines[0].trim());
						var url:String = lines[1].trim();
						if (!Math.isNaN(timestamp) && url.length > 0)
						{
							var info = new PlushInfo(timestamp, url);
							if (info.getTimeLeft() > 0)
							{
								MainLoop.runInMainThread(function()
								{
									plush = info;
								});
							}
						}
					}
				};
				http.onError = function(error:String)
				{
					// Offline or unavailable; ignore silently
				};
				http.request(false);
			}
			catch (e:Dynamic)
			{
				// Ignore network errors
			}
		});
		#end
	}
}
