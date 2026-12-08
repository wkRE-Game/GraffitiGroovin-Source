package;

#if desktop
import Discord.DiscordClient;
#end
import DialogueBoxPsych;
import FunkinLua;
import Note.EventNote;
import Section.SwagSection;
import Song.SwagSong;
import StageData;
import editors.CharacterEditorState;
import editors.ChartingState;
import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxObject;
import flixel.FlxSprite;
import flixel.FlxSubState;
import flixel.addons.display.FlxBackdrop;
import flixel.addons.effects.FlxTrail;
import flixel.addons.transition.FlxTransitionableState;
import flixel.effects.FlxFlicker;
import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.group.FlxSpriteGroup;
import flixel.input.keyboard.FlxKey;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.math.FlxRect;
import flixel.sound.FlxSound;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.ui.FlxBar;
import flixel.util.FlxColor;
import flixel.util.FlxSave;
import flixel.util.FlxSort;
import flixel.util.FlxStringUtil;
import flixel.util.FlxTimer;
import flxanimate.FlxAnimate;
import haxe.Json;
import openfl.display.BlendMode;
import openfl.events.KeyboardEvent;
import openfl.filters.BitmapFilter;
import openfl.filters.ShaderFilter;
import openfl.utils.Assets as OpenFlAssets;
#if sys
import sys.FileSystem;
import sys.io.File;
#end

using StringTools;

/**
 * Snapshot saved by the `Checkpoint` chart event and restored by `Go back if failed`.
 */
typedef CheckpointData =
{
	var score:Int;
	var time:Float;
	var eventIndex:Int;
	var lastStepHit:Int;
	var lastBeatHit:Int;
	var spawnIndex:Int;
	var curStep:Int;
	var curBeat:Int;
	@:optional var triggered:Bool;
}

class PlayState extends MusicBeatState
{
	public static var STRUM_X:Float = 42;
	public static var STRUM_X_MIDDLESCROLL:Float = -278;
	public static inline var OFFICIAL_SCALE_MULT:Float = 1.15;
	public static inline var OFFICIAL_PIXEL_SCALE_MULT:Float = 1.1;

	public static var ratingStuff:Array<Dynamic> = [
		['You Suck!', 0.2], // From 0% to 19%
		['Shit', 0.4], // From 20% to 39%
		['Bad', 0.5], // From 40% to 49%
		['Bruh', 0.6], // From 50% to 59%
		['Meh', 0.69], // From 60% to 68%
		['Nice', 0.7], // 69%
		['Good', 0.8], // From 70% to 79%
		['Great', 0.9], // From 80% to 89%
		['Sick!', 1], // From 90% to 99%
		['Perfect!!', 1] // The value on this one isn't used actually, since Perfect is always "1"
	];

	public static var curStage:String = '';
	public static var isPixelStage:Bool = false;
	public static var SONG:SwagSong = null;
	public static var isStoryMode:Bool = false;
	public static var storyWeek:Int = 0;
	public static var storyPlaylist:Array<String> = [];
	public static var storyDifficulty:Int = 1;

	public static var prevCamFollow:FlxPoint;
	public static var prevCamFollowPos:FlxObject;

	public static var changedDifficulty:Bool = false;
	public static var chartingMode:Bool = false;
	public static var campaignScore:Int = 0;
	public static var campaignMisses:Int = 0;
	public static var seenCutscene:Bool = false;
	public static var deathCounter:Int = 0;
	public static var daPixelZoom:Float = 6;
	public static var instance:PlayState;
	public static var flashColor:FlxColor = FlxColor.WHITE;
	public static var startOnTime:Float = 0;

	// Modchart / Lua / HScript storage
	public var modchartTweens:Map<String, FlxTween> = new Map<String, FlxTween>();
	public var modchartSprites:Map<String, ModchartSprite> = new Map<String, ModchartSprite>();
	public var modchartTimers:Map<String, FlxTimer> = new Map<String, FlxTimer>();
	public var modchartSounds:Map<String, FlxSound> = new Map<String, FlxSound>();
	public var modchartTexts:Map<String, ModchartText> = new Map<String, ModchartText>();
	public var modchartSaves:Map<String, FlxSave> = new Map<String, FlxSave>();
	public var variables:Map<String, Dynamic> = new Map<String, Dynamic>();

	// Event & character maps
	public var isCameraOnForcedPos:Bool = false;
	public var boyfriendMap:Map<String, Boyfriend> = new Map<String, Boyfriend>();
	public var dadMap:Map<String, Character> = new Map<String, Character>();
	public var gfMap:Map<String, Character> = new Map<String, Character>();

	public var BF_X:Float = 770;
	public var BF_Y:Float = 100;
	public var DAD_X:Float = 100;
	public var DAD_Y:Float = 100;
	public var GF_X:Float = 400;
	public var GF_Y:Float = 130;

	public var songSpeedTween:FlxTween;
	public var songSpeed(default, set):Float = 1;
	public var songSpeedType:String = "multiplicative";
	public var noteKillOffset:Float = 350;

	// Custom Graffiti Groovin' HUD & overlays
	public var skarletBar:HealthBarBoss;
	public var healthBar:HealthBar;
	public var overlay:FlxSprite;
	public var damage:Bool = false;
	private var _damageFilters:Array<BitmapFilter> = null;

	// Legacy icon accessors forwarding to Graffiti Groovin' HealthBar icons
	public var iconP1(get, never):Icon;
	public var iconP2(get, never):Icon;
	inline function get_iconP1():Icon return healthBar != null ? healthBar.iconP1 : null;
	inline function get_iconP2():Icon return healthBar != null ? healthBar.iconP2 : null;

	public var boyfriendGroup:FlxSpriteGroup;
	public var dadGroup:FlxSpriteGroup;
	public var gfGroup:FlxSpriteGroup;

	// Split vocal tracks (plus optional 4th track `Voices-cassete` in Streetstyle)
	public var vocals_dad:FlxSound;
	public var vocals_bf:FlxSound;
	public var vocals_cassete:FlxSound;
	public var vocals(get, never):FlxSound;
	inline function get_vocals():FlxSound return vocals_bf != null ? vocals_bf : vocals_dad;

	public var vocalsFinished_dad:Bool = false;
	public var vocalsFinished_bf:Bool = false;

	public var dad:Character = null;
	public var gf:Character = null;
	public var boyfriend:Boyfriend = null;

	// Non-destructive indexed note/event spawning (supports Checkpoint rewind)
	public var notes:FlxTypedGroup<Note>;
	public var allNotes:Array<Note> = [];
	public var unspawnNotes(get, never):Array<Note>;
	inline function get_unspawnNotes():Array<Note> return allNotes;
	public var spawnIndex:Int = 0;
	public var eventNotes:Array<EventNote> = [];
	public var eventIndex:Int = 0;

	private var strumLine:FlxSprite;
	public var trail:FlxTrail;

	public var camFollow:FlxPoint;
	public var camFollowPos:FlxObject;
	public var comboLayer:FlxSpriteGroup;

	public var strumLineNotes:FlxTypedGroup<StrumNote>;
	public var opponentStrums:FlxTypedGroup<StrumNote>;
	public var playerStrums:FlxTypedGroup<StrumNote>;
	public var grpNoteSplashes:FlxTypedGroup<NoteSplash>;

	public var camZooming:Bool = false;
	public var camZoomingMult:Float = 1;
	public var camZoomingDecay:Float = 1;
	public var zoomBeatingInterval:Int = 4;
	private var curSong:String = "";

	public var gfSpeed:Int = 1;
	public var health:Float = 1;
	public var combo:Int = 0;
	public var daScore:Int = 0;
	var songPercent:Float = 0;

	public var timeBarBG:AttachedSprite;
	public var timeBar:FlxBar;
	public var victory:Bool = false;

	public var sicks:Int = 0;
	public var goods:Int = 0;
	public var bads:Int = 0;
	public var shits:Int = 0;

	private var generatedMusic:Bool = false;
	public var endingSong:Bool = false;
	public var startingSong:Bool = false;
	private var updateTime:Bool = true;

	// Gameplay settings
	public var healthGain:Float = 1;
	public var healthLoss:Float = 1;
	public var instakillOnMiss:Bool = false;
	public var cpuControlled:Bool = false;
	public var practiceMode:Bool = false;

	public var botplaySine:Float = 0;
	public var botplayTxt:FlxFixedText;
	public var rating:FlxFixedText;
	public var pluScore:FlxFixedText;

	// 7-Camera Rendering Pipeline (camControls renders above camHUD and below camDialogue/camPause)
	public var camGame:FlxCamera;
	public var camUnderHUD:FlxCamera;
	public var camHUD:FlxCamera;
	public var camControls:FlxCamera;
	public var camDialogue:FlxCamera;
	public var camPause:FlxCamera;
	public var camOther:FlxCamera;
	public var cameraSpeed:Float = 1;

	// Mobile & Always-On Pause Controls
	public var pauseOverlay:mobile.PauseButtonOverlay;
	public var mobileHitbox:mobile.MobileHitbox;
	public var showMobileDodge:Bool = false;

	public var dialogueText:FlxText;
	public var doorMap:Map<String, FlxSprite> = new Map<String, FlxSprite>();
	public var trainGroup:FlxTypedGroup<FlxSprite>;
	var trainBody:FlxSprite;

	var dialogue:Array<String> = [];
	var dialogueJson:DialogueFile = null;

	public var songScore:Int = 0;
	public var songHits:Int = 0;
	public var songMisses:Int = 0;
	public var scoreTxt:FlxText;
	public var timeTxt:FlxFixedText;
	var scoreTxtTween:FlxTween;
	public var songCreditsPopup:SongCreditsPopup;

	public var defaultCamZoom:Float = 1.05;
	public var saveCamZoom:Float = 1.05;

	public var singAnimations:Array<String> = ['singLEFT', 'singDOWN', 'singUP', 'singRIGHT'];

	public var inCutscene:Bool = false;
	public var skipCountdown:Bool = false;
	public var songLength:Float = 0;

	public var boyfriendCameraOffset:Array<Float> = null;
	public var opponentCameraOffset:Array<Float> = null;
	public var girlfriendCameraOffset:Array<Float> = null;

	#if desktop
	var storyDifficultyText:String = "";
	var detailsText:String = "";
	var detailsPausedText:String = "";
	#end

	var keysPressed:Array<Bool> = [];
	var boyfriendIdleTime:Float = 0.0;
	var boyfriendIdled:Bool = false;

	public var luaArray:Array<FunkinLua> = [];
	private var luaDebugGroup:FlxTypedGroup<DebugLuaText>;
	public var introSoundsSuffix:String = '';

	private var debugKeysChart:Array<FlxKey>;
	private var debugKeysCharacter:Array<FlxKey>;
	private var keysArray:Array<Dynamic>;
	private var controlArray:Array<String>;

	// Stage & event visual helpers
	public var customPhillyInsert:Int = 0;
	public var cityTunnel:FlxSprite;
	public var upperBlackBar:FlxSprite;
	public var bottomBlackBar:FlxSprite;
	public var spritesToDestroy:Array<FlxBasic> = [];
	public var forceTimerLength:Float = -1;
	public var flash:FlxSprite;
	public var inverseIcons:Bool = false;

	// OpenAL lowpass audio filter managers
	public var audioEffectsInst:AudioEffects;
	public var audioEffectsVocalsDAD:AudioEffects;
	public var audioEffectsVocalsBF:AudioEffects;

	// Duet camera mode
	var _charCameras:Array<FlxCamera> = [];
	var _lerpVelocity:Float = 1;
	var _timeInSeconds:Float = 0;
	var _duetMode:Bool = false;
	var _stageGrp:FlxTypedGroup<FlxBasic>;

	// Dynamic shader management
	public var shaderArray:Array<BitmapFilter> = [];
	public var myShaders:Map<String, ShaderFilter> = new Map<String, ShaderFilter>();

	// Cutscenes & Battle System
	public var bike:MoraBikeCutscene;
	public var startSongCutscene:GraffitiVideo;
	public var midSongCutscene:GraffitiVideo;
	public var precachedEndCutscene:GraffitiVideo;
	public var stopCutsceneOnTime:Float = -1;

	var dialogueCount:Int = 0;
	public var psychDialogue:DialogueBoxPsych;
	public var graffitiDialogueBox:DialogueBoxGraffiti;
	var startTimer:FlxTimer;
	var finishTimer:FlxTimer = null;
	public var countdownSpr:FlxSprite;

	private var noteTypeMap:Map<String, Bool> = new Map<String, Bool>();
	private var eventPushedMap:Map<String, Bool> = new Map<String, Bool>();

	public var battleTimes:Array<Float> = [];
	public var failTimes:Array<Float> = [];
	public var battleSystem:BattleSystem;

	public var skipArrowStartTween:Bool = false;
	public var paused:Bool = false;
	public var startedCountdown:Bool = false;
	public var canPause:Bool = true;
	public var canReset:Bool = true;
	public var flashingCombo:Float = 0;

	// Checkpoint & rewind state
	public var useVisPosition:Bool = false;
	public var visSongPosition:Float = 0;
	public var iconOffset:Int = 26;
	public var isDead:Bool = false;
	public var flick:Bool = false;
	public var checkPoints:Array<CheckpointData> = [];
	public var curCheckpoint:Int = -1;
	public var passedCheckpoint:Bool = false;

	var cameraTwn:FlxTween;
	public var transitioning:Bool = false;

	public var totalPlayed:Int = 0;
	public var totalNotesHit:Float = 0.0;
	public var showCombo:Bool = true;
	public var showRating:Bool = true;
	public var strumsBlocked:Array<Bool> = [false, false, false, false];
	private var preventLuaRemove:Bool = false;

	var lastStepHit:Int = -1;
	public var canResync:Bool = true;
	var lightningStrikeBeat:Int = 0;
	var lightningOffset:Int = 8;
	var lastBeatHit:Int = -1;

	public var ratingName:String = '?';
	public var ratingPercent:Float = 0;
	public var ratingFC:String = '';

	// Hardcoded stage sprites: Pollo (Rushdown) & Junkyard
	public var polloGroup:FlxSpriteGroup;

	var junkBg:FlxSprite;
	var junkCity:FlxSprite;
	var junkBackstage:FlxSprite;
	var junkPalm:FlxSprite;
	var junkFloor:FlxSprite;
	var junkBas:FlxSprite;
	var junkBasketAtlas:FlxAnimate;
	var junkOverlay:FlxSprite;

	// Pre-countdown swap tracking for skarlet-countdown
	var _origDadName:String = null;
	var _usingSingleVocals:Bool = false;

	var previousFrameTime:Int = 0;
	var lastReportedPlayheadPosition:Int = 0;
	var songTime:Float = 0;

