"""The sound of Yan Wuxiang's film: python sound.py <out.wav>. No music in it: the game's own
boss music plays over it and carries on into the fight."""
import sys, os, glob, wave
import numpy as np
SR=44100; LEN=11.6; N=int(SR*LEN); rng=np.random.default_rng(5)
SFX=os.path.join(os.path.dirname(os.path.abspath(__file__)),"../../../assets/audio/sfx/")
dry=np.zeros((N,2)); wet=np.zeros((N,2))
def load(name,i):
    fs=sorted(glob.glob(SFX+name+"_[0-9]*.wav")); w=wave.open(fs[i%len(fs)]); a=np.frombuffer(w.readframes(-1),"<i2").astype(float)/32768
    if w.getnchannels()==2: a=a.reshape(-1,2).mean(1)
    return np.interp(np.arange(0,len(a),w.getframerate()/SR),np.arange(len(a)),a)
def speed(a,k): return np.interp(np.arange(0,len(a)-1,k),np.arange(len(a)),a)
def put(a,t,g=1.0,pan=0.0,echo=.5):
    i=int(t*SR); a=a[:max(0,N-i)]; s=np.stack([a*np.sqrt((1-pan)/2),a*np.sqrt((1+pan)/2)],1)*g; dry[i:i+len(a)]+=s; wet[i:i+len(a)]+=s*echo
def band(n,lo,hi):
    f=np.fft.rfft(rng.standard_normal(n)); q=np.fft.rfftfreq(n,1/SR); f*=np.exp(-np.maximum(0,np.log(np.maximum(q,1)/hi))**2*6)*np.exp(-np.maximum(0,np.log(lo/np.maximum(q,1)))**2*6); a=np.fft.irfft(f,n); return a/np.abs(a).max()
def smooth(n,rate):
    k=int(n/SR*rate)+3; return np.interp(np.linspace(0,k-1,n),np.arange(k),rng.random(k))
def ring(f,d,n,parts=((1,1),(2.32,.6),(3.86,.4),(5.31,.25))):
    t=np.arange(n)/SR; return sum(g*np.sin(2*np.pi*f*p*t+rng.random()*6)*np.exp(-t/(d/p**.6)) for p,g in parts)
T=np.arange(N)/SR
# the hall itself: a low breath
air=band(N,45,190)*(.5+.5*smooth(N,.8)); put(air*np.clip(T/1.2,0,1)*np.clip((LEN-T)/1.8,0,1),0,.16,0,.2)
# his steps, on the frames where the weight comes down
for i,t in enumerate((.02,.67,1.33,2.0,2.67,3.33,4.0,4.67)):
    put(load("step_stone",i),t,.75,.12*(-1)**i,1.1); q=np.arange(int(.22*SR))/SR; put(np.sin(2*np.pi*55*q)*np.exp(-q/.06),t,.34,0,.7)
# the point of the sword on the stones
n=int(4.72*SR); t=np.arange(n)/SR; grain=smooth(n,55)**3*1.6+.25*smooth(n,9); pace=.55+.45*np.abs(np.sin(np.pi*(t-.02)/.665))
scr=band(n,2300,6800)*.8+band(n,700,1500)*.35; sing=sum(np.sin(2*np.pi*f*(1+.004*smooth(n,6))*t)*g for f,g in((2140,.10),(3370,.08),(5230,.05)))
put((scr+sing)*grain*pace*np.clip(t/.05,0,1)*np.clip((4.72-t)/.12,0,1),0,.20,-.35,.7)
# the hand comes up, and every mask turns on its thread
put(load("swing_heavy",1),5.15,.5,.1,.9)
for i in range(120):
    a=5.55+rng.beta(1.6,2.4)*1.15; put(ring(rng.uniform(1500,4300),rng.uniform(.012,.05),int(.2*SR)),a,rng.uniform(.012,.05),rng.uniform(-.9,.9),1.3)
# nine swords out of the floor
put(load("boom",0),5.75,.75,0,.9)
for i in range(9):
    a=5.75+abs(i-4)*.05; put(speed(load("parry",i),.72+.05*i),a+.03,.20,(i-4)/5,1.0); put(ring(610+72*i,.7,int(1.6*SR)),a+.05,.035,(i-4)/5,1.0)
n=int(.85*SR); put(band(n,250,2600)*np.linspace(0,1,n)**3,6.20,.42,0,.4)
put(load("boom",1),7.05,.8,0,.8)
# the eyes open
n=int(.32*SR); put(band(n,600,5200)*np.linspace(0,1,n)**2,7.40,.35,.1,.4)
put(speed(load("boom",2),.7),7.70,1.0,0,1.0); put(load("slash_heavy",0),7.70,.35,.2,.9)
n=int(3.8*SR); put(ring(98,2.6,n,((1,1),(2.0,.55),(2.76,.45),(5.4,.2),(8.9,.08))),7.72,.20,0,.8)
n=int(3.2*SR); q=np.arange(n)/SR; put((np.sin(2*np.pi*49*q)+.6*np.sin(2*np.pi*73.6*q)+.25*band(n,90,300))*np.clip(q/.5,0,1)*np.clip((3.2-q)/1.6,0,1)*(.8+.2*np.sin(2*np.pi*5*q)),7.9,.13,0,.3)
# the echo of a stone hall
m=int(2.4*SR); out=dry*.8
for c in(0,1):
    ir=band(m,180,5200)*np.exp(-np.arange(m)/SR/.55); ir[:int(.012*SR)]=0; ir/=np.sqrt((ir**2).sum()); L=N+m; out[:,c]+=np.fft.irfft(np.fft.rfft(wet[:,c],L)*np.fft.rfft(ir,L),L)[:N]*.55
out*=np.clip((LEN-T)/.6,0,1)[:,None]; out=np.tanh(out*1.5)/1.5; out*=.89/np.abs(out).max()
w=wave.open(sys.argv[1],"wb"); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((out*32767).astype("<i2").tobytes()); w.close()
r=[20*np.log10(np.sqrt((out[int(a*SR):int((a+.5)*SR)]**2).mean())+1e-9) for a in np.arange(0,11.5,.5)]; print("loudness per half second",[round(x) for x in r])
