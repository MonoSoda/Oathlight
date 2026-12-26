shader_type sky;
#include "res://scripts/look.gdshaderinc"
uniform float turn = 0.0;
uniform float aspect = 2.45;
uniform float clock = 0.0;
float h(vec2 p){return fract(sin(dot(floor(p),vec2(41.3,289.1)))*43758.5);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
float fb(vec2 p){float a=0.0,k=0.5;for(int i=0;i<5;i++){a+=k*n(p);p=p*2.03+7.1;k*=0.5;}return a;}
void sky(){
	vec2 q=vec2(SCREEN_UV.x*aspect,SCREEN_UV.y);
	vec2 u=q+vec2(turn*0.35,0.0);
	vec3 c=mix(vec3(0.05,0.03,0.17),vec3(0.10,0.06,0.28),q.y);
	float a=fb(u*2.4+vec2(clock*0.012,0.0)),b=fb(u*2.0+vec2(5.0,3.0-clock*0.01)+a);
	c+=vec3(0.55,0.16,0.62)*smoothstep(0.45,0.85,b)*0.95;
	c+=vec3(0.10,0.42,0.75)*smoothstep(0.46,0.9,fb(u*1.7+vec2(9.0,1.0)-a))*0.95;
	c+=vec3(1.0,0.45,0.35)*smoothstep(0.60,0.95,b)*0.7;
	vec2 g=(q-vec2(aspect-0.43-(turn-2.0)*0.18,0.17))*vec2(1.0,2.1); float r=length(g),t=atan(g.y,g.x);
	float arm=pow(0.5+0.5*cos(2.0*t+9.0*log(r+0.04)+1.0+clock*0.12),2.0)*exp(-r*4.6);
	c+=arm*vec3(0.75,0.60,1.0)*1.5+exp(-r*17.0)*vec3(1.0,0.86,0.62)*1.7;
	vec2 m=q-vec2(0.36-(turn-2.0)*0.10,0.20); float d=length(m);
	if(d<0.115){float l=smoothstep(-0.13,0.10,-m.x-m.y*0.6);c=mix(vec3(0.20,0.10,0.34),mix(vec3(0.95,0.62,0.48),vec3(1.0,0.84,0.62),step(0.5,fract(m.y*17.0+m.x*3.0))),l);}
	vec2 rg=vec2(m.x*0.94+m.y*0.34,(m.y*0.94-m.x*0.34)*3.6); float e=length(rg);
	if(e>0.155&&e<0.215&&(rg.y>0.0||d>0.115)) c=mix(c,e<0.185?vec3(1.0,0.86,0.70):vec3(0.72,0.54,0.80),0.9);
	vec2 s=floor(u*242.0); float v=h(s);
	c+=step(0.9955,v)*(0.4+0.6*h(s+3.0))*(0.6+0.4*sin(clock*(1.0+2.0*h(s+5.0))+h(s+7.0)*40.0))*mix(vec3(0.7,0.8,1.0),vec3(1.0,0.9,0.7),h(s+9.0));
	// Alle paar Sekunden eine Sternschnuppe
	float k=floor(clock/7.0),f=fract(clock/7.0)*7.0;
	vec2 o=vec2(h(vec2(k,3.0))*aspect,h(vec2(k,8.0))*0.4)+vec2(0.9,0.38)*f*0.5;
	vec2 v2=q-o; float along=dot(v2,normalize(vec2(0.9,0.38))),off=abs(dot(v2,normalize(vec2(-0.38,0.9))));
	if(f<1.6&&along<0.0&&along>-0.14) c+=vec3(1.0,0.95,0.85)*(1.0+along/0.14)*step(off,0.0028)*smoothstep(1.6,0.8,f);
#if LOOK == 4
	// Nachthimmel hinter Nebelschwaden statt bunter Galaxie
	c=mix(vec3(dot(c,vec3(0.3,0.59,0.11))),c,0.30)*vec3(0.36,0.42,0.46);
	c+=vec3(0.050,0.062,0.066)*smoothstep(0.35,0.75,fb(u*vec2(1.6,3.4)+vec2(clock*0.02,0.0)))*smoothstep(0.0,0.9,q.y);
#endif
	COLOR=c;
}
