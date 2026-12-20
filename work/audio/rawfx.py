from rawlib import *

# A V8 at 1800rpm, with alternating banks, broad exhaust resonances and uneven ignition.
t=t_for(2.4)
rev=phase(30+.11*sine(t/2.4*5)+.23*sine(t/2.4*2)+.05*noise(t,2,37),True)
imp=np.zeros(len(t))
off=np.zeros(len(t))
for j in range(4*72):
    timing=np.argmin(np.abs(rev-(j/4+[0,.011,.013,-.003,-.005,.004,-.008,.007][j%8])))
    spread=rng.normal(1,.05)
    imp[timing]=spread*[1,.55,.77,.43,1.2,.6,.44,.9][j%8]
    off[timing]=spread*[.9,.34,.92,.83,.33,.39,1,.41][j%8]

def exhaust(imp,load):
    f=np.fft.rfftfreq(len(t),1/rate)
    h=np.fft.rfft(imp)
    spec=0
    for freq,amp,width in [(68,1.35,35),(128,1.12,31),(182,.7,23),(271,.36+load*.7,97),(467,.18+load*.62,61),(811,.04+load*.31,175),(1580,.035+load*.13,221)]:
        spec+=amp/(1+1j*(f/freq-freq/np.maximum(f,1))*freq/width)
    a=np.fft.irfft(spec*h,len(t))
    a=a/rms(a)
    wind=.1*noise(t,80,310)+(.04+load*.06)*noise(t,120,900)+.02*noise(t,850,3000)
    a+=wind*(.7+abs(a))
    b=sine(2*rev)*.3+sine(3*rev+.19)*.18+sine(rev+.31)*.39
    return np.tanh((a*.79+b)*(.78+load*.48))+.2*b+load*.18*sine(rev*8)
save('motor',exhaust(imp,0),-11)
save('rev',exhaust(off,1),-11)
wind=noise(t,60,150)+.7*noise(t,170,440)+.33*noise(t,250,2200)+.16*noise(t,600,5300)
wind=wind*(1+.06*noise(t,2,7))
save('road',wind,-13.5)
t=t_for(2.8)
shriek=phase(935+64*sine(4*t/2.8)+32*noise(t,10,42)+16*noise(t,28,192),True)
shriek2=phase(1284+83*sine(7*t/2.8)+56*noise(t,10,50)+25*noise(t,16,192),True)
skid=.4*noise(t,400,1700)+.3*noise(t,170,560)+.13*noise(t,1700,6300)
skid+=.69*sine(shriek)+.2*sine(2*shriek)+.36*sine(shriek2)
skid*=.69+.12*sine(12*t/2.8)+.06*noise(t,0,16)+.04*noise(t,8,45)
save('skid',skid,-13.5)

t=t_for(5)
siren=phase(855-338*np.cos(2*pi*t/5)+24*sine(t*2/5),True)
siren=sine(siren)+.34*sine(2*siren)+.08*sine(3*siren)
siren+=.25*np.roll(siren,int(.103*rate))+.16*np.roll(siren,int(.217*rate))
siren*=.66+.23*sine(t*.6)+.05*noise(t,0,16)
save('siren',siren,-13)
t=t_for(.52)
horn=0
for f in (392,492):
    p=phase(f*(1-.03*np.exp(-t/.038)-.03*fade((t-.34)/.11)))
    horn+=sine(p)+.53*sine(2*p)+.44*sine(3*p)+.38*sine(4*p)+.26*sine(5*p)+.12*sine(7*p)
horn*=env(t,.018,.08)*np.exp(-23*fade((t-.335)/1))
horn+=.16*np.roll(horn,int(.055*rate))
save('horn',horn,-13)
t=t_for(1.08)
smash=noise(t,30,240)*np.exp(-t*8)+.5*sine(phase(52+128*np.exp(-t*37)))*np.exp(-t*6)
smash+=.4*noise(t,350,1450)*np.exp(-t*10)+.27*noise(t,1200,6700)*np.exp(-t*12)
for f in (342,727,1124,1230,2403,3123):
    smash+=rng.uniform(.14,.23)*sine(phase(f*(1-.08*np.exp(-t*38))))*np.exp(-t*17)
for i in range(57):
    start=rng.uniform(.06,.67)
    dt=np.maximum(0,t-start)
    smash+=(noise(t,2000,7700)*.27+sine(dt*rng.uniform(1300,3900))*.22)*np.exp(-dt*82)*fade(dt/.001)*(1-start)
smash+=np.roll(smash,int(.044*rate))*.3
save('crash',np.tanh(smash*1.64)*env(t,.001,.045),-15)
t=t_for(.47)
door=(.68*noise(t,151,3700)+.53*sine(t*1300))*np.exp(-t*60)
dt=np.maximum(0,t-.138)
door+=fade(dt/.003)*(noise(t,60,240)*1.9*np.exp(-dt*31)+noise(t,220,2600)*.7*np.exp(-dt*56)+sine(phase(89+110*np.exp(-dt*42)))*np.exp(-dt*21))
dt=np.maximum(0,t-.206)
door+=fade(dt/.001)*(.22*noise(t,130,1700)+.22*sine(dt*615))*np.exp(-dt*62)
save('door',np.tanh(door*1.41)*env(t,.001,.04),-15)
t=t_for(1.22)
p=phase(210+846*(1-np.exp(-t*4.6))-100*fade((t-.24)/.87))
swoosh=(noise(t,100,220)+.43*noise(t,200,3100)+.23*noise(t,1800,7000))*(.23+fade(t/.14))*np.exp(-t*3.18)
swoosh+=.39*sine(p)*np.exp(-t*3.45)+.72*sine(phase(45+157*np.exp(-t*12)))*np.exp(-t*5.9)
save('boost',delay(swoosh*env(t,.013,.15),.09,[.19,.13,.08]),-15.5)
def blip(name,length,notes,delay_sec,db=-15):
    t=t_for(length)
    x=np.zeros((len(t),2))
    for i,(note,start,tail,vel) in enumerate(notes):
        dt=np.maximum(0,t-start)
        p=dt*hz(note)
        a=(sine(p+.032*sine(2*p))+.31*sine(2*p)*np.exp(-dt*8)+.09*sine(3*p))*.84
        a+=.12*sine(1.004*p)+.11*sine(.996*p)
        x+=stereo(a*np.exp(-dt/tail)*fade(dt/.004),.24*(-1)**i)*vel
    if delay_sec>0:x=delay(x,delay_sec,[.26,.125,.07])
    save(name,x*env(t,.001,.09)[:,None],db)
blip('click',.098,[(83,0,.013,1),(71,.009,.017,.88)],0,-18)
blip('pickup',.69,[(76,0,.089,.92),(83,.064,.115,1),(88,.132,.13,.88)],.09,-16)
blip('success',1.78,[(52,0,.4,.72),(64,0,.11,1),(71,.12,.1,.9),(76,.19,.16,1),(78,.31,.11,.84),(81,.45,.4,.68),(52,.45,.32,.6),(64,.45,.4,.59),(73,.45,.31,.58),(76,.45,.39,.63),(88,.45,.28,.26)],.148,-16)
blip('busted',1.43,[(50,0,.12,1),(57,0,.16,.5),(62,0,.16,.44),(49,.18,.19,1),(56,.18,.14,.56),(42,.37,.28,1.2),(54,.37,.29,.78),(61,.37,.29,.45),(69,.37,.25,.36)],.124,-15)
