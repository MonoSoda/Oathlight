"""Tiefer Bass und grosse Trommel aus der Kampfmusik zu Glut."""
from klang import *
def wucht(f,on,v):
    """Tiefer Bass: Grundton fuer Kopfhoerer, Obertoene bei 100 bis 300 Hz fuer den Handylautsprecher"""
    e=adsr(on,.012,.5,.6,.16); n=len(e); t=np.arange(n)/SR; x=np.sin(2*np.pi*f*t)+.35*np.sin(4*np.pi*f*t)
    return (.6*x+.55*lp(np.tanh(3.2*x*e),420))*e*.7
def d_gross(v=1):
    """grosse Trommel mit langem, tiefem Nachklang"""
    n=int(1.2*SR); t=np.arange(n)/SR; fr=49*(1+1.4*np.exp(-t/.028)); p=2*np.pi*np.cumsum(fr)/SR
    return fade(np.tanh(2*(np.sin(p)*dec(n,.3)+.5*np.sin(2*p)*dec(n,.14))+nz(n,150,900)*dec(n,.02)*.3),.001,.15)*.8
