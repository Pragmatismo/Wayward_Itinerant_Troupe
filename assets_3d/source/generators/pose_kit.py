"""Write interactions as places to put the hips, feet and hands, in the object's own metres.

Knees and elbows are worked out from the limb lengths of the full-size rig. The
runtime compensates for shorter bodies. Use beat() for one action or node.
"""
import json
import math
import re
from pathlib import Path

ROOT=Path(__file__).resolve().parents[2]
HIP,THIGH,SHIN,ANKLE=.936,.436,.410,.09
SHOULDER,WIDE,UPPER,FORE=.504,.188,.288,.268     # above the hips, to the side, upper arm, forearm
D=math.degrees


def matrix(pitch=0,yaw=0,roll=0):
    x,y,z=(math.radians(v) for v in (pitch,yaw,roll))
    cx,sx,cy,sy,cz,sz=math.cos(x),math.sin(x),math.cos(y),math.sin(y),math.cos(z),math.sin(z)
    return [[cy*cz+sy*sx*sz,sy*sx*cz-cy*sz,sy*cx],[cx*sz,cx*cz,-sx],[cy*sx*sz-sy*cz,cy*sx*cz+sy*sz,cy*cx]]
def mul(m,v):return [sum(m[i][k]*v[k] for k in range(3)) for i in range(3)]
def back(m,v):return [sum(m[k][i]*v[k] for k in range(3)) for i in range(3)]
def minus(a,b):return [p-q for p,q in zip(a,b)]
def plus(a,b):return [p+q for p,q in zip(a,b)]


def bend(dx,dy,dz,a,b):
    """Two bones reaching (dx,dy,dz) from their root: lift forward, sideways roll, bend at the middle."""
    d=math.sqrt(dx*dx+dy*dy+dz*dz)
    k=min(d,(a+b)*.998);k=max(k,abs(a-b)*1.02+.02)
    fold=math.pi-math.acos(max(-1,min(1,(a*a+b*b-k*k)/(2*a*b))))
    lead=math.acos(max(-1,min(1,(a*a+k*k-b*b)/(2*a*k))))
    return math.atan2(dz,-dy),lead,fold,math.asin(max(-.8,min(.8,dx/max(d,.05))))


def pose(hip,yaw=0,pitch=0,roll=0,feet=None,hands=None,spine=0,twist=0,chest=0,head=(0,0,0),lean=0,legs=None,arms=None,toes=None,tilt=0,lift=0):
    """hip: where the hips are. feet/hands: {'L':(x,y,z)} of sole or wrist, or None to hang.
    tilt rolls the upper body, positive towards the right side. lift adds to the elbows' angle outwards.
    lean tips the hips themselves; legs/arms give angles instead: {'L':(thigh,roll,shin,foot)}."""
    m=matrix(pitch,yaw,roll)
    root=minus(hip,mul(m,[0,HIP,0]))
    out={'root':[pitch,yaw,roll,*root],'hips':[lean,0,0],'spine':[spine*.6,twist*.6,tilt*.6 if tilt else 0],'chest':[spine*.4+chest,twist*.4,tilt*.4 if tilt else 0],'head':list(head)}
    for side,s in (('L',1),('R',-1)):
        if legs and side in legs:
            t,r,k,f=legs[side];out['thigh_'+side]=[t,0,r*s];out['shin_'+side]=[k,0,0];out['foot_'+side]=[f,0,0]
        else:
            p=(feet or {}).get(side)
            if p is None:out['thigh_'+side]=[-4,0,2*s];out['shin_'+side]=[8,0,0];out['foot_'+side]=[-4,0,0]
            else:
                q=back(matrix(lean),minus(back(m,minus(plus(p,[0,ANKLE,0]),hip)),mul(matrix(lean),[.095*s,0,0])))
                a,l,k,r=bend(*q,THIGH,SHIN)
                out['thigh_'+side]=[-D(a+l),0,D(r)];out['shin_'+side]=[D(k),0,0]
                out['foot_'+side]=[(toes or {}).get(side,D(a+l)-D(k)-pitch-lean),0,0]
        if arms and side in arms:
            u,r,f,*fold=arms[side];out['upper_arm_'+side]=[u,0,r*s];out['forearm_'+side]=[f,-(fold[0] if fold else 0)*s,0]
        else:
            p=(hands or {}).get(side)
            if p is None:out['upper_arm_'+side]=[4,0,4*s];out['forearm_'+side]=[-14,0,0]
            else:
                t=matrix(lean+spine+chest,twist,tilt)
                q=minus(back(t,back(m,minus(p,hip))),[WIDE*s,SHOULDER,0])
                a,l,k,r=bend(*q,UPPER,FORE)
                # The arm hangs a little away from the body at rest.
                out['upper_arm_'+side]=[-D(a-l),0,D(r)-12*s];out['forearm_'+side]=[-D(k),0,0]
    return out


