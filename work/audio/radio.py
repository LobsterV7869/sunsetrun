from lib import *
from functools import lru_cache
import sys

sport=False

def rhythm():
    global kick,snare,clap,hat,open_hat,crash,tom,rise,rim
    t=t_for(.56)
    thump=sine(phase((51 if sport else 47)+131*np.exp(-t*29)+255*np.exp(-t*228)))
    punch=noise(t,480,7600)*np.exp(-t*273)
    kick=np.tanh(1.47*(thump+.4*punch)*np.exp(-t*(9.4 if sport else 7.0)))*env(t,.0004,.09)
    t=t_for(.52)
    body=sine(phase((202 if sport else 181)+118*np.exp(-t*52)))
    wires=noise(t,900,7000)
    slap=noise(t,1100,2200)
    snare=.92*body*np.exp(-t*22)+.48*wires*np.exp(-t*15)+.25*slap*np.exp(-t*11)
    snare=np.tanh(snare*1.46)*env(t,.0012,.08)
    body=noise(t,900,5000)
    clap=np.zeros_like(t)
    for i in range(4):
        dt=np.maximum(0,t-i*.0114)
        clap+=fade(dt/.0008)*body*np.exp(-dt*(320 if i<3 else 17))
    clap=np.tanh(clap*1.02)*env(t,.001,.22)
    t=t_for(.63)
    d=noise(t,6700,12100,5)+.2*noise(t,4600,8000)
    ch=sum(sine(t*f) for f in (6733,7523,9462,10407,11168))*.17+d
    hat=(ch*np.exp(-t*59)*env(t,.0004))[:round(.15*rate)]
    open_hat=ch*np.exp(-t*9)*env(t,.001,.23)
    t=t_for(.31)
    rim=(.55*noise(t,1300,3800)*np.exp(-t*107)+sine(t*511)*np.exp(-t*46)+.41*sine(t*1083)*np.exp(-t*72))*env(t,.0004)
    t=t_for(2.9)
    crash=(noise(t,4800,11800)+.47*noise(t,2700,9000))*np.exp(-t*1.92)*env(t,.008,.47)
    tom=[]
    for f in (178,134,102,82):
        t=t_for(.47)
        tom.append((sine(phase(f+111*np.exp(-t*52)))+.24*noise(t,400,2200)*np.exp(-t*53))*np.exp(-t*10)*env(t,.0007))
    t=t_for(beat*6)
    r=t/t[-1]
    rise=stereo((noise(t,200,800)+.61*noise(t,600,2800)+.23*noise(t,1800,8500))*r**2*env(t,.1,.046))
    rise[:,0]+=sine(phase(140*2**(3*r)))*r**2*env(t,.1,.08)*.35
    rise[:,1]+=sine(phase(140.7*2**(3*r)))*r**2*env(t,.1,.08)*.35

def st(x,p=0):
    return stereo(x,p).astype(np.float32)
def add(bus,b,x,v=1,p=0):
    start=round(b*beat*rate)%L
    x=st(x,p)*v
    end=start+len(x)
    if end<=L:bus[start:end]+=x
    else:
        bus[start:]+=x[:L-start]
        bus[:end-L]+=x[L-start:]

@lru_cache(None)
def bass(key,b):
    t=t_for(beat*b+.105)
    p=hz(key)*(t-.00056*np.exp(-t*90))
    fundamental=sine(p)
    timbre=1.07*fundamental+.54*sine(2*p)+.35*sine(3*p)+.16*sine(5*p)
    timbre+=np.exp(-t*12)*(sum(sine(p*i)*2.2/i for i in range(4,14)))
    if sport:
        timbre+=.33*sine(2*p+.18*sine(p))+.34*sine(3.01*p)+.26*sine(4.01*p)
    return (np.tanh(timbre*.97)*.74+.37*fundamental)*env(t,.006,.11)*(.75+.3*np.exp(-t*8))
