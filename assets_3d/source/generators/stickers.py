"""Holiday stickers. Bold flat shapes with a die-cut white edge.

python3 source/generators/stickers.py   rewrites assets_3d/stickers/*.svg
Each sticker is drawn on a 100 x 100 sheet. Keep shapes inside 10 to 90 and
large enough to read at 24 pixels. Later shapes sit on top of earlier ones.
"""
from pathlib import Path
import math
OUT=Path(__file__).resolve().parents[2]/'stickers'
NAVY,RED,ORANGE,YELLOW,GREEN,TEAL,BLUE,SKY,PINK,PURPLE,WHITE,CREAM,BROWN,GREY,LEAF,ROSE='#23305c #ef3b4b #ff8a1f #ffd23a #2fb56a #18b0a8 #2f7fe0 #86d6ff #ff6fb5 #7d49c9 #ffffff #fff0cf #9a5b34 #b9c4d6 #1e8f55 #ffb3d4'.split()
def P(d,fill):return ('fill',f'<path d="{d}"',fill,0)
def S(d,colour,w):return ('line',f'<path d="{d}"',colour,w)
def C(x,y,r,fill):return ('fill',f'<circle cx="{x}" cy="{y}" r="{r}"',fill,0)
def O(x,y,a,b,fill,turn=0):return ('fill',f'<ellipse cx="{x}" cy="{y}" rx="{a}" ry="{b}"'+(f' transform="rotate({turn} {x} {y})"' if turn else ''),fill,0)
def B(x,y,w,h,fill,r=0,turn=0):return ('fill',f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" ry="{r}"'+(f' transform="rotate({turn} {x+w/2} {y+h/2})"' if turn else ''),fill,0)
def star(x,y,r,fill,n=5,inner=.45,turn=-90):
    pts=[(x+math.cos(math.radians(turn+i*180/n))*(r if i%2==0 else r*inner),y+math.sin(math.radians(turn+i*180/n))*(r if i%2==0 else r*inner)) for i in range(2*n)]
    return P('M'+' L'.join('%.1f %.1f'%p for p in pts)+' Z',fill)
def draw(shapes,cut=9):
    ink=[];edge=[];shade=[]
    for kind,head,colour,w in shapes:
        if kind=='fill':
            ink.append(f'{head} fill="{colour}"/>')
            back=lambda c:f'{head} fill="{c}" stroke="{c}" stroke-width="{cut}" stroke-linejoin="round"/>'
        else:
            line=lambda c,n:f'{head} fill="none" stroke="{c}" stroke-width="{n}" stroke-linecap="round" stroke-linejoin="round"/>'
            ink.append(line(colour,w));back=lambda c,line=line,w=w:line(c,w+cut)
        edge.append(back(WHITE));shade.append(back(NAVY))
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="100" height="100" viewBox="0 0 100 100">\n<g opacity="0.28" transform="translate(1.6 3)">\n'+'\n'.join(shade)+'\n</g>\n'+'\n'.join(edge)+'\n'+'\n'.join(ink)+'\n</svg>\n')
def heart(x,y,s,fill):return P(f'M{x} {y+s*.9} C{x-s*1.5} {y-s*.1} {x-s*.9} {y-s*1.1} {x} {y-s*.35} C{x+s*.9} {y-s*1.1} {x+s*1.5} {y-s*.1} {x} {y+s*.9} Z',fill)
wave=lambda y,c,w=8:S(f'M12 {y} Q21.5 {y-12} 31 {y} T50 {y} T69 {y} T88 {y}',c,w)
D={}
D['arcade']=[P('M27 12 H73 L78 40 L72 54 V88 H28 V54 L22 40 Z',PURPLE),B(31,13,38,8,YELLOW,2),P('M31 25 H69 L71 43 H29 Z',NAVY),B(36,29,9,6,PINK,1),B(48,33,7,6,SKY,1),B(59,28,6,6,YELLOW,1),P('M22 47 H78 L75 58 H25 Z',ORANGE),S('M38 52 V46',NAVY,3),C(38,45,4,RED),C(56,52,3,WHITE),C(65,52,3,YELLOW),B(40,66,20,12,NAVY,2),B(48,69,4,6,YELLOW,1)]
D['cherries']=[S('M34 62 C36 40 48 26 64 20',LEAF,5),S('M66 64 C68 46 66 32 64 20',LEAF,5),P('M62 22 C70 8 86 12 88 16 C82 28 70 28 62 22 Z',GREEN),C(32,69,17,RED),C(67,71,17,RED),O(26,63,4,6,ROSE,35),O(61,65,4,6,ROSE,35)]
D['eightball']=[C(50,50,37,NAVY),C(50,46,18,WHITE),C(50,40,5.5,NAVY),C(50,52,7,NAVY),C(50,40,2.2,WHITE),C(50,52,3,WHITE),O(29,28,5,9,SKY,45)]
D['racket']=[S('M54 58 L30 86',BROWN,9),S('M47 66 L56 59',RED,6),O(62,38,21,26,RED,38),O(62,38,15,20,CREAM,38),S('M50 32 L70 50 M56 25 L75 43 M52 47 L68 25 M61 53 L76 33',GREY,2.2),C(26,34,12,YELLOW),S('M17 30 Q26 32 27 45',WHITE,3)]
D['golf']=[O(50,78,38,11,GREEN),O(42,77,8,3.4,NAVY),S('M42 76 V16',CREAM,5),P('M43 14 L78 26 L43 40 Z',RED),C(66,74,7,WHITE),C(64,72,1.2,GREY),C(68,75,1.2,GREY)]
D['archery']=[C(48,52,35,WHITE),C(48,52,32,BLUE),C(48,52,23,RED),C(48,52,13,YELLOW),S('M49 51 L82 18',NAVY,5),P('M74 26 L76 12 L88 12 L88 24 Z',ORANGE)]
D['axe']=[S('M34 88 L60 24',BROWN,10),P('M50 16 C62 20 70 14 84 12 C92 30 86 50 72 60 C68 48 58 44 46 42 Z',RED),P('M80 12 L84 12 C92 30 86 50 72 60 L70 55 C82 46 86 30 80 12 Z',GREY)]
D['disco']=[S('M50 8 V20',NAVY,4),C(50,52,33,GREY),P('M50 19 V85 M50 19',GREY)]+[B(x,y,9,8,c,1) for x,y,c in [(34,28,SKY),(46,25,WHITE),(58,28,PINK),(24,40,YELLOW),(35,40,WHITE),(46,38,PURPLE),(57,40,SKY),(68,40,ORANGE),(21,52,PINK),(33,52,SKY),(46,51,YELLOW),(58,52,WHITE),(70,52,TEAL),(26,64,WHITE),(37,65,ORANGE),(49,65,PINK),(61,64,YELLOW),(39,76,SKY),(51,76,WHITE)]]+[star(83,20,11,YELLOW,4,.32),star(17,82,9,PINK,4,.32)]
D['record']=[C(50,50,37,NAVY),S('M27 40 A25 25 0 0 1 42 26 M73 60 A25 25 0 0 1 58 74',GREY,3),C(50,50,15,RED),C(50,50,4,WHITE)]
D['bigtop']=[P('M12 48 L50 18 L88 48 Z',RED),P('M38 48 L50 18 L62 48 Z',CREAM),B(18,48,64,36,CREAM),B(18,48,13,36,RED),B(69,48,13,36,RED),P('M38 84 Q50 40 62 84 Z',NAVY),P('M12 48 H88 Q82 60 75 48 Q68 60 62 48 Q56 60 50 48 Q44 60 38 48 Q31 60 25 48 Q18 60 12 48 Z',YELLOW),S('M50 18 V9',NAVY,3),P('M50 8 L64 12 L50 16 Z',BLUE)]
D['rocket']=[P('M34 58 L16 74 L34 78 Z',BLUE),P('M66 58 L84 74 L66 78 Z',BLUE),P('M40 74 L50 94 L60 74 Z',ORANGE),P('M50 8 C72 24 72 54 64 76 H36 C28 54 28 24 50 8 Z',RED),P('M50 8 C59 15 64 24 66 34 H34 C36 24 41 15 50 8 Z',YELLOW),C(50,49,9,SKY),C(50,49,5,NAVY)]
D['lounger']=[S('M58 72 V30',CREAM,4),P('M22 36 C28 10 88 10 94 36 Z',RED),P('M46 36 C46 18 54 13 58 13 C62 13 70 18 70 36 Z',YELLOW),S('M14 58 L34 72 H78',BLUE,9),S('M34 76 L28 88 M74 76 L80 88',NAVY,5)]
D['hottub']=[S('M34 34 Q28 26 34 19 T34 8 M50 34 Q44 26 50 19 T50 8 M66 34 Q60 26 66 19 T66 8',SKY,5),P('M12 46 H88 L82 82 Q81 88 74 88 H26 Q19 88 18 82 Z',BROWN),O(50,47,38,11,CREAM),O(50,47,32,8,TEAL),C(38,46,4,WHITE),C(50,49,5,WHITE),C(63,45,4,WHITE),S('M34 62 V84 M50 62 V86 M66 62 V84',ORANGE,3)]
D['armchair']=[P('M26 52 V28 Q26 14 40 14 H60 Q74 14 74 28 V52 Z',TEAL),B(12,42,18,36,GREEN,8),B(70,42,18,36,GREEN,8),B(26,54,48,20,YELLOW,5),B(20,74,60,8,GREEN,2),S('M26 84 V88 M74 84 V88',BROWN,6)]
D['flower']=[S('M50 56 V88',GREEN,6),P('M50 80 C36 82 26 72 26 64 C40 62 50 70 50 80 Z',LEAF),P('M50 84 C64 84 74 74 74 66 C60 66 50 74 50 84 Z',GREEN)]+[O(50+math.cos(math.radians(a))*17,34+math.sin(math.radians(a))*17,11,9,PINK,a) for a in range(0,360,60)]+[C(50,34,10,YELLOW)]
D['bench']=[C(72,24,13,YELLOW),B(14,40,72,8,BROWN,3),B(14,52,72,8,BROWN,3),B(10,65,80,9,ORANGE,3),S('M22 38 V88 M78 38 V88',NAVY,6)]
D['dumbbell']=[B(30,45,40,10,NAVY,3),B(18,28,14,44,RED,5),B(68,28,14,44,RED,5),B(9,36,10,28,ORANGE,4),B(81,36,10,28,ORANGE,4)]
D['yoga']=[O(50,82,38,7,PURPLE),C(50,24,11,ORANGE),S('M50 40 V62',PINK,18),S('M46 40 L24 66 M54 40 L76 66',ORANGE,7),S('M50 70 L22 72 M50 70 L78 72',TEAL,13)]
D['swim']=[C(66,34,12,ORANGE),P('M54 32 A12 12 0 0 1 78 32 Z',RED),S('M56 50 L36 28 L20 40',ORANGE,9),S('M34 54 L58 48',PINK,13),wave(62,BLUE,9),wave(77,SKY,9)]
D['wave']=[P('M10 82 C12 40 34 16 60 16 C80 16 90 30 86 42 C78 32 64 36 62 48 C60 62 74 70 90 68 V82 Z',BLUE),P('M30 82 C28 56 40 34 56 28 C48 40 46 62 62 74 C70 80 80 80 90 78 V82 Z',SKY),C(84,24,4,WHITE),C(72,12,3.4,SKY),C(90,34,3,SKY)]
D['massage']=[O(50,78,36,10,NAVY),O(50,62,27,10,GREY),O(50,47,19,9,TEAL),P('M50 40 C38 34 36 22 40 14 C50 18 54 28 50 40 Z',PINK),P('M50 40 C62 36 68 26 66 16 C54 18 48 28 50 40 Z',ROSE),C(50,38,4,YELLOW)]
D['mudbath']=[S('M30 30 Q24 22 30 15 T30 6 M50 26 Q44 18 50 11 T50 4 M70 30 Q64 22 70 15 T70 6',SKY,4),C(50,43,15,ORANGE),B(35,38,13,8,GREEN,4),B(52,38,13,8,GREEN,4),S('M44 52 Q50 56 56 52',NAVY,2.6),P('M34 40 C32 22 68 22 66 40 C60 32 40 32 34 40 Z',WHITE),P('M10 54 H90 L83 82 Q82 88 75 88 H25 Q18 88 17 82 Z',TEAL),P('M12 56 C18 46 26 58 34 53 C42 49 46 60 54 55 C62 50 68 59 76 53 C82 50 86 54 88 58 C86 66 80 60 77 66 C74 76 68 74 68 65 C60 60 54 66 46 64 C42 72 34 72 33 63 C26 62 24 70 19 66 C14 64 12 60 12 56 Z',BROWN),C(26,58,3,'#c48a5c'),C(62,58,2.6,'#c48a5c')]
D['scissors']=[S('M66 14 L42 62',GREY,9),S('M34 14 L58 62',GREY,9),C(50,45,3.5,NAVY),S('M30 66 A11 11 0 1 0 31 65 Z',RED,7),S('M70 66 A11 11 0 1 1 69 65 Z',RED,7)]
D['lipstick']=[P('M38 44 V24 L60 12 V44 Z',RED),B(35,42,28,18,YELLOW,2),B(31,58,36,30,PURPLE,4),B(37,64,6,18,PINK,3)]
D['firstaid']=[S('M38 28 V20 Q38 15 43 15 H57 Q62 15 62 20 V28',NAVY,6),B(12,28,76,54,WHITE,8),B(15,31,70,48,GREEN,6),B(43,38,14,34,WHITE,2),B(33,48,34,14,WHITE,2)]
D['clink']=[star(50,14,9,YELLOW,4,.32),B(15,34,28,46,ORANGE,5,-12),B(57,34,28,46,ORANGE,5,12),B(13,26,28,14,WHITE,7,-12),B(59,26,28,14,WHITE,7,12),S('M18 48 L6 54 L10 70 L22 70',CREAM,5),S('M82 48 L94 54 L90 70 L78 70',CREAM,5)]
D['picnic']=[S('M26 46 C26 8 74 8 74 46',BROWN,6),P('M16 44 H84 L77 84 H23 Z',ORANGE),S('M20 56 H80 M22 68 H78 M36 46 L39 82 M50 46 V82 M64 46 L61 82',BROWN,3),P('M12 40 H88 V50 L79 58 L69 50 L60 58 L50 50 L40 58 L31 50 L21 58 L12 50 Z',RED),B(20,41,8,7,WHITE),B(38,41,8,7,WHITE),B(56,41,8,7,WHITE),B(74,41,8,7,WHITE)]
D['plate']=[C(50,50,26,CREAM),C(50,50,18,SKY),S('M14 18 V34 M22 18 V34 M18 34 V84 M10 18 V32 Q10 38 18 38 Q26 38 26 32 V18',GREY,4),P('M80 16 C92 22 92 46 84 52 V84 H77 V16 Z',GREY)]
D['heart']=[heart(50,52,33,RED),O(32,38,5,9,ROSE,35)]
D['butterfly']=[P('M48 46 C30 8 6 18 14 42 C18 54 34 56 48 50 Z',ORANGE),P('M52 46 C70 8 94 18 86 42 C82 54 66 56 52 50 Z',ORANGE),P('M48 52 C30 54 20 68 28 80 C38 90 48 72 49 58 Z',PINK),P('M52 52 C70 54 80 68 72 80 C62 90 52 72 51 58 Z',PINK),C(25,34,6,YELLOW),C(75,34,6,YELLOW),C(35,70,4,PURPLE),C(65,70,4,PURPLE),S('M50 40 V72',NAVY,7),S('M49 36 Q46 24 38 20 M51 36 Q54 24 62 20',NAVY,3)]
D['starfish']=[star(50,50,38,ORANGE,5,.5,-80),C(50,50,4,YELLOW),C(54,30,3,YELLOW),C(68,46,3,YELLOW),C(62,65,3,YELLOW),C(41,66,3,YELLOW),C(33,47,3,YELLOW)]
D['taxi']=[B(38,18,24,11,CREAM,3),P('M26 46 L34 28 H66 L74 46 Z',YELLOW),P('M32 46 L38 33 H48 V46 Z',SKY),P('M52 46 V33 H62 L68 46 Z',SKY),B(10,44,80,26,YELLOW,8),B(14,56,8,6,NAVY),B(30,56,8,6,NAVY),B(46,56,8,6,NAVY),B(62,56,8,6,NAVY),B(78,56,8,6,NAVY),C(28,72,10,NAVY),C(72,72,10,NAVY),C(28,72,4,GREY),C(72,72,4,GREY)]
D['pastry']=[P('M10 62 C8 38 28 20 50 20 C72 20 92 38 90 62 C88 74 74 74 70 62 C64 48 36 48 30 62 C26 74 12 74 10 62 Z',ORANGE),S('M30 28 L38 50 M50 21 V47 M70 28 L62 50 M16 42 L31 58 M84 42 L69 58',BROWN,4)]
D['burger']=[P('M14 44 C14 6 86 6 86 44 Z',ORANGE),O(36,26,3,2,CREAM,20),O(52,20,3,2,CREAM),O(66,28,3,2,CREAM,-20),P('M10 46 H90 L82 56 L72 48 L62 56 L50 48 L38 56 L28 48 L18 56 Z',GREEN),B(12,56,76,12,BROWN,6),P('M16 54 H84 L66 64 L50 54 Z',YELLOW),P('M14 70 H86 V76 Q86 86 76 86 H24 Q14 86 14 76 Z',ORANGE)]
D['cocktail']=[S('M62 34 L76 8',PINK,5),P('M14 26 H86 L50 62 Z',SKY),P('M24 34 H76 L50 60 Z',ORANGE),S('M50 60 V84 M32 86 H68',NAVY,6),C(28,28,10,YELLOW),C(28,28,6,ORANGE),C(48,42,5,RED)]
D['coffee']=[S('M36 24 Q30 18 36 10 M52 24 Q46 18 52 10',GREY,5),S('M70 42 H78 Q88 42 88 52 Q88 64 72 64',RED,7),P('M16 32 H74 V58 Q74 78 54 78 H36 Q16 78 16 58 Z',RED),B(16,32,58,9,BROWN,3),O(46,86,36,5,CREAM)]
D['shopping']=[S('M36 36 V26 Q36 13 50 13 Q64 13 64 26 V36',NAVY,5),P('M18 34 H82 L88 88 H12 Z',PINK),P('M50 78 V60',PINK),S('M50 79 V60',BROWN,5),P('M50 60 C38 48 30 54 28 62 C36 58 44 60 50 60 C56 60 64 58 72 62 C70 54 62 48 50 60 Z',GREEN),P('M50 60 C44 46 50 42 58 42 C58 50 56 56 50 60 Z',LEAF)]
D['loo']=[B(24,12,38,20,WHITE,4),B(27,15,32,14,SKY,3),B(44,17,9,4,YELLOW,2),P('M22 40 H78 C78 60 68 68 58 70 V88 H34 V68 C26 62 22 52 22 40 Z',SKY),O(50,40,31,8,WHITE),O(50,40,23,5,BLUE)]
D['shower']=[S('M20 88 V26 Q20 14 32 14 H44 Q54 14 54 26',GREY,7),P('M34 40 Q36 24 54 24 Q72 24 74 40 Z',TEAL),S('M40 50 L36 60 M54 50 V62 M68 50 L72 60 M34 70 L30 82 M46 70 L44 82 M62 70 L64 82 M75 70 L79 82',BLUE,5)]
D['can']=[P('M30 18 H70 L76 26 V80 L70 88 H30 L24 80 V26 Z',RED),O(50,19,20,5,GREY),P('M24 60 C40 44 58 74 76 50 V66 C58 88 40 60 24 76 Z',WHITE),C(62,37,4,YELLOW),C(40,42,3,YELLOW)]
D['bed']=[S('M12 26 V84 M88 52 V84',BROWN,7),B(12,56,76,18,BLUE,4),P('M36 46 H80 Q88 46 88 56 V62 H36 Z',RED),B(16,42,22,14,CREAM,6),star(68,22,9,YELLOW,4,.32),star(50,30,6,YELLOW,4,.32)]
D['compass']=[C(50,50,37,BLUE),C(50,50,28,CREAM),P('M68 26 L56 56 L44 44 Z',RED),P('M32 74 L44 44 L56 56 Z',NAVY),C(50,50,4,YELLOW)]
D['sun']=[star(50,50,40,ORANGE,12,.68),C(50,50,24,YELLOW)]
D['palm']=[S('M46 88 C44 66 48 52 56 40',BROWN,8),O(48,86,34,6,YELLOW),P('M56 40 C40 22 22 28 14 42 C30 38 44 40 56 40 Z',GREEN),P('M56 40 C54 18 38 10 26 14 C38 22 48 30 56 40 Z',LEAF),P('M56 40 C60 18 76 12 88 20 C74 24 64 30 56 40 Z',GREEN),P('M56 40 C74 30 88 38 90 54 C78 44 68 40 56 40 Z',LEAF),C(52,44,4.5,ORANGE),C(61,46,4.5,ORANGE)]
if __name__=='__main__':
    OUT.mkdir(exist_ok=True)
    for k,v in D.items():(OUT/(k+'.svg')).write_text(draw(v))
    print(len(D),'stickers')
