"""Original courtyard and back-office fixtures. Dimensions in metres."""
from math import cos, sin, radians
from kit_recipe import asset, part, stem


def fountain(v, state):
    stone, trim, shade = 'd6bf98', 'efdfbb', 'aa9174'
    def ring(y, diameter, h, colour):
        part(0,y,0,diameter,h,diameter,colour,'round')
    for layer in [(0,1.96,.07,shade),(.07,1.9,.06,trim),(.13,1.83,.17,stone),
                  (.3,1.94,.045,shade),(.345,2,.06,trim),(.405,1.82,.012,'329ba4'),
                  (.417,.53,.085,shade),(.502,.45,.055,trim),(.557,.29,.29,stone),
                  (.847,.4,.06,shade),(.907,.64,.055,stone),(.962,.9,.07,trim),
                  (1.032,.8,.012,'48b5b4'),(1.044,.22,.115,stone),(1.159,.26,.045,trim)]:
        ring(*layer)
    part(0,1.204,0,.19,.19,.19,'b88442','ball')
    for i in range(32):
        angle=i*11.25
        a,b=sin(radians(angle)),cos(radians(angle))
        part(.905*a,.157,.905*b,.145,.115,.024,('236570','589f9b')[i%2],'box',angle)
        if i%4: continue
        stem((.39*a,1,b*.39),(.475*a,1,b*.475),.027,'b88442')
        if state=='Off': continue
        def jet(t):
            r=.475+.29*t
            return (a*r,1+.32*t-.91*t*t,b*r)
        for j in range(8):
            stem(jet(j/8),jet((j+1)/8),.012,'9de5e1')
        part(a*.765,.416,b*.765,.125,.034,.125,'c8f5e8','crown')


def shelves(v, state):
    oak, edge = '855039','b67a49'
    part(0,0,0,1.2,.085,.4,'593625')
    part(0,.085,-.19,1.2,2,.02,'664230')
    for x in (-.578,.578): part(x,.085,0,.044,2,.4,oak)
    for level in range(6):
        base=.085+level*.397
        part(0,base,0,1.12 if level<5 else 1.24,.035,.41,oak)
        part(0,base,.206,1.12 if level<5 else 1.24,.035,.01,edge)
        if level==5 or state=='Empty': continue
        y=base+.035
        def files(left,n):
            for i in range(n):
                x=left+.036+i*.074
                h=.305+.009*((i+level)%3)
                z=.127+.008*(i%3)
                part(x,y,z-.14,.071,h,.28,('315565','973f39','384040','5a7762','c18438')[(level+i//2)%5])
                part(x,y+.14,z+.001,.049,.137,.004,'eee4ce')
                for j in range(3):part(x,y+.233-j*.02,z+.004,.033,.004,.003,'646465')
                part(x,y+.047,z+.003,.024,.024,.01,'252931','ball')
        def archive(x):
            part(x,y,0,.34,.232,.308,'b68d61')
            part(x,y+.232,0,.352,.036,.322,'cdac7e')
            part(x,y+.154,.155,.093,.023,.004,'4b3427')
            part(x,y+.052,.155,.19,.068,.004,'efe5ca')
            part(x,y+.087,.158,.13,.009,.004,'77614e')
        def papers(x,n):
            for j in range(n):
                part(x+.012*sin(j),y+j*.024,.035+.016*cos(j),.258,.024,.26,
                     ('ece8d4','f8f6e8','b4c8c9','efddbb','efe9dd')[j%5],'box',10*sin(j*3.7))
        if level==0:
            archive(-.37); archive(0); papers(.37,9)
        elif level==1:
            files(-.54,10); papers(.38,6)
        elif level==2:
            papers(-.37,8); files(-.17,5)
            part(.38,y,.105,.107,.123,.107,'478887','round')
            for i in range(5):
                stem((.38,y+.04,.105),(.33+.025*i,y+.2+.02*cos(i),.105+.04*sin(i)),.006,('bb4633','284c67','edb643')[i%3])
        elif level==3:
            files(-.54,4); archive(-.045); files(.16,5)
        else:
            papers(-.36,11); papers(-.01,5); archive(.36)


asset('courtyard_fountain','Courtyard water fountain','landscaping/features',
      'outdoor garden stone water resort plaza fountain',fountain,states=('Running','Off'))
asset('office_shelves','Wooden office shelves','furniture/storage',
      'indoor tall wooden unit shelf staff office archive files paperwork mess',shelves,states=('Cluttered','Empty'))
