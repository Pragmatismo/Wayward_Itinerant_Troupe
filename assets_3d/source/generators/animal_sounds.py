"""What the animals sound like: barks, a howl, a squeaky toy, a peacock, parrots that have picked things up, a snake, and everything in a farmyard.

Made from a buzz at a pitch that slides about, put through a throat. A species file says which
goes with which clip, and a clip says on which frames.
"""
import math
import sys
import subprocess
import numpy as np
from animal_kit import OUT

RATE=32000
rng=np.random.default_rng(12)

def line(points,n):
    """Straight from one [share of the way, value] to the next, with the corners taken off."""
    x=np.linspace(0,1,n);y=np.interp(x,[p[0] for p in points],[p[1] for p in points]);k=max(3,int(.012*RATE));w=np.hanning(k);w/=w.sum()
    return np.convolve(np.pad(y,k,'edge'),w,'same')[k:-k]

def voice(long,pitch,loud,throat,rough=0,air=.05,bright=1.1,shake=(0,0)):
    """throat: [(frequency, width, how much)], and each may be a list of points instead of a number."""
    n=int(long*RATE);t=np.arange(n)/RATE;f=line(pitch,n);f=f*(1+shake[1]*np.sin(math.tau*shake[0]*t))
    if rough:
        g=np.interp(np.arange(n),np.arange(0,n+400,400),rng.normal(0,1,(n+400)//400+1)[:len(np.arange(0,n+400,400))]);f=f*(1+rough*g)
    phase=np.cumsum(f)/RATE*math.tau;out=np.zeros(n);forms=[(line(c,n) if isinstance(c,list) else c,w,a) for c,w,a in throat]
    for h in range(1,60):
        at=f*h
        if at.min()>RATE*.46:break
        gain=sum(a*np.exp(-((at-c)/w)**2) for c,w,a in forms)+.02;out+=np.sin(phase*h+h*1.3)*gain/h**bright*(at<RATE*.46)
    hiss=rng.normal(0,1,n);hiss=np.convolve(hiss,np.hanning(9)/4,'same');out+=hiss*air*np.abs(out).max()
    if rough:out*=1+.35*np.sign(np.sin(phase*.5))*min(1,rough*18)
    return out*line(loud,n)

def room(x,much=.18,long=.5):
    """A bit of garden round it."""
    n=int(long*RATE);tail=rng.normal(0,1,n)*np.exp(-np.arange(n)/RATE*11);tail=np.convolve(tail,np.hanning(15)/6,'same');k=len(x)+n;w=np.fft.irfft(np.fft.rfft(x,k)*np.fft.rfft(tail,k),k);w/=max(1e-9,np.abs(w).max());y=np.concatenate([x,np.zeros(n)]);return y+w*much*np.abs(x).max()

def save(name,x,peak=.9):
    folder=OUT/'sounds';folder.mkdir(exist_ok=True);x=np.tanh(x/np.abs(x).max()*1.5);x=x/np.abs(x).max()*peak;x[-400:]*=np.linspace(1,0,400)
    subprocess.run(['ffmpeg','-y','-loglevel','error','-f','s16le','-ar',str(RATE),'-ac','1','-i','-','-c:a','libvorbis','-q:a','4','-map_metadata','-1','-fflags','+bitexact','-flags:a','+bitexact','-serial_offset','1',str(folder/(name+'.ogg'))],input=(x*32000).astype('<i2').tobytes(),check=True);print(name,round(len(x)/RATE,2),'s')

def peacock():
    # May, up through the roof, and down again a good deal more slowly.
    for k,(top,long) in enumerate(((1.,.86),(1.09,1.02))):
        p=[(0,520*top),(.10,640*top),(.20,720*top),(.30,1120*top),(.42,1230*top),(.62,1120*top),(.85,860*top),(1,700*top)]
        x=voice(long,p,[(0,0),(.03,.5),(.16,.62),(.24,.42),(.32,1),(.62,.95),(.88,.45),(1,0)],[([(0,1500),(.22,1300),(.40,2300),(.7,2000),(1,1500)],620,1.),([(0,2900),(.4,3500),(1,2900)],700,.62),(900,380,.7)],rough=.006,air=.03,bright=.62,shake=(27,.010))
        save('peacock_%d'%(k+1),room(x,.34,.9))
    x=voice(.16,[(0,520),(.4,700),(1,460)],[(0,0),(.1,1),(.6,.7),(1,0)],[(1300,500,1),(2700,600,.4)],rough=.012,air=.12,bright=.7);y=np.concatenate([np.concatenate([x*(1-.12*i),np.zeros(int(.07*RATE))]) for i in range(4)]);save('peahen',room(y,.2),.6)
    # Two hundred quills shaken at once.
    n=int(1.6*RATE);t=np.arange(n)/RATE;h=rng.normal(0,1,n);h=h-np.convolve(h,np.hanning(23)/11,'same');beat=.5+.5*np.sign(np.sin(math.tau*25*t+.6*np.sin(math.tau*3*t)));save('rattle',h*(.25+beat)*np.clip(t*9,0,1)*np.clip((t[-1]-t)*5,0,1),.42)

def corgi():
    # A much bigger dog's bark, in a small dog.
    for k,(f,long) in enumerate(((1.,.19),(1.10,.17),(.92,.24))):
        x=voice(long,[(0,330*f),(.14,620*f),(.35,560*f),(1,300*f)],[(0,0),(.04,1),(.35,.85),(.7,.30),(1,0)],[([(0,700),(.2,1250),(1,700)],420,1.),(2500,600,.45),(480,260,.8)],rough=.020,air=.22,bright=.72);save('bark_%d'%(k+1),room(x,.22,.35),.85)
    x=voice(.15,[(0,900),(.35,1350),(1,820)],[(0,0),(.12,1),(.5,.7),(1,0)],[(1400,600,1),(3000,700,.4)],air=.08);save('yip',room(x,.15,.25),.6)
    x=voice(.62,[(0,980),(.3,1180),(.7,900),(1,760)],[(0,0),(.15,.8),(.6,1),(1,0)],[(1100,500,1),(2600,500,.2)],air=.05,shake=(7,.03));save('whine',room(x,.15,.3),.45)
    x=voice(2.1,[(0,330),(.16,520),(.30,640),(.62,615),(.85,520),(1,400)],[(0,0),(.08,.5),(.25,1),(.75,.8),(1,0)],[([(0,500),(.3,820),(1,560)],320,1.),(1700,500,.28)],air=.05,bright=1.0,shake=(5.2,.016));save('howl',room(x,.4,1.1),.7)

def toy():
    a=voice(.14,[(0,1500),(.4,2300),(1,2050)],[(0,0),(.1,1),(.8,.8),(1,0)],[(2200,900,1),(4200,900,.5)],air=.12,bright=.6);b=voice(.18,[(0,1900),(1,1250)],[(0,0),(.1,.8),(1,0)],[(1800,800,1),(3900,900,.4)],air=.2,bright=.6);save('squeak',np.concatenate([a,np.zeros(int(.05*RATE)),b]),.55)

def parrot():
    for k,(f,long) in enumerate(((1.,.42),(1.16,.34),(.88,.52))):
        x=voice(long,[(0,900*f),(.12,1700*f),(.45,1900*f),(.8,1350*f),(1,800*f)],[(0,0),(.05,1),(.6,.9),(1,0)],[([(0,1800),(.4,2900),(1,1900)],900,1.),(4300,1200,.7)],rough=.055,air=.30,bright=.42,shake=(38,.05));save('squawk_%d'%(k+1),room(x,.26,.5),.8)
    # Hello. It has been saying it since 1974.
    x=voice(.62,[(0,640),(.18,820),(.42,700),(.62,760),(1,470)],[(0,0),(.06,.5),(.20,1),(.42,.45),(.55,1),(.85,.7),(1,0)],[([(0,600),(.25,720),(.42,430),(.62,600),(1,480)],170,1.),([(0,2000),(.25,2250),(.42,1350),(.62,1050),(1,880)],260,.95),(3300,420,.35)],rough=.014,air=.10,bright=.45,shake=(31,.02));save('hello',room(x,.2,.3),.7)
    # And what the builders taught it.
    n=int(.98*RATE);f=line([(0,1050),(.10,1250),(.28,2350),(.36,2400),(.44,1500),(.50,1480),(.66,2250),(.78,1900),(1,980)],n);a=line([(0,0),(.05,.8),(.34,1),(.38,0),(.45,0),(.49,.9),(.8,1),(1,0)],n);save('wolf_whistle',room(np.sin(np.cumsum(f)/RATE*math.tau)*a,.3,.5),.6)
    # A budgie is the same thing, a long way off and very pleased.
    bits=[]
    for i in range(7):f=rng.uniform(2600,4200);m=int(rng.uniform(.045,.10)*RATE);t=np.arange(m)/RATE;bits+=[np.sin(math.tau*(f*t+rng.uniform(-9000,9000)*t*t))*np.hanning(m),np.zeros(int(rng.uniform(.02,.07)*RATE))]
    save('chirrup',np.concatenate(bits),.45)

def snake():
    n=int(1.5*RATE);h=rng.normal(0,1,n);h=h-np.convolve(h,np.hanning(13)/6,'same');t=np.arange(n)/n;save('hiss',h*line([(0,0),(.08,1),(.5,.7),(.7,.9),(1,0)],n)*(1+.25*np.sin(t*190)),.5)

def macaque():
    # Snake.
    for k,f in enumerate((1.,1.12)):
        x=voice(.66,[(0,1100*f),(.12,2100*f),(.5,2350*f),(.8,1900*f),(1,1000*f)],[(0,0),(.04,1),(.75,.95),(1,0)],[([(0,1500),(.3,2600),(1,1700)],900,1.),(4200,1300,.6)],rough=.035,air=.16,bright=.45,shake=(17,.06));save('shriek_%d'%(k+1),room(x,.3,.6),.75)

def farm():
    # Starts at the top and shakes all the way down.
    for k,f in enumerate((1.,1.12)):
        x=voice(1.75,[(0,620*f),(.08,980*f),(.22,1050*f),(.45,860*f),(.70,620*f),(1,330*f)],[(0,0),(.05,.8),(.25,1),(.6,.75),(.85,.45),(1,0)],[([(0,900),(.2,1500),(1,800)],520,1.),([(0,2400),(.3,2900),(1,1900)],700,.5),(480,260,.5)],rough=.010,air=.14,bright=.75,shake=(11,.085));save('neigh_%d'%(k+1),room(x,.24,.7),.85)
    n=int(.75*RATE);t=np.arange(n)/RATE;h=rng.normal(0,1,n);h=np.convolve(h,np.hanning(31)/15,'same');save('snort',h*(.35+.65*(.5+.5*np.sin(math.tau*(26*t-7*t*t))))*line([(0,0),(.05,1),(.3,.8),(.5,.25),(.62,.6),(1,0)],n),.6)
    # An open gate with a cow behind it.
    for k,(f,long) in enumerate(((1.,1.7),(.88,2.1),(1.16,1.3))):
        x=voice(long,[(0,118*f),(.12,132*f),(.30,168*f),(.72,176*f),(1,120*f)],[(0,0),(.08,.55),(.28,.9),(.5,1),(.82,.8),(1,0)],[([(0,230),(.16,260),(.34,640),(.75,600),(1,300)],230,1.),([(0,900),(.34,1150),(1,800)],300,.42),(2500,500,.07)],rough=.008,air=.035,bright=.78);save('moo_%d'%(k+1),room(x,.22,.6),.85)
    for k,(f,long) in enumerate(((1.,.85),(1.22,.7),(.84,1.05))):
        x=voice(long,[(0,300*f),(.15,345*f),(.6,330*f),(1,270*f)],[(0,0),(.06,.9),(.5,1),(.85,.6),(1,0)],[([(0,500),(.15,820),(1,720)],300,1.),(1750,420,.65),(2900,600,.25)],rough=.012,air=.09,bright=.62,shake=(8.5,.055));x*=1-.42*(.5+.5*np.sin(np.arange(len(x))/RATE*math.tau*8.5));save('baa_%d'%(k+1),room(x,.2,.4),.75)
    for k,(f,long) in enumerate(((1.,.17),(1.13,.15),(.90,.20))):
        x=voice(long,[(0,260*f),(.14,520*f),(.35,460*f),(1,230*f)],[(0,0),(.04,1),(.3,.85),(.65,.28),(1,0)],[([(0,600),(.2,1080),(1,600)],380,1.),(2300,600,.5),(400,230,.8)],rough=.024,air=.26,bright=.68);save('collie_%d'%(k+1),room(x,.2,.35),.9)
    # Two fingers and forty years of practice.
    for name,long,p in (('come_by',.95,[(0,1900),(.18,2500),(.42,2450),(.50,1700),(.62,2600),(1,2350)]),('away_to_me',1.05,[(0,2500),(.25,2450),(.36,1750),(.55,1700),(.68,2300),(1,2750)]),('walk_on',.8,[(0,2100),(.38,2120),(.5,2100),(1,2080)])):
        n=int(long*RATE);f=line(p,n);a=line([(0,0),(.04,1),(.40,.9),(.46,.05),(.52,.9),(.92,.8),(1,0)],n);save(name,room((np.sin(np.cumsum(f)/RATE*math.tau)+.12*np.sin(2*np.cumsum(f)/RATE*math.tau)+rng.normal(0,.05,n))*a,.3,.7),.6)
    # A bell made out of a tin.
    for k,f in enumerate((1.,1.06)):
        n=int(.55*RATE);t=np.arange(n)/RATE;save('clonk_%d'%(k+1),room(sum(a*np.sin(math.tau*q*f*t)*np.exp(-t*d) for q,a,d in ((612,1.,11),(1090,.7,15),(1475,.42,20),(2310,.3,28),(3300,.16,40)))+rng.normal(0,.3,n)*np.exp(-t*240),.14,.25),.5)

def duck():
    # Nearly always at something.
    for k,(f,n) in enumerate(((1.,4),(1.14,2),(.90,6))):
        bits=[]
        for i in range(n):g=f*(1.08-.05*i);bits+=[voice(.15-.008*i,[(0,210*g),(.25,255*g),(1,190*g)],[(0,0),(.08,1),(.55,.8),(1,0)],[([(0,900),(.3,1350),(1,950)],420,1.),(2500,600,.6)],rough=.045,air=.18,bright=.55,shake=(60,.05))*(1-.10*i),np.zeros(int(.05*RATE))]
        save('quack_%d'%(k+1),room(np.concatenate(bits),.2,.35),.8)
    bits=[]
    for i in range(3):m=int(.075*RATE);t=np.arange(m)/RATE;bits+=[np.sin(math.tau*(3300*t+5200*t*t))*np.hanning(m),np.zeros(int((.10+.03*i)*RATE))]
    save('cheep',np.concatenate(bits),.4)

if __name__=='__main__':
    if 'duck' in sys.argv[1:]:duck();sys.exit()
    peacock();corgi();toy();parrot();snake();macaque();farm();duck()
