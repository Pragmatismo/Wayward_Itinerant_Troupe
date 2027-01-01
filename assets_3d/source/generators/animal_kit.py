"""Soft bodies for animals. Blobs along a skeleton melt into one skin, which then bends with it.

Everything is in metres in the resting pose: X to its own left, Y up, +Z the way it faces. Every
joint rests with no turn of its own, so a pose is only turns. Needs numpy and scikit-image.
"""
import base64
import json
import math
from pathlib import Path
import numpy as np

ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'animals'


def rgb(c):return np.array([int(c[i:i+2],16)/255 for i in (0,2,4)])
def mix(a,b,t):
    t=np.clip(t,0,1)[:,None];return a*(1-t)+b*t
def step(a,b,v):
    t=np.clip((v-a)/(b-a),0,1);return t*t*(3-2*t)
def noise(p,s,seed=0):
    """Cheap smooth noise, about -1 to 1."""
    q=p*s;o=np.zeros(len(p));rng=np.random.default_rng(seed)
    for i in range(5):
        d=rng.normal(size=3);d/=np.linalg.norm(d);o+=np.sin(q@d*(1+.45*i)+rng.uniform(0,7))/(1+.5*i)
    return o/2.4


class Animal:
    # soft is how gradually the skin goes over from one joint to the next, and join how much a leg
    # melts into the body. Something a good deal bigger than a dog wants more of both.
    def __init__(self,key):
        self.key=key;self.soft=.0065;self.join=.022;self.bones=[];self.at={};self.parent={};self.blobs=[];self.groups=[];self.cuts=[];self.extras=[]
    def bone(self,name,parent,x,y,z):
        self.bones.append(name);self.at[name]=np.array([x,y,z],float);self.parent[name]=parent
    def pair(self,name,parent,x,y,z,own=True):
        """The same joint on both sides. own=False hangs both from one middle joint."""
        for s,k in (('L',1),('R',-1)):self.bone(name+'_'+s,parent+'_'+s if own else parent,x*k,y,z)
    # ---- blobs. group is what melts together before joining the rest.
    def cone(self,bone,a,b,r0,r1,group='body',tag='',flat=None,k=.02):
        self.blobs.append(dict(kind='cone',bone=bone,a=np.array(a,float),b=np.array(b,float),r0=r0,r1=r1,group=group,tag=tag or group,flat=flat,k=k))
    def ball(self,bone,c,r,group='body',tag='',k=.02):
        r=np.array(r if hasattr(r,'__len__') else (r,r,r),float)
        self.blobs.append(dict(kind='ball',bone=bone,a=np.array(c,float),r=r,group=group,tag=tag or group,k=k))
    def both(self,fn,bone,*a,**k):
        for s,m in (('L',1),('R',-1)):
            g=k.get('group','body');q=dict(k)
            if g!='body':q['group']=g+s;q.setdefault('tag',g)
            f=lambda v:(v[0]*m,v[1],v[2]) if hasattr(v,'__len__') else v
            args=[f(v) if i<(2 if fn==self.cone else 1) else v for i,v in enumerate(a)]
            fn(bone+'_'+s if bone+'_'+s in self.at else bone,*args,**q)
    def cut(self,a,b,r0,r1,flat=None,k=.004):self.cuts.append(dict(kind='cone',a=np.array(a,float),b=np.array(b,float),r0=r0,r1=r1,flat=flat,k=k))
    @staticmethod
    def far(b,p):
        if b['kind']=='ball':
            q=(p-b['a'])/b['r'];n=np.linalg.norm(q,axis=-1);m=np.linalg.norm(q/b['r'],axis=-1)
            return n*(n-1)/np.maximum(m,1e-6)
        q=p-b['a'];d=b['b']-b['a']
        if b['flat'] is not None:
            f=np.array(b['flat'],float);q=q/f;d=d/f
        t=np.clip((q@d)/max(d@d,1e-9),0,1);w=np.linalg.norm(q-t[...,None]*d,axis=-1)-(b['r0']+(b['r1']-b['r0'])*t)
        return w*(min(b['flat']) if b['flat'] is not None else 1)
    @staticmethod
    def melt(a,b,k):
        h=np.maximum(k-np.abs(a-b),0)/k;return np.minimum(a,b)-h*h*k*.25
    def field(self,p):
        groups={}
        for b in self.blobs:
            d=self.far(b,p);g=b['group'];groups[g]=d if g not in groups else self.melt(groups[g],d,b['k'])
        out=groups.pop('body')
        for g,d in groups.items():out=self.melt(out,d,self.join)
        for c in self.cuts:out=-self.melt(-out,self.far(c,p),c['k'])
        return out
    def skin(self,size):
        from skimage.measure import marching_cubes
        lo=np.min([np.minimum(b['a'],b.get('b',b['a']))-(np.max(b['r']) if 'r' in b else max(b['r0'],b['r1'])) for b in self.blobs],0)-size*3
        hi=np.max([np.maximum(b['a'],b.get('b',b['a']))+(np.max(b['r']) if 'r' in b else max(b['r0'],b['r1'])) for b in self.blobs],0)+size*3
        axes=[np.arange(lo[i],hi[i]+size,size) for i in range(3)]
        g=np.stack(np.meshgrid(*axes,indexing='ij'),-1);v=self.field(g.reshape(-1,3)).reshape(g.shape[:3])
        p,f,_,_=marching_cubes(v,0,spacing=(size,)*3);p=p+lo
        for _ in range(2):                                   # onto the true surface
            p-=self.slope(p)*self.field(p)[:,None]
        n=self.slope(p)
        a=np.cross(p[f[:,1]]-p[f[:,0]],p[f[:,2]]-p[f[:,0]]);good=np.linalg.norm(a,axis=1)>1e-9;f=f[good];a=a[good]
        if (a*n[f[:,0]]).sum(1).mean()>0:f=f[:,::-1]           # clockwise is the front in Godot
        # Which joints pull on it, and which blob it belongs to for its colour.
        d=np.stack([self.far(b,p) for b in self.blobs],1);tags=np.array([b['tag'] for b in self.blobs])[d.argmin(1)]
        w=np.zeros((len(p),len(self.bones)))
        near=np.exp(-(d-d.min(1,keepdims=True))/self.soft)
        for i,b in enumerate(self.blobs):w[:,self.bones.index(b['bone'])]=np.maximum(w[:,self.bones.index(b['bone'])],near[:,i])
        # A joint shares the skin round it with the bone above.
        for i,b in enumerate(self.blobs):
            q=self.parent[b['bone']]
            if q is None or b['kind']!='cone':continue
            t=np.exp(-(np.linalg.norm(p-self.at[b['bone']],axis=1)/(b['r0']*.85))**2)*.5*near[:,i]
            j=self.bones.index(q);w[:,j]=np.maximum(w[:,j],t)
        return dict(p=p,n=n,f=f,w=w,tag=tags)
    def slope(self,p,e=.0012):
        g=np.stack([self.field(p+o)-self.field(p-o) for o in np.eye(3)*e],1);return g/np.maximum(np.linalg.norm(g,axis=1,keepdims=True),1e-9)
    # ---- hard bits with their own colour: eyes, beaks, claws, feathers. colour is one colour or a list of them.
    def add(self,bone,p,n,f,colour,double=False,shine=0):
        p=np.array(p,float);n=np.array(n,float);f=np.array(f)
        w=np.zeros((len(p),len(self.bones)))
        if isinstance(bone,str):w[:,self.bones.index(bone)]=1
        else:
            for k,v in bone.items():w[:,self.bones.index(k)]=v
        if double:
            m=len(p);p=np.concatenate([p,p]);n=np.concatenate([n,-n]);w=np.concatenate([w,w]);f=np.concatenate([f,f[:,::-1]+m])
            if not isinstance(colour,(str,dict)):colour=np.concatenate([colour,colour])
        self.extras.append(dict(p=p,n=n,f=f,w=w,colour=colour,shine=shine))
    def tube(self,bone,a,b,r0,r1,colour,seg=8,flat=(1,1),shine=0,cap=True):
        a,b=np.array(a,float),np.array(b,float);d=b-a;d/=np.linalg.norm(d);u=np.cross(d,[0,0,1] if abs(d[2])<.9 else [0,1,0]);u/=np.linalg.norm(u);v=np.cross(d,u)
        p=[];n=[];f=[]
        for c,r in ((a,r0),(b,r1)):
            for i in range(seg):
                t=i/seg*math.tau;o=u*math.cos(t)*flat[0]+v*math.sin(t)*flat[1];p.append(c+o*r);n.append(o/np.linalg.norm(o))
        for i in range(seg):
            j=(i+1)%seg;f+=[[i,j,seg+i],[j,seg+j,seg+i]]
        if cap:
            p.append(b+d*r1*.8);n.append(d);f+=[[seg+i,seg+(i+1)%seg,2*seg] for i in range(seg)]
        self.add(bone,p,n,self.facing(p,n,f),colour,shine=shine)
    @staticmethod
    def facing(p,n,f):
        p,n,f=np.array(p),np.array(n),np.array(f);a=np.cross(p[f[:,1]]-p[f[:,0]],p[f[:,2]]-p[f[:,0]]);bad=(a*n[f].sum(1)).sum(1)>0;f[bad]=f[bad][:,::-1];return f
    def eye(self,bone,c,r,look,iris,pupil='round',dark='0b0a0c',white=None,squash=1.,size=.62):
        """A ball that is painted looking along `look`."""
        look=np.array(look,float);look/=np.linalg.norm(look);m,k=17,22;p=[];f=[]
        side=np.cross([0,1,0],look);side/=np.linalg.norm(side);up=np.cross(look,side)
        for i in range(m+1):
            a=math.pi*(i/m)**1.35
            for j in range(k):
                b=j/k*math.tau;p.append(look*math.cos(a)+(side*math.cos(b)+up*math.sin(b))*math.sin(a))
        n=np.array(p)
        for i in range(m):
            for j in range(k):q=(j+1)%k;f+=[[i*k+j,(i+1)*k+j,i*k+q],[i*k+q,(i+1)*k+j,(i+1)*k+q]]
        x,y,z=n@side,n@up,n@look;out=np.hypot(x,y);front=z>0
        hole=np.hypot(x/(.16 if pupil=='slit' else .42)*.42,y/(.52 if pupil=='slit' else .42)*.42)/.42 if pupil!='bar' else np.hypot(x/.5,y/.2)
        P=c+n*r*np.array([1,squash,1]);self.add(bone,P,n,self.facing(P,n,f),dict(kind='eye',iris=iris,out=out/size,hole=hole/ (1 if pupil!='round' else 1.15),front=front,dark=dark,white=white or dark,glint=np.hypot(x+.22,y-.30)<.17),shine=1)
    # ---- out it goes
    def save(self,coats,paint,size,low):
        doc={'id':self.key,'bones':[[b,self.parent[b] or '',*[round(float(v),5) for v in self.at[b]]] for b in self.bones],'coats':{},'meshes':[]}
        for level,s in enumerate((size,low)):
            k=self.skin(s);P=[k['p']];N=[k['n']];F=[k['f']];W=[k['w']];at=len(k['p']);S=[np.zeros(at)]
            for e in self.extras:
                if e.get('fine') and level:continue
                P.append(e['p']);N.append(e['n']);F.append(e['f']+at);W.append(e['w']);S.append(np.full(len(e['p']),e['shine']));at+=len(e['p'])
            p,n,f,w,shine=(np.concatenate(v) for v in (P,N,F,W,S))
            top=np.argsort(-w,1)[:,:4];q=np.take_along_axis(w,top,1);q[q<.03]=0;q/=q.sum(1,keepdims=True)
            lo,hi=p.min(0),p.max(0)
            enc=lambda a,t:base64.b64encode(np.ascontiguousarray(a.astype(t)).tobytes()).decode()
            mesh=dict(count=len(p),lo=[round(float(v),5) for v in lo],hi=[round(float(v),5) for v in hi],p=enc(np.round((p-lo)/(hi-lo)*65535),'<u2'),n=enc(np.round(n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-6)*127),'i1'),
                f=enc(f,'<u2' if len(p)<65536 else '<u4'),b=enc(top,'u1'),w=enc(np.round(q*255),'u1'),s=enc(shine*255,'u1'),c={})
            for name,coat in coats.items():
                c=[np.clip(paint(k['p'],k['n'],k['tag'],coat),0,1)]
                for e in self.extras:
                    if e.get('fine') and level:continue
                    c.append(self.tint(e,coat))
                if level==0:
                    # Lids match the skin nearest the eyes.
                    eyes=np.concatenate([e['p'] for e in self.extras if isinstance(e['colour'],dict) and 'iris' in e['colour']]);near=np.argsort(np.linalg.norm(k['p'][:,None]-np.stack([eyes[:len(eyes)//2].mean(0),eyes[len(eyes)//2:].mean(0)])[None],axis=2).min(1))[:60]
                    doc.setdefault('lids',{})[name]=''.join('%02x'%int(v*255) for v in c[0][near].mean(0))
                mesh['c'][name]=enc(np.round(np.clip(np.concatenate(c),0,1)*255),'u1')
            doc['meshes'].append(mesh);print(self.key,'level',level,len(p),'points',len(f),'faces')
        doc['coats']=list(coats)
        OUT.joinpath('models').mkdir(parents=True,exist_ok=True);(OUT/'models'/(self.key+'.json')).write_text(json.dumps(doc)+'\n')
    @staticmethod
    def tint(e,coat):
        c=e['colour'];m=len(e['p'])
        if callable(c):return np.clip(c(coat),0,1)
        if isinstance(c,str):return np.tile(rgb(coat.get(c,c) if not all(x in '0123456789abcdef' for x in c) or len(c)!=6 else c),(m,1))
        if isinstance(c,dict) and 'names' in c:
            # Several of the coat's colours, one for each point, and how light.
            q=np.array([rgb(coat.get(k,k)) for k in c['names']])[c['which']]*np.array(c['light'])[:,None]
            return np.concatenate([q,q]) if len(q)*2==m else q
        if isinstance(c,dict):
            iris=rgb(coat.get(c['iris'],c['iris']));o=np.tile(rgb(c['white']),(m,1));ring=(c['out']<1)&c['front']
            o[ring]=iris*(1.18-.42*c['out'][ring][:,None]);o[(c['hole']<1)&c['front']]=rgb(c['dark']);o[c['glint']&c['front']]=1;return o
        return np.array(c)
