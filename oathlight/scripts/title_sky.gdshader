shader_type sky;
uniform vec3 c0=vec3(1.0,0.60,0.34);uniform vec3 c1=vec3(0.86,0.36,0.50);uniform vec3 c2=vec3(0.32,0.22,0.52);uniform vec3 c3=vec3(0.09,0.09,0.27);uniform vec3 hi=vec3(1.0,0.66,0.46);uniform vec3 lo=vec3(0.42,0.24,0.50);uniform vec3 orb=vec3(1.0,0.95,0.84);uniform vec3 at=vec3(0.02,0.245,-1.0);uniform float stars=1.0;uniform float aurora=0.0;uniform float rim=0.0;uniform float clock=0.0;
float h(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
void sky(){
	float y=clamp(EYEDIR.y,0.0,1.0);
	vec3 c=mix(c0,c1,smoothstep(0.0,0.12,y));
	c=mix(c,c2,smoothstep(0.08,0.30,y));
	c=mix(c,c3,smoothstep(0.25,0.62,y));
	vec2 u=EYEDIR.xz/(y+0.18)+vec2(clock*0.025,0.0);
	float cl=n(u*1.3)*0.6+n(u*2.9)*0.3+n(u*6.0)*0.1;
	c=mix(c,mix(hi,lo,smoothstep(0.04,0.3,y)),smoothstep(0.52,0.66,cl)*0.75*smoothstep(0.5,0.12,y));
	vec2 s=floor(EYEDIR.xy*260.0/max(-EYEDIR.z,0.2));
	c+=(0.65+0.35*sin(clock*2.0+h(s+3.0)*40.0))*step(0.9965,h(s))*smoothstep(0.24,0.4,y)*0.8*stars;
	c+=aurora*step(0.985,h(s+7.0))*smoothstep(0.06,0.3,y)*0.55;
	float w=EYEDIR.x*2.2+0.35*sin(EYEDIR.x*5.0+1.0);
	float band=exp(-pow((y-0.30-0.06*sin(w*3.0+clock*0.35))*8.0,2.0))*(0.75+0.25*sin(EYEDIR.x*60.0+clock*0.7+3.0*sin(EYEDIR.x*11.0)));
	c+=aurora*band*mix(vec3(0.10,0.55,0.45),vec3(0.42,0.20,0.62),smoothstep(0.26,0.42,y))*0.8;
	vec3 m=normalize(at);
	float d=distance(normalize(EYEDIR),m);
	c=mix(c,orb,smoothstep(0.047,0.045,d));
	c+=orb*vec3(0.9,0.74,0.9)*0.3*exp(-d*9.0);
	c+=rim*vec3(1.0,0.45,0.2)*(exp(-pow((d-0.047)*160.0,2.0))+0.5*exp(-max(d-0.047,0.0)*22.0)*step(0.047,d));
	COLOR=pow(c,vec3(1.45));
}
