from pathlib import Path
import numpy as np
import subprocess
rate=32000
pi=np.pi
rng=np.random.default_rng(726132)
dir=Path('test/audio')
def t_for(length):
    return np.arange(round(length*rate),dtype=np.float64)/rate
def sine(phase):
    return np.sin(2*pi*phase)
def hz(note):
    return 440*2**((note-69)/12)
def phase(freq,wrap=False):
    p=np.cumsum(freq)/rate
    if wrap:p-=np.arange(1,len(p)+1)/len(p)*(p[-1]-np.round(p[-1]))
    return p
def rms(x):
    return np.sqrt(np.mean(x*x))
def noise(t,low=0,high=16000,slope=3):
    data=rng.normal(size=len(t))
    f=np.fft.rfftfreq(len(t),1/rate)
    spec=1/np.sqrt(1+(f/high)**(2*slope))
    if low>0:spec/=np.sqrt(1+(low/np.maximum(1,f))**(2*slope))
    result=np.fft.irfft(np.fft.rfft(data)*spec,len(t))
    return result/rms(result)
def fade(x):
    return np.minimum(np.maximum(x,0),1)
def env(t,att=.002,rel=.05):
    return fade(t/att)*fade((t[-1]-t)/rel)
def stereo(x,pan=0):
    if x.ndim==2:return x
    return np.stack([x*np.sqrt(1-pan),x*np.sqrt(1+pan)],axis=-1)
def filter_fft(x,low,high,slope=2):
    f=np.fft.rfftfreq(len(x),1/rate)
    h=1/np.sqrt((1+(f/high)**(2*slope))*(1+(low/np.maximum(1,f))**(2*slope)))
    return np.fft.irfft(np.fft.rfft(x)*h,len(x))
def delay(x,sec,vols=(.33,.22,.12,.08),loop=False):
    y=stereo(x).copy()
    for i,vol in enumerate(vols):
        lag=int(sec*rate*(i+1))
        z=np.roll(stereo(x),lag,axis=0)
        if not loop:z[:lag]=0
        y+=vol*z[:,::(-1)**(i+1)]*np.array([.52,1.2][::(-1)**i])
    return y
def wavetable(t,f,amps,angle=0):
    return sum(a*sine(f*t*(1+i)+angle) for i,a in enumerate(amps))
def save(name,data,db=-14,quality=5):
    data=data.astype(np.float32)
    data-=np.mean(data,axis=0)
    scale=10**(db/20)/rms(data)
    mix=data*scale
    # Saturating limiter with a soft knee, compensating for Vorbis overshoot on bright transients.
    ceiling=.86;knee=.56
    y=np.where(np.abs(mix)<knee,mix,np.sign(mix)*(knee+(ceiling-knee)*np.tanh((np.abs(mix)-knee)/(ceiling-knee))))
    channels=1 if data.ndim==1 else data.shape[1]
    print(name,round(len(data)/rate,3),'s rms',round(20*np.log10(rms(y)),1),'dB, max',round(np.max(np.abs(y)),2), 'knee %',round((abs(mix)>knee).mean()*100,2),flush=True)
    subprocess.run(['ffmpeg','-threads','1','-hide_banner','-loglevel','error','-y','-f','f32le','-ar',str(rate),'-ac',str(channels),'-i','pipe:0','-c:a','libvorbis','-q:a',str(quality),str(dir/(name+'.ogg'))],input=y.astype('<f4').tobytes(),check=True)