@lru_cache(None)
def pad(key,b=4):
    t=t_for(beat*b+.55)
    result=np.zeros((len(t),2),np.float32)
    for w,(c,p) in enumerate([(-.007,-.82),(.0064,.76),(-.0023,.44),(.001,-.31)]):
        f=hz(key)*(1+c)
        dt=t+.00019*sine(t*1.1+w*.239)+rng.random()*.004
        sig=sum(sine(f*dt*i)*i**(-1.23) for i in range(1,10))
        result+=st(sig,p)
    return result*.43*(env(t,.13,.55)*(.95+.12*sine(t/beat*.5)))[:,None]
@lru_cache(None)
def arp(key,soft=False):
    t=t_for(.62)
    p=t*hz(key)
    if sport:
        x=sine(p+.107*np.exp(-t*15)*sine(2*p))+.43*sine(p*2.005)+.14*sine(p*3.002)
    else:
        x=sine(p+.184*np.exp(-t*16)*sine(p*3.001))+.35*sine(p*.995)+.17*sine(p*2.007)
    return x*np.exp(-t*(12 if soft else 8))*env(t,.0045,.13)
@lru_cache(None)
def stab(key):
    t=t_for(.41)
    p=hz(key)*t
    sig=(sum((sine(p*i)+sine(p*.992*i))*i**(-.99) for i in range(1,10)))
    return sig*.63*np.exp(-t*12)*env(t,.009,.15)
@lru_cache(None)
def lead(key,duration,slide=0):
    t=t_for(duration*beat+.215)
    attack=0.009 if not sport else .005
    vib=.0032*fade((t-.14)/.18)*sine(t*5.2)
    p=phase(hz(key)*(1+vib-.024*np.exp(-t*58)+slide*.059*np.exp(-t*40)))
    sig=np.zeros((len(t),2),np.float32)
    for amount,pan in [(-.0044,-.71),(.005,.65),(0,.04)]:
        y=0
        for i in range(1,15):
            weight=(1 if sport or i%2 else .23)/i**1.26
            if i*hz(key)>14200:break
            y+=weight*sine(p*(1+amount)*i)
        sig+=st(y,pan)*.43
    sig+=st(sine(p)*.33+.32*sine(p*.5))
    if sport:sig+=st(sine(p*.498)*.36+sine(2*p)*.18)
    return np.tanh(sig*.88)*(env(t,attack,.248)*(.78+.22*np.exp(-t*5)))[:,None]

# Each entry specifies the bass note, pad voicing and upper arpeggio tones.
warm=[
    (29,[53,57,60,64],[57,60,64,67,72]),
    (36,[52,55,59,62],[55,59,62,64,67]),
    (31,[55,59,62,64],[59,62,64,67,71]),
    (33,[52,55,60,64],[57,60,64,67,72]),
    (38,[53,57,60,64],[57,60,64,65,69]),
    (29,[53,57,60,67],[57,60,65,67,72]),
    (31,[50,55,60,64],[55,60,62,64,67]),
    (33,[52,55,60,64],[57,60,64,67,72]),
]
drive=[
    (38,[54,57,61,64],[57,61,64,66,69]),
    (40,[52,56,59,61],[56,59,61,64,68]),
    (30,[54,57,61,68],[57,61,66,68,73]),
    (37,[52,56,59,64],[56,59,61,64,68]),
    (38,[54,57,61,64],[57,61,64,66,69]),
    (35,[54,57,62,66],[57,62,66,69,74]),
    (30,[54,57,61,68],[57,61,66,68,73]),
    (40,[52,56,59,64],[56,59,64,68,71]),
]
# Deliberately leave air between phrases for the dotted echo.
glow_mel=[
    [(0,69,1.16),(1.5,72,.32),(2,76,1.11,-4),(3.5,74,.31)],
    [(0,72,.84),(1.5,67,.62),(2.45,64,.26),(2.96,67,.65)],
    [(0,71,.39),(1,74,.69),(2,79,1.13,-3),(3.5,76,.25)],
    [(0,76,1.35),(1.75,72,.39),(2.5,69,.8)],
    [(0,69,.32),(.5,72,.37),(1,74,1.14,-2),(2.5,72,.39),(3,69,.68)],
    [(.5,67,.36),(1,69,.7),(2,72,1.36,-3)],
    [(0,74,.48),(.75,76,.36),(1.5,79,.83),(2.5,76,.34),(3,74,.73)],
    [(0,72,1.26),(1.5,69,1.03,-1),(3.5,67,.26)],
]
fast_mel=[
    [(0,78,.59),(.76,76,.42),(1.51,73,1.18,-2),(3,69,.47),(3.5,73,.35)],
    [(0,76,.65),(.75,73,.39),(1.5,71,.62),(2.5,68,.28),(3.0,71,.44),(3.5,73,.27)],
    [(0,69,.74),(.96,66,.28),(1.48,69,.51),(2.25,73,.38),(3,78,1.18,-7)],
    [(.54,76,.42),(1.49,73,.21),(2.0,71,.84),(3.45,73,.41)],
    [(0,78,.64),(.75,76,.42),(1.5,73,1.21,-2),(3,69,.34),(3.5,73,.29)],
    [(0,74,.56),(.75,73,.48),(1.47,71,.72),(2.5,69,.36),(3,66,.86)],
    [(0,73,.69),(.75,76,.33),(1.5,78,.91,-2),(2.5,81,1.14)],
    [(0,80,.77),(1,78,.27),(1.5,76,.82),(2.5,73,.33),(3.0,71,.53)],
]

