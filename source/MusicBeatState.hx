package;

import Conductor.BPMChangeEvent;
import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxState;
import flixel.addons.transition.FlxTransitionableState;
import flixel.addons.ui.FlxUIState;
import flixel.math.FlxRect;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxGradient;
import flixel.util.FlxTimer;
import shaders.IDrawShader;
import shaders.IUpdateShader;

class MusicBeatState extends FlxUIState
{
	private var lastBeat:Float = 0;
	private var lastStep:Float = 0;

	private var curStep:Int = 0;
	private var curBeat:Int = 0;
	private var curStepFloat:Float = 0;
	private var curBeatFloat:Float = 0;

	public var updateShaders:Array<IUpdateShader> = [];
	public var drawShaders:Array<IDrawShader> = [];

	private var _message:FlxText;
	public var message(get, never):FlxText;
	private var messageTween:FlxTween;

	public var mobileNav:mobile.MobileMenuNav = null;
	public var camMobileNav:FlxCamera = null;

	private var controls(get, never):Controls;

	inline function get_controls():Controls
	{
		if (Controls.instance == null)
		{
			PlayerSettings.init();
			if (Controls.instance == null)
				Controls.instance = new Controls();
		}
		return Controls.instance;
	}

	override function create()
	{
		var skip:Bool = FlxTransitionableState.skipNextTransOut;
		super.create();

		if (!skip)
		{
			openSubState(new CustomFadeTransition(0.7, true));
		}
		FlxTransitionableState.skipNextTransOut = false;
	}

	override function update(elapsed:Float)
	{
		var oldStep:Int = curStep;

		updateCurStep();
		updateBeat();

		if (oldStep != curStep && curStep > 0)
			stepHit();

		if (updateShaders != null && updateShaders.length > 0)
		{
			for (shader in updateShaders)
			{
				if (shader != null)
					shader.update(elapsed);
			}
		}

		if (FlxG.save.data != null)
			FlxG.save.data.fullscreen = FlxG.fullscreen;

		super.update(elapsed);
	}

	override function draw()
	{
		if (drawShaders != null && drawShaders.length > 0)
		{
			for (shader in drawShaders)
			{
				if (shader != null)
					shader.draw();
			}
		}
		super.draw();
	}

	private function updateBeat():Void
	{
		curBeatFloat = curStepFloat / 4;
		curBeat = Math.floor(curStep / 4);
	}

	private function updateCurStep():Void
	{
		var lastChange:BPMChangeEvent = {
			stepTime: 0,
			songTime: 0,
			bpm: 0
		}
		for (i in 0...Conductor.bpmChangeMap.length)
		{
			if (Conductor.songPosition >= Conductor.bpmChangeMap[i].songTime)
				lastChange = Conductor.bpmChangeMap[i];
		}

		curStepFloat = lastChange.stepTime + ((Conductor.songPosition - ClientPrefs.noteOffset) - lastChange.songTime) / Conductor.stepCrochet;
		curStep = Math.floor(curStepFloat);
	}

	public function removeFull(obj:FlxBasic):Void
	{
		if (obj == null)
			return;
		remove(obj, true);
		obj.destroy();
	}

	public static function addUpdateShader(shader:IUpdateShader):Void
	{
		var state = getState();
		if (state != null && shader != null && !state.updateShaders.contains(shader))
			state.updateShaders.push(shader);
	}

	public static function addDrawShader(shader:IDrawShader):Void
	{
		var state = getState();
		if (state != null && shader != null && !state.drawShaders.contains(shader))
			state.drawShaders.push(shader);
	}

	public static function stateTransition(nextState:FlxState, ?duration:Float = 0.6):Void
	{
		switchState(nextState, duration);
	}

	public static function switchState(nextState:FlxState, ?duration:Float = 0.6)
	{
		// Custom made Trans in
		var curState:Dynamic = FlxG.state;
		var leState:MusicBeatState = curState;
		if (!FlxTransitionableState.skipNextTransIn)
		{
			leState.openSubState(new CustomFadeTransition(duration, false));
			if (nextState == FlxG.state)
			{
				CustomFadeTransition.finishCallback = function()
				{
					FlxG.resetState();
				};
			}
			else
			{
				CustomFadeTransition.finishCallback = function()
				{
					FlxG.switchState(nextState);
				};
			}
			return;
		}
		FlxTransitionableState.skipNextTransIn = false;
		FlxG.switchState(nextState);
	}

	public static function resetState()
	{
		MusicBeatState.switchState(FlxG.state);
	}

	public static function getState():MusicBeatState
	{
		var curState:Dynamic = FlxG.state;
		var leState:MusicBeatState = Std.isOfType(curState, MusicBeatState) ? cast curState : null;
		return leState;
	}

	public function stepHit():Void
	{
		if (curStep % 4 == 0)
			beatHit();
	}

	public function beatHit():Void
	{
		// do literally nothing dumbass
	}

	private function get_message():FlxText
	{
		if (_message == null)
		{
			_message = new FlxText(0, 0, FlxG.width - 80, "", 28);
			_message.setFormat(Paths.font("vcr.ttf"), 28, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			_message.borderSize = 2;
			_message.scrollFactor.set();
			_message.alpha = 0;
			_message.screenCenter();
			if (FlxG.cameras.list.length > 0)
				_message.cameras = [FlxG.cameras.list[FlxG.cameras.list.length - 1]];
			add(_message);
		}
		return _message;
	}

	public function showMessage(text:String, ?duration:Float = 2.0):Void
	{
		var msg:FlxText = message;
		msg.text = text;
		msg.screenCenter();
		msg.alpha = 1;
		if (FlxG.cameras.list.length > 0)
			msg.cameras = [FlxG.cameras.list[FlxG.cameras.list.length - 1]];
		if (messageTween != null)
			messageTween.cancel();
		messageTween = FlxTween.tween(msg, {alpha: 0}, 0.5, {startDelay: duration});
	}

	public function addMobileNav(?cam:FlxCamera, showBack:Bool = true, showConfirm:Bool = false, showReset:Bool = false):mobile.MobileMenuNav
	{
		if (mobileNav != null)
		{
			if (Controls.instance != null && Controls.instance.activeMenuNav == mobileNav)
				Controls.instance.activeMenuNav = null;
			remove(mobileNav, true);
			mobileNav.destroy();
			mobileNav = null;
		}

		var useCam:FlxCamera = cam;
		if (useCam == null && FlxG.cameras != null && FlxG.cameras.list.length > 0)
			useCam = FlxG.cameras.list[FlxG.cameras.list.length - 1];
		camMobileNav = useCam;

		mobileNav = new mobile.MobileMenuNav(useCam, showBack, showConfirm, showReset);
		add(mobileNav);
		if (controls != null)
			controls.activeMenuNav = mobileNav;
		return mobileNav;
	}

	override public function destroy():Void
	{
		if (Controls.instance != null && Controls.instance.activeMenuNav == mobileNav)
			Controls.instance.activeMenuNav = null;
		mobileNav = null;
		camMobileNav = null;
		super.destroy();
	}
}
