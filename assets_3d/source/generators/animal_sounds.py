"""What the animals sound like: barks, a howl, a squeaky toy, and a peacock.

Made from a buzz at a pitch that slides about, put through a throat. A species file says which
goes with which clip, and a clip says on which frames.
"""
import math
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

if __name__=='__main__':peacock();corgi();toy()
