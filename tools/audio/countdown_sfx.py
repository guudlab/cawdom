# Av başlangıcı geri sayım seslerini (countdown_tick, countdown_go) sentezler.
# Kullanım: python3 tools/audio/countdown_sfx.py game/assets/audio/sfx
import numpy as np, wave, sys
SR=44100
def env(n, a=0.003, d=0.12):
    t=np.arange(n)/SR
    e=np.minimum(t/a,1.0)*np.exp(-t/d)
    return e
def tone(f, dur, decay, partials=((1,1.0),(2.76,0.35),(5.4,0.12)), a=0.002):
    n=int(SR*dur); t=np.arange(n)/SR; out=np.zeros(n)
    for m,amp in partials:
        out+=amp*np.sin(2*np.pi*f*m*t)*np.exp(-t/(decay/(m**0.6)))
    return out*np.minimum(t/a,1.0)
def save(name, x):
    x=x/np.max(np.abs(x))*10**(-1/20)
    # short fade out
    f=int(0.01*SR); x[-f:]*=np.linspace(1,0,f)
    with wave.open(name,'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x*32767).astype(np.int16).tobytes())
out=sys.argv[1]
# tick: marimba-like wooden "tok" with a soft low thump
t=tone(784,0.32,0.09)
n=len(t); tt=np.arange(n)/SR
t+=0.6*np.sin(2*np.pi*196*tt)*np.exp(-tt/0.04)
save(out+'/countdown_tick.wav', t)
# go: bright rising major arpeggio + shimmer
dur=0.9; n=int(SR*dur); g=np.zeros(n)
for i,(f,delay) in enumerate([(523.25,0.0),(659.25,0.04),(783.99,0.08),(1046.5,0.12)]):
    s=tone(f,dur-delay,0.35,partials=((1,1.0),(2,0.3),(3,0.12),(4.2,0.05)))
    k=int(delay*SR); g[k:k+len(s)]+=s*(0.8 if i<3 else 1.0)
tt=np.arange(n)/SR
rng=np.random.default_rng(3)
sh=np.zeros(n)
for j in range(14):
    f=rng.uniform(2500,5200); d=rng.uniform(0.1,0.5)
    k=int(d*SR); m=n-k; t2=np.arange(m)/SR
    sh[k:]+=0.06*np.sin(2*np.pi*f*t2)*np.exp(-t2/0.08)
g+=sh
g+=0.7*np.sin(2*np.pi*130.8*tt)*np.exp(-tt/0.08)
save(out+'/countdown_go.wav', g)