def hits(bar):
    q=bar*4
    idx=bar%8
    if 16<=bar<20:return
    cuts=bar in [7,15,23,31]
    if sport:
        kicks=[0,1,2,3] if bar>=4 else [0,1.5,2.5]
        if idx%4==3:kicks.append(2.5)
    else:
        kicks=[0,1.5,2.5] if idx%2==0 else [0,.75,2,2.5]
        if idx%4==3:kicks.append(3.5)
    for v in kicks:
        if cuts and v>=2.5:continue
        add(drums,q+v,kick,.84 if v in [0,2] else .73)
        slew=t_for(.29)
        bend=1-(.54 if sport else .39)*np.exp(-slew*12)
        i=round((q+v)*beat*rate)
        duck[i:i+len(bend)]=np.minimum(duck[i:i+len(bend)],bend)
    if bar>=4 or (bar<4 and not sport):
        for b in [1,3]:
            if cuts and b==3:continue
            add(drums,q+b+.014,snare,.59)
            add(drums,q+b-.016,clap,.29,-.33)
            add(drums,q+b+.006,clap,.24,.46)
            add(drums,q+b+.105,clap,.085,.15)
            add(drums,q+b+.179,snare,.061,-.23)
    elif bar<4:
        for b in [1,3]:add(drums,q+b,rim,.33,.24)
    if bar>=20 and bar<24:
        for n in range((1 if bar==20 else 2 if bar==21 else 4 if bar==22 else 8)):
            b=2+n*(2 if bar==20 else 1 if bar==21 else .5 if bar==22 else .25)
            add(drums,q+b,snare,.12+.27*((bar-20+b/4)/4)**2)
    if cuts:
        for k,v in enumerate([2.5,2.75,3,3.5] if sport else [2.25,2.75,3.0,3.5]):
            add(drums,q+v,tom[k],.43 if k!=1 else .29,-.42+.29*k)
    if 20<=bar<22:return
    for j in range(16):
        p=j*.25+(.012 if sport else .041)*(j%2)
        if cuts and j>=12:break
        if j%4==2 and (sport or j%8==6):
            add(drums,q+p,open_hat,.082,.25)
        elif j%2==0:
            add(drums,q+p,hat,.093 if j%4 else .066,-.18)
        elif (sport or idx%2==1) and (bar>=8):
            add(drums,q+p,hat,.047*rng.uniform(.84,1.2),-.41 if j%4==1 else .41)
    if idx%4==1:
        add(drums,q+3.75,rim,.11,-.23)
        add(drums,q+3.5,rim,.15,.28)

