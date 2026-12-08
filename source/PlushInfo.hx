package;

/**
 * Holds countdown and store URL metadata for the Skarlet plushie promotional overlay.
 * Populated asynchronously by `Main.checkPlush()`.
 */
class PlushInfo
{
	/** Target Unix timestamp in seconds. */
	public var finalTime:Float = 0;

	/** Promotional store URL opened when the user accepts the overlay. */
	public var link:String = '';

	public function new(finalTime:Float = 0, link:String = '')
	{
		this.finalTime = finalTime;
		this.link = link;
	}

	/**
	 * Returns milliseconds remaining until `finalTime`.
	 */
	public function getTimeLeft():Float
	{
		return (finalTime * 1000.0) - Date.now().getTime();
	}
}
