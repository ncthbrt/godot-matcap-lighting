shader_type spatial;

varying flat vec3 faceNormalVertex;

void vertex() {
	// Called for every vertex the material is visible on.
	faceNormalVertex = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

uniform sampler2D matcaps: repeat_disable, filter_linear;
uniform sampler2D brushstrokes;
uniform sampler2D albedo: hint_default_white, source_color;
uniform vec4 baseColor: source_color = vec4(1, 1, 1, 1); 
uniform vec4 shadowColor: source_color = vec4(0, 0, 0, 1);

uniform sampler2D matcapMask;
uniform vec4 baseMatcapMask;
uniform float brushstrokeWeight: hint_range(0, 1);
uniform float brushstrokesMid: hint_range(0, 1);
uniform vec4 baseBrushstrokesMask;


uniform vec4 brushStrokeScaleOffset = vec4(1, 1, 0, 0);
uniform sampler2D normalMap: hint_normal;

varying float evaluatedBrushstrokes;
varying vec4 evaluatedMatcapMask;
varying float flatFactor;
varying vec3 evaluatedAlbedo;
varying flat vec3 binormal;
varying flat vec3 tangent;
varying flat mat4 normMatrix;

void fragment() {
	NORMAL_MAP = texture(normalMap, UV).rgb;
	flatFactor = dot(faceNormalVertex, NORMAL) * 0.5 + 0.5;
	vec4 color = baseColor * texture(albedo, UV);
	vec4 matcapMaskSample = texture(matcapMask, UV);	
	evaluatedMatcapMask	= baseMatcapMask * matcapMaskSample;
	vec4 brushstrokeMask = normalize(matcapMaskSample * baseBrushstrokesMask);
	evaluatedBrushstrokes = (dot(texture(brushstrokes, UV * brushStrokeScaleOffset.xy + brushStrokeScaleOffset.zw), brushstrokeMask) * 2.0 - 1.0) + brushstrokesMid;	
	evaluatedAlbedo = color.rgb;
	ALBEDO = vec3(1,1,1);
	tangent = TANGENT;
	binormal = BINORMAL;
	normMatrix = INV_VIEW_MATRIX;	
}

void light() {
	vec3 lightWorld = (normMatrix*vec4(LIGHT, 0)).xyz;
	vec3 normalWorld = (normMatrix*vec4(NORMAL, 0)).xyz;
	mat3 rotationX = (mat3(vec3(0, -1, 0), vec3(1, 0, 0), vec3(1, 0, 0)));
	mat3 rotationY = (mat3(vec3(0, 0, 1), vec3(0, 1, 0), vec3(-1, 0, 0)));
	vec3 yLight =  rotationY * lightWorld;
	vec3 xLight =  cross(yLight, lightWorld);	
	mat3 tangentSpaceMatrix = inverse(mat3(xLight, yLight, lightWorld));
	vec3 matcapDirection = normalize(tangentSpaceMatrix*normalWorld);	
	vec2 matcapUV = vec2(matcapDirection.x, matcapDirection.y);	
	
	if(matcapDirection.z < 0.0) {
		matcapUV = vec2(-0.25, -0.5) * matcapUV + vec2(0.75, 0.5);		
	} else {		
		matcapUV = vec2(0.25, -0.5) * matcapUV + vec2(0.25, 0.5);
	}		
	//DIFFUSE_LIGHT = vec3(matcapUV.xy, 0); //vec3(matcapDirection.z, 0, 0);
	//DIFFUSE_LIGHT = matcapDirection;
	
	
	vec4 matcapChannels = texture(matcaps, matcapUV);
	float matcapValue = dot(matcapChannels, evaluatedMatcapMask);		
	matcapValue = mix(matcapValue, evaluatedBrushstrokes, flatFactor * brushstrokeWeight);
	vec3 color = evaluatedAlbedo * LIGHT_COLOR / PI;
	float attenuation = matcapValue * ATTENUATION;	
	DIFFUSE_LIGHT += color * attenuation;
	if(LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += shadowColor.rgb * (1.0 - matcapValue) * ATTENUATION;
	}	
	//DIFFUSE_LIGHT = matcapDirection*0.5+0.5;
}
