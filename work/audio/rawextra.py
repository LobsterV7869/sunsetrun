from rawlib import *
t=t_for(.85)
shot=phase(211+1814*np.exp(-t*14)-190*fade(t/.68)+18*sine(t*18))
wave=.6*sine(shot)*np.exp(-t*5)+.25*sine(1.48*shot)*np.exp(-t*8)
wave+=.42*noise(t,2700,8100)*np.exp(-t*18)+.31*noise(t,170,1150)*np.exp(-t*8)
wave+=.82*sine(phase(62+240*np.exp(-t*31)))*np.exp(-t*6.6)
save('pulse',delay(np.tanh(wave*1.38)*env(t,.002,.094),.075,[.29,.12,.08]),-15)
for j in range(3):
    t=t_for(.26)
    click=.66*noise(t,230,760)*np.exp(-t*41)+.29*noise(t,1740,9500)*np.exp(-t*47)
    click+=.95*sine(phase(rng.uniform(73,110)+82*np.exp(-t*56)))*np.exp(-t*39)
    dt=np.maximum(0,t-rng.uniform(.051,.089))
    click+=fade(dt/.004)*(.27*noise(t,260,1020)+.19*noise(t,1720,7400)+.25*noise(t,130,380))*np.exp(-dt*34)
    save('step'+str(j+1),np.tanh(click*1.33)*env(t,.002,.09),-15,3)
t=t_for(12)
wash=stereo(noise(t,88,310)+.36*noise(t,220,950)+.19*noise(t,900,5800))
for i in range(2):
    wash[:,i]+=.38*noise(t,130,800)*(.8+.27*sine(t*.25+i*.37))+.21*noise(t,1100,5100)*(.91+.24*sine(t*.5-i*.12))
wash*=stereo(.81+.088*sine(t/6)+.093*sine(t/4)+.07*noise(t,0,3))
for i in range(3):
    t0=[1.15,5.22,9.36][i]
    dt=t-t0
    offset=dt[-1]*0+5*dt
    speed=1.24-.44*fade((dt+.3)/.6)
    motor=phase(speed*rng.uniform(146,211))
    passing=.47*sine(motor)+.25*sine(2*motor)+.34*noise(t,640,2750)+.52*noise(t,220,670)
    wash+=stereo(passing*env(t,.7,.9)/(1+(dt/.81)**2),.61*np.tanh(dt)*(-1)**i)
for j in range(2):
    for k in range(2):
        dt=np.maximum(0,t-(2.64+j*4.91+k*.21))
        chirp=phase(2350+380*fade(dt/.068)-540*fade((dt-.058)/.093)+39*sine(dt*39))
        wash+=stereo(sine(chirp)*.17*np.exp(-dt*11)*fade(dt/.027)*fade((.21-dt)/.09),(-1)**j*.51)
save('street',wash,-13,3)
