package;

/**
 * Legacy compatibility shim for Psych Engine 0.5.2h callers referencing
 * `StoryMenuState.weekCompleted` or `new StoryMenuState()`.
 * Graffiti Groovin' uses `StoryMenuSubState` over `MainMenuState` instead.
 */
class StoryMenuState extends MusicBeatState
{
	public static var weekCompleted:Map<String, Bool> = new Map<String, Bool>();

	override function create():Void
	{
		super.create();
		MusicBeatState.switchState(new MainMenuState());
	}
}
