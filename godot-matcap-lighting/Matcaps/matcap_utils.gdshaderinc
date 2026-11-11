const float STEEPNESS = 0.1;

global uniform sampler3D nonMetallicMatcaps: repeat_disable, filter_linear;
global uniform sampler3D metallicMatcaps: repeat_disable, filter_linear;
global uniform sampler3D nonMetallicFlatmaps: repeat_disable, filter_linear;
global uniform sampler3D metallicFlatmaps: repeat_disable, filter_linear;
global uniform float matcapRadius;
global uniform float matcapBlend;

float getMatcapW(float smoothness){
	vec2 result = vec2(0, 0);
	if(smoothness <= 0.0) {
		return 1.0;
	}
	else if(smoothness >= 1.0){
		return 0.0;
	} else if (smoothness >= 0.5) {
		float factor = 1.0 / sqrt(1.0 - smoothness);
		return 1.0 - (0.3 + STEEPNESS / sqrt(0.5 - 0.5 * smoothness));
	} else {
		return 1.0 - (0.7 - STEEPNESS / sqrt(0.5 * smoothness));
	}
}

vec4 sampleMatcap(float smoothness, float metallic, vec3 light, vec3 normal, vec3 binormal, vec3 tangent) {
	float w = getMatcapW(smoothness);
	vec3 matcapDirection = vec3(matcapRadius, matcapRadius, 1) * normalize(vec3(dot(tangent, light), dot(binormal, light), dot(normal, light)));
	vec2 matcapUV = matcapDirection.xy;
	vec2 matcapUV1 = vec2(0.25, 0.5) * matcapUV + vec2(0.25, 0.5);
	vec2 matcapUV2 = vec2(0.25, 0.5) * matcapUV + vec2(0.75, 0.5);
	vec3 matcap3dUV1 = vec3(matcapUV1, w);
	vec3 matcap3dUV2 = vec3(matcapUV2, w);	
	vec4 matcapChannels1 = vec4(0);
	vec4 matcapChannels2 = vec4(0);
	vec4 matcapChannels3 = vec4(0);
	vec4 matcapChannels4 = vec4(0);
	if(metallic < 1.0)	{
		matcapChannels1 = texture(nonMetallicMatcaps, matcap3dUV1);
		matcapChannels2 = texture(nonMetallicMatcaps, matcap3dUV2);
	}
	if(metallic > 0.0) {
		matcapChannels3 = texture(metallicMatcaps, matcap3dUV1);
		matcapChannels4 = texture(metallicMatcaps, matcap3dUV2);
	} 
	float blendFactor = clamp(matcapDirection.z / matcapBlend, -1.0, 1.0) * 0.5 + 0.5;
	return mix(mix(matcapChannels1, matcapChannels2, blendFactor), mix(matcapChannels3, matcapChannels4, blendFactor), metallic);	
}

vec4 sampleFlatmap(float smoothness, float metallic, vec2 uv) {	
	vec3 matcapUVs = vec3(uv, getMatcapW(smoothness));	
	vec4 matcapChannels1 = vec4(0);
	vec4 matcapChannels2 = vec4(0);	
	if(metallic < 1.0)	{
		matcapChannels1 = texture(nonMetallicFlatmaps, matcapUVs);
	}
	if(metallic > 0.0) {
		matcapChannels2 = texture(metallicFlatmaps, matcapUVs);		
	} 	
	return mix(matcapChannels1, matcapChannels2, metallic);	
}