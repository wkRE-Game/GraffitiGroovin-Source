package shaders;

/**
 * Interface for shaders that receive per-frame update ticks from MusicBeatState.
 */
interface IUpdateShader
{
	public function update(elapsed:Float):Void;
}
