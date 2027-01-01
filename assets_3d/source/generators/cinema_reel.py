"""What comes on before the film. A countdown, two notices and an advert, to show that the projector
works. Anything else in the cinema folder is shown after it, in the order of the names.

Pillow, and an ffmpeg with libtheora and libvorbis.
"""
import math
import random
import subprocess
import tempfile
from pathlib import Path
from PIL import Image,ImageDraw,ImageFilter
from signs import font,plain,script
from mall import titan,poster_art,FILMS

W,H,FPS=480,216,12
OUT=Path(__file__).resolve().parents[2]/'cinema'
rng=random.Random(35)

def worn(im,f):
    """Hairs, dust and a wobble. It has been round a few times."""
    d=ImageDraw.Draw(im)
    for _ in range(rng.randrange(3)):x,y=rng.randrange(W),rng.randrange(H);d.line((x,y,x+rng.randrange(-5,6),y+rng.randrange(4,22)),fill='#d8cfb4')
    if f%9<4:x=int(W*.71+6*math.sin(f*.2));d.line((x,0,x+2,H),fill='#8d866f')
    return Image.blend(im,Image.new('RGB',im.size,'#fff4d6'),.03+.03*rng.random())
def words(d,y,t,f,c='#f3e9cf'):d.text((W/2,y),t,font=f,fill=c,anchor='mm',align='center')
def leader(n,t):
    im=Image.new('RGB',(W,H),'#b9b09a');d=ImageDraw.Draw(im);d.pieslice((-120,-252,W+120,H+252),-90,-90+360*t,fill='#8f8875');d.line((W/2,0,W/2,H),fill='#4a463c',width=2);d.line((0,H/2,W,H/2),fill='#4a463c',width=2)
    for r in (84,96):d.ellipse((W/2-r,H/2-r,W/2+r,H/2+r),outline='#f3ead0',width=4)
    d.text((W/2,H/2+2),str(n),font=titan(130),fill='#2a2822',anchor='mm');return im
def hat(t):
    im=Image.new('RGB',(W,H),'#2b1020');d=ImageDraw.Draw(im);b=abs(math.sin(t*math.tau*2))*7
    words(d,42,'PATRONS IN HATS',titan(36),'#ffd24a');words(d,182,'will be asked to describe the film\nto the person behind',plain(18))
    d.ellipse((W/2-26,86-b*0,W/2+26,138),fill='#c98f7a');d.rectangle((W/2-44,92-b,W/2+44,98-b),fill='#3d8f93');d.rectangle((W/2-26,58-b,W/2+26,94-b),fill='#3d8f93');return im
def kiosk(t):
    im=Image.new('RGB',(W,H),'#e2725f');d=ImageDraw.Draw(im)
    for i in range(12):a=i*math.tau/12+t*1.3;d.polygon([(W/2,H/2),(W/2+400*math.cos(a),H/2+400*math.sin(a)),(W/2+400*math.cos(a+.26),H/2+400*math.sin(a+.26))],fill='#d8624f')
    words(d,34,'AT OUR KIOSK NOW',titan(32),'#fff3d6');d.polygon([(206,92),(274,92),(262,170),(218,170)],fill='#fff3d6')
    for i in range(3):x=212+i*22;d.polygon([(x,92),(x+10,92),(x+8,170),(x+4,170)],fill='#c5303a')
    for i in range(26):
        u=(t*1.4+i/26)%1;x=240+(i%7-3)*(9+u*26);y=92-78*u*(1-u)*(1.6+.3*(i%3))-(8 if i%2 else 0);d.ellipse((x-7,y-6,x+7,y+6),fill='#ffe9a8')
    words(d,194,'POPCORN. IT IS MOSTLY AIR, AND SO ARE WE',plain(17),'#fff3d6');return im
def quiet(t):
    im=Image.new('RGB',(W,H),'#26313a');d=ImageDraw.Draw(im);words(d,48,'No monkeys',script(50),'#ffd27a');words(d,104,'beyond this point',script(34),'#ffd27a');words(d,166,'This means you, in the third row',plain(20),'#b6d8c8' if t<.45 or t>.55 else '#ffffff');return im
def trailer(t):
    i=int(t*3)%3;im=Image.new('RGB',(W,H),'#0f0f14');p=poster_art((0,5,4)[i],256,360);u=t*3%1;k=1.5+.25*u;p=p.resize((int(256*k),int(360*k)));im.paste(p.crop((0,int(70*k+40*u),p.width,int(70*k+40*u)+H)),(W//2-p.width//2,0));d=ImageDraw.Draw(im);d.rectangle((0,H-34,W,H),fill='#0f0f14')
    words(d,H-17,('HE KNEW TOO LITTLE.  THEN HE FOUND OUT LESS','IT LEFT ON TIME.  THAT WAS THE FIRST SIGN','HE WILL BALANCE YOUR BOOKS')[i],plain(17));return im

if __name__=='__main__':
    OUT.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        n=0
        def put(im):
            global n
            worn(im,n).save(f'{tmp}/{n:05d}.png');n+=1
        for k in (5,4,3):
            for f in range(FPS):put(leader(k,f/FPS))
        for make,long in ((hat,4),(kiosk,5),(trailer,9),(quiet,4)):
            for f in range(long*FPS):put(make(f/(long*FPS)))
        long=n/FPS
        # A pip for each number, and the projector all the way through.
        beeps='+'.join(f'0.5*sin(2*PI*880*t)*between(t,{k},{k}+0.08)' for k in range(3))
        hum='0.05*sin(2*PI*96*t)*(0.6+0.4*sin(2*PI*24*t))+0.03*(random(0)-0.5)'
        tune='+'.join(f'0.10*sin(2*PI*{f}*t)*exp(-5*mod(t-{i*.25},1.5))*gte(mod(t-{i*.25}\\,1.5)\\,0)*gte(t\\,3)' for i,f in enumerate((392,494,587,784,587,494)))
        expr=(beeps+'+'+hum+'+'+tune).replace('\\,',',')
        subprocess.run(['ffmpeg','-y','-loglevel','error','-framerate',str(FPS),'-i',f'{tmp}/%05d.png','-f','lavfi','-t',str(long),'-i',f"aevalsrc='{expr}':s=22050",'-c:v','libtheora','-q:v','5','-pix_fmt','yuv420p','-c:a','libvorbis','-q:a','1','-shortest',str(OUT/'0 before the film.ogv')],check=True)