	override public function create()
	{
		Paths.clearStoredMemory();

		// For Lua / HScript / BattleSystem access
		instance = this;

		debugKeysChart = ClientPrefs.copyKey(ClientPrefs.keyBinds.get('debug_1'));
		debugKeysCharacter = ClientPrefs.copyKey(ClientPrefs.keyBinds.get('debug_2'));
		PauseSubState.songName = null;

		keysArray = [
			ClientPrefs.copyKey(ClientPrefs.keyBinds.get('note_left')),
			ClientPrefs.copyKey(ClientPrefs.keyBinds.get('note_down')),
			ClientPrefs.copyKey(ClientPrefs.keyBinds.get('note_up')),
			ClientPrefs.copyKey(ClientPrefs.keyBinds.get('note_right'))
		];
		controlArray = ['NOTE_LEFT', 'NOTE_DOWN', 'NOTE_UP', 'NOTE_RIGHT'];

		for (i in 0...keysArray.length)
			keysPressed.push(false);

		if (FlxG.sound.music != null)
			FlxG.sound.music.stop();

		// Gameplay settings
		healthGain = ClientPrefs.getGameplaySetting('healthgain', 1);
		healthLoss = ClientPrefs.getGameplaySetting('healthloss', 1);
		instakillOnMiss = ClientPrefs.getGameplaySetting('instakill', false);
		practiceMode = ClientPrefs.getGameplaySetting('practice', false);
		cpuControlled = ClientPrefs.getGameplaySetting('botplay', false);

		// Setup 7-camera stack (Flixel 5 compatible: defaultDrawTarget = false on overlay cameras)
		camGame = new FlxCamera();
		camUnderHUD = new FlxCamera();
		camHUD = new FlxCamera();
		camControls = new FlxCamera();
		camDialogue = new FlxCamera();
		camPause = new FlxCamera();
		camOther = new FlxCamera();

		camUnderHUD.bgColor.alpha = 0;
		camHUD.bgColor.alpha = 0;
		camControls.bgColor.alpha = 0;
		camDialogue.bgColor.alpha = 0;
		camPause.bgColor.alpha = 0;
		camOther.bgColor.alpha = 0;

		FlxG.cameras.reset(camGame);
		FlxG.cameras.add(camUnderHUD, false);
		FlxG.cameras.add(camHUD, false);
		FlxG.cameras.add(camControls, false);
		FlxG.cameras.add(camDialogue, false);
		FlxG.cameras.add(camPause, false);
		FlxG.cameras.add(camOther, false);

		grpNoteSplashes = new FlxTypedGroup<NoteSplash>();
		CustomFadeTransition.nextCamera = camOther;

		persistentUpdate = true;
		persistentDraw = true;

		if (SONG == null)
			SONG = Song.loadFromJson('soda-pop', 'soda-pop');

		Conductor.mapBPMChanges(SONG);
		Conductor.changeBPM(SONG.bpm);

		#if desktop
		storyDifficultyText = CoolUtil.difficultyString();
		if (isStoryMode && WeekData.getCurrentWeek() != null)
			detailsText = "Story Mode: " + WeekData.getCurrentWeek().weekName;
		else
			detailsText = "Freeplay";
		detailsPausedText = "Paused - " + detailsText;
		#end

		GameOverSubstate.resetVariables();
		var songName:String = Paths.formatToSongPath(SONG.song);

		curStage = PlayState.SONG.stage;
		if (curStage == null || curStage.length < 1)
		{
			curStage = 'stage';
		}

		var stageData:StageFile = StageData.getStageFile(curStage);
		if (stageData == null)
		{
			stageData = {
				directory: "",
				defaultZoom: 0.9,
				isPixelStage: false,
				boyfriend: [770, 100],
				girlfriend: [400, 130],
				opponent: [100, 100],
				hide_girlfriend: false,
				camera_boyfriend: [0, 0],
				camera_opponent: [0, 0],
				camera_girlfriend: [0, 0],
				camera_speed: 1
			};
		}

		if (stageData.directory != null && stageData.directory.length > 0)
			Paths.setCurrentLevel(stageData.directory);

		defaultCamZoom = stageData.defaultZoom;
		saveCamZoom = defaultCamZoom;
		isPixelStage = stageData.isPixelStage;
		BF_X = stageData.boyfriend[0];
		BF_Y = stageData.boyfriend[1];
		GF_X = stageData.girlfriend[0];
		GF_Y = stageData.girlfriend[1];
		DAD_X = stageData.opponent[0];
		DAD_Y = stageData.opponent[1];

		if (stageData.camera_speed != null)
			cameraSpeed = stageData.camera_speed;

		boyfriendCameraOffset = stageData.camera_boyfriend != null ? stageData.camera_boyfriend : [0, 0];
		opponentCameraOffset = stageData.camera_opponent != null ? stageData.camera_opponent : [0, 0];
		girlfriendCameraOffset = stageData.camera_girlfriend != null ? stageData.camera_girlfriend : [0, 0];

		boyfriendGroup = new FlxSpriteGroup(BF_X, BF_Y);
		dadGroup = new FlxSpriteGroup(DAD_X, DAD_Y);
		gfGroup = new FlxSpriteGroup(GF_X, GF_Y);
		_stageGrp = new FlxTypedGroup<FlxBasic>();

		// Apply stage JSON shaders (e.g. ["bloom", "halo"] on alleyway/fightuwu, ["bloom"] on junkyard)
		if (stageData.shaders != null)
		{
			for (shName in stageData.shaders)
			{
				addShader(shName);
			}
		}

		// Build hardcoded Haxe stages (`junkyard`, `pollo`, `stage`)
		buildHardcodedStage(songName);

		if (isPixelStage)
			introSoundsSuffix = '-pixel';

		add(gfGroup);
		add(dadGroup);
		add(boyfriendGroup);

		#if LUA_ALLOWED
		luaDebugGroup = new FlxTypedGroup<DebugLuaText>();
		luaDebugGroup.cameras = [camOther];
		add(luaDebugGroup);
		#end

		// Global Lua scripts
		#if LUA_ALLOWED
		var filesPushed:Array<String> = [];
		var foldersToCheck:Array<String> = [Paths.getPreloadPath('scripts/')];
		#if MODS_ALLOWED
		foldersToCheck.insert(0, Paths.mods('scripts/'));
		if (Paths.currentModDirectory != null && Paths.currentModDirectory.length > 0)
			foldersToCheck.insert(0, Paths.mods(Paths.currentModDirectory + '/scripts/'));
		#end
		#if sys
		for (folder in foldersToCheck)
		{
			if (FileSystem.exists(folder))
			{
				for (file in FileSystem.readDirectory(folder))
				{
					if (file.endsWith('.lua') && !filesPushed.contains(file))
					{
						luaArray.push(new FunkinLua(folder + file));
						filesPushed.push(file);
					}
				}
			}
		}
		#end
		var scriptsPrefix:String = Paths.getPreloadPath('scripts/');
		for (assetPath in OpenFlAssets.list(TEXT))
		{
			if (assetPath.startsWith(scriptsPrefix) && assetPath.endsWith('.lua'))
			{
				var fileName:String = assetPath.substr(scriptsPrefix.length);
				if (!fileName.contains('/') && !filesPushed.contains(fileName))
				{
					luaArray.push(new FunkinLua(assetPath));
					filesPushed.push(fileName);
				}
			}
		}
		#end

		// Stage Lua scripts (loaded from mods/ or bundled assets/stages/<curStage>.lua)
		#if LUA_ALLOWED
		var doPush:Bool = false;
		var luaFile:String = 'stages/' + curStage + '.lua';
		#if MODS_ALLOWED
		if (FileSystem.exists(Paths.modFolders(luaFile)))
		{
			luaFile = Paths.modFolders(luaFile);
			doPush = true;
		}
		else
		#end
		{
			luaFile = Paths.getPreloadPath(luaFile);
			if (luaAssetExists(luaFile))
				doPush = true;
		}
		if (doPush)
			luaArray.push(new FunkinLua(luaFile));
		#end

		// Characters
		var gfVersion:String = SONG.gfVersion;
		if (gfVersion == null || gfVersion.length < 1)
		{
			gfVersion = 'gf';
			SONG.gfVersion = gfVersion;
		}

		if (!stageData.hide_girlfriend)
		{
			gf = new Character(0, 0, gfVersion);
			gf.isGF = true;
			startCharacterPos(gf);
			gf.scrollFactor.set(0.95, 0.95);
			gfGroup.add(gf);
			startCharacterLua(gf.curCharacter);
		}

		dad = new Character(0, 0, SONG.player2);
		startCharacterPos(dad, true);
		dadGroup.add(dad);
		dadMap.set(dad.curCharacter, dad);
		startCharacterLua(dad.curCharacter);

		boyfriend = new Boyfriend(0, 0, SONG.player1);
		startCharacterPos(boyfriend);
		boyfriendGroup.add(boyfriend);
		boyfriendMap.set(boyfriend.curCharacter, boyfriend);
		startCharacterLua(boyfriend.curCharacter);

		if (curStage == 'pollo')
		{
			if (dad != null) dad.alpha = 0.01;
			if (boyfriend != null) boyfriend.alpha = 0.01;
			if (gf != null) gf.alpha = 0.01;
		}

		// Pre-cache skarlet-countdown if song uses animated Skarlet countdown
		if (songName == 'soda-pop' || songName == 'groovin' || songName == 'fuss' || songName == 'candy-sauce')
		{
			addCharacterToList('skarlet-countdown', 1);
		}

		// Junkyard foreground overlay goes above characters
		if (curStage == 'junkyard' && junkOverlay != null)
		{
			add(junkOverlay);
		}

		var camPos:FlxPoint = new FlxPoint(girlfriendCameraOffset[0], girlfriendCameraOffset[1]);
		if (gf != null)
		{
			camPos.x += gf.getGraphicMidpoint().x + gf.cameraPosition[0];
			camPos.y += gf.getGraphicMidpoint().y + gf.cameraPosition[1];
		}
		else
		{
			camPos.x = dad.getGraphicMidpoint().x + 150 + dad.cameraPosition[0] + opponentCameraOffset[0];
			camPos.y = dad.getGraphicMidpoint().y - 100 + dad.cameraPosition[1] + opponentCameraOffset[1];
		}

		if (dad.curCharacter.startsWith('gf'))
		{
			dad.setPosition(GF_X, GF_Y);
			if (gf != null)
				gf.visible = false;
		}

		// Psych JSON dialogue fallback (legacy)
		var psychDialFile:String = Paths.json(songName + '/dialogue');
		if (OpenFlAssets.exists(psychDialFile))
		{
			dialogueJson = DialogueBoxPsych.parseDialogue(psychDialFile);
		}

		Conductor.songPosition = -5000;

		// Cinematic black bars & flash on camUnderHUD
		upperBlackBar = new FlxSprite(0, -FlxG.height * 0.5).makeGraphic(FlxG.width, Std.int(FlxG.height * 0.5), FlxColor.BLACK);
		upperBlackBar.scrollFactor.set();
		upperBlackBar.cameras = [camUnderHUD];
		add(upperBlackBar);

		bottomBlackBar = new FlxSprite(0, FlxG.height).makeGraphic(FlxG.width, Std.int(FlxG.height * 0.5), FlxColor.BLACK);
		bottomBlackBar.scrollFactor.set();
		bottomBlackBar.cameras = [camUnderHUD];
		add(bottomBlackBar);

		flash = new FlxSprite(0, 0).makeGraphic(FlxG.width, FlxG.height, FlxColor.WHITE);
		flash.scrollFactor.set();
		flash.alpha = 0;
		flash.cameras = [camUnderHUD];
		add(flash);

		// Strumline & Timer HUD
		var isDownScroll:Bool = ClientPrefs.effectiveDownScroll();
		var isOfficial:Bool = ClientPrefs.isOfficialLayout();
		strumLine = new FlxSprite((ClientPrefs.middleScroll && !isOfficial) ? STRUM_X_MIDDLESCROLL : STRUM_X, 50).makeGraphic(FlxG.width, 10);
		if (isOfficial)
			strumLine.y = FlxG.height - 175;
		else if (isDownScroll)
			strumLine.y = FlxG.height - 150;
		strumLine.scrollFactor.set();

		var showTime:Bool = (ClientPrefs.timeBarType != 'Disabled');
		timeTxt = new FlxFixedText(STRUM_X + (FlxG.width / 2) - 248, 19, 400, "", 32);
		timeTxt.setFormat(Paths.font("vcr.ttf"), 32, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		timeTxt.scrollFactor.set();
		timeTxt.alpha = 0;
		timeTxt.borderSize = 2;
		timeTxt.visible = showTime;
		if (isDownScroll)
			timeTxt.y = FlxG.height - 44;
		if (ClientPrefs.timeBarType == 'Song Name')
			timeTxt.text = SONG.song;
		updateTime = showTime;

		timeBarBG = new AttachedSprite('timeBar');
		timeBarBG.x = timeTxt.x;
		timeBarBG.y = timeTxt.y + (timeTxt.height / 4);
		timeBarBG.scrollFactor.set();
		timeBarBG.alpha = 0;
		timeBarBG.visible = showTime;
		timeBarBG.color = FlxColor.BLACK;
		timeBarBG.xAdd = -4;
		timeBarBG.yAdd = -4;
		add(timeBarBG);

		timeBar = new FlxBar(timeBarBG.x + 4, timeBarBG.y + 4, LEFT_TO_RIGHT, Std.int(timeBarBG.width - 8), Std.int(timeBarBG.height - 8), this,
			'songPercent', 0, 1);
		timeBar.scrollFactor.set();
		timeBar.createFilledBar(0xFF000000, 0xFFFFFFFF);
		timeBar.numDivisions = 800;
		timeBar.alpha = 0;
		timeBar.visible = showTime;
		add(timeBar);
		add(timeTxt);
		timeBarBG.sprTracker = timeBar;

		comboLayer = new FlxSpriteGroup();
		comboLayer.cameras = [camHUD];

		songCreditsPopup = new SongCreditsPopup();
		songCreditsPopup.cameras = [camUnderHUD];
		add(songCreditsPopup);

		strumLineNotes = new FlxTypedGroup<StrumNote>();
		add(strumLineNotes);

		if (ClientPrefs.timeBarType == 'Song Name')
		{
			timeTxt.size = 24;
			timeTxt.y += 3;
		}

		var splash:NoteSplash = new NoteSplash(100, 100, 0);
		grpNoteSplashes.add(splash);
		splash.alpha = 0.0;

		opponentStrums = new FlxTypedGroup<StrumNote>();
		playerStrums = new FlxTypedGroup<StrumNote>();

		// Generate notes, split vocals, and events
		generateSong(SONG.song);

		// Load custom notetype & event Lua scripts
		#if LUA_ALLOWED
		for (notetype in noteTypeMap.keys())
		{
			var luaToLoad:String = #if MODS_ALLOWED Paths.modFolders('custom_notetypes/' + notetype + '.lua') #else '' #end;
			if (luaToLoad.length > 0 #if sys && FileSystem.exists(luaToLoad) #end)
			{
				luaArray.push(new FunkinLua(luaToLoad));
			}
			else
			{
				luaToLoad = Paths.getPreloadPath('custom_notetypes/' + notetype + '.lua');
				if (luaAssetExists(luaToLoad))
					luaArray.push(new FunkinLua(luaToLoad));
			}
		}
		for (event in eventPushedMap.keys())
		{
			var luaToLoad:String = #if MODS_ALLOWED Paths.modFolders('custom_events/' + event + '.lua') #else '' #end;
			if (luaToLoad.length > 0 #if sys && FileSystem.exists(luaToLoad) #end)
			{
				luaArray.push(new FunkinLua(luaToLoad));
			}
			else
			{
				luaToLoad = Paths.getPreloadPath('custom_events/' + event + '.lua');
				if (luaAssetExists(luaToLoad))
					luaArray.push(new FunkinLua(luaToLoad));
			}
		}
		#end
		noteTypeMap.clear();
		eventPushedMap.clear();

		// Camera follow setup
		camFollow = new FlxPoint();
		camFollowPos = new FlxObject(0, 0, 1, 1);

		snapCamFollowToPos(camPos.x, camPos.y);
		if (prevCamFollow != null)
		{
			camFollow = prevCamFollow;
			prevCamFollow = null;
		}
		if (prevCamFollowPos != null)
		{
			camFollowPos = prevCamFollowPos;
			prevCamFollowPos = null;
		}
		add(camFollowPos);

		FlxG.camera.follow(camFollowPos, LOCKON, 1);
		FlxG.camera.zoom = defaultCamZoom;
		FlxG.camera.focusOn(camFollow);

		FlxG.worldBounds.set(0, 0, FlxG.width, FlxG.height);
		FlxG.fixedTimestep = false;
		moveCameraSection(0);

		// Custom Graffiti Groovin' HealthBar & HealthBarBoss (matches GraffitiGroovin.exe 1:1)
		if (songName == 'freakpunk')
		{
			skarletBar = new HealthBarBoss(0, 0, SONG.player1, isDownScroll);
			add(skarletBar);
		}
		else
		{
			healthBar = new HealthBar(0, 0, SONG.player1, SONG.player2, isDownScroll);
			add(healthBar);
		}
		add(comboLayer);

		botplayTxt = new FlxFixedText(400, timeBarBG.y + 55, FlxG.width - 800, "BOTPLAY", 32);
		botplayTxt.setFormat(Paths.font("vcr.ttf"), 32, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		botplayTxt.scrollFactor.set();
		botplayTxt.borderSize = 1.25;
		botplayTxt.visible = cpuControlled;
		add(botplayTxt);
		if (isDownScroll)
			botplayTxt.y = timeBarBG.y - 78;

		// Custom Akira rating & plus-score HUD text inside comboLayer
		rating = new FlxFixedText(0, 80, FlxG.width, "");
		rating.setFormat(Paths.font("akira.ttf"), 40, FlxColor.WHITE, CENTER);
		rating.borderStyle = FlxTextBorderStyle.OUTLINE;
		rating.borderColor = FlxColor.BLACK;
		rating.borderSize = 2;
		rating.borderQuality = 1;
		rating.antialiasing = PlayState.isPixelStage ? false : ClientPrefs.globalAntialiasing;
		rating.setGraphicSize(Std.int(PlayState.isPixelStage ? rating.width * daPixelZoom * 0.85 : rating.width * 0.7));
		rating.fieldWidth = 400;
		rating.screenCenter(X);

		pluScore = new FlxFixedText(0, rating.y + rating.height - 15, FlxG.width, "");
		pluScore.setFormat(Paths.font("akira.ttf"), 45, FlxColor.WHITE, CENTER);
		pluScore.borderStyle = FlxTextBorderStyle.OUTLINE;
		pluScore.borderColor = FlxColor.BLACK;
		pluScore.borderSize = 3;
		pluScore.borderQuality = 1;
		pluScore.antialiasing = PlayState.isPixelStage ? false : ClientPrefs.globalAntialiasing;
		pluScore.setGraphicSize(Std.int(PlayState.isPixelStage ? pluScore.width * daPixelZoom * 0.85 : pluScore.width * 0.7));
		pluScore.fieldWidth = 400;
		pluScore.screenCenter(X);

		comboLayer.add(pluScore);
		comboLayer.add(rating);
		comboLayer.visible = !ClientPrefs.hideHud && showRating;

		add(grpNoteSplashes);

		overlay = new FlxSprite().loadGraphic(Paths.image('hud/overlay', 'skarlet'));
		overlay.antialiasing = true;
		overlay.setGraphicSize(FlxG.width, FlxG.height);
		overlay.alpha = 0.00001;
		overlay.updateHitbox();
		overlay.screenCenter();
		add(overlay);

		strumLineNotes.cameras = [camHUD];
		grpNoteSplashes.cameras = [camHUD];
		notes.cameras = [camHUD];
		if (skarletBar != null)
			skarletBar.cameras = [camHUD];
		if (healthBar != null)
			healthBar.cameras = [camHUD];
		botplayTxt.cameras = [camHUD];
		overlay.cameras = [camHUD];
		timeBar.cameras = [camHUD];
		timeBarBG.cameras = [camHUD];
		timeTxt.cameras = [camHUD];

		reloadHealthBarColors();

		startingSong = true;

		// Song-specific Lua scripts
		#if LUA_ALLOWED
		var songScriptsPushed:Array<String> = [];
		var songFolders:Array<String> = [
			Paths.getPreloadPath('data/' + songName + '/'),
			Paths.getPreloadPath('songs/' + songName + '/')
		];
		#if MODS_ALLOWED
		songFolders.insert(0, Paths.mods('data/' + songName + '/'));
		if (Paths.currentModDirectory != null && Paths.currentModDirectory.length > 0)
			songFolders.insert(0, Paths.mods(Paths.currentModDirectory + '/data/' + songName + '/'));
		#end
		#if sys
		for (folder in songFolders)
		{
			if (FileSystem.exists(folder))
			{
				for (file in FileSystem.readDirectory(folder))
				{
					if (file.endsWith('.lua') && !songScriptsPushed.contains(file))
					{
						luaArray.push(new FunkinLua(folder + file));
						songScriptsPushed.push(file);
					}
				}
			}
		}
		#end
		var assetSongPrefixes:Array<String> = [
			Paths.getPreloadPath('data/' + songName + '/'),
			Paths.getPreloadPath('songs/' + songName + '/'),
			'songs:assets/songs/' + songName + '/'
		];
		for (assetPath in OpenFlAssets.list(TEXT))
		{
			if (!assetPath.endsWith('.lua'))
				continue;
			for (prefix in assetSongPrefixes)
			{
				if (assetPath.startsWith(prefix))
				{
					var fileName:String = assetPath.substr(prefix.length);
					if (!fileName.contains('/') && !songScriptsPushed.contains(fileName))
					{
						luaArray.push(new FunkinLua(assetPath));
						songScriptsPushed.push(fileName);
					}
					break;
				}
			}
		}
		#end

		syncLuaScrollGlobals();
		createMobileControls();

		// Intro cutscenes / dialogue (1:1 with GraffitiGroovin.exe)
		var daSong:String = Paths.formatToSongPath(curSong);
		if (daSong == 'freakpunk')
		{
			flash.color = 0xFFFF53E2;
			startSongCutscene = videoOnStart('CUTSCENE_FREAKPUNK', 10.55);
		}
		else if (daSong == 'streetstyle')
		{
			startSongCutscene = videoOnStart('CUTSCENE_STREETSTYLE', 21.0);
		}
		else if (isStoryMode && !seenCutscene)
		{
			switch (daSong)
			{
				case 'beat-it':
					camHUD.fade(FlxColor.BLACK, 0.1);
					graffitiDialogue(['Mora', 'Skarlet'], startCountdown, false, true, 'mora_intentions', false);
				case 'groovin' | 'soda-pop':
					graffitiDialogue(['Skarlet', 'Bf'], startCountdown, false, true, 'subway', false);
				case 'rushdown':
					if (ClientPrefs.cutscenes)
						startVideo('henchmen_cutscene', startCountdown);
					else
						startCountdown();
				default:
					startCountdown();
			}
		}
		else
		{
			startCountdown();
		}

		recalculateRating();

		// Precache common gameplay sounds
		if (ClientPrefs.hitsoundVolume > 0)
			CoolUtil.precacheSound('hitsound');
		CoolUtil.precacheSound('missnote1');
		CoolUtil.precacheSound('missnote2');
		CoolUtil.precacheSound('missnote3');

		if (PauseSubState.songName != null && PauseSubState.songName.length > 0)
			CoolUtil.precacheMusic(PauseSubState.songName);
		else if (ClientPrefs.pauseMusic != 'None')
			CoolUtil.precacheMusic(Paths.formatToSongPath(ClientPrefs.pauseMusic));

		#if desktop
		DiscordClient.changePresence(detailsText, SONG.song + " (" + storyDifficultyText + ")", dad.healthIcon);
		#end

		if (!ClientPrefs.controllerMode)
		{
			FlxG.stage.addEventListener(KeyboardEvent.KEY_DOWN, onKeyPress);
			FlxG.stage.addEventListener(KeyboardEvent.KEY_UP, onKeyRelease);
		}

		Conductor.safeZoneOffset = (ClientPrefs.safeFrames / 60) * 1000;
		callOnLuas('onCreatePost', []);

		super.create();

		Paths.clearUnusedMemory();
		CustomFadeTransition.nextCamera = camOther;
	}

	/**
	 * Builds the hardcoded Haxe stages (`junkyard`, `pollo`, `stage`).
	 * All other stages (`alleyway`, `basket`, `fightuwu`, `halloween`, `matthew`,
	 * `philly`, `subway`) are constructed by their `assets/stages/<stage>.lua` scripts.
	 */
	private function buildHardcodedStage(songName:String):Void
	{
		switch (curStage)
		{
			case 'junkyard':
				junkBg = new FlxSprite(-600, -450).loadGraphic(Paths.image('background', 'junkyard'));
				junkBg.scrollFactor.set(0.2, 0.2);
				junkBg.scale.set(1.2, 1.2);
				junkBg.updateHitbox();
				junkBg.antialiasing = ClientPrefs.globalAntialiasing;
				add(junkBg);

				junkCity = new FlxSprite(-500, -250).loadGraphic(Paths.image('city', 'junkyard'));
				junkCity.scrollFactor.set(0.45, 0.45);
				junkCity.antialiasing = ClientPrefs.globalAntialiasing;
				add(junkCity);

				junkBackstage = new FlxSprite(-450, -200).loadGraphic(Paths.image('backstage', 'junkyard'));
				junkBackstage.scrollFactor.set(0.75, 0.75);
				junkBackstage.antialiasing = ClientPrefs.globalAntialiasing;
				add(junkBackstage);

				if (!ClientPrefs.lowQuality)
				{
					junkPalm = new FlxSprite(-400, -200).loadGraphic(Paths.image('palm', 'junkyard'));
					junkPalm.scrollFactor.set(0.85, 0.85);
					junkPalm.antialiasing = ClientPrefs.globalAntialiasing;
					add(junkPalm);
				}

				junkFloor = new FlxSprite(-500, 620).loadGraphic(Paths.image('floor', 'junkyard'));
				junkFloor.scrollFactor.set(1.0, 1.0);
				junkFloor.antialiasing = ClientPrefs.globalAntialiasing;
				add(junkFloor);

				if (songName == 'carrotbyte')
				{
					junkBas = new FlxSprite(1194, 778).loadGraphic(Paths.image('bas', 'junkyard'));
					junkBas.scrollFactor.set(1.0, 1.0);
					junkBas.antialiasing = ClientPrefs.globalAntialiasing;
					add(junkBas);

					var basketPath:String = Paths.getPath('images/basket', TEXT, 'junkyard');
					if (Paths.exists(basketPath + '/Animation.json', TEXT))
					{
						junkBasketAtlas = new FlxAnimate(1194, 778, basketPath);
						junkBasketAtlas.showPivot = false;
						junkBasketAtlas.antialiasing = ClientPrefs.globalAntialiasing;
						add(junkBasketAtlas);
					}
				}

				junkOverlay = new FlxSprite(-500, -300).loadGraphic(Paths.image('overlay', 'junkyard'));
				junkOverlay.scrollFactor.set(0.9, 0.9);
				junkOverlay.blend = BlendMode.ADD;
				junkOverlay.alpha = 0.25;
				junkOverlay.antialiasing = ClientPrefs.globalAntialiasing;

			case 'pollo':
				// Rushdown highway chase stage (1:1 with GraffitiGroovin.exe)
				polloGroup = new FlxSpriteGroup();
				defaultCamZoom = 0.63;
				saveCamZoom = 0.63;

				var cielo = new FlxSprite(-200, -500).loadGraphic(Paths.image('cielo', 'pollo'));
				cielo.antialiasing = ClientPrefs.globalAntialiasing;
				cielo.scrollFactor.set(0.1, 0.1);
				cielo.scale.set(1.3, 1.3);
				add(cielo);

				var edificios2 = new FlxBackdrop(Paths.image('edificios2', 'pollo'), X);
				edificios2.x = -1137;
				edificios2.y = 450;
				edificios2.velocity.x -= 470.0412371134021;
				edificios2.antialiasing = ClientPrefs.globalAntialiasing;
				add(edificios2);

				var edificios = new FlxBackdrop(Paths.image('edificios', 'pollo'), X);
				edificios.y = 100;
				edificios.velocity.x -= 1708.4041237113402;
				edificios.antialiasing = ClientPrefs.globalAntialiasing;
				add(edificios);

				var road = new FlxSprite(-1300, 150);
				road.frames = Paths.getSparrowAtlas('road', 'pollo');
				road.animation.addByPrefix('idle', 'calle loop0', 24);
				road.scale.set(1.3, 1.3);
				road.scrollFactor.y = 0.2;
				add(road);

				var hench = new FlxSprite(-1379, 297);
				hench.antialiasing = ClientPrefs.globalAntialiasing;
				hench.frames = Paths.getSparrowAtlas('hench', 'pollo');
				for (anim in ['idle', 'shoot', 'death'])
					hench.animation.addByPrefix(anim, anim, 24, false);

				var truckBg = new FlxSprite(-1712, 481);
				truckBg.antialiasing = ClientPrefs.globalAntialiasing;
				truckBg.frames = Paths.getSparrowAtlas('truck_bg', 'pollo');
				truckBg.animation.addByPrefix('idle', 'truck2 loop', 24);

				polloGroup.add(truckBg);
				polloGroup.add(hench);
				add(polloGroup);

				var car = new FlxSprite(-400, 920);
				car.frames = Paths.getSparrowAtlas('car', 'pollo');
				car.animation.addByPrefix('idle', 'car loop0', 24);
				car.scale.set(1.3, 1.3);
				polloGroup.add(car);

				var cielo2 = new FlxSprite(2068.5, 1274.75).loadGraphic(Paths.image('cielo', 'pollo'));
				cielo2.antialiasing = ClientPrefs.globalAntialiasing;
				cielo2.color = FlxColor.BLACK;
				cielo2.scale.set(1.3, 1.3);
				add(cielo2);

				var truck = new FlxSprite(266, 884.55);
				truck.antialiasing = ClientPrefs.globalAntialiasing;
				truck.frames = Paths.getSparrowAtlas('truck', 'pollo');
				truck.animation.addByPrefix('idle', 'truck loop0', 24);
				truck.scale.set(1.3, 1.3);
				polloGroup.add(truck);

				bike = new MoraBikeCutscene(0, 0);
				bike.addCamera();
				bike.y = -200;
				bike.zoom = 0.5;
				bike.alpha = 0.00001;
				add(bike);
				FunkinTimer.timer('hide bike', 3.0, function(_)
				{
					if (bike != null)
						bike.visible = false;
				});

				truckBg.animation.play('idle');
				road.animation.play('idle');
				car.animation.play('idle');
				truck.animation.play('idle');
				hench.animation.play('idle');

				CoolUtil.precacheSound('pium-in');
				CoolUtil.precacheSound('pium');
				CoolUtil.precacheSound('shoot');
				CoolUtil.precacheSound('henchmen');
				CoolUtil.precacheSound('crash');

			case 'stage':
				var bg:BGSprite = new BGSprite('stageback', null, -600, -200, 0.9, 0.9);
				add(bg);

				var stageFront:BGSprite = new BGSprite('stagefront', null, -650, 600, 0.9, 0.9);
				stageFront.setGraphicSize(Std.int(stageFront.width * 1.1));
				stageFront.updateHitbox();
				add(stageFront);
		}
	}

	// =========================================================================
	// Dynamic Camera Shaders (`addShader`, `deleteShader`, `deleteAllShader`)
	// =========================================================================

	public function addShader(name:String):Void
	{
		if (!ClientPrefs.shaders || name == null || name.trim().length == 0)
			return;

		var cleanName:String = name.trim().toLowerCase();
		if (cleanName == 'bloom' && !ClientPrefs.bloom)
			return;

		if (myShaders.exists(cleanName))
			return;

		var filter:ShaderFilter = Moon.filter(cleanName);
		if (filter != null)
		{
			myShaders.set(cleanName, filter);
			shaderArray.push(filter);
			camGame.filters = shaderArray.copy();
		}
	}

	public function deleteShader(name:String):Void
	{
		if (name == null || name.trim().length == 0)
			return;

		var cleanName:String = name.trim().toLowerCase();
		if (myShaders.exists(cleanName))
		{
			var filter:ShaderFilter = myShaders.get(cleanName);
			myShaders.remove(cleanName);
			shaderArray.remove(filter);
			camGame.filters = shaderArray.length > 0 ? shaderArray.copy() : null;
		}
	}

	public function deleteAllShader():Void
	{
		myShaders.clear();
		shaderArray = [];
		camGame.filters = null;
	}

	// =========================================================================
	// OpenAL Lowpass & Damage Vignette (`lowFilter`, `lowPass`)
	// =========================================================================

	public function lowFilter():Void
	{
		var duration:Float = Math.max(0.2, Conductor.crochet / 1000.0);
		lowPass(duration);
		damage = true;

		if (ClientPrefs.camZooms)
		{
			FlxG.camera.zoom += 0.1;
		}

		if (overlay != null)
		{
			overlay.alpha = 1.0;
			FunkinTween.tween('damageOverlayFade', overlay, {alpha: 0.00001}, duration, {ease: FlxEase.quadOut});
		}

		if (ClientPrefs.shaders && _damageFilters == null)
		{
			var dmg:Array<BitmapFilter> = Moon.damageShader();
			_damageFilters = dmg;
			var filters:Array<BitmapFilter> = shaderArray.copy();
			if (dmg.length > 1) filters.push(dmg[1]);
			if (dmg.length > 0) filters.push(dmg[0]);
			camGame.filters = filters;

			FunkinTimer.timer('damageShaderRemove', duration + 0.15, function(_)
			{
				damage = false;
				_damageFilters = null;
				camGame.filters = shaderArray.length > 0 ? shaderArray.copy() : null;
			});
		}
	}

	public function lowPass(duration:Float = 0.5):Void
	{
		var effects:Array<AudioEffects> = [audioEffectsInst, audioEffectsVocalsDAD, audioEffectsVocalsBF];
		for (fx in effects)
		{
			if (fx != null)
			{
				fx.lowpassGain = 0;
				fx.lowpassGainHF = 0;
				fx.tween(1.0, 1.0, duration, 0.15);
				fx.update(0);
			}
		}
	}

	// =========================================================================
	// Rushdown Henchmen Stage Choreography (`henchmenIntro`)
	// =========================================================================

	public function henchmenIntro():Void
	{
		if (curStage != 'pollo')
			return;

		camZooming = true;
		new FlxTimer().start(0.6, function(_)
		{
			if (gf != null)
			{
				gf.alpha = 1;
				gf.playSpecialAnim('land');
			}
			if (boyfriend != null)
			{
				boyfriend.alpha = 1;
				boyfriend.playSpecialAnim('intro');
			}
			new FlxTimer().start(1.2, function(_)
			{
				if (gf != null)
				{
					gf.specialAnim = false;
					gf.dance();
				}
				if (boyfriend != null)
				{
					boyfriend.specialAnim = false;
					boyfriend.dance();
				}
				if (dad != null)
				{
					dad.alpha = 1;
					dad.playSpecialAnim('intro');
				}
			});
		});
	}

	function set_songSpeed(value:Float):Float
	{
		if (generatedMusic)
		{
			var ratio:Float = value / songSpeed;
			for (note in notes)
			{
				if (note.isSustainNote && note.animation.curAnim != null && !note.animation.curAnim.name.endsWith('end'))
				{
					note.scale.y *= ratio;
					note.updateHitbox();
				}
			}
			for (i in spawnIndex...allNotes.length)
			{
				var note:Note = allNotes[i];
				if (note.isSustainNote && note.animation.curAnim != null && !note.animation.curAnim.name.endsWith('end'))
				{
					note.scale.y *= ratio;
					note.updateHitbox();
				}
			}
		}
		songSpeed = value;
		noteKillOffset = 350 / songSpeed;
		return value;
	}

	public function addBehindGF(obj:FlxBasic):Void
	{
		insert(members.indexOf(gfGroup), obj);
	}

	public function addBehindBF(obj:FlxBasic):Void
	{
		insert(members.indexOf(boyfriendGroup), obj);
	}

	public function addBehindDad(obj:FlxBasic):Void
	{
		insert(members.indexOf(dadGroup), obj);
	}

	public function addTextToDebug(text:String, ?color:FlxColor = FlxColor.WHITE):Void
	{
		#if LUA_ALLOWED
		if (luaDebugGroup == null) return;
		luaDebugGroup.forEachAlive(function(spr:DebugLuaText)
		{
			spr.y += 20;
		});

		if (luaDebugGroup.members.length > 34)
		{
			var blah = luaDebugGroup.members[34];
			blah.destroy();
			luaDebugGroup.remove(blah);
		}
		var newText:DebugLuaText = new DebugLuaText(text, luaDebugGroup);
		newText.color = color;
		luaDebugGroup.insert(0, newText);
		#end
	}

	public function reloadHealthBarColors():Void
	{
		if (healthBar != null)
		{
			if (dad != null && dad.healthColorArray != null && dad.healthColorArray.length >= 3)
				healthBar.leftBar.colorTransform.color = FlxColor.fromRGB(dad.healthColorArray[0], dad.healthColorArray[1], dad.healthColorArray[2]);
			if (boyfriend != null && boyfriend.healthColorArray != null && boyfriend.healthColorArray.length >= 3)
				healthBar.rightBar.colorTransform.color = FlxColor.fromRGB(boyfriend.healthColorArray[0], boyfriend.healthColorArray[1], boyfriend.healthColorArray[2]);
		}
	}

	public function addCharacterToList(newCharacter:String, type:Int):Void
	{
		switch (type)
		{
			case 0:
				if (!boyfriendMap.exists(newCharacter))
				{
					var newBoyfriend:Boyfriend = new Boyfriend(0, 0, newCharacter);
					boyfriendMap.set(newCharacter, newBoyfriend);
					boyfriendGroup.add(newBoyfriend);
					startCharacterPos(newBoyfriend);
					newBoyfriend.alpha = 0.00001;
					startCharacterLua(newBoyfriend.curCharacter);
				}

			case 1:
				if (!dadMap.exists(newCharacter))
				{
					var newDad:Character = new Character(0, 0, newCharacter);
					dadMap.set(newCharacter, newDad);
					dadGroup.add(newDad);
					startCharacterPos(newDad, true);
					newDad.alpha = 0.00001;
					startCharacterLua(newDad.curCharacter);
				}

			case 2:
				if (gf != null && !gfMap.exists(newCharacter))
				{
					var newGf:Character = new Character(0, 0, newCharacter);
					newGf.isGF = true;
					newGf.scrollFactor.set(0.95, 0.95);
					gfMap.set(newCharacter, newGf);
					gfGroup.add(newGf);
					startCharacterPos(newGf);
					newGf.alpha = 0.00001;
					startCharacterLua(newGf.curCharacter);
				}
		}
	}

	private inline function luaAssetExists(path:String):Bool
	{
		if (path == null || path.length == 0)
			return false;
		#if sys
		if (FileSystem.exists(path))
			return true;
		#end
		return OpenFlAssets.exists(path, TEXT) || OpenFlAssets.exists(path);
	}

	private function syncLuaScrollGlobals():Void
	{
		setOnLuas('downscroll', ClientPrefs.effectiveDownScroll());
		setOnLuas('middlescroll', ClientPrefs.middleScroll || ClientPrefs.isOfficialLayout());
	}

	private function createMobileControls():Void
	{
		// Always-on top-right Pause button (EVERY mode and EVERY platform)
		pauseOverlay = new mobile.PauseButtonOverlay(camControls, openPauseMenu);
		pauseOverlay.setShown(false);

		showMobileDodge = (battleSystem != null
			|| Paths.formatToSongPath(SONG.song) == 'freakpunk'
			|| ClientPrefs.dodgeButtonMode == 'Always');

		if (ClientPrefs.mobileControls)
		{
			mobileHitbox = new mobile.MobileHitbox(ClientPrefs.mobileControlLayout, showMobileDodge, camControls);
			mobileHitbox.onLaneDown = function(lane:Int)
			{
				if (!cpuControlled && !paused && !inCutscene && !endingSong)
					keyPressed(lane);
			};
			mobileHitbox.onLaneUp = function(lane:Int)
			{
				if (!cpuControlled)
					keyReleased(lane);
			};
			mobileHitbox.visible = false;
			mobileHitbox.active = false;

			for (ig in pauseOverlay.getIgnoreObjects())
			{
				if (ig != null)
					mobileHitbox.addIgnoreZone(ig);
			}

			// Insert mobileHitbox before battleSystem (if present) so Dodge taps update
			// on the exact same frame BattleSystem polls Controls.instance.DODGE.
			// Rendering order is determined by cameras ([camControls] renders above [camHUD]),
			// and pauseOverlay is added afterwards so Pause always draws above mobileHitbox.
			var bsIdx:Int = (battleSystem != null) ? members.indexOf(battleSystem) : -1;
			if (bsIdx >= 0)
				insert(bsIdx, mobileHitbox);
			else
				add(mobileHitbox);

			if (Controls.instance != null)
				Controls.instance.activeGameplayTouch = mobileHitbox;
		}

		if (battleSystem != null)
		{
			battleSystem.onCuePhase = function(st:BattleState, isDodge:Bool)
			{
				if (mobileHitbox != null)
					mobileHitbox.triggerBattleCue(st, isDodge);
			};
		}

		add(pauseOverlay);
	}

	function startCharacterLua(name:String):Void
	{
		#if LUA_ALLOWED
		var doPush:Bool = false;
		var luaFile:String = 'characters/' + name + '.lua';
		#if MODS_ALLOWED
		if (FileSystem.exists(Paths.modFolders(luaFile)))
		{
			luaFile = Paths.modFolders(luaFile);
			doPush = true;
		}
		else
		#end
		{
			luaFile = Paths.getPreloadPath(luaFile);
			if (luaAssetExists(luaFile))
				doPush = true;
		}

		if (doPush)
		{
			for (lua in luaArray)
			{
				if (lua.scriptName == luaFile)
					return;
			}
			var newLua:FunkinLua = new FunkinLua(luaFile);
			newLua.set('downscroll', ClientPrefs.effectiveDownScroll());
			newLua.set('middlescroll', ClientPrefs.middleScroll || ClientPrefs.isOfficialLayout());
			luaArray.push(newLua);
		}
		#end
	}

	public function getLuaObject(tag:String, text:Bool = true):FlxSprite
	{
		if (modchartSprites.exists(tag))
			return modchartSprites.get(tag);
		if (text && modchartTexts.exists(tag))
			return modchartTexts.get(tag);
		if (variables.exists(tag))
			return variables.get(tag);
		return null;
	}

	function startCharacterPos(char:Character, ?gfCheck:Bool = false):Void
	{
		if (gfCheck && char.curCharacter.startsWith('gf'))
		{
			char.setPosition(GF_X, GF_Y);
			char.scrollFactor.set(0.95, 0.95);
			char.danceEveryNumBeats = 2;
		}
		char.x += char.positionArray[0];
		char.y += char.positionArray[1];
	}

	// =========================================================================
	// Video Cutscenes & Dialogue (`videoOnStart`, `startVideo`, `graffitiDialogue`)
	// =========================================================================

	public function videoOnStart(name:String, time:Float = 0):GraffitiVideo
	{
		#if VIDEOS_ALLOWED
		var vidPath:String = Paths.video(name);
		var videoExists:Bool = #if sys FileSystem.exists(vidPath) || #end OpenFlAssets.exists(vidPath) || OpenFlAssets.exists('videos:' + vidPath);
		if (ClientPrefs.cutscenes && videoExists)
		{
			inCutscene = true;
			canPause = false;
			canReset = false;

			var vid:GraffitiVideo = null;
			var finishCb = function()
			{
				inCutscene = false;
				canPause = true;
				canReset = true;
				stopCutsceneOnTime = -1;
				if (startSongCutscene == vid)
					startSongCutscene = null;
				if (!startedCountdown)
				{
					if (time > 0)
						startOnTime = time * 1000;
					startCountdown();
				}
			};
			var skipCb = function()
			{
				if (!startedCountdown)
				{
					if (time > 0)
						startOnTime = time * 1000;
					startCountdown();
				}
				else if (stopCutsceneOnTime > 0)
				{
					clearNotesBefore(stopCutsceneOnTime - 100);
					setSongTime(stopCutsceneOnTime - 100);
				}
				inCutscene = false;
				canPause = true;
				canReset = true;
				stopCutsceneOnTime = -1;
				if (startSongCutscene == vid)
					startSongCutscene = null;
			};

			vid = new GraffitiVideo(name, finishCb, true, skipCb, false);
			vid.cameras = [camOther];
			vid.onPlay = function()
			{
				skipCountdown = true;
				startCountdown();
				inCutscene = true;
				stopCutsceneOnTime = time * 1000;
			};
			add(vid);
			return vid;
		}
		#end

		if (time > 0)
			startOnTime = time * 1000;
		startCountdown();
		return null;
	}

	public function startVideo(name:String, ?onComplete:Void->Void):Void
	{
		#if VIDEOS_ALLOWED
		var vidPath:String = Paths.video(name);
		var videoExists:Bool = #if sys FileSystem.exists(vidPath) || #end OpenFlAssets.exists(vidPath) || OpenFlAssets.exists('videos:' + vidPath);
		if (!ClientPrefs.cutscenes || !videoExists)
		{
			if (onComplete != null)
				onComplete();
			else
				startAndEnd();
			return;
		}

		if (!endingSong)
			seenCutscene = true;
		inCutscene = true;
		canPause = false;
		canReset = false;

		var vid:GraffitiVideo = null;
		vid = new GraffitiVideo(name, function()
		{
			if (vid != null)
			{
				remove(vid, true);
				vid = null;
			}
			inCutscene = false;
			canPause = true;
			canReset = true;
			if (onComplete != null)
				onComplete();
			else
				startAndEnd();
		}, true, null, false);
		vid.cameras = [camOther];
		add(vid);
		#else
		if (onComplete != null)
			onComplete();
		else
			startAndEnd();
		#end
	}

	function startAndEnd():Void
	{
		if (endingSong)
			goToNextSong();
		else
			startCountdown();
	}

	/**
	 * Opens Graffiti Groovin's line-based `.txt` dialogue (`dialogue.txt` or `dialogue-end.txt`).
	 */
	public function graffitiDialogue(?chars:Array<String>, ?finishCb:Void->Void, isEnd:Bool = false, hasMusic:Bool = true, ?musicName:String = 'subway',
			endBG:Bool = false):Void
	{
		seenCutscene = !isEnd;
		var onDone:Void->Void = function()
		{
			if (finishCb != null)
				finishCb();
			else if (isEnd)
				goToNextSong();
			else
				startCountdown();
		};

		var songPath:String = Paths.formatToSongPath(SONG.song);
		var fileName:String = isEnd ? 'dialogue-end.txt' : 'dialogue.txt';
		var dialPath:String = Paths.getPath(songPath + '/' + fileName, TEXT, 'songs');
		if (!Paths.exists(dialPath, TEXT))
			dialPath = 'assets/songs/' + songPath + '/' + fileName;

		var rawLines:Array<String> = CoolUtil.coolTextFile(dialPath);
		if (rawLines == null || rawLines.length == 0)
		{
			onDone();
			return;
		}

		inCutscene = true;
		canPause = false;

		var activeMusic:String = hasMusic ? musicName : null;
		var bgName:String = endBG ? 'hud/bgmora' : null;

		graffitiDialogueBox = new DialogueBoxGraffiti(rawLines, activeMusic, bgName, chars);
		graffitiDialogueBox.cameras = [camDialogue];
		graffitiDialogueBox.onComplete = function()
		{
			graffitiDialogueBox = null;
			canPause = true;
			onDone();
		};
		add(graffitiDialogueBox);
	}

	public function startDialogue(dialogueFile:DialogueFile, ?song:String = null):Void
	{
		if (psychDialogue != null)
			return;

		if (dialogueFile != null && dialogueFile.dialogue.length > 0)
		{
			inCutscene = true;
			CoolUtil.precacheSound('dialogue');
			CoolUtil.precacheSound('dialogueClose');
			psychDialogue = new DialogueBoxPsych(dialogueFile, song);
			psychDialogue.scrollFactor.set();
			psychDialogue.finishThing = function()
			{
				psychDialogue = null;
				if (endingSong)
					endSong();
				else
					startCountdown();
			};
			psychDialogue.nextDialogueThing = startNextDialogue;
			psychDialogue.skipDialogueThing = skipDialogue;
			psychDialogue.cameras = [camDialogue];
			add(psychDialogue);
		}
		else
		{
			FlxG.log.warn('Your dialogue file is badly formatted!');
			if (endingSong)
				endSong();
			else
				startCountdown();
		}
	}

	// =========================================================================
	// Countdown & Song Start
	// =========================================================================

	public function startCountdown():Void
	{
		if (startedCountdown)
		{
			callOnLuas('onStartCountdown', []);
			return;
		}

		inCutscene = false;
		var ret:Dynamic = callOnLuas('onStartCountdown', []);
		if (ret != FunkinLua.Function_Stop)
		{
			if (skipCountdown || startOnTime > 0)
				skipArrowStartTween = true;

			generateStaticArrows(0);
			generateStaticArrows(1);
			for (i in 0...playerStrums.length)
			{
				setOnLuas('defaultPlayerStrumX' + i, playerStrums.members[i].x);
				setOnLuas('defaultPlayerStrumY' + i, playerStrums.members[i].y);
			}
			for (i in 0...opponentStrums.length)
			{
				setOnLuas('defaultOpponentStrumX' + i, opponentStrums.members[i].x);
				setOnLuas('defaultOpponentStrumY' + i, opponentStrums.members[i].y);
			}

			syncLuaScrollGlobals();
			startedCountdown = true;
			Conductor.songPosition = 0;
			Conductor.songPosition -= Conductor.crochet * 5;
			setOnLuas('startedCountdown', true);
			callOnLuas('onCountdownStarted', []);

			if (mobileHitbox != null && ClientPrefs.isOfficialLayout() && playerStrums.members.length > 0)
			{
				mobileHitbox.followReceptors(playerStrums.members);
			}

			var swagCounter:Int = 0;

			if (skipCountdown || startOnTime > 0)
			{
				startSong();
				return;
			}

			// Custom Graffiti Groovin' animated countdown sprite (`assets/shared/images/countdown`)
			countdownSpr = new FlxSprite();
			countdownSpr.frames = Paths.fileExists('images/countdown.png', IMAGE)
				? Paths.getSparrowAtlas('countdown')
				: Paths.getSparrowAtlas('countdown', 'shared');
			countdownSpr.antialiasing = ClientPrefs.globalAntialiasing;
			countdownSpr.scrollFactor.set();
			add(countdownSpr);

			countdownSpr.animation.finishCallback = function(name:String)
			{
				if (name == 'go')
				{
					new FlxTimer().start(0.000001, function(tmr:FlxTimer)
					{
						if (countdownSpr != null)
						{
							countdownSpr.kill();
							remove(countdownSpr, true);
							countdownSpr.destroy();
							countdownSpr = null;
						}
					});
				}
			};

			var introAlts:Array<String> = ['three', 'two', 'one', 'go'];
			for (i in introAlts)
			{
				countdownSpr.animation.addByPrefix(i, i, 24, false);
			}
			countdownSpr.alpha = 0.0001;

			startTimer = new FlxTimer().start(Conductor.crochet / 1000, function(tmr:FlxTimer)
			{
				if (gf != null && tmr.loopsLeft % Math.round(gfSpeed * gf.danceEveryNumBeats) == 0 && !gf.stunned
					&& (gf.animation.curAnim == null || !gf.animation.curAnim.name.startsWith("sing")))
				{
					gf.dance();
				}
				if (tmr.loopsLeft % boyfriend.danceEveryNumBeats == 0
					&& (boyfriend.animation.curAnim == null || !boyfriend.animation.curAnim.name.startsWith('sing'))
					&& !boyfriend.stunned)
				{
					boyfriend.dance();
				}
				if (dad != null)
				{
					if (swagCounter < introAlts.length && dad.animOffsets.exists(introAlts[swagCounter]))
					{
						dad.playAnim(introAlts[swagCounter], true);
					}
					else if (tmr.loopsLeft % dad.danceEveryNumBeats == 0
						&& (dad.animation.curAnim == null || !dad.animation.curAnim.name.startsWith('sing'))
						&& !dad.stunned)
					{
						dad.dance();
					}
				}

				switch (swagCounter)
				{
					case 0:
						FlxG.sound.play(Paths.sound('intro3' + introSoundsSuffix), 0.6);
						if (countdownSpr != null)
						{
							countdownSpr.animation.play('three', true);
							countdownSpr.alpha = 1;
						}
						if (dadMap.exists('skarlet-countdown'))
						{
							_origDadName = dad != null ? dad.curCharacter : SONG.player2;
							triggerEventNote('Change Character', 'dad', 'skarlet-countdown');
							dad.playAnim('three', true);
						}
					case 1:
						FlxG.sound.play(Paths.sound('intro2' + introSoundsSuffix), 0.6);
						if (countdownSpr != null)
							countdownSpr.animation.play('two', true);
						if (songCreditsPopup != null)
							songCreditsPopup.start();
						if (dadMap.exists('skarlet-countdown'))
							dad.playAnim('two', true);
					case 2:
						FlxG.sound.play(Paths.sound('intro1' + introSoundsSuffix), 0.6);
						if (countdownSpr != null)
							countdownSpr.animation.play('one', true);
						if (dadMap.exists('skarlet-countdown'))
							dad.playAnim('one', true);
					case 3:
						FlxG.sound.play(Paths.sound('introGo' + introSoundsSuffix), 0.6);
						if (countdownSpr != null)
							countdownSpr.animation.play('go', true);
						if (dadMap.exists('skarlet-countdown'))
							dad.playAnim('go', true);
				}

				if (countdownSpr != null)
				{
					countdownSpr.updateHitbox();
					countdownSpr.screenCenter();
				}

				notes.forEachAlive(function(note:Note)
				{
					if (ClientPrefs.isOfficialLayout() && !note.mustPress)
					{
						note.visible = false;
						return;
					}
					if (ClientPrefs.opponentStrums || note.mustPress)
					{
						note.copyAlpha = false;
						note.alpha = note.multAlpha;
						if (ClientPrefs.middleScroll && !note.mustPress)
							note.alpha *= 0.5;
					}
				});

				callOnLuas('onCountdownTick', [swagCounter]);
				if (battleSystem != null && battleSystem.healthIcon != null)
					battleSystem.healthIcon.animation.play('anim', true);
				if (skarletBar != null)
					skarletBar.beatHit(0);
				swagCounter += 1;
			}, 5);
		}
	}

	public function clearNotesBefore(time:Float):Void
	{
		while (spawnIndex < allNotes.length && allNotes[spawnIndex].strumTime - 500 < time)
		{
			spawnIndex++;
		}

		var i:Int = notes.length - 1;
		while (i >= 0)
		{
			var daNote:Note = notes.members[i];
			if (daNote != null && daNote.strumTime - 500 < time)
			{
				destroyNote(daNote);
			}
			--i;
		}
	}

	public function setSongTime(time:Float):Void
	{
		if (time < 0)
			time = 0;

		if (FlxG.sound.music != null)
		{
			FlxG.sound.music.pause();
			FlxG.sound.music.time = time;
			FlxG.sound.music.play();
		}

		if (vocals_dad != null && !vocalsFinished_dad)
		{
			vocals_dad.pause();
			vocals_dad.time = time;
			vocals_dad.play();
		}
		if (vocals_bf != null && !vocalsFinished_bf)
		{
			vocals_bf.pause();
			vocals_bf.time = time;
			vocals_bf.play();
		}
		if (vocals_cassete != null)
		{
			vocals_cassete.pause();
			vocals_cassete.time = time;
			vocals_cassete.play();
		}

		Conductor.songPosition = time;
		songTime = time;
		refreshAudioEffectHandles();
	}

	function startNextDialogue():Void
	{
		dialogueCount++;
		callOnLuas('onNextDialogue', [dialogueCount]);
	}

	function skipDialogue():Void
	{
		callOnLuas('onSkipDialogue', [dialogueCount]);
	}

	function startSong():Void
	{
		startingSong = false;

		// Swap skarlet-countdown back to original opponent character
		if (_origDadName != null && dad != null && dad.curCharacter == 'skarlet-countdown')
		{
			triggerEventNote('Change Character', 'dad', _origDadName);
			_origDadName = null;
		}

		previousFrameTime = FlxG.game.ticks;
		lastReportedPlayheadPosition = 0;

		FlxG.sound.playMusic(Paths.inst(PlayState.SONG.song), 1, false);
		FlxG.sound.music.onComplete = finishSong.bind(false);

		if (vocals_dad != null)
		{
			vocals_dad.play();
			vocals_dad.onComplete = function() vocalsFinished_dad = true;
		}
		if (vocals_bf != null)
		{
			vocals_bf.play();
			vocals_bf.onComplete = function() vocalsFinished_bf = true;
		}
		if (vocals_cassete != null)
		{
			vocals_cassete.play();
		}

		// Attach OpenAL AudioEffects for lowpass filter dips
		audioEffectsInst = new AudioEffects(FlxG.sound.music, 'inst');
		audioEffectsVocalsDAD = new AudioEffects(vocals_dad, 'vocals_dad');
		audioEffectsVocalsBF = new AudioEffects(vocals_bf, 'vocals_bf');
		add(audioEffectsInst);
		add(audioEffectsVocalsDAD);
		add(audioEffectsVocalsBF);

		if (startOnTime > 0)
		{
			clearNotesBefore(startOnTime);
			setSongTime(startOnTime - 500);
		}
		startOnTime = 0;

		if (paused)
		{
			FlxG.sound.music.pause();
			if (vocals_dad != null) vocals_dad.pause();
			if (vocals_bf != null) vocals_bf.pause();
			if (vocals_cassete != null) vocals_cassete.pause();
		}

		songLength = FlxG.sound.music.length;
		FlxTween.tween(timeBar, {alpha: 1}, 0.5, {ease: FlxEase.circOut});
		FlxTween.tween(timeTxt, {alpha: 1}, 0.5, {ease: FlxEase.circOut});

		#if desktop
		DiscordClient.changePresence(detailsText, SONG.song + " (" + storyDifficultyText + ")", dad.healthIcon, true, songLength);
		#end
		setOnLuas('songLength', songLength);
		callOnLuas('onSongStart', []);
	}

	private function refreshAudioEffectHandles():Void
	{
		if (audioEffectsInst != null)
			audioEffectsInst.setHandle(FlxG.sound.music);
		if (audioEffectsVocalsDAD != null)
			audioEffectsVocalsDAD.setHandle(vocals_dad);
		if (audioEffectsVocalsBF != null)
			audioEffectsVocalsBF.setHandle(vocals_bf);
	}

	// =========================================================================
	// Song Generation: Split Vocals + Indexed Note/Event Tables
	// =========================================================================

	private function generateSong(dataPath:String):Void
	{
		songSpeedType = ClientPrefs.getGameplaySetting('scrolltype', 'multiplicative');

		switch (songSpeedType)
		{
			case "multiplicative":
				songSpeed = SONG.speed * ClientPrefs.getGameplaySetting('scrollspeed', 1);
			case "constant":
				songSpeed = ClientPrefs.getGameplaySetting('scrollspeed', 1);
		}

		var songData:SwagSong = SONG;
		Conductor.changeBPM(songData.bpm);
		curSong = songData.song;

		var formattedSong:String = Paths.formatToSongPath(PlayState.SONG.song);

		// Load split vocals (`Voices-dad` + `Voices-bf`/`Voices-skarlet`, optional `Voices-cassete`, or single `Voices` fallback)
		vocals_dad = new FlxSound();
		vocals_bf = new FlxSound();
		vocals_cassete = null;
		_usingSingleVocals = false;

		if (SONG.needsVoices)
		{
			var dadSnd = Paths.voices(formattedSong, 'dad');
			if (dadSnd == null && dad != null && dad.vocalName != null && dad.vocalName.length > 0)
				dadSnd = Paths.voices(formattedSong, dad.vocalName);

			var bfVocalKey:String = (boyfriend != null && boyfriend.vocalName != null && boyfriend.vocalName.length > 0)
				? boyfriend.vocalName
				: ((boyfriend != null && boyfriend.curCharacter.toLowerCase().contains('skarlet')) ? 'skarlet' : 'bf');

			var bfSnd = Paths.voices(formattedSong, bfVocalKey);
			if (bfSnd == null && bfVocalKey != 'bf')
				bfSnd = Paths.voices(formattedSong, 'bf');
			if (bfSnd == null && bfVocalKey != 'skarlet')
				bfSnd = Paths.voices(formattedSong, 'skarlet');

			if (dadSnd != null || bfSnd != null)
			{
				if (dadSnd != null)
					vocals_dad.loadEmbedded(dadSnd);
				if (bfSnd != null)
					vocals_bf.loadEmbedded(bfSnd);
			}
			else
			{
				// Single-track legacy Voices.ogg fallback (bunboxxin, ignited, philly-nice, sinister)
				var singleSnd = Paths.voicesNoChar(formattedSong);
				if (singleSnd != null)
				{
					vocals_bf.loadEmbedded(singleSnd);
					_usingSingleVocals = true;
				}
			}

			// 4th vocal track for Streetstyle (`Voices-cassete.ogg`)
			if (formattedSong == 'streetstyle')
			{
				var casseteSnd = Paths.voices(formattedSong, 'cassete');
				if (casseteSnd != null)
				{
					vocals_cassete = new FlxSound().loadEmbedded(casseteSnd);
					FlxG.sound.list.add(vocals_cassete);
				}
			}
		}

		FlxG.sound.list.add(vocals_dad);
		FlxG.sound.list.add(vocals_bf);
		FlxG.sound.list.add(new FlxSound().loadEmbedded(Paths.inst(PlayState.SONG.song)));

		notes = new FlxTypedGroup<Note>();
		add(notes);

		allNotes = [];
		spawnIndex = 0;
		eventNotes = [];
		eventIndex = 0;

		var noteData:Array<SwagSection> = songData.notes;

		// Load external events.json if present (e.g. hyperbl1tz, streetstyle)
		if (Song.doesChartExist('events', formattedSong))
		{
			var eventsSong:SwagSong = Song.loadFromJson('events', formattedSong);
			if (eventsSong != null && eventsSong.events != null)
			{
				for (event in eventsSong.events)
				{
					for (i in 0...event[1].length)
					{
						var subEvent:EventNote = {
							strumTime: event[0] + ClientPrefs.noteOffset,
							event: event[1][i][0],
							value1: event[1][i][1],
							value2: event[1][i][2]
						};
						subEvent.strumTime -= eventNoteEarlyTrigger(subEvent);
						eventNotes.push(subEvent);
						eventPushed(subEvent);
					}
				}
			}
		}

		// Build allNotes array
		for (section in noteData)
		{
			for (songNotes in section.sectionNotes)
			{
				var daStrumTime:Float = songNotes[0];
				var daNoteData:Int = Std.int(songNotes[1] % 4);
				var gottaHitNote:Bool = section.mustHitSection;

				if (songNotes[1] > 3)
					gottaHitNote = !section.mustHitSection;

				var oldNote:Note = (allNotes.length > 0) ? allNotes[allNotes.length - 1] : null;

				var swagNote:Note = new Note(daStrumTime, daNoteData, oldNote);
				swagNote.mustPress = gottaHitNote;
				swagNote.sustainLength = songNotes[2];
				swagNote.gfNote = (section.gfSection && (songNotes[1] < 4));
				swagNote.noteType = songNotes[3];
				if (!Std.isOfType(songNotes[3], String))
					swagNote.noteType = editors.ChartingState.noteTypeList[songNotes[3]];

				swagNote.scrollFactor.set();

				var susLength:Float = swagNote.sustainLength / Conductor.stepCrochet;
				allNotes.push(swagNote);

				var floorSus:Int = Math.floor(susLength);
				if (floorSus > 0)
				{
					for (susNote in 0...floorSus + 1)
					{
						oldNote = allNotes[allNotes.length - 1];

						var sustainNote:Note = new Note(daStrumTime + (Conductor.stepCrochet * susNote)
							+ (Conductor.stepCrochet / FlxMath.roundDecimal(songSpeed, 2)), daNoteData, oldNote, true);
						sustainNote.mustPress = gottaHitNote;
						sustainNote.gfNote = (section.gfSection && (songNotes[1] < 4));
						sustainNote.noteType = swagNote.noteType;
						sustainNote.scrollFactor.set();
						swagNote.tail.push(sustainNote);
						sustainNote.parent = swagNote;
						allNotes.push(sustainNote);

						if (sustainNote.mustPress)
						{
							sustainNote.x += FlxG.width / 2;
						}
						else if (ClientPrefs.middleScroll)
						{
							sustainNote.x += 310;
							if (daNoteData > 1)
								sustainNote.x += FlxG.width / 2 + 25;
						}
					}
				}

				if (swagNote.mustPress)
				{
					swagNote.x += FlxG.width / 2;
				}
				else if (ClientPrefs.middleScroll)
				{
					swagNote.x += 310;
					if (daNoteData > 1)
						swagNote.x += FlxG.width / 2 + 25;
				}

				if (ClientPrefs.isOfficialLayout())
				{
					var officialScaleMult:Float = isPixelStage ? OFFICIAL_PIXEL_SCALE_MULT : OFFICIAL_SCALE_MULT;
					if (swagNote.mustPress)
					{
						swagNote.scale.set(swagNote.scale.x * officialScaleMult, swagNote.scale.y * officialScaleMult);
						swagNote.updateHitbox();
						if (swagNote.offsetX != 0)
							swagNote.offsetX *= officialScaleMult;
						if (swagNote.offsetY != 0)
							swagNote.offsetY *= officialScaleMult;

						for (sus in swagNote.tail)
						{
							sus.scale.x *= officialScaleMult;
							sus.updateHitbox();
							sus.offsetX *= officialScaleMult;
						}
					}
					else
					{
						swagNote.visible = false;
						for (sus in swagNote.tail)
							sus.visible = false;
					}
				}

				if (swagNote.noteType != null && !noteTypeMap.exists(swagNote.noteType))
					noteTypeMap.set(swagNote.noteType, true);
			}
		}

		// Inline chart events
		if (songData.events != null)
		{
			for (event in songData.events)
			{
				for (i in 0...event[1].length)
				{
					var subEvent:EventNote = {
						strumTime: event[0] + ClientPrefs.noteOffset,
						event: event[1][i][0],
						value1: event[1][i][1],
						value2: event[1][i][2]
					};
					subEvent.strumTime -= eventNoteEarlyTrigger(subEvent);
					eventNotes.push(subEvent);
					eventPushed(subEvent);
				}
			}
		}

		allNotes.sort(sortByShit);
		if (eventNotes.length > 1)
			eventNotes.sort(sortByTime);

		for (cp in checkPoints)
		{
			var sIdx:Int = 0;
			while (sIdx < allNotes.length && allNotes[sIdx].strumTime < cp.time)
				sIdx++;
			cp.spawnIndex = sIdx;

			var eIdx:Int = 0;
			while (eIdx < eventNotes.length && eventNotes[eIdx].strumTime < cp.time)
				eIdx++;
			cp.eventIndex = eIdx;
		}

		checkEventNote();
		generatedMusic = true;
	}

	/**
	 * Pre-processes chart events during song generation (7 hardcoded cases).
	 */
	function eventPushed(event:EventNote):Void
	{
		switch (event.event)
		{
			case 'Battle System':
				if (battleSystem == null)
				{
					battleSystem = new BattleSystem(function(g, d) {});
					battleSystem.cameras = [camHUD];
					add(battleSystem);
				}
				battleTimes.push(event.strumTime);

			case 'Change Character':
				var charType:Int = 0;
				var v1:String = event.value1 != null ? event.value1.toLowerCase().trim() : '';
				switch (v1)
				{
					case 'gf' | 'girlfriend' | '1':
						charType = 2;
					case 'dad' | 'opponent' | '0':
						charType = 1;
					default:
						charType = Std.parseInt(v1);
						if (Math.isNaN(charType))
							charType = 0;
				}
				if (event.value2 != null && event.value2.length > 0)
					addCharacterToList(event.value2, charType);

			case 'Checkpoint':
				var step:Int = Math.floor(event.strumTime / Conductor.stepCrochet);
				var beat:Int = Math.floor(step * 0.25);
				var cp:CheckpointData = {
					score: 0,
					time: event.strumTime,
					eventIndex: 0,
					lastStepHit: step - 1,
					lastBeatHit: beat - 1,
					spawnIndex: 0,
					curStep: step,
					curBeat: beat
				};
				checkPoints.push(cp);
				trace('checkpoint marked at ' + (Math.round(event.strumTime / 10) / 100));

			case 'Go back if failed':
				failTimes.push(event.strumTime);

			case 'Mid Song Cutscene':
				#if VIDEOS_ALLOWED
				if (ClientPrefs.cutscenes && event.value1 != null && event.value1.trim().length > 0 && midSongCutscene == null)
				{
					midSongCutscene = new GraffitiVideo(event.value1.trim(), null, false, null, false);
					midSongCutscene.waiting = true;
					midSongCutscene.cameras = [camUnderHUD];
					midSongCutscene.visible = false;
					add(midSongCutscene);
				}
				#end

			case 'Streetstyle Neon':
				addCharacterToList('bf-graffiti', 0);
				addCharacterToList('skarlet-graffiti', 1);
				addCharacterToList('skarlet-drop', 1);

			case 'Subway Train':
				precacheSubwayTrain(event.value1);
		}

		if (!eventPushedMap.exists(event.event))
			eventPushedMap.set(event.event, true);
	}

	private function precacheSubwayTrain(cameoNameRaw:String):Void
	{
		var cameoName:String = (cameoNameRaw != null && cameoNameRaw.trim().length > 0) ? cameoNameRaw.trim().toLowerCase() : 'nikku';

		if (trainGroup == null)
		{
			trainGroup = new FlxTypedGroup<FlxSprite>();
			if (modchartSprites.exists('trainPlacement'))
			{
				var marker = modchartSprites.get('trainPlacement');
				var idx:Int = members.indexOf(marker);
				if (idx >= 0)
					insert(idx, trainGroup);
				else
					addBehindGF(trainGroup);
			}
			else
			{
				addBehindGF(trainGroup);
			}

			var trainImg = Paths.image('TRAIN', 'metro');
			if (trainImg == null)
				trainImg = Paths.image('trains', 'metro');
			if (trainImg != null)
			{
				trainBody = new FlxSprite(2600, -140).loadGraphic(trainImg);
				trainBody.scrollFactor.set(0.95, 0.95);
				trainBody.antialiasing = ClientPrefs.globalAntialiasing;
				trainBody.visible = false;
				trainGroup.add(trainBody);
			}
		}

		if (!doorMap.exists(cameoName))
		{
			var cameoFrames = Paths.getSparrowAtlas('cameos/' + cameoName, 'metro');
			if (cameoFrames == null)
				cameoFrames = Paths.getSparrowAtlas('cameos/nikku', 'metro');

			if (cameoFrames != null)
			{
				var doorSpr:FlxSprite = new FlxSprite(2600, -140);
				doorSpr.frames = cameoFrames;
				doorSpr.animation.addByPrefix('idle', 'doors closed', 24, false);
				doorSpr.animation.addByPrefix('close', 'doors closed', 24, false);
				doorSpr.animation.addByPrefix('open', 'doors open', 24, false);
				doorSpr.animation.play('idle');
				doorSpr.scrollFactor.set(0.95, 0.95);
				doorSpr.antialiasing = ClientPrefs.globalAntialiasing;
				doorSpr.visible = false;
				doorMap.set(cameoName, doorSpr);
				trainGroup.add(doorSpr);
			}
		}
	}

	function eventNoteEarlyTrigger(event:EventNote):Float
	{
		var returnedValue:Float = callOnLuas('eventEarlyTrigger', [event.event]);
		if (returnedValue != 0)
			return returnedValue;

		switch (event.event)
		{
			case 'Kill Henchmen':
				return 280;
		}
		return 0;
	}

	function sortByShit(Obj1:Note, Obj2:Note):Int
	{
		return FlxSort.byValues(FlxSort.ASCENDING, Obj1.strumTime, Obj2.strumTime);
	}

	function sortByTime(Obj1:EventNote, Obj2:EventNote):Int
	{
		return FlxSort.byValues(FlxSort.ASCENDING, Obj1.strumTime, Obj2.strumTime);
	}

	public static function sortHitNotes(a:Note, b:Note):Int
	{
		if (a.lowPriority && !b.lowPriority)
			return 1;
		else if (!a.lowPriority && b.lowPriority)
			return -1;

		return FlxSort.byValues(FlxSort.ASCENDING, a.strumTime, b.strumTime);
	}

	private function generateStaticArrows(player:Int):Void
	{
		var isOfficial:Bool = ClientPrefs.isOfficialLayout();
		var isDownScroll:Bool = ClientPrefs.effectiveDownScroll();
		var officialCenters:Array<Float> = showMobileDodge ? [0.12, 0.30, 0.70, 0.88] : [0.15, 0.3833, 0.6167, 0.85];
		var officialScaleMult:Float = isPixelStage ? OFFICIAL_PIXEL_SCALE_MULT : OFFICIAL_SCALE_MULT;

		for (i in 0...4)
		{
			var targetAlpha:Float = 0.8;
			if (player < 1)
			{
				if (isOfficial)
				{
					targetAlpha = (ClientPrefs.opponentStrums && battleSystem == null) ? 0.75 : 0;
				}
				else
				{
					if (!ClientPrefs.opponentStrums)
						targetAlpha = 0;
					else if (ClientPrefs.middleScroll)
						targetAlpha = 0.35;
				}
			}

			var startX:Float = (!isOfficial && ClientPrefs.middleScroll) ? STRUM_X_MIDDLESCROLL : STRUM_X;
			var babyArrow:StrumNote = new StrumNote(startX, strumLine.y, i, player);
			babyArrow.downScroll = (isOfficial && player < 1) ? false : isDownScroll;
			if (!isStoryMode && !skipArrowStartTween)
			{
				babyArrow.alpha = 0;
				FlxTween.tween(babyArrow, {alpha: targetAlpha}, 1, {ease: FlxEase.circOut, startDelay: 0.5 + (0.2 * i)});
			}
			else
			{
				babyArrow.alpha = targetAlpha;
			}

			if (player == 1)
			{
				playerStrums.add(babyArrow);
			}
			else
			{
				if (!isOfficial && ClientPrefs.middleScroll)
				{
					babyArrow.x += 310;
					if (i > 1)
						babyArrow.x += FlxG.width / 2 + 25;
				}
				opponentStrums.add(babyArrow);
			}

			strumLineNotes.add(babyArrow);
			babyArrow.postAddedToGroup();

			if (isOfficial)
			{
				if (player == 1)
				{
					babyArrow.scale.set(babyArrow.scale.x * officialScaleMult, babyArrow.scale.y * officialScaleMult);
					babyArrow.updateHitbox();
					babyArrow.x = (FlxG.width * officialCenters[i]) - (babyArrow.width * 0.5);
					babyArrow.y = FlxG.height - 175;
				}
				else
				{
					if (ClientPrefs.opponentStrums && battleSystem == null)
					{
						var miniScale:Float = isPixelStage ? (daPixelZoom * 0.45) : 0.32;
						babyArrow.scale.set(miniScale, miniScale);
						babyArrow.updateHitbox();
						babyArrow.x = 24 + (i * 54);
						babyArrow.y = 18;
						babyArrow.downScroll = false;
					}
					else
					{
						babyArrow.visible = false;
						babyArrow.alpha = 0;
					}
				}
			}
		}
	}

	// =========================================================================
	// Pause / Focus / Vocal Resync
	// =========================================================================

	public function openPauseMenu():Void
	{
		if (!startedCountdown || !canPause || paused || inCutscene || endingSong)
			return;

		var ret:Dynamic = callOnLuas('onPause', []);
		if (ret != FunkinLua.Function_Stop)
		{
			if (mobileHitbox != null)
				mobileHitbox.releaseAll();
			if (pauseOverlay != null)
				pauseOverlay.setShown(false);

			persistentUpdate = false;
			persistentDraw = true;
			paused = true;

			if (FlxG.sound.music != null)
			{
				FlxG.sound.music.pause();
				if (vocals_dad != null) vocals_dad.pause();
				if (vocals_bf != null) vocals_bf.pause();
				if (vocals_cassete != null) vocals_cassete.pause();
			}

			var pauseSub = new PauseSubState(boyfriend.getScreenPosition().x, boyfriend.getScreenPosition().y);
			pauseSub.cameras = [camPause];
			openSubState(pauseSub);

			#if desktop
			DiscordClient.changePresence(detailsPausedText, SONG.song + " (" + storyDifficultyText + ")", dad.healthIcon);
			#end
		}
	}

	override function openSubState(SubState:FlxSubState)
	{
		if (mobileHitbox != null)
			mobileHitbox.releaseAll();
		if (pauseOverlay != null)
			pauseOverlay.setShown(false);

		if (paused)
		{
			if (FlxG.sound.music != null)
			{
				FlxG.sound.music.pause();
				if (vocals_dad != null) vocals_dad.pause();
				if (vocals_bf != null) vocals_bf.pause();
				if (vocals_cassete != null) vocals_cassete.pause();
			}

			if (startTimer != null && !startTimer.finished)
				startTimer.active = false;
			if (finishTimer != null && !finishTimer.finished)
				finishTimer.active = false;
			if (songSpeedTween != null)
				songSpeedTween.active = false;

			var chars:Array<Character> = [boyfriend, gf, dad];
			for (char in chars)
			{
				if (char != null && char.colorTween != null)
					char.colorTween.active = false;
			}

			for (tween in modchartTweens)
				tween.active = false;
			for (timer in modchartTimers)
				timer.active = false;
		}

		super.openSubState(SubState);
	}

	override function closeSubState()
	{
		if (paused)
		{
			if (FlxG.sound.music != null && !startingSong)
				resyncVocals();

			if (startTimer != null && !startTimer.finished)
				startTimer.active = true;
			if (finishTimer != null && !finishTimer.finished)
				finishTimer.active = true;
			if (songSpeedTween != null)
				songSpeedTween.active = true;

			var chars:Array<Character> = [boyfriend, gf, dad];
			for (char in chars)
			{
				if (char != null && char.colorTween != null)
					char.colorTween.active = true;
			}

			for (tween in modchartTweens)
				tween.active = true;
			for (timer in modchartTimers)
				timer.active = true;

			paused = false;
			if (mobileHitbox != null)
				mobileHitbox.releaseAll();
			callOnLuas('onResume', []);

			#if desktop
			if (startTimer != null && startTimer.finished)
				DiscordClient.changePresence(detailsText, SONG.song + " (" + storyDifficultyText + ")", dad.healthIcon, true,
					songLength - Conductor.songPosition - ClientPrefs.noteOffset);
			else
				DiscordClient.changePresence(detailsText, SONG.song + " (" + storyDifficultyText + ")", dad.healthIcon);
			#end
		}

		super.closeSubState();
	}

	public function hideSubstate():Void
	{
		closeSubState();
	}

	override public function onFocus():Void
	{
		#if desktop
		if (health > 0 && !paused)
		{
			if (Conductor.songPosition > 0.0)
				DiscordClient.changePresence(detailsText, SONG.song + " (" + storyDifficultyText + ")", dad.healthIcon, true,
					songLength - Conductor.songPosition - ClientPrefs.noteOffset);
			else
				DiscordClient.changePresence(detailsText, SONG.song + " (" + storyDifficultyText + ")", dad.healthIcon);
		}
		#end
		super.onFocus();
	}

	override public function onFocusLost():Void
	{
		#if desktop
		if (health > 0 && !paused)
		{
			DiscordClient.changePresence(detailsPausedText, SONG.song + " (" + storyDifficultyText + ")", dad.healthIcon);
		}
		#end
		super.onFocusLost();
	}

	function resyncVocals():Void
	{
		if (finishTimer != null || !canResync)
			return;

		if (vocals_dad != null) vocals_dad.pause();
		if (vocals_bf != null) vocals_bf.pause();
		if (vocals_cassete != null) vocals_cassete.pause();

		FlxG.sound.music.play();
		Conductor.songPosition = FlxG.sound.music.time;

		if (vocals_dad != null && !vocalsFinished_dad && Conductor.songPosition <= vocals_dad.length)
		{
			vocals_dad.time = Conductor.songPosition;
			vocals_dad.play();
		}
		if (vocals_bf != null && !vocalsFinished_bf && Conductor.songPosition <= vocals_bf.length)
		{
			vocals_bf.time = Conductor.songPosition;
			vocals_bf.play();
		}
		if (vocals_cassete != null && Conductor.songPosition <= vocals_cassete.length)
		{
			vocals_cassete.time = Conductor.songPosition;
			vocals_cassete.play();
		}

		refreshAudioEffectHandles();
	}

	// =========================================================================
	// Main Frame Update
	// =========================================================================

	override public function update(elapsed:Float)
	{
		if (rating != null)
			rating.scale.x = FlxMath.lerp(rating.scale.x, 0.66, CoolUtil.boundTo(elapsed * 20, 0, 1));
		if (pluScore != null)
			pluScore.scale.x = FlxMath.lerp(pluScore.scale.x, 0.69, CoolUtil.boundTo(elapsed * 20, 0, 1));
		if (overlay != null && overlay.alpha > 0)
			overlay.alpha = FlxMath.lerp(overlay.alpha, 0, CoolUtil.boundTo(elapsed * 0.8, 0, 1));
		if (flash != null)
			flash.alpha = FlxMath.lerp(flash.alpha, 0, CoolUtil.boundTo(elapsed * 5, 0, 1));

		callOnLuas('onUpdate', [elapsed]);

		// Duet camera mode centering
		if (_duetMode)
		{
			_timeInSeconds -= elapsed;
			if (_timeInSeconds <= 0)
			{
				_duetMode = false;
			}
			else if (dad != null && boyfriend != null)
			{
				var midX:Float = (dad.getMidpoint().x + boyfriend.getMidpoint().x) * 0.5;
				var midY:Float = (dad.getMidpoint().y + boyfriend.getMidpoint().y) * 0.5 - 80;
				camFollow.set(midX, midY);
			}
		}

		if (!inCutscene)
		{
			var camVel:Float = _duetMode ? _lerpVelocity : (2.4 * cameraSpeed);
			var lerpVal:Float = CoolUtil.boundTo(elapsed * camVel, 0, 1);
			camFollowPos.setPosition(FlxMath.lerp(camFollowPos.x, camFollow.x, lerpVal), FlxMath.lerp(camFollowPos.y, camFollow.y, lerpVal));

			if (!startingSong && !endingSong && boyfriend.animation.curAnim != null && boyfriend.animation.curAnim.name.startsWith('idle'))
			{
				boyfriendIdleTime += elapsed;
				if (boyfriendIdleTime >= 0.15)
					boyfriendIdled = true;
			}
			else
			{
				boyfriendIdleTime = 0;
			}
		}

		var canShowPause:Bool = startedCountdown && canPause && !paused && !inCutscene && !endingSong;
		if (pauseOverlay != null)
			pauseOverlay.setShown(canShowPause);

		if (mobileHitbox != null)
		{
			var canShowHitbox:Bool = startedCountdown && !paused && !inCutscene && !endingSong
				&& (strumLineNotes == null || strumLineNotes.visible);
			if (!canShowHitbox && (mobileHitbox.visible || mobileHitbox.active))
			{
				mobileHitbox.releaseAll();
			}
			mobileHitbox.visible = canShowHitbox;
			mobileHitbox.active = canShowHitbox;
			if (canShowHitbox && ClientPrefs.isOfficialLayout() && playerStrums != null && playerStrums.members.length > 0)
			{
				mobileHitbox.followReceptors(playerStrums.members);
			}
		}

		super.update(elapsed);

		if (stopCutsceneOnTime > 0 && Conductor.songPosition >= stopCutsceneOnTime)
		{
			stopCutsceneOnTime = -1;
			if (startSongCutscene != null)
			{
				startSongCutscene.destroy();
				remove(startSongCutscene, true);
				startSongCutscene = null;
			}
			inCutscene = false;
			canPause = true;
			canReset = true;
		}

		if (botplayTxt.visible)
		{
			botplaySine += 180 * elapsed;
			botplayTxt.alpha = 1 - Math.sin((Math.PI * botplaySine) / 180);
		}

		if (flashingCombo > 0)
		{
			flashingCombo -= elapsed;
			if (flashingCombo <= 0)
			{
				flashingCombo = 0;
				FlxFlicker.flicker(comboLayer, (Conductor.crochet / 1000) * 4, 0.1, true, true, function(flk:FlxFlicker)
				{
					comboLayer.alpha = 0;
					flashingCombo = 0;
					daScore = 0;
				});
			}
		}

		if ((controls.PAUSE #if android || mobile.TouchUtil.backJustPressed() #end) && startedCountdown && canPause && !paused && !inCutscene && !endingSong)
		{
			openPauseMenu();
		}

		if (FlxG.keys.anyJustPressed(debugKeysChart) && !endingSong && !inCutscene)
			openChartEditor();

		if (FlxG.keys.anyJustPressed(debugKeysCharacter) && !endingSong && !inCutscene)
		{
			persistentUpdate = false;
			paused = true;
			cancelMusicFadeTween();
			MusicBeatState.switchState(new CharacterEditorState(SONG.player2));
		}

		if (health > 2)
			health = 2;

		updateHealthGraphics();

		// Song clock & time bar (supports `useVisPosition` rewind interpolation + `forceTimerLength`)
		if (startingSong)
		{
			if (startedCountdown)
			{
				Conductor.songPosition += FlxG.elapsed * 1000;
				if (Conductor.songPosition >= 0)
					startSong();
			}
		}
		else
		{
			Conductor.songPosition += FlxG.elapsed * 1000;

			if (!paused)
			{
				songTime += FlxG.game.ticks - previousFrameTime;
				previousFrameTime = FlxG.game.ticks;

				if (Conductor.lastSongPos != Conductor.songPosition)
				{
					songTime = (songTime + Conductor.songPosition) / 2;
					Conductor.lastSongPos = Conductor.songPosition;
				}
			}
		}

		if (!startingSong && !paused && updateTime)
		{
			var activePos:Float = useVisPosition ? visSongPosition : Conductor.songPosition;
			var curTime:Float = activePos - ClientPrefs.noteOffset;
			if (curTime < 0)
				curTime = 0;

			var effectiveLen:Float = (forceTimerLength > 0) ? forceTimerLength : songLength;
			songPercent = (effectiveLen > 0) ? CoolUtil.boundTo(curTime / effectiveLen, 0, 1) : 0;

			var songCalc:Float = (effectiveLen - curTime);
			if (ClientPrefs.timeBarType == 'Time Elapsed')
				songCalc = curTime;

			var secondsTotal:Int = Math.floor(songCalc / 1000);
			if (secondsTotal < 0)
				secondsTotal = 0;

			if (ClientPrefs.timeBarType != 'Song Name')
				timeTxt.text = FlxStringUtil.formatTime(secondsTotal, false);
		}

		if (camZooming)
		{
			FlxG.camera.zoom = FlxMath.lerp(defaultCamZoom, FlxG.camera.zoom, CoolUtil.boundTo(1 - (elapsed * 3.125 * camZoomingDecay), 0, 1));
			camHUD.zoom = FlxMath.lerp(1, camHUD.zoom, CoolUtil.boundTo(1 - (elapsed * 3.125 * camZoomingDecay), 0, 1));
		}

		FlxG.watch.addQuick("beatShit", curBeat);
		FlxG.watch.addQuick("stepShit", curStep);

		// Quick reset
		if (!ClientPrefs.noReset && canReset && controls.RESET && !inCutscene && !endingSong)
		{
			health = 0;
			if (skarletBar != null)
				skarletBar.hit = 0;
			trace("RESET = True");
		}
		doDeathCheck();

		// Indexed note spawning from `allNotes[spawnIndex]`
		if (spawnIndex < allNotes.length)
		{
			var time:Float = 3000;
			if (songSpeed < 1)
				time /= songSpeed;

			while (spawnIndex < allNotes.length && allNotes[spawnIndex].strumTime - Conductor.songPosition < time)
			{
				var dunceNote:Note = allNotes[spawnIndex];
				dunceNote.revive();
				dunceNote.active = true;
				dunceNote.visible = !(ClientPrefs.isOfficialLayout() && !dunceNote.mustPress);
				dunceNote.spawned = true;
				notes.insert(0, dunceNote);
				spawnIndex++;
			}
		}

		if (generatedMusic)
		{
			if (!inCutscene)
			{
				if (!cpuControlled)
				{
					keyShit();
				}
				else if (boyfriend.holdTimer > Conductor.stepCrochet * 0.001 * boyfriend.singDuration
					&& boyfriend.animation.curAnim != null
					&& boyfriend.animation.curAnim.name.startsWith('sing')
					&& !boyfriend.animation.curAnim.name.endsWith('miss'))
				{
					boyfriend.dance();
				}
			}

			var fakeCrochet:Float = (60 / SONG.bpm) * 1000;
			var activeSongPos:Float = useVisPosition ? visSongPosition : Conductor.songPosition;

			notes.forEachAlive(function(daNote:Note)
			{
				var strumGroup:FlxTypedGroup<StrumNote> = daNote.mustPress ? playerStrums : opponentStrums;
				var strum:StrumNote = strumGroup.members[daNote.noteData];
				if (strum == null)
					return;

				if (ClientPrefs.isOfficialLayout() && !daNote.mustPress)
					daNote.visible = false;

				var strumX:Float = strum.x + daNote.offsetX;
				var strumY:Float = strum.y + daNote.offsetY;
				var strumAngle:Float = strum.angle + daNote.offsetAngle;
				var strumDirection:Float = strum.direction;
				var strumAlpha:Float = strum.alpha * daNote.multAlpha;
				var strumScroll:Bool = strum.downScroll;
				var strumHalfHeight:Float = (daNote.mustPress && ClientPrefs.isOfficialLayout()) ? (strum.height * 0.5) : (Note.swagWidth / 2);

				if (strumScroll)
					daNote.distance = (0.45 * (activeSongPos - daNote.strumTime) * songSpeed);
				else
					daNote.distance = (-0.45 * (activeSongPos - daNote.strumTime) * songSpeed);

				var angleDir:Float = strumDirection * Math.PI / 180;
				if (daNote.copyAngle)
					daNote.angle = strumDirection - 90 + strumAngle;
				if (daNote.copyAlpha)
					daNote.alpha = strumAlpha;
				if (daNote.copyX)
					daNote.x = strumX + Math.cos(angleDir) * daNote.distance;

				if (daNote.copyY)
				{
					daNote.y = strumY + Math.sin(angleDir) * daNote.distance;

					if (strumScroll && daNote.isSustainNote)
					{
						if (daNote.animation.curAnim != null && daNote.animation.curAnim.name.endsWith('end'))
						{
							daNote.y += 10.5 * (fakeCrochet / 400) * 1.5 * songSpeed + (46 * (songSpeed - 1));
							daNote.y -= 46 * (1 - (fakeCrochet / 600)) * songSpeed;
							if (PlayState.isPixelStage)
								daNote.y += 8 + (6 - daNote.originalHeightForCalcs) * PlayState.daPixelZoom;
							else
								daNote.y -= 19;
						}
						daNote.y += strumHalfHeight - (60.5 * (songSpeed - 1));
						daNote.y += 27.5 * ((SONG.bpm / 100) - 1) * (songSpeed - 1);
					}
				}

				if (!daNote.mustPress && daNote.wasGoodHit && !daNote.hitByOpponent && !daNote.ignoreNote)
				{
					opponentNoteHit(daNote);
				}

				if (daNote.mustPress && cpuControlled)
				{
					if (daNote.isSustainNote)
					{
						if (daNote.canBeHit)
							goodNoteHit(daNote);
					}
					else if (daNote.strumTime <= Conductor.songPosition)
					{
						goodNoteHit(daNote);
					}
				}

				var center:Float = strumY + strumHalfHeight;
				if (strum.sustainReduce && daNote.isSustainNote && (daNote.mustPress || !daNote.ignoreNote)
					&& (!daNote.mustPress || (daNote.wasGoodHit || (daNote.prevNote.wasGoodHit && !daNote.canBeHit))))
				{
					if (strumScroll)
					{
						if (daNote.y - daNote.offset.y * daNote.scale.y + daNote.height >= center)
						{
							var swagRect = new FlxRect(0, 0, daNote.frameWidth, daNote.frameHeight);
							swagRect.height = (center - daNote.y) / daNote.scale.y;
							swagRect.y = daNote.frameHeight - swagRect.height;
							daNote.clipRect = swagRect;
						}
					}
					else
					{
						if (daNote.y + daNote.offset.y * daNote.scale.y <= center)
						{
							var swagRect = new FlxRect(0, 0, daNote.width / daNote.scale.x, daNote.height / daNote.scale.y);
							swagRect.y = (center - daNote.y) / daNote.scale.y;
							swagRect.height -= swagRect.y;
							daNote.clipRect = swagRect;
						}
					}
				}

				// Kill late notes and trigger misses
				if (Conductor.songPosition > noteKillOffset + daNote.strumTime)
				{
					if (daNote.mustPress && !cpuControlled && !daNote.ignoreNote && !endingSong && (daNote.tooLate || !daNote.wasGoodHit))
					{
						noteMiss(daNote);
					}
					destroyNote(daNote);
				}
			});
		}

		checkEventNote();

		#if debug
		if (!endingSong && !startingSong)
		{
			if (FlxG.keys.justPressed.ONE)
			{
				KillNotes();
				finishSong(true);
			}
			if (FlxG.keys.justPressed.TWO)
			{
				setSongTime(Conductor.songPosition + 10000);
				clearNotesBefore(Conductor.songPosition);
			}
		}
		#end

		setOnLuas('cameraX', camFollowPos.x);
		setOnLuas('cameraY', camFollowPos.y);
		setOnLuas('botPlay', cpuControlled);
		callOnLuas('onUpdatePost', [elapsed]);

		if (overlay != null)
			overlay.angle = -camHUD.angle;
		camUnderHUD.zoom = camHUD.zoom;
	}

	public function getSkipTime():Float
	{
		return Conductor.songPosition;
	}

	public function updateHealthGraphics():Void
	{
	}

	/**
	 * Removes a note from the active `notes` group without destroying its entry in `allNotes`
	 * when checkpoints are present (so `Go back if failed` can safely revive notes).
	 */
	public function destroyNote(daNote:Note):Void
	{
		if (daNote == null)
			return;
		daNote.active = false;
		daNote.visible = false;
		daNote.kill();
		notes.remove(daNote, true);
		if (checkPoints.length == 0)
		{
			daNote.destroy();
		}
	}

	function openChartEditor():Void
	{
		persistentUpdate = false;
		paused = true;
		cancelMusicFadeTween();
		MusicBeatState.switchState(new ChartingState());
		chartingMode = true;

		#if desktop
		DiscordClient.changePresence("Chart Editor", null, null, true);
		#end
	}

	function doDeathCheck(?skipHealthCheck:Bool = false):Bool
	{
		var isDeadHealth:Bool = (skarletBar != null) ? (skarletBar.hit <= 0) : (health <= 0);
		if (((skipHealthCheck && instakillOnMiss) || isDeadHealth) && !practiceMode && !isDead)
		{
			var ret:Dynamic = callOnLuas('onGameOver', []);
			if (ret != FunkinLua.Function_Stop)
			{
				boyfriend.stunned = true;
				deathCounter++;
				paused = true;
				if (mobileHitbox != null)
				{
					mobileHitbox.releaseAll();
					mobileHitbox.visible = false;
					mobileHitbox.active = false;
				}
				if (pauseOverlay != null)
					pauseOverlay.setShown(false);

				if (vocals_dad != null) vocals_dad.stop();
				if (vocals_bf != null) vocals_bf.stop();
				if (vocals_cassete != null) vocals_cassete.stop();
				if (FlxG.sound.music != null) FlxG.sound.music.stop();

				persistentUpdate = false;
				persistentDraw = false;
				for (tween in modchartTweens)
					tween.active = true;
				for (timer in modchartTimers)
					timer.active = true;

				openSubState(new GameOverSubstate(boyfriend.getScreenPosition().x - boyfriend.positionArray[0],
					boyfriend.getScreenPosition().y - boyfriend.positionArray[1], camFollowPos.x, camFollowPos.y));

				#if desktop
				DiscordClient.changePresence("Game Over - " + detailsText, SONG.song + " (" + storyDifficultyText + ")", dad.healthIcon);
				#end
				isDead = true;
				return true;
			}
		}
		return false;
	}

	// =========================================================================
	// Event Dispatch (All 29 Hardcoded Cases + Lua `onEvent`)
	// =========================================================================

	public function checkEventNote():Void
	{
		while (eventIndex < eventNotes.length)
		{
			var leEvent:EventNote = eventNotes[eventIndex];
			if (Conductor.songPosition < leEvent.strumTime)
				break;

			var value1:String = leEvent.value1 != null ? leEvent.value1 : '';
			var value2:String = leEvent.value2 != null ? leEvent.value2 : '';

			eventIndex++;
			triggerEventNote(leEvent.event, value1, value2);
		}
	}

	public function getControl(key:String):Bool
	{
		var pressed:Bool = Reflect.getProperty(controls, key);
		return pressed;
	}

	private inline function parseFloatSafe(val:String, def:Float):Float
	{
		if (val == null || val.trim().length == 0)
			return def;
		var parsed:Float = Std.parseFloat(val.trim().replace(',', '.'));
		return Math.isNaN(parsed) ? def : parsed;
	}

	public function triggerEventNote(eventName:String, value1:String, value2:String):Void
	{
		if (value1 == null) value1 = '';
		if (value2 == null) value2 = '';

		switch (eventName)
		{
			case 'Add Camera Zoom':
				if (ClientPrefs.camZooms && FlxG.camera.zoom < 1.35)
				{
					var camZoom:Float = parseFloatSafe(value1, 0.015);
					var hudZoom:Float = parseFloatSafe(value2, 0.03);
					FlxG.camera.zoom += camZoom;
					camHUD.zoom += hudZoom;
				}

			case 'AddShader':
				var mode:String = value2.trim().toLowerCase();
				if (mode == '2')
				{
					deleteAllShader();
				}
				else if (mode == '1')
				{
					deleteShader(value1);
				}
				else
				{
					// Mode '0' or 'add': stack/attach shader onto camGame
					addShader(value1);
				}

			case 'Alt Idle Animation':
				var char:Character = dad;
				switch (value1.toLowerCase().trim())
				{
					case 'gf' | 'girlfriend' | '2':
						char = gf;
					case 'boyfriend' | 'bf' | '1':
						char = boyfriend;
				}
				if (char != null)
				{
					char.idleSuffix = value2;
					char.recalculateDanceIdle();
				}

			case 'Battle System':
				if (battleSystem != null)
				{
					var step:Float = Std.parseFloat(value2);
					if (Math.isNaN(step))
						step = Conductor.crochet / 1000;
					var v1Low:String = value1.toLowerCase().trim();
					battleSystem.attackerIsDad = (v1Low != 'bf' && v1Low != 'boyfriend');
					battleSystem.stepTime = step;
					battleSystem.nextStateTime = step;
					battleSystem.start();
				}

			case 'Black Bars':
				var barAmt:Float = 0;
				var rawV1:String = value1.trim();
				if (rawV1.endsWith('%'))
				{
					var pct:Float = parseFloatSafe(rawV1.substr(0, rawV1.length - 1), 0);
					barAmt = FlxG.height * (pct * 0.01);
				}
				else
				{
					barAmt = parseFloatSafe(rawV1, 0);
				}

				var upperTargetY:Float = -upperBlackBar.height + barAmt;
				var bottomTargetY:Float = FlxG.height - barAmt;

				if (value2.trim().length == 0)
				{
					FunkinTween.stop('upperBlackBar');
					FunkinTween.stop('bottomBlackBar');
					upperBlackBar.y = upperTargetY;
					bottomBlackBar.y = bottomTargetY;
				}
				else
				{
					var split:Array<String> = value2.split(',');
					var dur:Float = parseFloatSafe(split[0], 0.5);
					var easeFn = (split.length > 1) ? CoolUtil.getFlxEaseByString(split[1]) : FlxEase.linear;
					FunkinTween.tween('upperBlackBar', upperBlackBar, {y: upperTargetY}, dur, {ease: easeFn});
					FunkinTween.tween('bottomBlackBar', bottomBlackBar, {y: bottomTargetY}, dur, {ease: easeFn});
				}

			case 'Camera Follow Pos':
				var hasV1:Bool = value1.trim().length > 0 && !Math.isNaN(Std.parseFloat(value1));
				var hasV2:Bool = value2.trim().length > 0 && !Math.isNaN(Std.parseFloat(value2));
				isCameraOnForcedPos = false;
				if (hasV1 || hasV2)
				{
					camFollow.x = hasV1 ? Std.parseFloat(value1) : 0;
					camFollow.y = hasV2 ? Std.parseFloat(value2) : 0;
					isCameraOnForcedPos = true;
				}

			case 'Camera Zoom':
				var delta:Float = parseFloatSafe(value1, 0);
				defaultCamZoom = saveCamZoom + delta;

			case 'Camera Zoom Interval':
				var parsedInterval:Null<Int> = Std.parseInt(value1.trim());
				zoomBeatingInterval = (parsedInterval == null || parsedInterval < 0) ? 4 : parsedInterval;
				camZoomingMult = parseFloatSafe(value2, 1.0);

			case 'defaultZoom':
				defaultCamZoom = saveCamZoom;

			case 'Change Character':
				var charType:Int = 0;
				switch (value1.toLowerCase().trim())
				{
					case 'gf' | 'girlfriend':
						charType = 2;
					case 'dad' | 'opponent':
						charType = 1;
					case 'bf' | 'boyfriend':
						charType = 0;
					default:
						charType = Std.parseInt(value1);
						if (Math.isNaN(charType))
							charType = 0;
				}

				switch (charType)
				{
					case 0:
						if (boyfriend.curCharacter != value2)
						{
							if (!boyfriendMap.exists(value2))
								addCharacterToList(value2, charType);

							var lastAlpha:Float = boyfriend.alpha;
							boyfriend.alpha = 0.00001;
							boyfriend = boyfriendMap.get(value2);
							boyfriend.alpha = lastAlpha;
						}
						setOnLuas('boyfriendName', boyfriend.curCharacter);

					case 1:
						if (dad.curCharacter != value2)
						{
							if (!dadMap.exists(value2))
								addCharacterToList(value2, charType);

							var wasGf:Bool = dad.curCharacter.startsWith('gf');
							var lastAlpha:Float = dad.alpha;
							dad.alpha = 0.00001;
							dad = dadMap.get(value2);
							if (!dad.curCharacter.startsWith('gf'))
							{
								if (wasGf && gf != null)
									gf.visible = true;
							}
							else if (gf != null)
							{
								gf.visible = false;
							}
							dad.alpha = lastAlpha;
						}
						setOnLuas('dadName', dad.curCharacter);

					case 2:
						if (gf != null)
						{
							if (gf.curCharacter != value2)
							{
								if (!gfMap.exists(value2))
									addCharacterToList(value2, charType);

								var lastAlpha:Float = gf.alpha;
								gf.alpha = 0.00001;
								gf = gfMap.get(value2);
								gf.alpha = lastAlpha;
							}
							setOnLuas('gfName', gf.curCharacter);
						}
				}
				reloadHealthBarColors();

			case 'Change Scroll Speed':
				if (songSpeedType == "constant")
					return;
				var val1:Float = parseFloatSafe(value1, 1);
				var val2:Float = parseFloatSafe(value2, 0);
				var newValue:Float = SONG.speed * ClientPrefs.getGameplaySetting('scrollspeed', 1) * val1;

				if (val2 <= 0)
				{
					songSpeed = newValue;
				}
				else
				{
					if (songSpeedTween != null)
						songSpeedTween.cancel();
					songSpeedTween = FlxTween.tween(this, {songSpeed: newValue}, val2, {
						ease: FlxEase.linear,
						onComplete: function(_) songSpeedTween = null
					});
				}

			case 'Checkpoint':
				var curEv:EventNote = (eventIndex > 0 && eventIndex - 1 < eventNotes.length) ? eventNotes[eventIndex - 1] : null;
				if (curEv == null || curEv.triggered != true)
				{
					if (curEv != null)
						curEv.triggered = true;
					curCheckpoint++;
					if (curCheckpoint >= 0 && curCheckpoint < checkPoints.length)
						checkPoints[curCheckpoint].score = songScore;
				}

			case 'City Tunnel':
				if (cityTunnel != null)
				{
					var show:Bool = (value1.trim() != '0' && value1.trim().toLowerCase() != 'false');
					cityTunnel.visible = show;
				}

			case 'Duet Screen Mode':
				var velMult:Float = parseFloatSafe(value1, 1);
				var beatsDur:Float = parseFloatSafe(value2, 4);
				_lerpVelocity = 10.0 * velMult;
				_timeInSeconds = beatsDur * (Conductor.crochet / 1000.0);
				_duetMode = (_timeInSeconds > 0);

			case 'Flash':
				var intensity:Float = parseFloatSafe(value1, 0.5);
				setAlphaFlash(intensity);

			case 'Go back if failed':
				var cp:CheckpointData = (curCheckpoint >= 0 && curCheckpoint < checkPoints.length) ? checkPoints[curCheckpoint] : null;
				if (cp != null)
				{
					if (passedCheckpoint)
						passedCheckpoint = false;
					else
						rewindToCheckpoint(cp);
				}

			case 'Henchmen Event':
				if (curStage == 'pollo' && polloGroup != null && polloGroup.members.length > 1)
				{
					var truckBg:FlxSprite = polloGroup.members[0];
					var hench:FlxSprite = polloGroup.members[1];
					var parsedMode:Null<Int> = Std.parseInt(value1.trim());
					var mode:Int = parsedMode != null ? parsedMode : 0;

					switch (mode)
					{
						case 0:
							hench.visible = true;
							hench.y = 297;
							truckBg.y = 481;
							hench.animation.play('idle');
							FlxG.sound.play(Paths.sound('pium-in', 'shared'), 0.3);
							FunkinTween.tween('hencha', hench, {y: hench.y + 30}, 1.0, {type: FlxTweenType.PINGPONG});
							FunkinTween.tween('henchb', truckBg, {y: truckBg.y + 30}, 1.0, {type: FlxTweenType.PINGPONG});
							FunkinTween.tween('henchc', hench, {x: hench.x + 1500}, 3.0, {ease: FlxEase.expoOut});
							FunkinTween.tween('henchd', truckBg, {x: truckBg.x + 1500}, 3.0, {ease: FlxEase.expoOut});
							new FlxTimer().start(2.0, function(_)
							{
								hench.animation.play('idle');
								if (gf != null)
								{
									gf.playSpecialAnim('aim', true);
									gf.heyTimer = 0.5;
									gf.idleSuffix = '-aim';
								}
							});

						case 1:
							FlxG.camera.shake(0.01, 0.1);
							if (ClientPrefs.flashing && flash != null)
								flash.alpha = 0.05;
							FlxG.sound.play(Paths.sound('shoot', 'shared'), 0.7);
							hench.animation.play('shoot', true);
							hench.animation.finishCallback = function(name:String)
							{
								if (name == 'shoot')
									hench.animation.play('idle');
							};

						case 2:
							FlxG.camera.shake(0.01, 0.1);
							if (ClientPrefs.flashing && flash != null)
								flash.alpha = 0.05;
							FunkinTween.cancelTweensOf(hench);
							FunkinTween.cancelTweensOf(truckBg);
							FlxG.sound.play(Paths.sound('shoot', 'shared'), 1.0);
							if (gf != null)
								gf.playSpecialAnim('shooting', true);
							hench.animation.play('death', true);
							hench.animation.finishCallback = function(name:String)
							{
								if (name == 'death')
								{
									FlxFlicker.flicker(hench, 1.5, 0.1, false, true, function(_)
									{
										if (gf != null)
										{
											gf.playSpecialAnim('back2idle', true);
											gf.idleSuffix = '';
										}
										FunkinTween.tween('henche', hench, {x: hench.x - 1500}, 2.5, {
											ease: FlxEase.expoIn,
											onStart: function(_)
											{
												FlxG.sound.play(Paths.sound('pium', 'shared'), 0.2);
											}
										});
										FunkinTween.tween('henchf', truckBg, {x: truckBg.x - 1500}, 2.5, {
											ease: FlxEase.expoIn
										});
									});
								}
							};
					}
				}

			case 'Hex Final':
				camZooming = false;
				if (boyfriend != null && boyfriend.hasAnimation('jump'))
					boyfriend.playSpecialAnim('jump', true);
				else if (boyfriend != null && boyfriend.hasAnimation('hey'))
					boyfriend.playSpecialAnim('hey', true);
				if (gf != null)
					camFollow.set(gf.getMidpoint().x, gf.getMidpoint().y);
				FunkinTween.tween('hexFinalZoom', FlxG.camera, {zoom: defaultCamZoom + 0.15}, 2.0, {ease: FlxEase.quadInOut});
				if (junkOverlay != null)
					FunkinTween.tween('hexFinalAlpha', junkOverlay, {alpha: 0.25}, 2.0, {ease: FlxEase.quadInOut});

			case 'Hey!':
				var value:Int = 2;
				switch (value1.toLowerCase().trim())
				{
					case 'bf' | 'boyfriend' | '0':
						value = 0;
					case 'gf' | 'girlfriend' | '1':
						value = 1;
				}
				var time:Float = parseFloatSafe(value2, 0.6);
				if (time <= 0) time = 0.6;

				if (value != 0)
				{
					if (dad.curCharacter.startsWith('gf'))
					{
						dad.playSpecialAnim('cheer', true);
						dad.heyTimer = time;
					}
					else if (gf != null && gf.hasAnimation('cheer'))
					{
						gf.playSpecialAnim('cheer', true);
						gf.heyTimer = time;
					}
				}
				if (value != 1 && boyfriend.hasAnimation('hey'))
				{
					boyfriend.playSpecialAnim('hey', true);
					boyfriend.heyTimer = time;
				}

			case 'Intro and Out Henchmen':
				var parsedMode:Null<Int> = Std.parseInt(value1.trim());
				var mode:Int = parsedMode != null ? parsedMode : 0;
				switch (mode)
				{
					case 0:
						FlxG.sound.play(Paths.sound('henchmen', 'shared'), 0.8);
						new FlxTimer().start(0.6, function(_)
						{
							henchmenIntro();
						});

					case 1:
						isCameraOnForcedPos = true;
						FlxG.sound.play(Paths.sound('crash', 'shared'), 0.8);
						var car:FlxSprite = (polloGroup != null && polloGroup.members.length > 2) ? polloGroup.members[2] : null;
						var truck:FlxSprite = (polloGroup != null && polloGroup.members.length > 3) ? polloGroup.members[3] : null;
						new FlxTimer().start(2.5, function(_)
						{
							if (ClientPrefs.flashing && flash != null)
								flash.alpha = 0.5;
							FlxG.camera.shake(0.02, 0.2);
							camHUD.fade(FlxColor.BLACK, 1.0);
						});
						if (car != null)
							FunkinTween.tween('car', car, {x: car.x - 500}, 2.0, {ease: FlxEase.expoInOut});
						if (truck != null)
							FunkinTween.tween('truck', truck, {x: truck.x + FlxG.width + 700}, 2.5, {ease: FlxEase.expoIn});
						if (dad != null)
							FunkinTween.tween('dad', dad, {x: dad.x + FlxG.width + 700}, 2.5, {ease: FlxEase.expoIn});
						if (boyfriend != null)
							FunkinTween.tween('boyfriend', boyfriend, {x: boyfriend.x + FlxG.width + 700}, 2.5, {ease: FlxEase.expoIn});
						if (gf != null)
							FunkinTween.tween('gf', gf, {x: gf.x + FlxG.width + 700}, 2.5, {ease: FlxEase.expoIn});

					case 2:
						if (bike != null)
						{
							bike.visible = true;
							bike.alpha = 1;
							bike.play();
						}
				}

			case 'Mid Song Cutscene':
				#if VIDEOS_ALLOWED
				if (ClientPrefs.cutscenes)
				{
					trace('Playing midSongCutscene');
					if (midSongCutscene == null && value1.trim().length > 0)
					{
						midSongCutscene = new GraffitiVideo(value1.trim(), null, false, null, false);
						midSongCutscene.waiting = true;
						midSongCutscene.cameras = [camUnderHUD];
						add(midSongCutscene);
					}
					if (midSongCutscene != null)
					{
						midSongCutscene.visible = true;
						midSongCutscene.finishCallback = function()
						{
							if (midSongCutscene != null)
							{
								remove(midSongCutscene, true);
								midSongCutscene = null;
							}
						};
						midSongCutscene.play();
					}
				}
				#end

			case 'NikkuColor':
				// Exact hex color map from binary disassembly (`0x1405cab90`)
				var col:FlxColor = switch (value1.toLowerCase().trim())
				{
					case 'bf': 0xFF21D6E7;
					case 'darnell': 0xFFC900CB;
					case 'hex': 0xFF21E7CB;
					case 'nene': 0xFFEE6CA7;
					case 'pico': 0xFF55E858;
					case 'whitty': 0xFF282741;
					default: 0xFFE02054;
				};
				if (trail != null)
					trail.color = col;
				if (junkOverlay != null)
				{
					FunkinTween.color('nikkuColorOverlay', junkOverlay, 0.4, junkOverlay.color, col);
					junkOverlay.alpha = 0.4;
				}

			case 'Play Animation':
				var char:Character = dad;
				switch (value2.toLowerCase().trim())
				{
					case 'bf' | 'boyfriend' | '1':
						char = boyfriend;
					case 'gf' | 'girlfriend' | '2':
						char = gf;
				}
				if (char != null && value1.length > 0)
				{
					char.playSpecialAnim(value1, true);
				}

			case 'Screen Shake':
				var valuesArray:Array<String> = [value1, value2];
				var targetsArray:Array<FlxCamera> = [camGame, camHUD];
				for (i in 0...targetsArray.length)
				{
					var split:Array<String> = valuesArray[i].split(',');
					var duration:Float = split.length > 0 ? parseFloatSafe(split[0], 0) : 0;
					var intensity:Float = split.length > 1 ? parseFloatSafe(split[1], 0) : 0;
					if (duration > 0 && intensity != 0)
						targetsArray[i].shake(intensity, duration);
				}

			case 'Set GF Speed':
				var parsedSpeed:Null<Int> = Std.parseInt(value1.trim());
				gfSpeed = (parsedSpeed == null || parsedSpeed < 1) ? 1 : parsedSpeed;

			case 'Set Property':
				if (value1.trim().length > 0)
				{
					var killMe:Array<String> = value1.split('.');
					var parsedVal:Dynamic = value2;
					if (value2 == 'true') parsedVal = true;
					else if (value2 == 'false') parsedVal = false;
					else if (value2.trim().length > 0 && !Math.isNaN(Std.parseFloat(value2))) parsedVal = Std.parseFloat(value2);

					#if LUA_ALLOWED
					if (killMe.length > 1)
					{
						FunkinLua.setVarInArray(FunkinLua.getPropertyLoopThingWhatever(killMe), killMe[killMe.length - 1], parsedVal);
					}
					else
					{
						FunkinLua.setVarInArray(this, value1, parsedVal);
					}
					#else
					if (killMe.length > 1)
					{
						var obj:Dynamic = Reflect.getProperty(this, killMe[0]);
						var idx:Int = 1;
						while (obj != null && idx < killMe.length - 1)
						{
							obj = Reflect.getProperty(obj, killMe[idx]);
							idx++;
						}
						if (obj != null)
							Reflect.setProperty(obj, killMe[killMe.length - 1], parsedVal);
					}
					else
					{
						Reflect.setProperty(this, value1, parsedVal);
					}
					#end
				}

			case 'Set Timer Length':
				var targetLen:Float = parseFloatSafe(value1, -1);
				if (targetLen > 0)
					targetLen *= 1000.0; // seconds -> ms
				if (value2.trim().length == 0)
				{
					FunkinTween.stop('forceTimerLength');
					forceTimerLength = targetLen;
				}
				else
				{
					var split:Array<String> = value2.split(',');
					var dur:Float = parseFloatSafe(split[0], 0.5);
					var easeFn = (split.length > 1) ? CoolUtil.getFlxEaseByString(split[1]) : FlxEase.linear;
					if (forceTimerLength < 0)
						forceTimerLength = songLength;
					FunkinTween.tween('forceTimerLength', this, {forceTimerLength: targetLen > 0 ? targetLen : songLength}, dur, {
						ease: easeFn,
						onComplete: function(_)
						{
							if (targetLen < 0)
								forceTimerLength = -1;
						}
					});
				}

			case 'Subway Train':
				triggerSubwayTrain(value1);

			case 'brutalizeOpponent':
				if (battleSystem != null)
					battleSystem.brutalizeOpponent();
		}

		// Dispatch to Lua scripts (handles Philly Glow, Streetstyle Neon, Knockout Punchbag,
		// Tricky Appears!, Start Moving, Christmas Ending, Skid Pump Looking, Nycto Intro, etc.)
		callOnLuas('onEvent', [eventName, value1, value2]);
	}

	/**
	 * Triggers the Subway Train cameo passing event (`Subway Train`).
	 */
	private function triggerSubwayTrain(cameoNameRaw:String):Void
	{
		var cameoName:String = (cameoNameRaw != null && cameoNameRaw.trim().length > 0) ? cameoNameRaw.trim().toLowerCase() : 'nikku';
		if (!doorMap.exists(cameoName))
			precacheSubwayTrain(cameoName);

		var doorSpr:FlxSprite = doorMap.get(cameoName);
		if (trainBody == null && doorSpr == null)
			return;

		var startX:Float = 2600;
		var stopX:Float = -280;
		var endX:Float = -3200;

		if (trainBody != null)
		{
			trainBody.visible = true;
			trainBody.x = startX;
			FunkinTween.tween('trainMove', trainBody, {x: stopX}, 1.4, {ease: FlxEase.quartOut});
		}

		if (doorSpr != null)
		{
			doorSpr.visible = true;
			doorSpr.x = startX;
			doorSpr.animation.play('idle', true);
			FunkinTween.tween('trainMoveDoor', doorSpr, {x: stopX}, 1.4, {ease: FlxEase.quartOut});
		}

		FunkinTimer.timer('trainOpenCooldown', 1.6, function(_)
		{
			if (doorSpr != null)
				doorSpr.animation.play('open', true);

			FunkinTimer.timer('trainCloseCooldown', 2.4, function(_)
			{
				if (doorSpr != null)
					doorSpr.animation.play('close', true);

				FunkinTimer.timer('trainByeCooldown', 0.8, function(_)
				{
					if (trainBody != null)
					{
						FunkinTween.tween('trainMove', trainBody, {x: endX}, 1.3, {
							ease: FlxEase.quartIn,
							onComplete: function(_) trainBody.visible = false
						});
					}
					if (doorSpr != null)
					{
						FunkinTween.tween('trainMoveDoor', doorSpr, {x: endX}, 1.3, {
							ease: FlxEase.quartIn,
							onComplete: function(_) doorSpr.visible = false
						});
					}
				});
			});
		});
	}

	/**
	 * Rewinds song playback, notes, events, and score back to a saved checkpoint (1:1 with GraffitiGroovin.exe).
	 */
	private function rewindToCheckpoint(cp:CheckpointData):Void
	{
		useVisPosition = true;
		visSongPosition = Conductor.songPosition;
		FunkinTween.tween('songPosition', this, {visSongPosition: cp.time + 300}, 0.3, {
			ease: FlxEase.cubeInOut,
			onComplete: function(_)
			{
				useVisPosition = false;
			}
		});

		// Clear currently active notes on screen
		while (notes.length > 0)
		{
			var n:Note = notes.members[0];
			n.kill();
			notes.remove(n, true);
		}

		// Reset future notes from checkpoint onwards so they spawn & evaluate fresh
		for (i in cp.spawnIndex...allNotes.length)
		{
			var n:Note = allNotes[i];
			n.wasGoodHit = false;
			n.hitByOpponent = false;
			n.tooLate = false;
			n.spawned = false;
			n.clipRect = null;
		}

		Conductor.songPosition = cp.time;
		songTime = cp.time;
		spawnIndex = cp.spawnIndex;
		eventIndex = cp.eventIndex;
		lastStepHit = cp.lastStepHit;
		lastBeatHit = cp.lastBeatHit;
		curStep = cp.curStep;
		curBeat = cp.curBeat;
		if (cp.score != 0)
			songScore = cp.score;

		vocalsFinished_dad = false;
		vocalsFinished_bf = false;
		setSongTime(cp.time);
	}

	public function tweenUpperHudAlpha(targetAlpha:Float, duration:Float = 0.2):Void
	{
		FlxTween.tween(timeBar, {alpha: targetAlpha}, duration, {ease: FlxEase.linear});
		FlxTween.tween(timeBarBG, {alpha: targetAlpha}, duration, {ease: FlxEase.linear});
		FlxTween.tween(timeTxt, {alpha: targetAlpha}, duration, {ease: FlxEase.linear});
		strumLineNotes.forEach(function(spr:StrumNote)
		{
			var a:Float = targetAlpha;
			if (@:privateAccess spr.player < 1)
			{
				if (!ClientPrefs.opponentStrums)
					return;
				if (ClientPrefs.isOfficialLayout())
				{
					if (battleSystem != null)
						return;
					a = targetAlpha * 0.75;
				}
				else if (ClientPrefs.middleScroll)
				{
					a = 0.35;
				}
			}
			FlxTween.tween(spr, {alpha: a}, duration, {ease: FlxEase.linear});
		});
	}

	public function setAlphaFlash(intensity:Float):Void
	{
		if (!ClientPrefs.flashing || flash == null)
			return;

		flash.alpha = CoolUtil.boundTo(intensity, 0, 1);
	}

	// =========================================================================
	// Camera Following
	// =========================================================================

	function moveCameraSection(?id:Int = 0):Void
	{
		if (SONG.notes[id] == null || _duetMode)
			return;

		if (gf != null && SONG.notes[id].gfSection)
		{
			camFollow.set(gf.getMidpoint().x, gf.getMidpoint().y);
			camFollow.x += gf.cameraPosition[0] + girlfriendCameraOffset[0];
			camFollow.y += gf.cameraPosition[1] + girlfriendCameraOffset[1];
			callOnLuas('onMoveCamera', ['gf']);
			return;
		}

		if (!SONG.notes[id].mustHitSection)
		{
			moveCamera(true);
			callOnLuas('onMoveCamera', ['dad']);
		}
		else
		{
			moveCamera(false);
			callOnLuas('onMoveCamera', ['boyfriend']);
		}
	}

	public function moveCamera(isDad:Bool):Void
	{
		if (isDad)
		{
			camFollow.set(dad.getMidpoint().x + 150, dad.getMidpoint().y - 100);
			camFollow.x += dad.cameraPosition[0] + opponentCameraOffset[0];
			camFollow.y += dad.cameraPosition[1] + opponentCameraOffset[1];
		}
		else
		{
			camFollow.set(boyfriend.getMidpoint().x - 100, boyfriend.getMidpoint().y - 100);
			camFollow.x -= boyfriend.cameraPosition[0] - boyfriendCameraOffset[0];
			camFollow.y += boyfriend.cameraPosition[1] + boyfriendCameraOffset[1];
		}
	}

	function snapCamFollowToPos(x:Float, y:Float):Void
	{
		camFollow.set(x, y);
		camFollowPos.setPosition(x, y);
	}

	// =========================================================================
	// Song End, SongRatingSubstate & Story/Freeplay Transitions
	// =========================================================================

	public function finishSong(?ignoreNoteOffset:Bool = false):Void
	{
		var finishCallback:Void->Void = endSong;

		updateTime = false;
		if (FlxG.sound.music != null) FlxG.sound.music.volume = 0;
		if (vocals_dad != null) { vocals_dad.volume = 0; vocals_dad.pause(); }
		if (vocals_bf != null) { vocals_bf.volume = 0; vocals_bf.pause(); }
		if (vocals_cassete != null) { vocals_cassete.volume = 0; vocals_cassete.pause(); }

		if (ClientPrefs.noteOffset <= 0 || ignoreNoteOffset)
		{
			finishCallback();
		}
		else
		{
			finishTimer = new FlxTimer().start(ClientPrefs.noteOffset / 1000, function(_)
			{
				finishCallback();
			});
		}
	}

	public function endSong():Void
	{
		if (!startingSong)
		{
			notes.forEach(function(daNote:Note)
			{
				if (daNote.strumTime < songLength - Conductor.safeZoneOffset)
					health -= 0.05 * healthLoss;
			});
			for (i in spawnIndex...allNotes.length)
			{
				var daNote:Note = allNotes[i];
				if (daNote.strumTime < songLength - Conductor.safeZoneOffset)
					health -= 0.05 * healthLoss;
			}
			if (doDeathCheck())
				return;
		}

		timeBarBG.visible = false;
		timeBar.visible = false;
		timeTxt.visible = false;
		canPause = false;
		endingSong = true;
		camZooming = false;
		inCutscene = false;
		updateTime = false;
		if (mobileHitbox != null)
		{
			mobileHitbox.releaseAll();
			mobileHitbox.visible = false;
			mobileHitbox.active = false;
		}
		if (pauseOverlay != null)
			pauseOverlay.setShown(false);

		deathCounter = 0;
		seenCutscene = false;

		#if LUA_ALLOWED
		var ret:Dynamic = callOnLuas('onEndSong', []);
		#else
		var ret:Dynamic = FunkinLua.Function_Continue;
		#end

		if (ret != FunkinLua.Function_Stop && !transitioning)
		{
			if (SONG.validScore && !practiceMode && !cpuControlled)
			{
				#if !switch
				var percent:Float = ratingPercent;
				if (Math.isNaN(percent)) percent = 0;
				Highscore.saveScore(SONG.song, songScore, storyDifficulty, percent);
				#end
			}

			if (chartingMode)
			{
				openChartEditor();
				return;
			}

			transitioning = true;
			nextSong();
		}
	}

	/**
	 * Shows the SongRatingSubstate results screen (and any post-song video/dialogue
	 * cutscenes) before advancing to the next song or returning to the menus.
	 */
	public function nextSong():Void
	{
		var percent:Float = Math.isNaN(ratingPercent) ? 0 : ratingPercent;
		var ratingSub:SongRatingSubstate = new SongRatingSubstate(percent, songScore, songMisses, function()
		{
			var daSong:String = Paths.formatToSongPath(SONG.song);
			if (isStoryMode)
			{
				switch (daSong)
				{
					case 'streetstyle':
						if (ClientPrefs.cutscenes)
						{
							startVideo('after_streetstyle', goToNextSong);
							return;
						}
					case 'fuss':
						if (ClientPrefs.cutscenes)
						{
							startVideo('AFTER_FUSS_CUTSCENE', goToNextSong);
							return;
						}
					case 'beat-it':
						if (ClientPrefs.cutscenes)
						{
							graffitiDialogue(['Mora', 'Skarlet'], goToNextSong, true, true, 'mora_intentions', false);
							return;
						}
					case 'rushdown':
						var afterRushdown = function()
						{
							if (FlxG.save.data.showedMoraPopup == true)
							{
								goToNextSong();
							}
							else
							{
								var popup = new MoraPopupSubstate(goToNextSong);
								popup.cameras = [camOther];
								openSubState(popup);
							}
						};
						if (ClientPrefs.cutscenes)
							graffitiDialogue(['Mora', 'Skarlet'], afterRushdown, true, true, 'mora_attack', true);
						else
							afterRushdown();
						return;
				}
			}
			goToNextSong();
		});
		ratingSub.cameras = [camOther];
		openSubState(ratingSub);
	}

	public function goToNextSong():Void
	{
		if (isStoryMode)
		{
			campaignScore += songScore;
			campaignMisses += songMisses;
			storyPlaylist.remove(storyPlaylist[0]);

			if (storyPlaylist.length <= 0)
			{
				FlxG.sound.playMusic(Paths.music('freakyMenu'));
				cancelMusicFadeTween();
				if (FlxTransitionableState.skipNextTransIn)
					CustomFadeTransition.nextCamera = null;

				if (!ClientPrefs.getGameplaySetting('practice', false) && !ClientPrefs.getGameplaySetting('botplay', false))
				{
					if (WeekData.weeksList != null && storyWeek >= 0 && storyWeek < WeekData.weeksList.length)
					{
						StoryMenuState.weekCompleted.set(WeekData.weeksList[storyWeek], true);
						if (SONG.validScore)
							Highscore.saveWeekScore(WeekData.getWeekFileName(), campaignScore, storyDifficulty);
						FlxG.save.data.weekCompleted = StoryMenuState.weekCompleted;
						FlxG.save.flush();
					}
				}
				changedDifficulty = false;
				MusicBeatState.switchState(new MainMenuState());
			}
			else
			{
				var difficulty:String = CoolUtil.getDifficultyFilePath();
				trace('LOADING NEXT SONG: ' + Paths.formatToSongPath(PlayState.storyPlaylist[0]) + difficulty);

				FlxTransitionableState.skipNextTransIn = true;
				FlxTransitionableState.skipNextTransOut = true;

				prevCamFollow = camFollow;
				prevCamFollowPos = camFollowPos;

				PlayState.SONG = Song.loadFromJson(PlayState.storyPlaylist[0] + difficulty, PlayState.storyPlaylist[0]);
				FlxG.sound.music.stop();
				cancelMusicFadeTween();
				LoadingState.loadAndSwitchState(new PlayState());
			}
		}
		else
		{
			cancelMusicFadeTween();
			if (FlxTransitionableState.skipNextTransIn)
				CustomFadeTransition.nextCamera = null;
			MusicBeatState.switchState(new FreeplayState());
			FlxG.sound.playMusic(Paths.music('freakyMenu'));
			changedDifficulty = false;
		}
	}

	public function truncateFloat(number:Float, precision:Int):Float
	{
		return Highscore.floorDecimal(number, precision);
	}

	public function KillNotes():Void
	{
		while (notes.length > 0)
		{
			var daNote:Note = notes.members[0];
			daNote.active = false;
			daNote.visible = false;
			daNote.kill();
			notes.remove(daNote, true);
			daNote.destroy();
		}
		allNotes = [];
		spawnIndex = 0;
		eventNotes = [];
		eventIndex = 0;
	}

	// =========================================================================
	// Scoring, Combo Popup & Input Handling
	// =========================================================================

	private function popUpScore(note:Note = null):Void
	{
		var noteDiff:Float = Math.abs(note.strumTime - Conductor.songPosition + ClientPrefs.ratingOffset);
		if (vocals_bf != null)
			vocals_bf.volume = 1;

		var score:Int = 350;
		var daRating:String = Conductor.judgeNote(note, noteDiff);

		switch (daRating)
		{
			case "shit":
				note.ratingMod = 0;
				score = 50;
				if (!note.ratingDisabled)
					shits++;
			case "bad":
				note.ratingMod = 0.25;
				score = 100;
				if (!note.ratingDisabled)
					bads++;
			case "good":
				note.ratingMod = 0.5;
				score = 200;
				if (!note.ratingDisabled)
					goods++;
			case "sick":
				note.ratingMod = 1;
				if (!note.ratingDisabled)
					sicks++;
				if (!note.noteSplashDisabled)
					spawnNoteSplashOnNote(note);
		}
		totalNotesHit += note.ratingMod;
		note.rating = daRating;

		if (!practiceMode && !cpuControlled)
		{
			songScore += score;
			if (!note.ratingDisabled)
			{
				songHits++;
				totalPlayed++;
				recalculateRating();
			}
		}

		daScore += score;

		if (showRating)
		{
			rating.text = daRating.toUpperCase() + ' x' + combo;
			rating.scale.x += 0.05;

			if (showCombo)
			{
				pluScore.text = '' + daScore;
				pluScore.scale.x += 0.05;
				pluScore.visible = true;
			}
			else
			{
				pluScore.visible = false;
			}

			FlxFlicker.stopFlickering(comboLayer);
			comboLayer.alpha = 1;
			flashingCombo = 0.5;
		}
	}

	private function onKeyPress(event:KeyboardEvent):Void
	{
		var eventKey:FlxKey = event.keyCode;
		var key:Int = getKeyFromEvent(keysArray, eventKey);

		if (!cpuControlled && !paused && key > -1 && (FlxG.keys.checkStatus(eventKey, JUST_PRESSED) || ClientPrefs.controllerMode))
		{
			keyPressed(key);
		}
	}

	private function keyPressed(key:Int):Void
	{
		if (strumsBlocked[key] == true)
			return;

		if (!boyfriend.stunned && generatedMusic && !endingSong)
		{
			var lastTime:Float = Conductor.songPosition;
			if (FlxG.sound.music != null && FlxG.sound.music.playing)
				Conductor.songPosition = FlxG.sound.music.time;

			var canMiss:Bool = !ClientPrefs.ghostTapping;

			var pressNotes:Array<Note> = [];
			var notesStopped:Bool = false;
			var sortedNotesList:Array<Note> = [];

			notes.forEachAlive(function(daNote:Note)
			{
				if (daNote.canBeHit && daNote.mustPress && !daNote.tooLate && !daNote.wasGoodHit && !daNote.isSustainNote && !daNote.blockHit)
				{
					if (daNote.noteData == key)
						sortedNotesList.push(daNote);
					canMiss = true;
				}
			});
			sortedNotesList.sort(sortHitNotes);

			if (sortedNotesList.length > 0)
			{
				for (epicNote in sortedNotesList)
				{
					for (doubleNote in pressNotes)
					{
						if (Math.abs(doubleNote.strumTime - epicNote.strumTime) < 1)
						{
							destroyNote(doubleNote);
						}
						else
							notesStopped = true;
					}

					if (!notesStopped)
					{
						goodNoteHit(epicNote);
						pressNotes.push(epicNote);
					}
				}
			}
			else if (canMiss)
			{
				noteMissPress(key);
				callOnLuas('noteMissPress', [key]);
			}

			keysPressed[key] = true;
			Conductor.songPosition = lastTime;
		}

		var spr:StrumNote = playerStrums.members[key];
		if (spr != null && spr.animation.curAnim != null && spr.animation.curAnim.name != 'confirm')
		{
			spr.playAnim('pressed');
			spr.resetAnim = 0;
		}
		callOnLuas('onKeyPress', [key]);
	}

	private function onKeyRelease(event:KeyboardEvent):Void
	{
		var eventKey:FlxKey = event.keyCode;
		var key:Int = getKeyFromEvent(keysArray, eventKey);
		if (!cpuControlled && !paused && key > -1)
		{
			keyReleased(key);
		}
	}

	private function keyReleased(key:Int):Void
	{
		var spr:StrumNote = playerStrums.members[key];
		if (spr != null)
		{
			spr.playAnim('static');
			spr.resetAnim = 0;
		}
		callOnLuas('onKeyRelease', [key]);
	}

	public static function getKeyFromEvent(arr:Array<Dynamic>, key:FlxKey):Int
	{
		if (key != NONE && arr != null)
		{
			for (i in 0...arr.length)
			{
				var sub:Array<FlxKey> = arr[i];
				if (sub != null)
				{
					for (j in 0...sub.length)
					{
						if (key == sub[j])
							return i;
					}
				}
			}
		}
		return -1;
	}

	private function keyShit():Void
	{
		var controlHoldArray:Array<Bool> = [
			controls.NOTE_LEFT,
			controls.NOTE_DOWN,
			controls.NOTE_UP,
			controls.NOTE_RIGHT
		];

		if (ClientPrefs.controllerMode)
		{
			var pressArr:Array<Bool> = [controls.NOTE_LEFT_P, controls.NOTE_DOWN_P, controls.NOTE_UP_P, controls.NOTE_RIGHT_P];
			for (i in 0...pressArr.length)
			{
				if (pressArr[i] && (mobileHitbox == null || !mobileHitbox.isLaneJustPressed(i)))
					keyPressed(i);
			}
		}

		if (!boyfriend.stunned && generatedMusic)
		{
			notes.forEachAlive(function(daNote:Note)
			{
				if (daNote.isSustainNote && controlHoldArray[daNote.noteData] && daNote.canBeHit
					&& daNote.mustPress && !daNote.tooLate && !daNote.wasGoodHit && !daNote.blockHit)
				{
					goodNoteHit(daNote);
				}
			});

			if (!controlHoldArray.contains(true)
				&& boyfriend.holdTimer > Conductor.stepCrochet * 0.001 * boyfriend.singDuration
				&& boyfriend.animation.curAnim != null
				&& boyfriend.animation.curAnim.name.startsWith('sing')
				&& !boyfriend.animation.curAnim.name.endsWith('miss'))
			{
				boyfriend.dance();
			}
		}

		if (ClientPrefs.controllerMode)
		{
			var relArr:Array<Bool> = [controls.NOTE_LEFT_R, controls.NOTE_DOWN_R, controls.NOTE_UP_R, controls.NOTE_RIGHT_R];
			for (i in 0...relArr.length)
			{
				if (relArr[i] && (mobileHitbox == null || !mobileHitbox.isLaneJustReleased(i)))
					keyReleased(i);
			}
		}
	}

	// =========================================================================
	// Note Hits & Misses (All Custom NoteTypes)
	// =========================================================================

	function noteMiss(daNote:Note):Void
	{
		notes.forEachAlive(function(note:Note)
		{
			if (daNote != note && daNote.mustPress && daNote.noteData == note.noteData
				&& daNote.isSustainNote == note.isSustainNote && Math.abs(daNote.strumTime - note.strumTime) < 1)
			{
				destroyNote(note);
			}
		});
		combo = 0;

		if (battleSystem == null)
			health -= daNote.missHealth * healthLoss;
		if (instakillOnMiss)
		{
			if (vocals_bf != null) vocals_bf.volume = 0;
			doDeathCheck(true);
		}

		songMisses++;
		if (vocals_bf != null)
			vocals_bf.volume = 0;
		if (!practiceMode)
			songScore -= 10;

		totalPlayed++;
		recalculateRating();

		if (!daNote.noMissAnimation && daNote.noteType != 'Alt Character')
		{
			var char:Character = daNote.gfNote ? gf : boyfriend;
			if (char != null && char.hasMissAnimations)
			{
				var daAlt:String = daNote.animSuffix;
				if (daNote.noteType == 'Alt Animation') daAlt = '-alt';
				var animToPlay:String = singAnimations[Std.int(Math.abs(daNote.noteData)) % 4] + 'miss' + daAlt;
				char.playAnim(animToPlay, true);
			}
		}

		callOnLuas('noteMiss', [notes.members.indexOf(daNote), daNote.noteData, daNote.noteType, daNote.isSustainNote]);
	}

	function noteMissPress(direction:Int = 1):Void
	{
		if (ClientPrefs.ghostTapping)
			return;

		if (!boyfriend.stunned)
		{
			if (battleSystem == null)
				health -= 0.05 * healthLoss;
			if (instakillOnMiss)
			{
				if (vocals_bf != null) vocals_bf.volume = 0;
				doDeathCheck(true);
			}

			if (combo > 5 && gf != null && gf.hasAnimation('sad'))
				gf.playAnim('sad');
			combo = 0;

			if (!practiceMode)
				songScore -= 10;
			if (!endingSong)
				songMisses++;

			totalPlayed++;
			recalculateRating();

			FlxG.sound.play(Paths.soundRandom('missnote', 1, 3), FlxG.random.float(0.1, 0.2));

			if (boyfriend.hasMissAnimations)
				boyfriend.playAnim(singAnimations[Std.int(Math.abs(direction)) % 4] + 'miss', true);

			if (vocals_bf != null)
				vocals_bf.volume = 0;
		}
	}

	function opponentNoteHit(note:Note):Void
	{
		if (Paths.formatToSongPath(SONG.song) != 'tutorial')
			camZooming = true;

		if (note.noteType == 'Hey!' && dad.hasAnimation('hey'))
		{
			dad.playSpecialAnim('hey', true);
			dad.heyTimer = 0.6;
		}
		else if (!note.noAnimation && note.noteType != 'Alt Character')
		{
			var altAnim:String = note.animSuffix;
			var curSection:Int = Math.floor(curStep / 16);
			if (SONG.notes[curSection] != null && (SONG.notes[curSection].altAnim || note.noteType == 'Alt Animation'))
				altAnim = '-alt';

			var char:Character = note.gfNote ? gf : dad;
			var animToPlay:String = singAnimations[Std.int(Math.abs(note.noteData)) % 4] + altAnim;

			if (char != null)
			{
				char.playAnim(animToPlay, true);
				char.holdTimer = 0;
			}
		}

		if (SONG.needsVoices && vocals_dad != null)
			vocals_dad.volume = 1;
		if (_usingSingleVocals && vocals_bf != null)
			vocals_bf.volume = 1;

		var time:Float = 0.15;
		if (note.isSustainNote && note.animation.curAnim != null && !note.animation.curAnim.name.endsWith('end'))
			time += 0.15;

		StrumPlayAnim(true, Std.int(Math.abs(note.noteData)) % 4, time);
		note.hitByOpponent = true;

		callOnLuas('opponentNoteHit', [notes.members.indexOf(note), Math.abs(note.noteData), note.noteType, note.isSustainNote]);

		if (!note.isSustainNote)
			destroyNote(note);
	}

	function goodNoteHit(note:Note):Void
	{
		if (!note.wasGoodHit)
		{
			if (cpuControlled && (note.ignoreNote || note.hitCausesMiss))
				return;

			if (ClientPrefs.hitsoundVolume > 0 && !note.hitsoundDisabled)
				FlxG.sound.play(Paths.sound('hitsound'), ClientPrefs.hitsoundVolume);

			if (note.hitCausesMiss)
			{
				noteMiss(note);
				if (!note.noteSplashDisabled && !note.isSustainNote)
					spawnNoteSplashOnNote(note);

				switch (note.noteType)
				{
					case 'Hurt Note':
						if (boyfriend.hasAnimation('hurt'))
							boyfriend.playSpecialAnim('hurt', true);

					case 'Shadow Note':
						// Nycto plague/shadow note: opponent attacks + player takes hurt + lowpass dip
						if (dad != null && dad.hasAnimation('attack'))
							dad.playSpecialAnim('attack', true);
						if (boyfriend.hasAnimation('hurt'))
							boyfriend.playSpecialAnim('hurt', true);
						lowFilter();
				}

				note.wasGoodHit = true;
				if (!note.isSustainNote)
					destroyNote(note);
				return;
			}

			if (!note.isSustainNote)
			{
				combo += 1;
				if (combo > 9999) combo = 9999;
				popUpScore(note);
			}
			health += note.hitHealth * healthGain;

			if (!note.noAnimation && note.noteType != 'Alt Character')
			{
				var daAlt:String = note.animSuffix;
				if (note.noteType == 'Alt Animation') daAlt = '-alt';

				var animToPlay:String = singAnimations[Std.int(Math.abs(note.noteData)) % 4];
				if (note.gfNote)
				{
					if (gf != null)
					{
						gf.playAnim(animToPlay + daAlt, true);
						gf.holdTimer = 0;
					}
				}
				else
				{
					boyfriend.playAnim(animToPlay + daAlt, true);
					boyfriend.holdTimer = 0;
				}

				if (note.noteType == 'Hey!')
				{
					if (boyfriend.hasAnimation('hey'))
					{
						boyfriend.playSpecialAnim('hey', true);
						boyfriend.heyTimer = 0.6;
					}
					if (gf != null && gf.hasAnimation('cheer'))
					{
						gf.playSpecialAnim('cheer', true);
						gf.heyTimer = 0.6;
					}
				}
			}

			if (cpuControlled)
			{
				var time:Float = 0.15;
				if (note.isSustainNote && note.animation.curAnim != null && !note.animation.curAnim.name.endsWith('end'))
					time += 0.15;
				StrumPlayAnim(false, Std.int(Math.abs(note.noteData)) % 4, time);
			}
			else
			{
				playerStrums.forEach(function(spr:StrumNote)
				{
					if (Math.abs(note.noteData) == spr.ID)
						spr.playAnim('confirm', true);
				});
			}

			note.wasGoodHit = true;
			if (vocals_bf != null)
				vocals_bf.volume = 1;

			var isSus:Bool = note.isSustainNote;
			var leData:Int = Math.round(Math.abs(note.noteData));
			var leType:String = note.noteType;
			callOnLuas('goodNoteHit', [notes.members.indexOf(note), leData, leType, isSus]);

			if (!note.isSustainNote)
				destroyNote(note);
		}
	}

	function spawnNoteSplashOnNote(note:Note):Void
	{
		if (ClientPrefs.noteSplashes && note != null)
		{
			var strum:StrumNote = playerStrums.members[note.noteData];
			if (strum != null)
			{
				var splashX:Float = strum.x;
				var splashY:Float = strum.y;
				if (ClientPrefs.isOfficialLayout())
				{
					splashX += (strum.width - Note.swagWidth) * 0.5;
					splashY += (strum.height - Note.swagWidth) * 0.5;
				}
				spawnNoteSplash(splashX, splashY, note.noteData, note);
			}
		}
	}

	public function spawnNoteSplash(x:Float, y:Float, data:Int, ?note:Note = null):Void
	{
		var skin:String = 'noteSplashes';
		if (PlayState.SONG.splashSkin != null && PlayState.SONG.splashSkin.length > 0)
			skin = PlayState.SONG.splashSkin;

		var hue:Float = ClientPrefs.arrowHSV[data % 4][0] / 360;
		var sat:Float = ClientPrefs.arrowHSV[data % 4][1] / 100;
		var brt:Float = ClientPrefs.arrowHSV[data % 4][2] / 100;
		if (note != null)
		{
			if (note.noteSplashTexture != null && note.noteSplashTexture.length > 0)
				skin = note.noteSplashTexture;
			hue = note.noteSplashHue;
			sat = note.noteSplashSat;
			brt = note.noteSplashBrt;
		}

		var splash:NoteSplash = grpNoteSplashes.recycle(NoteSplash);
		splash.setupNoteSplash(x, y, data, skin, hue, sat, brt);
		grpNoteSplashes.add(splash);
	}

	// =========================================================================
	// Cleanup, Step & Beat Hooks, Lua Helpers, Ratings
	// =========================================================================

	override function destroy()
	{
		if (Controls.instance != null && Controls.instance.activeGameplayTouch == mobileHitbox)
		{
			Controls.instance.activeGameplayTouch = null;
		}
		if (mobileHitbox != null)
		{
			mobileHitbox.releaseAll();
			mobileHitbox.onLaneDown = null;
			mobileHitbox.onLaneUp = null;
			mobileHitbox.onDodgeDown = null;
		}
		if (battleSystem != null)
		{
			battleSystem.onCuePhase = null;
		}
		if (pauseOverlay != null)
		{
			pauseOverlay.onPause = null;
		}

		preventLuaRemove = true;
		for (i in 0...luaArray.length)
		{
			luaArray[i].call('onDestroy', []);
			luaArray[i].stop();
		}
		luaArray = [];

		for (spr in spritesToDestroy)
		{
			if (spr != null)
				spr.destroy();
		}
		spritesToDestroy = [];

		if (!ClientPrefs.controllerMode)
		{
			FlxG.stage.removeEventListener(KeyboardEvent.KEY_DOWN, onKeyPress);
			FlxG.stage.removeEventListener(KeyboardEvent.KEY_UP, onKeyRelease);
		}
		super.destroy();
	}

	public static function cancelMusicFadeTween():Void
	{
		if (FlxG.sound.music != null && FlxG.sound.music.fadeTween != null)
		{
			FlxG.sound.music.fadeTween.cancel();
			FlxG.sound.music.fadeTween = null;
		}
	}

	public function removeLua(lua:FunkinLua):Void
	{
		if (luaArray != null && !preventLuaRemove)
			luaArray.remove(lua);
	}

	override function stepHit()
	{
		super.stepHit();
		if (canResync && FlxG.sound.music != null && FlxG.sound.music.playing)
		{
			var targetPos:Float = Conductor.songPosition - Conductor.offset;
			var needResync:Bool = Math.abs(FlxG.sound.music.time - targetPos) > 20;
			if (!needResync && SONG.needsVoices)
			{
				if (vocals_dad != null && vocals_dad.playing && Math.abs(vocals_dad.time - targetPos) > 20)
					needResync = true;
				if (vocals_bf != null && vocals_bf.playing && Math.abs(vocals_bf.time - targetPos) > 20)
					needResync = true;
			}
			if (needResync)
				resyncVocals();
		}

		if (curStep == lastStepHit)
			return;

		lastStepHit = curStep;
		setOnLuas('curStep', curStep);
		callOnLuas('onStepHit', []);
	}

	override function beatHit()
	{
		super.beatHit();

		if (lastBeatHit >= curBeat)
			return;

		if (generatedMusic)
			notes.sort(FlxSort.byY, ClientPrefs.effectiveDownScroll() ? FlxSort.ASCENDING : FlxSort.DESCENDING);

		var curSection:Int = Math.floor(curStep / 16);
		if (SONG.notes[curSection] != null)
		{
			if (SONG.notes[curSection].changeBPM)
			{
				Conductor.changeBPM(SONG.notes[curSection].bpm);
				setOnLuas('curBpm', Conductor.bpm);
				setOnLuas('crochet', Conductor.crochet);
				setOnLuas('stepCrochet', Conductor.stepCrochet);
			}
			setOnLuas('mustHitSection', SONG.notes[curSection].mustHitSection);
			setOnLuas('altAnim', SONG.notes[curSection].altAnim);
			setOnLuas('gfSection', SONG.notes[curSection].gfSection);
		}

		if (generatedMusic && PlayState.SONG.notes[curSection] != null && !endingSong && !isCameraOnForcedPos)
		{
			moveCameraSection(curSection);
		}

		if (camZooming && FlxG.camera.zoom < 1.35 && ClientPrefs.camZooms && zoomBeatingInterval > 0 && curBeat % zoomBeatingInterval == 0)
		{
			FlxG.camera.zoom += 0.015 * camZoomingMult;
			camHUD.zoom += 0.03 * camZoomingMult;
		}

		if (skarletBar != null)
			skarletBar.beatHit(curBeat);
		if (healthBar != null)
			healthBar.beatHit(curBeat);

		if (curStage == 'pollo' && polloGroup != null && polloGroup.members.length > 1
			&& polloGroup.members[1].animation.curAnim != null
			&& polloGroup.members[1].animation.curAnim.name == 'idle')
		{
			polloGroup.members[1].animation.play('idle');
		}

		if (gf != null && curBeat % Math.round(gfSpeed * gf.danceEveryNumBeats) == 0 && !gf.stunned
			&& (gf.animation.curAnim == null || !gf.animation.curAnim.name.startsWith("sing")))
		{
			gf.dance();
		}
		if (curBeat % boyfriend.danceEveryNumBeats == 0
			&& (boyfriend.animation.curAnim == null || !boyfriend.animation.curAnim.name.startsWith('sing'))
			&& !boyfriend.stunned)
		{
			boyfriend.dance();
		}
		if (curBeat % dad.danceEveryNumBeats == 0
			&& (dad.animation.curAnim == null || !dad.animation.curAnim.name.startsWith('sing'))
			&& !dad.stunned)
		{
			dad.dance();
		}

		lastBeatHit = curBeat;
		setOnLuas('curBeat', curBeat);
		callOnLuas('onBeatHit', []);
	}

	public var closeLuas:Array<FunkinLua> = [];

	public function callOnLuas(event:String, args:Array<Dynamic>, ignoreStops:Bool = true, exclusions:Array<String> = null):Dynamic
	{
		var returnVal:Dynamic = FunkinLua.Function_Continue;
		#if LUA_ALLOWED
		if (exclusions == null)
			exclusions = [];

		for (i in 0...luaArray.length)
		{
			if (exclusions.contains(luaArray[i].scriptName))
				continue;

			var ret:Dynamic = luaArray[i].call(event, args);
			if (ret == FunkinLua.Function_StopLua && !ignoreStops)
				break;

			if (ret != FunkinLua.Function_Continue)
				returnVal = ret;
		}

		for (i in 0...closeLuas.length)
		{
			luaArray.remove(closeLuas[i]);
			closeLuas[i].stop();
		}
		closeLuas = [];
		#end
		return returnVal;
	}

	public function setOnLuas(variable:String, arg:Dynamic):Void
	{
		#if LUA_ALLOWED
		for (i in 0...luaArray.length)
		{
			luaArray[i].set(variable, arg);
		}
		#end
	}

	function StrumPlayAnim(isDad:Bool, id:Int, time:Float):Void
	{
		var spr:StrumNote = isDad ? opponentStrums.members[id] : playerStrums.members[id];
		if (spr != null)
		{
			spr.playAnim('confirm', true);
			spr.resetAnim = time;
		}
	}

	public function recalculateRating():Void
	{
		setOnLuas('score', songScore);
		setOnLuas('misses', songMisses);
		setOnLuas('hits', songHits);

		var ret:Dynamic = callOnLuas('onRecalculateRating', []);
		if (ret != FunkinLua.Function_Stop)
		{
			if (totalPlayed < 1)
			{
				ratingName = '?';
			}
			else
			{
				ratingPercent = Math.min(1, Math.max(0, totalNotesHit / totalPlayed));

				if (ratingPercent >= 1)
				{
					ratingName = ratingStuff[ratingStuff.length - 1][0];
				}
				else
				{
					for (i in 0...ratingStuff.length - 1)
					{
						if (ratingPercent < ratingStuff[i][1])
						{
							ratingName = ratingStuff[i][0];
							break;
						}
					}
				}
			}

			ratingFC = "";
			if (sicks > 0) ratingFC = "SFC";
			if (goods > 0) ratingFC = "GFC";
			if (bads > 0 || shits > 0) ratingFC = "FC";
			if (songMisses > 0 && songMisses < 10) ratingFC = "SDCB";
			else if (songMisses >= 10) ratingFC = "Clear";
		}

		setOnLuas('rating', ratingPercent);
		setOnLuas('ratingName', ratingName);
		setOnLuas('ratingFC', ratingFC);
	}

	// Compatibility alias for stock 0.5.2h callers (e.g. FunkinLua)
	public inline function RecalculateRating():Void
	{
		recalculateRating();
	}

	public function updateScore(miss:Bool = false):Void
	{
		callOnLuas('onUpdateScore', [miss]);
	}
}