def stand(x,z,yaw=0,y=0,**k):
    m=matrix(0,yaw)
    f={s:plus([x,y,z],mul(m,[.095*q,0,.0])) for s,q in (('L',1),('R',-1))}
    return pose([x,y+HIP-.012,z],yaw,feet=f,**k)


def tracks(slot,keys,only=None):
    """[(frame, pose)] in object space to joint tracks in the slot's axes. Turns take the short way."""
    m=matrix(0,slot[3]);out={};last={}
    for frame,p in keys:
        for joint,v in p.items():
            v=list(v)
            if joint=='root':
                v[1]-=slot[3]
                v[3:]=back(m,minus(v[3:],slot[:3]))
            for i in range(3):
                if joint in last and joint=='root' and i==1:
                    while v[i]-last[joint][i]>180:v[i]-=360
                    while v[i]-last[joint][i]<-180:v[i]+=360
                elif i==1 or joint!='root':v[i]=(v[i]+180)%360-180
            last[joint]=v
            out.setdefault(joint,[]).append([frame,*[round((n+180)%360-180 if i<3 and abs(n)>180 else n,2 if i<3 else 4) for i,n in enumerate(v)]])
    return {j:r for j,r in out.items() if not only or j in only}


def node(slot,p,frames=96,**extra):
    keys=p if isinstance(p,list) else [(0,p)]
    return dict(frames=frames,roles={'guest':tracks(slot,keys)},**extra)


def edge(slot,label,a,b,frames,keys,**extra):
    """An action. Its first and last poses come from the nodes, so only interior keys are kept.
    Turns are unrolled from the source node's yaw, which is why `start` is passed."""
    start=extra.pop('start',None);end=extra.pop('end',None)
    run=([(0,start)] if start else [])+keys
    t=tracks(slot,run)
    if start:t={j:[r for r in rows if r[0]>0] for j,rows in t.items()}
    return {'label':label,'from':a,'to':b,'frames':frames,'roles':{'guest':t},**extra}


def reverse(keys,frames):return [(frames-1-f,p) for f,p in reversed(keys)]


def write(path,data):
    text=json.dumps(data,indent=1,ensure_ascii=False)
    text=re.sub(r'\[\s*[^\[\]{}]+?\]',lambda m:json.dumps(json.loads(m.group())),text)
    (ROOT/path).write_text(text+'\n')


def pair(slots,keys,**extra):
    """[(frame, guest pose, partner pose)] as a node or, with from/to, an action."""
    return {'roles':{'guest':tracks(slots[0],[(f,a) for f,a,_ in keys]),'partner':tracks(slots[1],[(f,b) for f,_,b in keys])},**extra}


def pair_edge(slots,label,a,b,frames,keys,start,**extra):
    """Interior keys only. start is the pair of poses it leaves from, so turns go the right way."""
    out=pair(slots,[(0,*start)]+keys)
    for t in out['roles'].values():
        for j in list(t):
            t[j]=[r for r in t[j] if r[0]>0]
            if not t[j]:del t[j]
    return {'label':label,'from':a,'to':b,'frames':frames,**out,**extra}


def mirror(rows):
    """The same movement on the other side."""
    out={}
    for j,keys in rows.items():
        name=j[:-1]+{'L':'R','R':'L'}[j[-1]] if j[-2:] in ('_L','_R') else j
        out[name]=[[r[0],r[1],-r[2],-r[3],*([-r[4],r[5],r[6]] if len(r)==7 else [])] for r in keys]
    return out
