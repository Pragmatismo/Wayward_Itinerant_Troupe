"""A waltz for four people who have met before. Original, in D, thirty-two bars and round again.

Each instrument is its own file and they are all exactly as long as each other, so any of them can stop
and the rest go on without it. runtime/strings.gd plays the ones there is somebody to play.
"""
import math
import subprocess
from pathlib import Path
import numpy as np

OUT=Path(__file__).resolve().parents[2]/'music';RATE=32000;BEAT=60/164;BARS=32;LONG=int(BARS*3*BEAT*RATE)
rng=np.random.default_rng(5)
NOTE={k:i for i,k in enumerate(('C','C#','D','D#','E','F','F#','G','G#','A','A#','B'))};NOTE['Bb']=10
def midi(n):return NOTE[n[:-1]]+12*(int(n[-1])+1)
def hz(m):return 440*2**((m-69)/12)

TUNE='''F#5-2 A5 | D6-2 A5 | G5-2 E5 | C#5-3 | E5-2 G5 | B5-2 G5 | F#5-2 D5 | A4-3 | F#5-2 A5 | C6-2 A5 | B5 D6 B5 | G5-3 | Bb5-2 G5 | A5-2 F#5 | E5 F#5 C#5 | D5-3 |
B5 A#5 B5 | D6-2 B5 | A5 G#5 A5 | C#6-2 A5 | G5 F#5 G5 | B5-2 D6 | A5-3 | F#5-2 A5 | B5-2 A5 | Bb5-2 A5 | A5-2 F#5 | D#5-2 F#5 | G5 F#5 E5 | C#5 E5 G5 | D5-2 A4 | D5-3'''
# Bottom note for the cello, its other note, and two for the middle.
CHORDS=dict(D=('D2','A2','A4','F#4'),A7=('A2','E2','G4','C#4'),D7=('D2','A2','C5','F#4'),G=('G2','D2','B4','D4'),Gm=('G2','D2','Bb4','D4'),Bm=('B2','F#2','B4','D4'),Fsm=('F#2','C#3','A4','C#4'),B7=('B2','F#2','A4','D#4'),Em=('E2','B2','B4','G4'))
BASS='D D A7 A7 A7 A7 D D D D7 G G Gm D A7 D Bm Bm Fsm Fsm G G D D G Gm D B7 Em A7 D D'.split()

def bowed(f,beats,loud,body,attack=.05,vib=.006):
    """A saw with the corners off, shaken a little once it has settled, in a wooden box."""
    n=int((beats*BEAT+.10)*RATE);t=np.arange(n)/RATE;wob=np.clip((t-.12)*5,0,1)*vib*np.sin(math.tau*5.6*t+rng.uniform(0,6))
    phase=np.cumsum(f*(1+wob+.0012*np.sin(math.tau*1.1*t)))/RATE*math.tau;out=np.zeros(n)
    for h in range(1,26):
        if f*h>RATE*.44:break
        gain=1/h**1.15*sum(a*np.exp(-((f*h-c)/w)**2) for c,w,a in body)+.05/h**1.6;out+=np.sin(phase*h+h*h*.7)*gain
    rasp=np.convolve(rng.normal(0,1,n),np.hanning(7)/3,'same');env=np.clip(t/attack,0,1)**.8*(.82+.18*np.sin(np.clip(t/(beats*BEAT),0,1)*math.pi))*np.clip((beats*BEAT+.09-t)/.09,0,1)
    return (out/np.abs(out).max()+rasp*.018)*env*loud
FIDDLE=[(480,260,1.),(1150,520,.75),(2700,900,.45)];BIG=[(330,200,1.),(800,420,.7),(1900,800,.35)];DEEP=[(170,130,1.),(420,260,.8),(1100,600,.35)]

def lay(track,at,x):
    """The end of the last bar goes over the beginning of the first."""
    i=np.arange(len(x))+int(at*BEAT*RATE);np.add.at(track,i%LONG,x)
def room(x):
    n=int(.9*RATE);tail=rng.normal(0,1,n)*np.exp(-np.arange(n)/RATE*7);tail=np.convolve(tail,np.hanning(25)/10,'same')
    k=LONG;t=np.zeros(k);t[:n]=tail[:k];w=np.fft.irfft(np.fft.rfft(x)*np.fft.rfft(t),k);return x+w/np.abs(w).max()*np.abs(x).max()*.22
def save(name,x,peak):
    x=room(x);x=x/np.abs(x).max()*peak
    subprocess.run(['ffmpeg','-y','-loglevel','error','-f','s16le','-ar',str(RATE),'-ac','1','-i','-','-c:a','libvorbis','-q:a','3','-map_metadata','-1','-fflags','+bitexact','-flags:a','+bitexact','-serial_offset','1',str(OUT/(name+'.ogg'))],input=(x*32000).astype('<i2').tobytes(),check=True);print(name,round(len(x)/RATE,2),'s')

if __name__=='__main__':
    OUT.mkdir(exist_ok=True);a,b,c,d=(np.zeros(LONG) for _ in range(4));at=0
    for bar in TUNE.replace('\n',' ').split('|'):
        for q in bar.split():
            n,*l=q.split('-');l=int(l[0]) if l else 1;lay(a,at,bowed(hz(midi(n)),l*.97,1. if at%3==0 else .82,FIDDLE,.045,.0075));at+=l
    assert at==BARS*3,at
    for i,k in enumerate(BASS):
        root,other,hi,lo=CHORDS[k];swing=.05 # The second beat comes a hair early, as it should.
        lay(d,i*3,bowed(hz(midi(root if i%2==0 or BASS[i-1]!=k else other)),1.5,1.,DEEP,.05,.004))
        for j in (1,2):lay(b,i*3+j-(swing if j==1 else 0),bowed(hz(midi(hi)),.55,.8,FIDDLE,.03,.003));lay(c,i*3+j-(swing if j==1 else 0),bowed(hz(midi(lo)),.55,.8,BIG,.03,.003))
    save('waltz_violin',a,.80);save('waltz_second_violin',b,.42);save('waltz_viola',c,.46);save('waltz_cello',d,.78)
