"""Original travel prints and frame mouldings for Wayward and its forks."""
import base64
import io
from PIL import Image, ImageDraw
from kit_recipe import asset, part

styles={'Poster':'f2e5c6','Silver frame':'a3aba8','Wood':'75422d',
        'Ornate wood':'75422d','Ornate gold leaf':'cba667'}


def png(im):
    buf=io.BytesIO()
    im.save(buf,'PNG',optimize=True)
    return base64.b64encode(buf.getvalue()).decode()


def print_art(coast):
    im=Image.new('RGB',(600,400),'#ffc484' if coast else '#7fcac6')
    d=ImageDraw.Draw(im)
    d.ellipse((354,45,496,187),'#fff4cd')
    if coast:
        d.polygon([(0,165),(146,180),(205,213),(56,258),(0,252)],'#854254')
        d.rectangle((0,215,600,400),'#16818a')
        for i in range(21):
            x=(i*233)%600
            d.line((x,221+8*i,x+79,221+8*i),'#70c9bb',3)
        for i in range(12):
            w=63-i*4
            d.line((420-w+i%3*9,223+i*11,420+w,223+i*11),'#ffda95',4)
        d.polygon([(223,101),(223,244),(142,244)],'#fff6cd')
        d.polygon([(231,141),(231,244),(287,244)],'#e65740')
        d.polygon([(128,251),(303,251),(270,274),(151,274)],'#253952')
        d.polygon([(0,304),(113,321),(370,400),(0,400)],'#f49d63')
        for x,y in [(58,52),(113,76),(205,41)]:
            d.line((x,y,x+13,y+8,x+27,y-2),'#513649',4)
    else:
        for x,y,c in [(435,119,'#538297'),(197,45,'#384966'),(354,158,'#506887')]:
            d.polygon([(x-250,335),(x,y),(x+250,335)],c)
            d.polygon([(x,y),(x+64,y+(335-y)*.26),(x+14,y+42),(x-13,y+74),
                       (x-30,y+46),(x-75,y+(335-y)*.30)],'#fff4cd')
        d.ellipse((-323,215,630,619),'#498879')
        d.ellipse((106,252,852,555),'#eda852')
        for x,y,h in [(40,124,264),(109,191,152),(502,204,171),(565,135,234),(384,242,80)]:
            for offset in [0,.21,.4]:
                top=y+h*offset
                d.polygon([(x,top),(x-h*.23,top+h*.6),(x+h*.23,top+h*.6)],'#183f42')
        d.ellipse((-220,321,835,714),'#183f42')
    return im


def build(v,s):
    c=styles[v]
    part(0,0,.006,.96,.68,.012,c)
    if v!='Poster':
        part(0,.04,.014,.88,.6,.008,'f2e5c6')
        def rim(inset,w,z,depth,colour):
            for sign in (-1,1):
                part(sign*(.48-inset-w/2),inset,z,w,.68-inset*2,depth,colour)
                part(0,.34+sign*(.34-inset-w/2)-w/2,z,.96-2*(inset+w),w,depth,colour)
        rim(0,.041,.012,.025,c)
        rim(.041,.006,.012,.012,'452f28')
        if v.startswith('Ornate'):
            gild='e2ad46' if c=='cba667' else 'ad6641'
            rim(.003,.008,.037,.011,gild)
            rim(.031,.006,.037,.008,gild)
            for x in (-.455,.455):
                for y in (.025,.655):
                    for dx,dy,w,h in [(0,0,.045,.045),(-x*.089,0,.051,.019),(0,(.34-y)*.13,.019,.051)]:
                        part(x+dx,y+dy-h/2,.038,w,h,.025,gild,'ball')
            for i in range(-9,10):
                for y in [.02,.66]:
                    part(i*.044,y-.007,.036,.014,.014,.01,gild,'ball')
    part(0,.06,.013 if v=='Poster' else .019,.84,.56,.001,'ffffff','print')


prints={'Evening sail':print_art(True),'Alpine valley':print_art(False)}
icons={}
for v,c in styles.items():
    icon=Image.new('RGB',(96,68),'#'+c)
    icon.paste(prints['Evening sail'].resize((84,56)),(6,6))
    if v.startswith('Ornate'):
        ImageDraw.Draw(icon).rectangle((2,2,93,65),outline='#ffdb91',width=2)
    icons[v]=png(icon)
asset('picture_frame','Picture frame','decor/artwork','art photo painting picture poster gallery wall hotel',
      build,variants=tuple(styles),states=tuple(prints),placement='wall',
      texture={v+'|'+s:png(im) for v in styles for s,im in prints.items()},icon=icons)
