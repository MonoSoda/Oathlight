shader_type spatial;
render_mode specular_disabled, cull_disabled;
uniform int pass_no = 0;       // 0 beleuchtet, 1 Farbe, 2 Kennung, 3 Normale, 4 Tiefe, 5 nur Licht
uniform vec3 oid = vec3(0.0);
uniform vec4 pose = vec4(0.0); // Versatz, Lauf, Kampf, -
uniform int cel = 0;
uniform float snap = 0.0;      // Eckpunkt-Raster (90er)
uniform float grain = 0.0;     // feine Stoff- und Bodenzeichnung
uniform float shine = 0.0;
uniform sampler2D tex : filter_nearest, repeat_enable, source_color, hint_default_white;
uniform float tex_scale = 0.0;
varying vec3 wp;
varying vec3 wn;
varying float dep;
float h3(vec3 p){return fract(sin(dot(p,vec3(12.9898,78.233,37.719)))*43758.5453);}
float n3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);
 return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),
 mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z);}
vec3 lin(vec3 c){return mix(c/12.92,pow((c+0.055)/1.055,vec3(2.4)),step(0.04045,c));}
void vertex(){
	if (pose.y + pose.z > 0.0) {
		float beat = pose.x;
		float hit = sin(pose.x * 3.0);
		float a = abs(UV.x) < 1.5 ? sin(beat) * pose.y * UV.x * 0.65 : pose.z * (1.0 + 0.55 * hit);
		float y = VERTEX.y - UV.y; float z = VERTEX.z;
		VERTEX.y = UV.y + y * cos(a) - z * sin(a);
		VERTEX.z = y * sin(a) + z * cos(a);
	}
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	dep = -v.z;
	vec4 p = PROJECTION_MATRIX * v;
	if (snap > 0.0) {
		p.xy = floor(p.xy / p.w * snap * vec2(1.7778, 1.0) + 0.5) / snap / vec2(1.7778, 1.0) * p.w;
	}
	POSITION = p;
}
void fragment(){
	vec3 c = COLOR.rgb;
	if (tex_scale > 0.0) {
		vec3 an = abs(wn);
		vec2 u = an.y > 0.6 ? wp.xz : (an.x > an.z ? wp.zy : wp.xy);
		c *= texture(tex, u * tex_scale).rgb * 2.0;
	}
	float g = 0.0;
	if (grain > 0.0) {
		g = n3(wp * 9.0) * 0.5 + n3(wp * 23.0) * 0.3 + n3(wp * 2.1) * 0.4 - 0.6;
		c *= 1.0 + g * grain;
	}
	c = clamp(c, 0.0, 1.0);
	vec3 N = normalize(NORMAL);
	if (pass_no == 0) { ALBEDO = OUTPUT_IS_SRGB ? c : lin(c); }
	else if (pass_no == 5 || pass_no == 6) { ALBEDO = vec3(0.6); }
	else {
		ALBEDO = vec3(0.0);
		vec3 o = c;
		if (pass_no == 2) o = oid;
		if (pass_no == 3) o = N * 0.5 + 0.5;
		if (pass_no == 4) { float d = clamp(dep, 5.0, 150.0); o = vec3((100.0 + floor(d)) / 255.0, (60.0 + fract(d) * 190.0) / 255.0, 0.0); }
		EMISSION = OUTPUT_IS_SRGB ? o : lin(o);
	}
	ROUGHNESS = 1.0;
}
void light(){
	float l = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	if (cel == 1) l = smoothstep(0.18, 0.22, l) * 0.8 + smoothstep(0.80, 0.83, l) * 0.2;
	if (pass_no == 0 || pass_no >= 5) DIFFUSE_LIGHT += l * LIGHT_COLOR;
}
