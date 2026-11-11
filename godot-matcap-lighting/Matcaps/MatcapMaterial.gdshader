shader_type spatial;

#include "matcap_utils.gdshaderinc"

varying flat vec3 faceNormalVertex;

void vertex() {
	// Called for every vertex the material is visible on.
	faceNormalVertex = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

uniform sampler2D brushstrokes: filter_linear;
uniform sampler2D albedo: hint_default_white, source_color;
uniform vec4 baseColor: source_color = vec4(1, 1, 1, 1); 
uniform vec4 shadowColor: source_color = vec4(0, 0, 0, 1);

uniform sampler2D metallicSmoothnessMap: hint_default_white, filter_linear;
uniform float baseSmoothness: hint_range(0.0, 1.0);
uniform float baseMetallic: hint_range(0.0, 1.0);

uniform float brushstrokeWeight: hint_range(0, 1);
uniform vec4 brushstrokesMid: source_color;
uniform float brushstrokesContrast: hint_range(0.0, 5.0);

uniform vec4 brushStrokeScaleOffset = vec4(1, 1, 0, 0);
uniform sampler2D normalMap: hint_normal;

varying vec4 evaluatedBrushstrokes;
varying float evaluatedSmoothness;
varying float evaluatedMetallic;
varying vec3 evaluatedAlbedo;
varying vec3 binormal;
varying vec3 tangent;
varying mat3 invMat;


void fragment() {
	NORMAL_MAP = texture(normalMap, UV).rgb;
	float flatFactor = clamp(dot(faceNormalVertex, NORMAL), 0, 1);
	vec4 color = baseColor * texture(albedo, UV);	
	vec4 metallicSmoothness = texture(metallicSmoothnessMap, UV);
	evaluatedSmoothness = baseSmoothness * metallicSmoothness.a;
	evaluatedMetallic = (metallicSmoothness.r * baseMetallic);
	evaluatedBrushstrokes = clamp(mix(brushstrokesMid, texture(brushstrokes, UV * brushStrokeScaleOffset.xy + brushStrokeScaleOffset.zw) * brushstrokesContrast + (brushstrokesMid-brushstrokesContrast/2.0), flatFactor * brushstrokeWeight), vec4(0), vec4(1));	
	evaluatedAlbedo = color.rgb;
	ALBEDO = vec3(1,1,1);
	invMat = mat3(INV_VIEW_MATRIX);
	tangent =  TANGENT;
	binormal =  BINORMAL;
}

void light() {
	vec4 matcap = sampleMatcap(evaluatedSmoothness, evaluatedMetallic, LIGHT, -NORMAL, binormal, tangent);
	vec4 matcapValue = matcap;
	vec3 color = evaluatedAlbedo * LIGHT_COLOR / PI;
	float attenuation = ATTENUATION;
	DIFFUSE_LIGHT += color * matcapValue.rgb * evaluatedBrushstrokes.rgb*ATTENUATION;
	if(LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += shadowColor.rgb * (1.0 - attenuation) * shadowColor.a;
	}
}
