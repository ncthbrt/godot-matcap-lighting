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

void fragment() {
	NORMAL_MAP = texture(normalMap, UV).rgb;
	flatFactor = dot(faceNormalVertex, NORMAL) * 0.5 + 0.5;
	vec4 color = baseColor * texture(albedo, UV);
	vec4 matcapMaskSample = texture(matcapMask, UV);	
	evaluatedMatcapMask	= baseMatcapMask * matcapMaskSample;
	vec4 brushstrokeMask = normalize(matcapMaskSample * baseBrushstrokesMask);
	evaluatedBrushstrokes = (dot(texture(brushstrokes, UV * brushStrokeScaleOffset.xy + brushStrokeScaleOffset.zw), brushstrokeMask) * 2.0 - 1.0) + brushstrokesMid;	
	ALBEDO = color.rgb;		
}

void light() {
	mat3 tangentTransform = inverse(mat3(vec3(1,0,0), vec3(0,1,0), NORMAL));	
	vec3 matcapDirection = normalize(tangentTransform*LIGHT);	
	matcapDirection = matcapDirection * vec3(0.5, 0.5, 1) + vec3(0.5, 0.5, 0.0);
	vec2 matcapUV = vec2(0, 0);
	if(matcapDirection.z < 0.0) {
		matcapUV = vec2(1.0 - matcapDirection.x * 0.5, 1.0 - matcapDirection.y);		
	} else {		
		matcapUV = vec2(matcapDirection.x * 0.5, matcapDirection.y);		
	}	
	vec4 matcapChannels = texture(matcaps, matcapUV);
	float matcapValue = dot(matcapChannels, evaluatedMatcapMask);	
	matcapValue = mix(matcapValue, matcapValue * evaluatedBrushstrokes, flatFactor * brushstrokeWeight);
	DIFFUSE_LIGHT += LIGHT_COLOR * (matcapValue * ATTENUATION / PI);	
}
