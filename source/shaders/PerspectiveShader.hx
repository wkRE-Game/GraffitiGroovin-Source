package shaders;

import flixel.FlxG;
import flixel.graphics.tile.FlxGraphicsShader;

/**
 * 3D raytraced tilted-plane perspective shader used for intro text and UI skew effects.
 */
class PerspectiveShader extends FlxGraphicsShader implements IUpdateShader
{
	@:glFragmentHeader('
uniform vec4 _camSize;

float map(float value, float min1, float max1, float min2, float max2) {
	return min2 + (value - min1) * (max2 - min2) / (max1 - min1);
}

vec2 getCamPos(vec2 pos) {
	vec4 size = _camSize / vec4(openfl_TextureSize, openfl_TextureSize);
	return vec2(map(pos.x, size.x, size.x + size.z, 0.0, 1.0), map(pos.y, size.y, size.y + size.w, 0.0, 1.0));
}
vec2 camToOg(vec2 pos) {
	vec4 size = _camSize / vec4(openfl_TextureSize, openfl_TextureSize);
	return vec2(map(pos.x, 0.0, 1.0, size.x, size.x + size.z), map(pos.y, 0.0, 1.0, size.y, size.y + size.w));
}
vec4 textureCam(sampler2D bitmap, vec2 pos) {
	return flixel_texture2D(bitmap, camToOg(pos));
}


uniform float iTime;
uniform float iFrame;
uniform float iTimeDelta;

uniform float xdistance;
uniform float yangle;

#define iResolution openfl_TextureSize
#define iChannel0 bitmap
#define iChannel1 bitmap
	')
	@:glFragmentSource('
		#pragma header

float plane( in vec3 norm, in vec3 po, in vec3 ro, in vec3 rd ) {
	float de = dot(norm, rd);
	de = sign(de)*max( abs(de), 0.001);
	return dot(norm, po-ro)/de;
}

vec2 raytraceTexturedQuad(in vec3 rayOrigin, in vec3 rayDirection, in vec3 quadCenter, in vec3 quadRotation, in vec2 quadDimensions) {
	//Rotations ------------------
	float a = sin(quadRotation.x); float b = cos(quadRotation.x);
	float c = sin(quadRotation.y); float d = cos(quadRotation.y);
	float e = sin(quadRotation.z); float f = cos(quadRotation.z);
	float ac = a*c;   float bc = b*c;

	mat3 RotationMatrix  =
			mat3(	  d*f,      d*e,  -c,
					ac*f-b*e, ac*e+b*f, a*d,
					bc*f+a*e, bc*e-a*f, b*d );
	//--------------------------------------

	vec3 right = RotationMatrix * vec3(quadDimensions.x, yangle, xdistance);
	vec3 up = RotationMatrix * vec3(0.0, quadDimensions.y, 0.0);
	vec3 normal = cross(right, up);
	normal /= length(normal);

	vec3 pos = (rayDirection * plane(normal, quadCenter, rayOrigin, rayDirection)) - quadCenter;

	return vec2(dot(pos, right) / dot(right, right),
				dot(pos, up)    / dot(up,    up)) + 0.5;
}

void mainImage( out vec4 fragColor, in vec2 fragCoord )
{
	vec2 screenUV = fragCoord/iResolution.xy;
	vec2 p = (2.0 * screenUV) - 1.0;
	float screenAspect = iResolution.x/iResolution.y;
	p.x *= screenAspect;

	vec3 dir = vec3(p.x, p.y, 1.0);
	dir /= length(dir);

	vec3 planePosition = vec3(0.0, 0.0, 0.5);
	vec3 planeRotation = vec3(0.0, 0.0, 0.0);
	vec2 planeDimension = vec2(screenAspect, 1.0);

	vec2 uv = raytraceTexturedQuad(vec3(0.0), dir, planePosition, planeRotation, planeDimension);
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0)
	{
		fragColor = vec4(0.0);
	}
	else
	{
		fragColor = texture2D(iChannel0, uv);
	}
}

void main(){
	gl_FragColor = flixel_texture2D(bitmap, openfl_TextureCoordv);
	vec2 coord = openfl_TextureCoordv;
	vec2 fragCoord = (coord * openfl_TextureSize);
	mainImage(gl_FragColor, fragCoord);
}
	')
	public function new(xdistance:Float = 0.0, yangle:Float = 0.0)
	{
		super();
		iTime.value = [0.0];
		iFrame.value = [FlxG.game != null ? FlxG.game.ticks : 0];
		iTimeDelta.value = [0.0];
		this.xdistance.value = [xdistance];
		this.yangle.value = [yangle];
		_camSize.value = [0.0, 0.0, FlxG.width, FlxG.height];
		MusicBeatState.addUpdateShader(this);
	}

	public function update(elapsed:Float):Void
	{
		iTime.value[0] += elapsed;
		iTimeDelta.value[0] = elapsed;
	}
}
