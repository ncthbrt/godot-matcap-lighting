shader_type spatial;

#include "matcap_utils.gdshaderinc"

varying flat vec3 faceNormalVertex;

void vertex() {
	// Called for every vertex the material is visible on.
	faceNormalVertex = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

uniform sampler2D brushstrokes: filter_linear;
uniform sampler2D albedo: hint_default_white, source_color;
uniform vec4 albedoScaleOffset = vec4(1, 1, 0, 0);

uniform vec4 baseAlbedo: source_color = vec4(1, 1, 1, 1); 
uniform vec4 shadowColor: source_color = vec4(0, 0, 0, 1);

uniform sampler2D metallicSmoothnessMap: hint_default_white, filter_linear;
uniform float baseSmoothness: hint_range(0.0, 1.0) = 0.5;
uniform float baseMetallic: hint_range(0.0, 1.0) = 0;
uniform vec4 metallicSmoothnessScaleOffset = vec4(1, 1, 0, 0);

uniform float flatmapPow: hint_range(-1, 4) = 1;
uniform float flatmapWeight: hint_range(0, 1);
uniform vec4 flatmapMid: source_color = vec4(0.5, 0.5, 0.5, 0.5);
uniform float flatmapContrast: hint_range(0.0, 5.0) = 1;
uniform vec4 flatmapScaleOffset = vec4(1, 1, 0, 0);

uniform sampler2D normalMap: hint_normal;

varying vec3 evaluatedFlatmap;
varying float evaluatedSmoothness;
varying float evaluatedMetallic;
varying vec3 evaluatedAlbedo;
varying vec3 binormal;
varying vec3 tangent;

void fragment() {
	NORMAL_MAP = texture(normalMap, UV).rgb;
	float flatFactor = 1.0 - pow(clamp(1.0 - dot(faceNormalVertex, NORMAL), 0, 1), flatmapPow);
	vec4 albedoAlpha = baseAlbedo * texture(albedo, UV * albedoScaleOffset.xy + albedoScaleOffset.zw);
	evaluatedAlbedo = albedoAlpha.rgb;
	vec4 metallicSmoothness = texture(metallicSmoothnessMap, UV * metallicSmoothnessScaleOffset.xy + metallicSmoothnessScaleOffset.zw);
	evaluatedSmoothness = baseSmoothness * metallicSmoothness.a;
	evaluatedMetallic = (metallicSmoothness.r * baseMetallic);
	vec4 flatmapSample = sampleFlatmap(evaluatedSmoothness, evaluatedMetallic,  UV * flatmapScaleOffset.xy + flatmapScaleOffset.zw);
	evaluatedFlatmap = clamp(mix(flatmapMid, flatmapSample * flatmapContrast + (flatmapMid-flatmapContrast/2.0), flatFactor * flatmapWeight), vec4(0), vec4(1)).xyz;
	ALBEDO = vec3(1,1,1);	
	tangent =  TANGENT;
	binormal =  BINORMAL;
}

void light() {
	vec3 matcap = sampleMatcap(evaluatedSmoothness, evaluatedMetallic, LIGHT, -NORMAL, binormal, tangent).rgb;
	vec3 color = evaluatedAlbedo * LIGHT_COLOR / PI;
	vec3 shadows = DIFFUSE_LIGHT;
	if(LIGHT_IS_DIRECTIONAL) {
		shadows = shadowColor.rgb * shadowColor.a;
	}
	DIFFUSE_LIGHT += mix(ATTENUATION * shadows, ATTENUATION * color, matcap * evaluatedFlatmap);
}
