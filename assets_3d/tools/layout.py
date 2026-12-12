"""Rows are asset id, Godot X/Y/Z in metres and positive yaw degrees."""
def joins():
    rows=[]
    for i in range(-7,7):
        for j in range(-5,5):
            rows.append([['ground_grass','ground_cement','paving_terracotta','paving_azure'][(i+7)//4],i+.5,0,j+.5,90*((i+j)%4)])
    for i in range(-6,6):
        rows.append(['fence_cedar',i+.5,0,-3,0])
        rows.append(['fence_cedar' if i<0 else 'fence_ivory',i+.5,0,3,180])
    for x in [-5.9,0,5.9]:
        for i in range(4):
            rows.append(['fence_cedar',x,0,i-2.4,90])
    return rows
