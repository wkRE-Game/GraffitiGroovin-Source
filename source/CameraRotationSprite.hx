package;

import flixel.FlxCamera;
import flixel.graphics.frames.FlxFrame.FlxFrameAngle;
import flixel.math.FlxAngle;
import flixel.system.FlxAssets.FlxGraphicAsset;

/**
 * FlxClipSprite subclass supporting camera-space rotation via camAngle around the camera center.
 */
class CameraRotationSprite extends FlxClipSprite
{
	public var camAngle(default, set):Float = 0;

	private var _sinCamAngle:Float = 0;
	private var _cosCamAngle:Float = 1;

	public function new(?X:Float = 0, ?Y:Float = 0, ?SimpleGraphic:FlxGraphicAsset)
	{
		super(X, Y, SimpleGraphic);
	}

	private function set_camAngle(value:Float):Float
	{
		if (camAngle != value)
		{
			camAngle = value;
			var rad:Float = camAngle * FlxAngle.TO_RAD;
			_sinCamAngle = Math.sin(rad);
			_cosCamAngle = Math.cos(rad);
		}
		return camAngle;
	}

	override function drawComplex(camera:FlxCamera):Void
	{
		_frame.prepareMatrix(_matrix, FlxFrameAngle.ANGLE_0, checkFlipX(), checkFlipY());
		_matrix.translate(-origin.x, -origin.y);
		_matrix.scale(scale.x, scale.y);

		if (bakedRotationAngle <= 0)
		{
			updateTrig();

			if (angle != 0)
				_matrix.rotateWithTrig(_cosAngle, _sinAngle);
		}

		getScreenPosition(_point, camera).subtractPoint(offset);
		_point.add(origin.x, origin.y);
		_matrix.translate(_point.x, _point.y);

		if (camAngle != 0)
		{
			var halfW:Float = camera.width * 0.5;
			var halfH:Float = camera.height * 0.5;
			_matrix.translate(-halfW, -halfH);
			_matrix.rotateWithTrig(_cosCamAngle, _sinCamAngle);
			_matrix.translate(halfW, halfH);
		}

		if (isPixelPerfectRender(camera))
		{
			_matrix.tx = Math.floor(_matrix.tx);
			_matrix.ty = Math.floor(_matrix.ty);
		}

		camera.drawPixels(_frame, framePixels, _matrix, colorTransform, blend, antialiasing, shader);
	}
}
