"""Donner und Knistern fuer die Salzebene. Aufruf aus dem Projektordner."""
import numpy as np
from klang import *
R='oathlight/audio/'
def fadeo(x,s=.4):
    n=int(s*SR); x=x.copy(); x[-n:]*=np.linspace(1,0,n)**2; return x
for k in (1,2):
    n=int(4.2*SR); t=np.arange(n)/SR
    crack=hp(nz(n),900)*dec(n,.05)*1.3
    for d in ((.07,.19,.31) if k==1 else (.05,.13,.27,.4)):
        i=int(d*SR); crack[i:]+=hp(nz(n-i),600)*dec(n-i,.04)*.6
    boom=nz(n,lo=30,hi=140)*np.minimum(t/.03,1)*dec(n,.75)*1.5
    roll=nz(n,lo=45,hi=320)*(.35+.65*np.abs(lp(nz(n),2.2+k)/ .12).clip(0,1))*np.minimum(t/.25,1)*dec(n,1.25)*.8
    x=np.tanh((crack+boom+roll)*.5); x=fadeo(x,1.2); ogg(R+f'donner_{k}.ogg',x/np.abs(x).max()*.62)
n=int(4.3*SR); t=np.arange(n)/SR; x=np.zeros(n)
r=np.random.default_rng(4); u=0
while u<4.1:
    i=int(u*SR); m=min(int(.03*SR),n-i); x[i:i+m]+=hp(nz(m),2500)*dec(m,.004)*r.uniform(.2,.9)*(.35+.65*u/4.2); u+=r.exponential(.09*(1.15-u/4.4))
hum=(np.sin(2*np.pi*98*t)+.5*np.sin(2*np.pi*196.7*t)+.3*np.sin(2*np.pi*294*t))*(t/4.3)**1.6*.16
x=fadeo(x*.3+hum,.15); ogg(R+'knistern.ogg',x/np.abs(x).max()*.55)
