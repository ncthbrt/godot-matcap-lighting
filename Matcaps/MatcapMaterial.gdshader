shader_type spatial;

varying flat vec3 faceNormalVertex;

void vertex() {
	// Called for every vertex the material is visible on.
	faceNormalVertex = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

uniform sampler2D matcaps: repeat_disable, filter_linear;
uniform sampler2D brushstrokes: filter_linear;
uniform sampler2D albedo: hint_default_white, source_color;
uniform vec4 baseColor: source_color = vec4(1, 1, 1, 1); 
uniform vec4 shadowColor: source_color = vec4(0, 0, 0, 1);

uniform sampler2D matcapMask;
uniform vec4 baseMatcapMask;
uniform float matcapBlend: hint_range(0.0, 1.0) = 0.01;
uniform float matcapRadius: hint_range(0.0, 1.0) = 0.98;
uniform float brushstrokeWeight: hint_range(0, 1);
uniform float brushstrokesMid: hint_range(0, 1);
uniform vec4 baseBrushstrokesMask;


uniform vec4 brushStrokeScaleOffset = vec4(1, 1, 0, 0);
uniform sampler2D normalMap: hint_normal;

varying float evaluatedBrushstrokes;
varying vec4 evaluatedMatcapMask;
varying vec3 evaluatedAlbedo;
varying vec3 binormal;
varying vec3 tangent;
varying mat3 invMat;


void fragment() {
	NORMAL_MAP = texture(normalMap, UV).rgb;
	float flatFactor = clamp(dot(faceNormalVertex, NORMAL), 0, 1);
	vec4 color = baseColor * texture(albedo, UV);
	vec4 matcapMaskSample = texture(matcapMask, UV);	
	evaluatedMatcapMask	= baseMatcapMask * matcapMaskSample;
	vec4 brushstrokeMask = normalize(matcapMaskSample * baseBrushstrokesMask);
	evaluatedBrushstrokes = mix(1, (dot(texture(brushstrokes, UV * brushStrokeScaleOffset.xy + brushStrokeScaleOffset.zw), brushstrokeMask) * 2.0 - 1.0) + brushstrokesMid, flatFactor * brushstrokeWeight);	
	evaluatedAlbedo = color.rgb;
	ALBEDO = vec3(1,1,1);
	invMat = mat3(INV_VIEW_MATRIX);
	tangent =  TANGENT;
	binormal =  BINORMAL;		
}

void light() {
	vec3 worldLight =  LIGHT;
	vec3 worldNormal =  NORMAL;
	float oneMinusBlendFactor = 1.0 - matcapBlend;
	vec3 matcapDirection = vec3(matcapRadius, matcapRadius, 1) * normalize(vec3(dot(tangent, worldLight), dot(binormal, worldLight), dot(worldNormal, worldLight)));
	vec2 matcapUV = matcapDirection.xy;	
	vec2 matcapUV1 = vec2(0.25, 0.5) * matcapUV + vec2(0.25, 0.5);
	vec2 matcapUV2 = vec2(0.25, 0.5) * matcapUV + vec2(0.75, 0.5);
	vec4 matcapChannels1 = texture(matcaps, matcapUV1);
	vec4 matcapChannels2 = texture(matcaps, matcapUV2);
	float blendFactor = clamp(matcapDirection.z / matcapBlend, -1.0, 1.0) * 0.5 + 0.5;
	vec4 matcapChannels = mix(matcapChannels1, matcapChannels2, blendFactor);
	float matcapValue = dot(matcapChannels, evaluatedMatcapMask);
	vec3 color = evaluatedAlbedo * LIGHT_COLOR / PI;
	float attenuation = ATTENUATION * matcapValue * evaluatedBrushstrokes;	
	DIFFUSE_LIGHT += color * attenuation;
	if(LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += shadowColor.rgb * (1.0 - attenuation) * shadowColor.a;
	}
}