def phrase(bar):
    q=bar*4
    i=bar%8
    root,chord,ar=(drive if sport else warm)[i]
    section=bar//8
    breakdown=16<=bar<20
    if i==0:
        add(drums,q,crash,.162 if not breakdown else .094,-.29)
        add(drums,q+.022,crash,.13 if not breakdown else .071,.44)
    if i==6 and bar!=30:add(drums,q+2,rise,.101)
    for key in chord:
        add(score,q,pad(key),.067 if breakdown else .054)
    if breakdown:
        add(score,q,bass(root,3.64),.24)
    elif sport:
        for j in range(8):
            off=j%2==1
            if i==7 and j>=5:break
            key=root
            if j==6 and i in (0,2,4,6):key+=12
            if j==7 and i in (3,7):key=drive[(i+1)%8][0]
            add(score,q+j*.5,bass(key,.38),.48 if off else .31)
            if bar>=4 and j in [1,3,6]:
                for k,d in enumerate(chord):add(score,q+j*.5,stab(d),.056,-.54+.36*k)
    else:
        seq=[(0,0,.7),(.79,12,.29),(1.5,0,.64),(2.25,7,.26),(2.52,0,.62),(3.5,12,.33)] if i%2==0 else [(0,0,.61),(.75,0,.5),(1.48,7,.36),(2,0,.4),(2.5,0,.51),(3.25,12,.17),(3.5,7,.32)]
        for off,key,d in seq:
            if i==7 and off>2.9:break
            add(score,q+off,bass(root+key,d),.46 if key==0 else .34)
        if 8<=bar<16 or bar>=24:
            for k,d in enumerate(chord):
                add(score,q+1.5,stab(d),.05,-.61+.4*k)
                add(score,q+3.25,stab(d),.043,-.61+.4*k)
    if sport:
        seq=[0,1,2,1,3,1,2,4,0,1,2,1,3,2,1,2]
        if i%2==1:seq=[1,2,0,1,2,3,4,3,1,2,3,2,1,0,1,3]
    else:
        seq=[0,2,4,2,1,3,2,1] if i%2==0 else [0,1,3,4,2,1,3,2]
    for j,tone in enumerate(seq):
        if sport and breakdown and j%2==1:continue
        if i==7 and j>len(seq)*.74:break
        t=j*4/len(seq)+(.019 if j%2 and not sport else 0)
        v=.121 if section in [0,2] else .079
        vel=v*rng.uniform(.7,1.04)
        add(keys,q+t,arp(ar[tone],sport),vel,.52*sine(j*.19+bar*.071))
    if section in [1,3] or (4<=bar<8):
        notes=(fast_mel if sport else glow_mel)[i]
        for n in notes:
            pitch=n[1]-(12 if bar<8 else 0)
            if section==3 and n[0]>=2 and i in [1,5]:pitch+=12
            add(solo,q+n[0],lead(pitch,n[2],n[3] if len(n)>3 else 0),.203 if sport else .217)
            if section==3 and n[2]>.69:add(solo,q+n[0]+.027,lead(pitch-12,n[2]),.073)
    elif section==2 or section==0:
        for off,key,d in [(0,ar[2]+12,.55),(1.5,ar[1]+12,.28),(2.5,ar[0]+12,.8)]:
            if section==0 and off!=0:continue
            add(solo,q+off,arp(key),.135,.21*sine(bar*.19))
    hits(bar)

sport=sys.argv[1]=='fast'
beat=60/(125 if sport else 100)
L=round(128*beat*rate)
drums,score,solo,keys=[np.zeros((L,2),np.float32) for _ in range(4)]
duck=np.ones(L,np.float32)
rhythm()
for bar in range(32):phrase(bar)
for name,bus in [('rhythm',drums),('bass and pad',score),('lead',solo),('arp',keys)]:
    print(name,'rms',rms(bus),'max',np.max(np.abs(bus)))
score+=delay(keys,.75*beat,[.32,.16,.09],True)
del keys
for tap,v in [(.041,.16),(.061,.11),(.089,.093),(.123,.057),(.171,.041)]:
    solo+=np.roll(solo[:,::-1],int(tap*rate),axis=0)*v
score+=delay(solo,.75*beat,[.27,.155,.081,.043],True)
score*=duck[:,None]
del solo
mix=score+drums
del drums,score
for i in range(2):mix[:,i]=filter_fft(mix[:,i],26,13900,3)
mix=np.tanh(mix*1.09)
save('fastlane' if sport else 'afterglow',mix,-14.6,4.8)
