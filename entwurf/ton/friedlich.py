"""Die drei friedlichen Stuecke mit Nachklang fuer das Spiel: friedlich.py <fa|fb|fc> <Zieldatei.ogg>"""
import sys,subprocess,numpy as np
import stuecke as st; from orchester import SR
s,name,ende=st.STUECKE[sys.argv[1]](); s.gain=st.RUHIG; x=s.mischen(-21)
n=int((ende*s.spb+3)*SR); x=x[:,:n] if x.shape[1]>=n else np.pad(x,((0,0),(0,n-x.shape[1])))
x=x.copy(); x[:,-SR:]*=np.linspace(1,0,SR)
subprocess.run(['ffmpeg','-y','-loglevel','error','-f','f32le','-ar','44100','-ac','2','-i','-','-c:a','libvorbis','-q:a','3',sys.argv[2]],input=x.T.astype('f4').tobytes(),check=True); print(name,n/SR)
