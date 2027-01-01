"""The monkeys' dance tune, made from nothing but sums. 140 beats a minute, four beats to a bar.

Two loops that fit end to end on any bar: "before" is a shaker, a marimba and somebody clapping
off in the trees, with everybody waiting for something. "after" is what happens when they get it.
"drop" is the two bars between: the build, one beat of nothing at all, and then the bass.
The voices are here too: three takes each for the three who talk, and a crowd to gasp and cheer.
Run it and it writes minigames/WaywardMonkeys/worlds/music. Needs numpy, scipy and ffmpeg.
"""
import json
import pathlib
import subprocess
import tempfile
import numpy as np
from scipy.signal import butter,lfilter,sosfilt

RATE=44100
BPM=140
BEAT=60/BPM
OUT=pathlib.Path(__file__).resolve().parents[3]/'minigames/WaywardMonkeys/worlds/music'
dice=np.random.default_rng(140)

def seconds(beats):return int(round(beats*BEAT*RATE))
def note(n):return 440*2**((n-69)/12)
def time(s):return np.arange(int(s*RATE))/RATE
def fade(x,t0=.002,t1=.01):
    a=min(len(x)//2,int(t0*RATE));b=min(len(x)//2,int(t1*RATE));x=x.copy();x[:a]*=np.linspace(0,1,a);x[len(x)-b:]*=np.linspace(1,0,b);return x
def band(x,lo=None,hi=None,order=2):
    if lo and hi:s=butter(order,[lo,hi],'bandpass',fs=RATE,output='sos')
    elif lo:s=butter(order,lo,'highpass',fs=RATE,output='sos')
    else:s=butter(order,hi,'lowpass',fs=RATE,output='sos')
    return sosfilt(s,x)

class Song:
    """A stretch of beats to put things on. Whatever rings past the end comes round to the start."""
    def __init__(self,beats,loop=True):self.n=seconds(beats);self.loop=loop;self.dry=np.zeros((self.n,2));self.pump=np.zeros((self.n,2));self.wet=np.zeros((self.n,2));self.kicks=[]
    def put(self,x,beat,gain=1.,pan=0.,room=0.,duck=False):
        at=seconds(beat);l,r=np.cos((pan+1)*np.pi/4),np.sin((pan+1)*np.pi/4);to=self.pump if duck else self.dry
        y=np.stack([x*l,x*r],1)*gain*1.2
        while len(y):
            if at>=self.n:
                if not self.loop:return
                at%=self.n
            k=min(len(y),self.n-at);to[at:at+k]+=y[:k]
            if room:self.wet[at:at+k]+=y[:k]*room
            y=y[k:];at+=k
    def mix(self):
        # Everything soft breathes with the kick.
        g=np.ones(self.n);w=seconds(.9);dip=1-.72*np.exp(-np.arange(w)/(.085*RATE))
        for b in self.kicks:
            a=seconds(b)
            for i,v in ((a,dip),):
                k=min(w,self.n-i);g[i:i+k]=np.minimum(g[i:i+k],v[:k])
                if k<w and self.loop:g[:w-k]=np.minimum(g[:w-k],v[k:])
        x=self.dry+self.pump*g[:,None]
        # A little clearing among some trees.
        ring=int(1.1*RATE);ir=dice.standard_normal((ring,2))*np.exp(-np.arange(ring)/(.24*RATE))[:,None];ir=np.stack([band(ir[:,c],300,5200) for c in (0,1)],1);ir/=np.sqrt((ir**2).sum(0))
        n=self.n+ring if not self.loop else self.n
        for c in (0,1):
            if self.loop:
                pad=np.zeros(self.n);np.add.at(pad,np.arange(ring)%self.n,ir[:,c]);y=np.fft.irfft(np.fft.rfft(self.wet[:,c])*np.fft.rfft(pad),self.n)
            else:y=np.fft.irfft(np.fft.rfft(self.wet[:,c],n)*np.fft.rfft(ir[:,c],n),n)[:self.n]
            x[:,c]+=y
        return x

# --- What it is played on --------------------------------------------------
def kick(big=1.):
    t=time(.34);f=46+150*np.exp(-t/.022);x=np.sin(2*np.pi*np.cumsum(f)/RATE)*np.exp(-t/.13);x+=.25*band(dice.standard_normal(len(t)),1500)*np.exp(-t/.004);return fade(np.tanh(x*2.1*big)*.8)
def clap():
    t=time(.22);x=np.zeros(len(t));w=band(dice.standard_normal(len(t)),900,4200)
    for d,a in ((0,.7),(.011,.8),(.023,1.)):
        k=int(d*RATE);x[k:]+=a*(w[:len(t)-k])*np.exp(-t[:len(t)-k]/(.007 if d<.02 else .075))
    return fade(x*1.5)
def shaker(long=.045,hi=5200):
    t=time(.12);x=band(dice.standard_normal(len(t)),hi);return fade(x*np.minimum(1,t/.012)*np.exp(-t/long)*.5)
def hat(open_=False):
    t=time(.22 if open_ else .06);return fade(band(dice.standard_normal(len(t)),7200)*np.exp(-t/(.075 if open_ else .016))*.55)
def conga(f,slap=0.):
    t=time(.32);x=np.sin(2*np.pi*np.cumsum(f*(1+.28*np.exp(-t/.018)))/RATE)*np.exp(-t/(.10-.05*slap));x+=.35*np.sin(2*np.pi*f*1.58*t)*np.exp(-t/.035)+(.10+.5*slap)*band(dice.standard_normal(len(t)),900,3800)*np.exp(-t/.012);return fade(x*.8)
def wood(f=880):
    t=time(.09);return fade((np.sin(2*np.pi*f*t)+.5*np.sin(2*np.pi*f*1.51*t))*np.exp(-t/.016)*.6)
def cowbell():
    t=time(.18);x=sum(np.sign(np.sin(2*np.pi*f*t)) for f in (587,845));return fade(band(x,500,3400)*np.exp(-t/.05)*.35)
def marimba(n,hard=1.):
    f=note(n);t=time(.62);x=np.sin(2*np.pi*f*t)*np.exp(-t/.21)+.42*hard*np.sin(2*np.pi*f*3.93*t)*np.exp(-t/.045)+.14*hard*np.sin(2*np.pi*f*9.2*t)*np.exp(-t/.014);return fade(x*.7,.0015,.03)
def pluck(n,beats=.5,open_=1.):
    """Bright and a bit rude, like a small brass band made of rubber."""
    f=note(n);t=time(beats*BEAT+.05);x=np.zeros(len(t))
    for d in (-.006,.0,.007):
        for h in range(1,22):
            if f*h*(1+d)<15000:x+=np.sin(2*np.pi*f*h*(1+d)*t+h*d*900)/h*np.exp(-t*h*.55/open_)
    return fade(np.tanh(x*.75)*np.minimum(1,(beats*BEAT-t)/.02+1).clip(0,1),.002,.04)*.5
def bass(n,beats,slide=0,growl=1.):
    f=note(n)*2**(slide/12*np.exp(-time(beats*BEAT)/.035));t=time(beats*BEAT);p=2*np.pi*np.cumsum(f)/RATE
    x=np.sin(p)+growl*.45*np.tanh(3*np.sin(p*2+1.2*np.sin(p)))*np.exp(-t/.16)+.18*np.sin(p*3);return fade(np.tanh(x*1.35)*.8,.003,.018)
def pad(ns,beats):
    t=time(beats*BEAT);x=np.zeros(len(t))
    for n in ns:
        for d in (-.004,.003):
            f=note(n)*(1+d);x+=sum(np.sin(2*np.pi*f*h*t+h*n)/h**1.7 for h in range(1,7))
    return fade(x*.09,.12,.12)
def hoot(n=76,up=7,long=.16):
    """Hoo! One breath through round lips, up and over."""
    t=time(long);u=t/long;f=note(n)*2**((up*np.sin(np.pi*u**.7)-2*u)/12);p=2*np.pi*np.cumsum(f)/RATE;x=(np.sin(p)+.32*np.sin(2*p)+.10*np.sin(3*p))*np.sin(np.pi*u)**.7;return fade(x+.05*band(dice.standard_normal(len(t)),800,2500)*np.sin(np.pi*u),.01,.03)*.55
def eek(n=88,long=.13,wob=26):
    t=time(long);u=t/long;f=note(n)*2**((5*np.sin(np.pi*u)+1.1*np.sin(2*np.pi*wob*t))/12);p=2*np.pi*np.cumsum(f)/RATE;x=np.tanh(1.7*(np.sin(p)+.5*np.sin(2*p)+.35*np.sin(3*p)))*np.sin(np.pi*u)**.5;return fade(band(x,900,7500),.006,.02)*.34
def riser(beats):
    n=seconds(beats);u=np.linspace(0,1,n);x=dice.standard_normal(n);out=np.zeros(n);step=2048
    for i in range(0,n,step):
        f=400*(16**u[i]);out[i:i+step]=band(x[max(0,i-512):i+step],f*.7,min(f*1.5,16000))[-min(step,n-i):]
    t=np.arange(n)/RATE;return fade(out*u**1.6*.55+.12*u*np.sin(2*np.pi*np.cumsum(220*(4**u))/RATE),.05,.004)
def crash():
    t=time(2.);x=band(dice.standard_normal(len(t)),3800)*np.exp(-t/.5);return fade(x*.5,.001,.2)
def boom():
    t=time(1.1);return fade(np.sin(2*np.pi*np.cumsum(38+70*np.exp(-t/.06))/RATE)*np.exp(-t/.33),.002,.1)

# --- The tune. A major, because they are happy ---------------------------------
A=69                                                # the A above middle C
CHORDS=[(57,(69,73,76)),(54,(66,69,73)),(50,(66,69,74)),(52,(68,71,76))]      # A  F#m  D  E
# (beat, note or none, how long), over four bars. A question, the same question, a cheeky answer.
HOOK=[(0,76,.5),(.75,76,.25),(1.5,78,.5),(2,76,.5),(2.75,73,.25),(3.5,69,.5),
      (4,73,.5),(4.75,73,.25),(5.5,76,.5),(6,73,.5),(6.75,71,.25),(7.5,69,.5),
      (8,74,.5),(8.75,74,.25),(9.5,78,.5),(10,81,.5),(10.75,78,.25),(11.5,74,.5),
      (12,76,.25),(12.5,78,.25),(13,80,.25),(13.5,76,.25),(14,83,.75),(15,80,.25),(15.5,76,.25)]

def percussion(s,b0,bars,busy=0):
    for bar in range(bars):
        b=b0+bar*4
        for i in range(16):s.put(shaker(.035 if i%4 else .055),b+i*.25+(.02 if i%2 else 0),(.16,.09,.13,.09)[i%4]*(2.6 if busy else 1.7),.35)
        for at,f,g,sl in ((0,196,.5,0),(.75,294,.35,.6),(1.5,294,.5,.2),(2.5,196,.5,0),(3,247,.4,.3),(3.5,294,.5,.2)):s.put(conga(f,sl),b+at,g*.62,-.35,.18)
        if busy:
            for at in (1.25,2.25,3.75):s.put(conga(330,.8),b+at,.24,-.2,.2)

def before(bars=8):
    s=Song(bars*4)
    percussion(s,0,bars)
    for bar in range(bars):
        b=bar*4;root,ch=CHORDS[bar%4]
        for i in range(4):s.put(kick(.8)*.8,b+i,.42);s.kicks.append(b+i)
        for i in (1,3):s.put(clap(),b+i,.10,.1,.55)
        for at,k in ((0,0),(.5,1),(1.,2),(1.5,1),(2.25,2),(2.75,0),(3.5,1)):s.put(marimba(ch[k],.7),b+at,.30,(-.3,.0,.3)[k],.25)
        s.put(bass(root-12,.9,0,.15),b,.34,0,0,True);s.put(bass(root-12,.4,0,.15),b+1.5,.28,0,0,True);s.put(bass(root-5,.4,0,.15),b+2.5,.26,0,0,True)
        s.put(pad(ch,4),b,.5,0,.4,True)
        if bar%2:s.put(wood(988),b+3.25,.2,.5,.3);s.put(wood(784),b+3.5,.2,.5,.3)
        if bar%4==3:s.put(hoot(74),b+2,.20,-.6,.8);s.put(hoot(78),b+2.5,.22,.6,.8)
    return s.mix()

def drop():
    """Four bars. The hats and the hoots pile up, everything stops, and then."""
    s=Song(16,False);percussion(s,0,3)
    for i in range(12):s.put(kick(.8)*.8,i,.42);s.kicks.append(i)
    hits=[i*.5 for i in range(8,16)]+[8+i*.25 for i in range(16)]+[12+i*.125 for i in range(20)]
    for h in hits:s.put(clap(),h,.10+.22*h/15,.1*np.sin(h*3),.3)
    for i,h in enumerate((0,1,2,3,4,4.5,5,5.5,6,6.5,7,7.5)):s.put(marimba(A+(0,4,7,12)[i%4],.9),h,.30,0,.3)
    for i in range(26):s.put(pluck(A-12+i//2,.25,.5+i/26),8+i*.25,.10+.12*i/26,0,.3)
    s.put(riser(14.5),0,.5,0,.2)
    for i in range(8):s.put(hoot(72+i,6,.15),10+i*.5,.20+.02*i,(-.6,.6)[i%2],.6)
    # One and a half beats of nothing, in which somebody says something.
    s.put(eek(86,.30,18),14.75,.62,0,.7)
    return s.mix()

def after(bars=16):
    s=Song(bars*4)
    percussion(s,0,bars,1)
    for bar in range(bars):
        b=bar*4;root,ch=CHORDS[bar%4];part=bar//4
        for i in range(4):
            s.put(kick(1.1),b+i,.60);s.kicks.append(b+i);s.put(hat(True),b+i+.5,.62,.2)
        if bar%4==3:s.put(kick(1.1),b+3.5,.4)
        for i in (1,3):s.put(clap(),b+i,.62,0,.25)
        # The bass talks back.
        line=((0,0,.5,0),(.75,0,.25,0),(1.25,12,.25,0),(1.75,0,.25,0),(2,0,.5,12),(2.75,7,.25,0),(3.25,12,.25,0),(3.5,7,.5,-5)) if part%2==0 else ((0,0,.75,12),(1,12,.25,0),(1.5,0,.25,0),(1.75,7,.25,0),(2,0,.5,0),(2.5,12,.25,0),(3,7,.25,0),(3.25,12,.25,0),(3.5,0,.5,12))
        for at,up,long,sl in line:s.put(bass(root-24+up,long,sl),b+at,.27,0,0,True)
        for at in (.5,1.5,2.5,3.5):
            for n in ch:s.put(pluck(n,.22,.55),b+at,.19,(-.4,.4)[int(at)%2],.25,True)
        if bar%8 in (3,7):
            for i,(at,n) in enumerate(((2,76),(2.25,78),(2.5,81),(3,78),(3.25,81),(3.5,85))):s.put(hoot(n,5,.13),b+at,.55,(-.6,.6)[i%2],.5)
        if bar%4==1:s.put(eek(90),b+3.5,.34,.55,.5);s.put(eek(93),b+3.75,.30,-.55,.5)
        if part in (1,3):
            for i in range(8):s.put(cowbell(),b+i*.5,(.26,.15)[i%2],.45,.1)
    for rep in range(bars//4):
        for at,n,long in HOOK:
            b=rep*16+at
            if rep!=2:s.put(pluck(n,long,1.),b,.62,-.08,.30,True);s.put(pluck(n+12,long*.8,.6),b,.24,.2,.4,True)
            s.put(marimba(n+(12 if rep==2 else 0),1.),b,.62 if rep==2 else .38,.15,.30)
            if rep==3:s.put(marimba(n-5 if n-5 in (64,66,68,69,71,73,74,76,78) else n-3 if n-3 in (64,66,68,69,71,73,74,76,78) else n-4,1.),b,.32,-.35,.3)
    s.put(crash(),0,.42,0,.4);s.put(crash(),32,.30,.2,.4);s.put(boom(),0,.6)
    return s.mix()

# --- Who is talking. Real words, for those who speak it ---------------------------
VOICES={'hero':(82,.105,.9,16),'lady':(90,.085,1.15,24),'rival':(74,.150,.7,9)}    # how high, how long, how lively, how much wobble
def chatter(who,take):
    n,long,life,wob=VOICES[who];mine=np.random.default_rng([ord(c) for c in who]+[take]);out=np.zeros(int(1.6*RATE));at=.02
    for i in range(4+take):
        up=mine.integers(-3,5)*life+(3 if i==0 else -2 if i==3+take else 0);l=long*mine.uniform(.75,1.7)
        x=hoot(n-10+up,6*life,l*1.5)*1.1 if mine.random()<(.55 if who=='rival' else .3) else eek(n+up,l,wob)
        k=int(at*RATE);out[k:k+len(x)]+=x[:len(out)-k];at+=l*mine.uniform(.8,1.25)+(.07 if mine.random()<.3 else 0)
        if at>1.25:break
    return out[:int((at+.15)*RATE)]
def crowd(kind):
    s=Song(8,False);mine=np.random.default_rng(len(kind))
    if kind=='gasp':
        for i in range(16):s.put(hoot(mine.integers(66,78),9,mine.uniform(.35,.6)),mine.uniform(0,.35),.22,mine.uniform(-.8,.8),.5)
    if kind=='cheer':
        for i in range(70):
            b=6.4*mine.random()**1.7;n=mine.integers(80,96);s.put(eek(n,mine.uniform(.10,.24),mine.uniform(12,30)) if mine.random()<.65 else hoot(n-14,8,mine.uniform(.14,.3)),b,.26*(1-b/9),mine.uniform(-.9,.9),.4)
        for i in range(60):s.put(clap(),6.5*mine.random(),.10,mine.uniform(-.9,.9),.3)
    if kind=='polite':
        for i in range(26):s.put(clap(),5*mine.random(),.09,mine.uniform(-.9,.9),.35)
        s.put(hoot(70,3,.3),2.6,.12,.5,.5)
    if kind=='tada':
        for i,n in enumerate((69,73,76,81)):s.put(marimba(n,1.),i*.125,.5,0,.4);s.put(pluck(n,.5,1.),i*.125,.3,0,.3)
    return s.mix()

# --- Fireworks ----------------------------------------------------------------
def firework(take):
    """A bang a little way off, and its echo off the houses. The second one crackles, the third is the whistle going up."""
    mine=np.random.default_rng(40+take);n=int((2.6 if take<2 else 1.5)*RATE);t=np.arange(n)/RATE
    if take==2:
        f=700+1500*np.clip(t/1.25,0,1)**.7;out=np.sin(2*np.pi*np.cumsum(f)/RATE+1.5*np.sin(2*np.pi*31*t))*np.clip(t*30,0,1)*np.exp(-t*1.4)*np.clip((1.3-t)*8,0,1)*.16
        return out+band(mine.standard_normal(n),900)*np.exp(-t*2)*.05
    noise=mine.standard_normal(n);dull=np.convolve(noise,np.ones(90)/90,'same')*6;out=dull*np.exp(-t*7)+np.sin(2*np.pi*(52*t+6*np.exp(-t*18)))*np.exp(-t*9)*1.1+noise*np.exp(-t*60)*.35
    for gap,much in ((.19,.32),(.37,.20),(.66,.10)):k=int(gap*RATE);out[k:]+=dull[:-k]*np.exp(-t[:-k]*5)*much
    if take==1:
        for i in range(90):
            k=int(RATE*mine.uniform(.28,1.9));l=int(.012*RATE);out[k:k+l]+=(mine.standard_normal(l)*np.linspace(1,0,l)**2*mine.uniform(.1,.4))[:len(out)-k]
    return out*np.clip((t[-1]-t)*4,0,1)*.8

def bell():
    """One stroke of a bell half a metre across. The hum is an octave down and goes on longest."""
    n=int(4.5*RATE);t=np.arange(n)/RATE;out=np.zeros(n)
    for much,times,dies in ((.32,.5,.75),(.55,1.,1.3),(.42,1.19,1.7),(.24,1.5,2.4),(.36,2.,2.6),(.16,2.52,4.),(.14,3.01,5.),(.10,4.1,7.),(.06,5.4,10.)):
        for off in (-.0011,.0011):out+=.5*much*np.sin(2*np.pi*523*times*(1+off)*t)*np.exp(-t*dies)
    hit=np.random.default_rng(7).standard_normal(n)*np.exp(-t*130)*.25
    return (out+hit)*np.clip(t*900,0,1)*np.clip((t[-1]-t)*2,0,1)*.55

def master(x,level):
    x=np.stack([band(x[:,c],28) for c in (0,1)],1);x=np.tanh(x*level*1.15)/1.05;return x
def save(name,x):
    x=(np.clip(x,-1,1)*32767).astype('<i2');OUT.mkdir(parents=True,exist_ok=True)
    with tempfile.NamedTemporaryFile(suffix='.raw') as f:
        f.write(x.tobytes());f.flush()
        subprocess.run(['ffmpeg','-loglevel','error','-y','-f','s16le','-ar',str(RATE),'-ac','2','-i',f.name,'-c:a','libvorbis','-q:a','4','-map_metadata','-1','-fflags','+bitexact','-flags:a','+bitexact','-serial_offset','1',str(OUT/(name+'.ogg'))],check=True)
    print(name,round(len(x)/RATE,3),'seconds, peak',round(float(np.abs(x).max()/32767),2),'loudness',round(20*np.log10(float(np.sqrt((x/32768.)**2).mean())+1e-9),1))

def chime():
    """Only the bing and the bong, for an announcement by somebody who is allowed."""
    n=int(RATE*1.9);y=np.zeros(n);t=np.arange(n)/RATE
    for at,f in ((0.,659.3),(.55,523.3)):
        q=t>=at;u=t[q]-at;y[q]+=.34*np.exp(-u*2.6)*(np.sin(np.pi*2*f*u)+.35*np.sin(np.pi*2*f*2*u)+.12*np.sin(np.pi*2*f*3.01*u))*np.minimum(1,u*200)
    Y=np.fft.rfft(y);f=np.fft.rfftfreq(n,1/RATE);Y*=1/(1+(320/np.maximum(f,1))**4)/(1+(f/3300)**6);y=np.fft.irfft(Y,n)*np.clip((1.9-t)/.3,0,1);return y/np.abs(y).max()*.7
def tannoy():
    """Bing, bong, somebody who should not be at the microphone, and a squeal."""
    n=int(RATE*5.2);y=np.zeros(n);t=np.arange(n)/RATE
    for at,f in ((0.,659.3),(.55,523.3)):
        q=t>=at;u=t[q]-at;y[q]+=.34*np.exp(-u*2.2)*(np.sin(np.pi*2*f*u)+.35*np.sin(np.pi*2*f*2*u)+.12*np.sin(np.pi*2*f*3.01*u))*np.minimum(1,u*200)
    at=int(RATE*1.45)
    for take,who in ((0,'hero'),(1,'hero'),(2,'hero')):
        v=chatter(who,take);v=v/max(1e-9,np.abs(v).max());m=min(len(v),n-at)
        if m<=0:break
        y[at:at+m]+=v[:m]*.55;at+=int(len(v)*.9)
    # Through a very small speaker a long way up.
    Y=np.fft.rfft(y);f=np.fft.rfftfreq(n,1/RATE);Y*=1/(1+(320/np.maximum(f,1))**4)/(1+(f/3300)**6);y=np.tanh(np.fft.irfft(Y,n)*2.2)*.6
    u=np.clip((t-4.0)/.5,0,1)*np.clip((5.0-t)/.25,0,1);y+=.16*u*np.sin(np.pi*2*(1900*t+130*np.maximum(0,t-4.)**2))
    for d,g in ((.17,.22),(.31,.12)):k=int(RATE*d);y[k:]+=g*y[:-k]
    return y/np.abs(y).max()*.8

if __name__=='__main__':
    save('before',master(before(),1.15));save('drop',master(drop(),1.2));save('after',master(after(),1.05))
    for who in VOICES:
        for take in range(3):y=chatter(who,take);save('%s_%d'%(who,take+1),master(np.stack([y,y],1),1.2))
    for kind in ('gasp','cheer','polite','tada'):save(kind,master(crowd(kind),1.3))
    y=bell();save('bell',master(np.stack([y,y],1),1.))
    y=chime();save('chime',master(np.stack([y,y],1),1.))
    y=tannoy();save('tannoy',master(np.stack([y,y],1),1.))
    for take,name in enumerate(('bang_1','bang_2','whistle')):y=firework(take);save(name,master(np.stack([y,y],1),1.))
