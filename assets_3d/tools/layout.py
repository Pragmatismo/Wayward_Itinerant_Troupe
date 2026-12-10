"""Rows are asset id, Godot X/Y/Z in metres and positive yaw degrees."""
def courtyard():
    rows=[]
    for i in range(-12,12):
        for j in range(-10,10):
            x,z=i+.5,j+.5
            a,b=abs(x),abs(z)
            y=r=0
            if a<4 and b<3:
                name='paving_marine' if a>3 or b>2 else 'paving_azure'
                y=-1
            elif a<5 and b<4:
                if a>4 and b>3:
                    name='coping_corner'
                    r={(False,True):0,(True,True):90,(True,False):180,(False,False):270}[x>0,z>0]
                else:
                    name='coping_straight'
                    r=(90 if x>0 else 270) if a>4 else (0 if z>0 else 180)
            elif a<8 and b<7:
                name='paving_limestone' if a>7 or b>6 else 'paving_terracotta'
            elif a<1 or b<1:
                name='ground_cement'
            elif z<-7 and a<7:
                name='ground_stone'
            elif z>7 and a<7:
                name='ground_sand'
            else:
                name='ground_grass' if x<0 else 'ground_meadow'
            rows.append([name,x,y,z,r])
    for sign in [-1,1]:
        for i in range(-4,4):
            rows.append(['pool_lining',i+.5,-1.1,3.1*sign,180 if sign>0 else 0])
        for i in range(-3,3):
            rows.append(['pool_lining',4.1*sign,-1.1,i+.5,270 if sign>0 else 90])
        for i in range(1,12):
            x=sign*(i+.5)
            rows.append(['wall_stucco_200' if i<8 else 'wall_pink_120',x,0,-9.9,0])
            rows.append(['fence_ivory' if i<8 else 'wall_brick_60',x,0,9.9,0])
        for i in range(1,10):
            for k in [-1,1]:
                rows.append(['wall_brick_120' if k<0 else 'fence_cedar',11.9*sign,0,k*(i+.3),90])
        for i in range(5):
            rows.append(['wall_stucco_60',8*sign,0,-6.5+i,90])
    return rows

def joins():
    rows=[]
    for i in range(-7,7):
        for j in range(-5,5):
            rows.append([['ground_grass','ground_cement','paving_terracotta','paving_azure'][(i+7)//4],i+.5,0,j+.5,90*((i+j)%4)])
    for i in range(-6,6):
        rows.append(['wall_brick_120',i+.5,0,-3,0])
        rows.append(['wall_stucco_60' if i<0 else 'fence_ivory',i+.5,0,3,180])
    for x in [-5.9,0,5.9]:
        for i in range(4):
            rows.append(['wall_brick_120',x,0,i-2.4,90])
    return rows
