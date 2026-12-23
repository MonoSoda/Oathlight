shader_type sky;
float h(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
void sky(){
	float y=clamp(EYEDIR.y,0.0,1.0);
	vec3 c=mix(vec3(1.0,0.60,0.34),vec3(0.86,0.36,0.50),smoothstep(0.0,0.12,y));
	c=mix(c,vec3(0.32,0.22,0.52),smoothstep(0.08,0.30,y));
	c=mix(c,vec3(0.09,0.09,0.27),smoothstep(0.25,0.62,y));
	vec2 u=EYEDIR.xz/(y+0.18);
	float cl=n(u*1.3)*0.6+n(u*2.9)*0.3+n(u*6.0)*0.1;
	c=mix(c,mix(vec3(1.0,0.66,0.46),vec3(0.42,0.24,0.50),smoothstep(0.04,0.3,y)),smoothstep(0.52,0.66,cl)*0.75*smoothstep(0.5,0.12,y));
	vec2 s=floor(EYEDIR.xy*260.0/max(-EYEDIR.z,0.2));
	c+=step(0.9965,h(s))*smoothstep(0.24,0.4,y)*0.8;
	vec3 m=normalize(vec3(0.02,0.245,-1.0));
	float d=distance(normalize(EYEDIR),m);
	c=mix(c,vec3(1.0,0.95,0.84),smoothstep(0.047,0.045,d));
	c+=vec3(0.9,0.7,0.8)*0.3*exp(-d*9.0);
	COLOR=pow(c,vec3(1.45));
}
