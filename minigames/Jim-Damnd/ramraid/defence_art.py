"""Chase-view danger cues and a short, edge-only arcade throne salute."""
from functools import lru_cache
import math
import random
import pygame as pg
from .common import WIDTH, HEIGHT, turn
from .defence import CHARGES, attack_style
from .arcade import NOTICE_TIME

GILT = (255, 220, 128)
PALE = (255, 244, 195)
FIRE = (255, 143, 70)
DANGER = (229, 90, 73)


def ground_warning(dst, piece, xy):
    if piece.spec.get("hazard"):
        # Painted corner brackets follow the actual footprint; the open centre shows the teeth.
        w,h = (d/2+.22 for d in piece.spec["footprint"])
        for sx in (-1,1):
            for sy in (-1,1):
                line = []
                for x,y in ((sx*(w-.55),sy*h),(sx*w,sy*h),(sx*w,sy*(h-.42))):
                    dx,dy = turn(x,y,piece.a)
                    line.append(xy(piece.x+dx,piece.y+dy,.03))
                pg.draw.lines(dst,(68,44,44),False,line,5)
                pg.draw.lines(dst,(244,158,75),False,line,2)
    if piece.attack_phase:
        style = CHARGES[attack_style(piece)]
        sin,cos = math.sin(piece.a), math.cos(piece.a)
        length = style.reach+style.speed*style.duration
        def point(along,side=0):
            return xy(piece.x+sin*along+cos*side,piece.y+cos*along-sin*side,.05)
        color = GILT if piece.attack_phase=="windup" else DANGER
        if piece.attack_phase=="windup":
            length *= .72+.28*(1-max(0,piece.attack_left)/style.windup)
        for j in range(3):
            d = .8+(length-1.4)*j/3
            pg.draw.line(dst,(88,54,44),point(d),point(d+.5),4)
            pg.draw.line(dst,color,point(d),point(d+.5),2)
        arrow = [point(length-.5,-.32),point(length),point(length-.5,.32)]
        pg.draw.lines(dst,(78,46,43),False,arrow,5)
        pg.draw.lines(dst,color,False,arrow,2)


def missile(dst, shot, xy):
    t = min(1, shot.elapsed/shot.duration)
    def at(f):
        return xy(shot.x+(shot.tx-shot.x)*f, shot.y+(shot.ty-shot.y)*f, shot.height(f))
    blocked = any(p.alive for _,_,p in shot.cover)
    if t>.42 and not blocked:
        x,y = xy(shot.tx,shot.ty)
        tint = {"arrow":(175,92,65),"bolt":(107,156,180),"fire":(227,107,46)}[shot.kind]
        pg.draw.ellipse(dst,tint,(x-7,y-3.5,14,7),1)
    tip = at(t)
    tail = at(max(0,t-(.075 if shot.kind=="bolt" else .055)))
    pg.draw.line(dst,(56,44,44),tail,tip,4)
    if shot.kind=="fire":
        for offset,rad,col in ((.046,2,DANGER),(.019,3,FIRE),(0,2,PALE)):
            x,y=at(max(0,t-offset))
            pg.draw.circle(dst,col,(round(x),round(y)),rad)
    elif shot.kind=="bolt":
        pg.draw.line(dst,(163,229,243),tail,tip,2)
        pg.draw.circle(dst,PALE,(round(tip[0]),round(tip[1])),2)
    else:
        pg.draw.line(dst,(235,194,129),tail,tip)


@lru_cache(maxsize=8)
def shells(seed):
    rng = random.Random(seed)
    palette = ((255,202,96),(254,133,105),(117,232,221),(223,166,249))
    result = []
    for i in range(12):
        side = -1 if i%2==0 else 1
        x = rng.uniform(.055,.175)
        y = rng.uniform(.17,.68)
        burst = .29+i*.195+rng.uniform(-.04,.04)
        sparks = []
        count = rng.randint(15,20)
        offset = rng.random()*math.tau
        for j in range(count):
            a = offset+math.tau*j/count+rng.uniform(-.055,.055)
            speed = rng.uniform(53,115)
            sparks.append((math.cos(a)*speed,math.sin(a)*speed,rng.uniform(.57,.91)))
        result.append((WIDTH*(x if side<0 else 1-x),HEIGHT*y,side,burst,palette[i%4],sparks))
    return result


def salute(dst, seed, age):
    if not 0 <= age < 3.6:
        return
    for x,y,side,start,color,sparks in shells(seed):
        t = age-start
        if -.27 <= t < 0:
            a,b = t/.27,(t-.025)/.27
            pg.draw.line(dst,color,(x+side*19*a,y-75*a),(x+side*19*b,y-75*b),3)
        elif 0 <= t < .95:
            if t < .20:
                rad=round(4+33*t)
                pg.draw.circle(dst,PALE,(round(x),round(y)),rad,2)
            for j,(vx,vy,life) in enumerate(sparks):
                if t>=life:
                    continue
                light=min(1,(life-t)*4)
                ink=tuple(round(c*(.45+.55*light)) for c in color)
                def point(s):
                    d=(1-math.exp(-1.5*s))/1.5
                    return round(x+vx*d), round(y+vy*d+36*s*s)
                tip=point(t)
                trail=point(max(0,t-.14))
                pg.draw.line(dst,tuple(v//2 for v in ink),trail,tip,4)
                pg.draw.line(dst,ink,trail,tip,2)
                if light>.45 and (j%3 or t<.22):
                    pg.draw.circle(dst,PALE,tip,2 if j%3==1 else 1)
                if j%7==0 and .16<t<.43:
                    pg.draw.line(dst,PALE,(tip[0]-3,tip[1]),(tip[0]+3,tip[1]))
                    pg.draw.line(dst,PALE,(tip[0],tip[1]-3),(tip[0],tip[1]+3))


def reward_text(dst, arcade, now, scale, outlined):
    """The centre stays free for driving. Stage names can sit above the fitting label."""
    age = now-arcade.salute_at
    if 0 <= age < 2.75:
        im=outlined("Throne Shattered!", round(34*scale), "serif", GILT, 3)
        if age>2:
            im=im.copy()
            im.set_alpha(round(255*(2.75-age)/.75))
        box=im.get_rect(midtop=(WIDTH//2,76))
        dst.blit(im,box)
    if not arcade.notices:
        return
    title,item = arcade.notices[0]
    elapsed = now-arcade.notice_at
    alpha = max(0,min(255,round(255*(NOTICE_TIME-elapsed)/.55)))
    bottom = HEIGHT - 10
    for text, size, color in ((item, 26, GILT), (title, 19, PALE)):
        im = outlined(text, round(size * scale), "serif", color, 3)
        if alpha < 255:
            im = im.copy()
            im.set_alpha(alpha)
        box = im.get_rect(midbottom=(WIDTH // 2, bottom))
        dst.blit(im, box)
        bottom = box.top
    return bottom
