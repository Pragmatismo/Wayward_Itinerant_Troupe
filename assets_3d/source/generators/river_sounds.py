"""What a river sounds like with people in it: splashes, a rubber ring being landed on, a whistle, and the water getting on with it.

They go with the animals', in animals/sounds, because that is where anything that makes a noise looks.
"""
import math
import numpy as np
from animal_sounds import RATE,line,room,save

def soft(x,k):w=np.hanning(k);return np.convolve(x,w/w.sum(),'same')
def splash(seed,long,body,low):
    """A slap, a hole, and everything that was in the hole coming back down."""
    g=np.random.default_rng(seed);n=int(long*RATE);t=np.arange(n)/RATE;h=g.normal(0,1,n)
    slap=(h-soft(h,9))*np.exp(-t*34)*.9;wash=soft(h,7)*np.clip(t*22,0,1)*np.exp(-t*(5.2/long*.6))*1.5
    out=slap+wash;f=low*(1+.9*np.exp(-t*16));out+=body*np.sin(np.cumsum(f)/RATE*math.tau)*np.exp(-t*12)
    # Drops, each with a note of its own, and fewer as it goes on.
    for _ in range(int(34*long)):
        at=int((g.random()**1.5*.8+.12)*n);m=int(g.uniform(.012,.035)*RATE);q=np.arange(m)/RATE;p=g.uniform(700,2300);d=np.sin(math.tau*(p*q+p*9*q*q))*np.hanning(m)*g.uniform(.05,.26)
        if at+m<n:out[at:at+m]+=d
    return out*np.clip((t[-1]-t)*6,0,1)
def boing(f):
    """Rubber, air, and somebody's dignity."""
    n=int(.34*RATE);t=np.arange(n)/RATE;p=f*(1+.55*np.exp(-t*26)+.05*np.sin(math.tau*13*t)*np.exp(-t*7));x=np.cumsum(p)/RATE*math.tau;g=np.random.default_rng(int(f));return (np.sin(x)+.45*np.sin(2.02*x)+.2*np.sin(3.1*x))*np.exp(-t*11)+soft(g.normal(0,1,n),5)*np.exp(-t*60)*.5
def whistle():
    n=int(.85*RATE);t=np.arange(n)/RATE;pea=.5+.5*np.sign(np.sin(math.tau*34*t+.5*np.sin(math.tau*5*t)));pea=soft(pea,180);a=line([(0,0),(.03,1),(.22,.9),(.25,.05),(.33,.05),(.36,1),(.9,.9),(1,0)],n);f=2350+70*pea;x=np.cumsum(f)/RATE*math.tau;return (np.sin(x)+.18*np.sin(2*x)+.1*np.random.default_rng(3).normal(0,1,n))*a*(.45+.55*pea)
def river():
    """Nine seconds that join on to themselves."""
    g=np.random.default_rng(8);n=9*RATE;h=g.normal(0,1,n);F=np.fft.rfft(h);k=np.fft.rfftfreq(n,1/RATE);F*=np.exp(-((np.log(np.maximum(k,20))-math.log(480))/.85)**2);x=np.fft.irfft(F,n);x/=np.abs(x).max();t=np.arange(n)/RATE
    x*=.55+.18*np.sin(math.tau*t*2/9)+.12*np.sin(math.tau*t*5/9+1)
    for _ in range(210):
        at=int(g.random()*n);m=int(g.uniform(.03,.10)*RATE);q=np.arange(m)/RATE;p=g.uniform(260,900);d=np.sin(math.tau*(p*q+p*3.5*q*q))*np.hanning(m)*g.uniform(.03,.16);i=(at+np.arange(m))%n;x[i]+=d
    return x
def blub():
    """Something large, letting a little air out."""
    g=np.random.default_rng(5);n=int(1.1*RATE);x=np.zeros(n)
    for i in range(9):at=int((.04+.10*i+g.uniform(0,.03))*RATE);m=int(g.uniform(.06,.12)*RATE);q=np.arange(m)/RATE;p=g.uniform(95,210);x[at:at+m]+=np.sin(math.tau*(p*q+p*5*q*q))*np.hanning(m)*(1-.07*i)
    return x

if __name__=='__main__':
    for i,(s,l,b,f) in enumerate(((11,.55,.35,190),(12,.45,.25,230))):save('splash_small_%d'%(i+1),splash(s,l,b,f),.55)
    for i,(s,l,b,f) in enumerate(((21,1.25,1.1,82),(22,1.45,1.2,70),(23,1.1,.9,96))):save('splash_big_%d'%(i+1),room(splash(s,l,b,f),.12,.3),.9)
    for i,f in enumerate((168,196,148)):save('boing_%d'%(i+1),boing(f),.6)
    save('pea_whistle',room(whistle(),.25,.6),.6);save('blub',blub(),.7)
    x=river();x=x/np.abs(x).max();save('river',x,.5)
