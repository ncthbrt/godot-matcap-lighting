shader_type spatial;

#include "matcap_utils.gdshaderinc"

varying flat vec3 faceNormalVertex;

void vertex() {
	// Called for every vertex the material is visible on.
	faceNormalVertex = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

uniform sampler2D albedo: hint_default_white, source_color;
uniform vec4 albedoScaleOffset = vec4(1, 1, 0, 0);

uniform vec4 baseAlbedo: source_color = vec4(1, 1, 1, 1); 
uniform sampler2D lightShadowGradient: hint_default_white, filter_linear, repeat_disable;

uniform sampler2D metallicSmoothnessMap: hint_default_white, filter_linear;
uniform float baseSmoothness: hint_range(0.0, 1.0) = 0.5;
uniform float baseMetallic: hint_range(0.0, 1.0) = 0;
uniform vec4 metallicSmoothnessScaleOffset = vec4(1, 1, 0, 0);

uniform float flatmapPow: hint_range(-1, 4) = 1;
uniform float flatmapWeight: hint_range(0, 1);
uniform float flatmapMid = 0.5;
uniform float flatmapContrast: hint_range(0.0, 5.0) = 1;
uniform vec4 flatmapScaleOffset = vec4(1, 1, 0, 0);
uniform vec3 fresnel: source_color = vec3(1, 1, 1);
uniform float fresnelNoiseWeight: hint_range(0.0, 1.0) = 0.5;
uniform float fresnelStep: hint_range(0.0, 1.0) = 0.9;

uniform sampler2D normalMap: hint_normal;

varying vec3 evaluatedFlatmap;
varying float evaluatedSmoothness;
varying float evaluatedMetallic;
varying vec3 evaluatedAlbedo;
varying vec3 binormal;
varying vec3 tangent;
varying vec4 flatmapSample;

void fragment() {
	NORMAL_MAP = texture(normalMap, UV).rgb;
	vec4 albedoAlpha = baseAlbedo * texture(albedo, UV * albedoScaleOffset.xy + albedoScaleOffset.zw);
	evaluatedAlbedo = albedoAlpha.rgb;
	vec4 metallicSmoothness = texture(metallicSmoothnessMap, UV * metallicSmoothnessScaleOffset.xy + metallicSmoothnessScaleOffset.zw);
	evaluatedSmoothness = baseSmoothness * metallicSmoothness.a;
	evaluatedMetallic = (metallicSmoothness.r * baseMetallic);
	flatmapSample = sampleFlatmap(evaluatedSmoothness, UV * flatmapScaleOffset.xy + flatmapScaleOffset.zw);
	float flatFactor = pow(clamp(dot(faceNormalVertex, NORMAL), 0, 1), flatmapPow);
	evaluatedFlatmap = mix(vec4(1), mix(vec4(1), (flatmapSample * flatmapContrast-flatmapContrast/2.0 + flatmapMid), flatFactor), flatmapWeight).xyz;
	ALBEDO = vec3(1,1,1);	
	tangent =  TANGENT;
	binormal =  BINORMAL;
}

void light() {
	vec3 matcap = sampleMatcap(evaluatedSmoothness, evaluatedMetallic, LIGHT, -NORMAL, binormal, tangent).rgb;
	vec3 color = evaluatedAlbedo * LIGHT_COLOR / PI;	
	vec3 evaluatedMatcap = matcap * evaluatedFlatmap;
	vec3 matcapColor = texture(lightShadowGradient, vec2(evaluatedMatcap.r, 0.5)).rgb;
	DIFFUSE_LIGHT += mix(vec3(0), matcapColor * color, ATTENUATION);	
	float dotNormalView =  dot(NORMAL, VIEW);
	float oneMinusDotPow5 = pow(1.0 - dotNormalView, 5.0);
	vec3 fresnelColor = vec3(0.1 * evaluatedSmoothness * LIGHT_COLOR / PI);
	vec3 fresnelTerm =  fresnelColor + (1.0 - fresnelColor) * oneMinusDotPow5;
	vec3 fresnelA = 17.6513846022 * (fresnelColor - 0.1428571429)+ 8.1666666667 * (1.0 - fresnelColor);
	vec3 fresnelAbsortion = evaluatedMetallic * fresnelA * dotNormalView * pow(1.0 - dotNormalView, 6);
	fresnelTerm -= fresnelAbsortion;
	DIFFUSE_LIGHT += calculateFresnel(LIGHT_COLOR, fresnel, NORMAL, VIEW, evaluatedSmoothness, evaluatedMetallic, UV, fresnelNoiseWeight, fresnelStep) * ATTENUATION;
}
