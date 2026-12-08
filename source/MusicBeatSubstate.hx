package;

import Conductor.BPMChangeEvent;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSubState;
import flixel.FlxBasic;
import flixel.FlxSprite;

class MusicBeatSubstate extends FlxSubState
{
	public function new()
	{
		super();
	}

	private var lastBeat:Float = 0;
	private var lastStep:Float = 0;

	private var curStep:Int = 0;
	private var curBeat:Int = 0;
	private var controls(get, never):Controls;

	public var mobileNav:mobile.MobileMenuNav = null;
	public var camMobileNav:FlxCamera = null;
	private var _prevMenuNav:mobile.MobileMenuNav = null;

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

	override function update(elapsed:Float)
	{
		//everyStep();
		var oldStep:Int = curStep;

		updateCurStep();
		curBeat = Math.floor(curStep / 4);

		if (oldStep != curStep && curStep > 0)
			stepHit();


		super.update(elapsed);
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
			if (Conductor.songPosition > Conductor.bpmChangeMap[i].songTime)
				lastChange = Conductor.bpmChangeMap[i];
		}

		curStep = lastChange.stepTime + Math.floor((Conductor.songPosition - lastChange.songTime) / Conductor.stepCrochet);
	}

	public function stepHit():Void
	{
		if (curStep % 4 == 0)
			beatHit();
	}

	public function beatHit():Void
	{
		//do literally nothing dumbass
	}

	public function addMobileNav(?cam:FlxCamera, showBack:Bool = true, showConfirm:Bool = false, showReset:Bool = false):mobile.MobileMenuNav
	{
		if (mobileNav != null)
		{
			if (Controls.instance != null && Controls.instance.activeMenuNav == mobileNav)
				Controls.instance.activeMenuNav = _prevMenuNav;
			remove(mobileNav, true);
			mobileNav.destroy();
			mobileNav = null;
		}
		else if (controls != null && controls.activeMenuNav != null)
		{
			_prevMenuNav = controls.activeMenuNav;
		}

		var useCam:FlxCamera = cam;
		if (useCam == null)
		{
			if (cameras != null && cameras.length > 0)
				useCam = cameras[cameras.length - 1];
			else if (FlxG.cameras != null && FlxG.cameras.list.length > 0)
				useCam = FlxG.cameras.list[FlxG.cameras.list.length - 1];
		}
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
		{
			Controls.instance.activeMenuNav = (_prevMenuNav != null && _prevMenuNav.exists) ? _prevMenuNav : null;
		}
		mobileNav = null;
		camMobileNav = null;
		_prevMenuNav = null;
		super.destroy();
	}
}
