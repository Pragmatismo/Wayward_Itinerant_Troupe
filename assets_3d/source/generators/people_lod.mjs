import {readFileSync, writeFileSync} from 'node:fs';
import {join as pathJoin} from 'node:path';
import {deflateSync} from 'node:zlib';

// Build from Blender's packed Y-up GLBs. Coordinates below are in millimetres.
const {sin,cos,abs,PI:pi,exp,max,min,sqrt,round,floor,hypot}=Math;
const seq=(n,f)=>Array.from({length:n},(_,i)=>f(i));
const add=(a,b)=>a.map((x,i)=>x+b[i]);
const sub=(a,b)=>a.map((x,i)=>x-b[i]);
const mul=(a,x)=>a.map(v=>v*x);
const dot=(a,b)=>a.reduce((s,x,i)=>s+x*b[i],0);
const unit=a=>mul(a,1/(hypot(...a)||1));
const cross=([x,y,z],[u,v,w])=>[y*w-z*v,z*u-x*w,x*v-y*u];
const mix=(a,b,x)=>add(mul(a,1-x),mul(b,x));
const clamp=x=>min(1,max(0,x));
function smooth(x) { x=clamp(x); return x*x*(3-2*x); }
const rgb=hex=>hex.match(/../g).map(b=>parseInt(b,16));
function read(bytes) {
    const len=new DataView(bytes.buffer,bytes.byteOffset).getUint32(12,true);
    const doc=JSON.parse(String.fromCharCode(...bytes.subarray(20,20+len)));
    function array(i) {
        const a=doc.accessors[i], view=doc.bufferViews[a.bufferView];
        const Type={5121:Uint8Array,5123:Uint16Array,5125:Uint32Array,5126:Float32Array}[a.componentType];
        const size={VEC2:2,VEC3:3,VEC4:4,SCALAR:1,MAT4:16}[a.type];
        if (view.byteStride) throw new Error("Expected packed attributes");
        return new Type(bytes.buffer,bytes.byteOffset+28+len+(view.byteOffset||0)+(a.byteOffset||0),a.count*size);
    }
    return {doc,array};
}
function cage({doc,array},scale) {
    const body=doc.meshes[0].primitives.find(p=>doc.materials[p.material].name==="Skin");
    const {POSITION,JOINTS_0,WEIGHTS_0}=body.attributes;
    const pos=array(POSITION), joints=array(JOINTS_0), weights=array(WEIGHTS_0), order=array(body.indices);
    const verts=seq(pos.length/3,i=>({
        p:seq(3,k=>pos[3*i+k]*1000/scale),
        w:seq(4,k=>[joints[4*i+k],weights[4*i+k]]).filter(pair=>pair[1]>0)
    }));
    // Keep the remeshed shell and replace the original head and finger guides.
    const groups=seq(verts.length,i=>i);
    function root(i) {
        while (groups[i]!==i) i=groups[i]=groups[groups[i]];
        return i;
    }
    const faces=seq(order.length/3,i=>Array.from(order.subarray(i*3,i*3+3)));
    for (const [a,b,c] of faces) {
        groups[root(b)]=root(a);
        groups[root(c)]=root(a);
    }
    const counts=new Map();
    for (const i of groups) counts.set(root(i),(counts.get(root(i))||0)+1);
    const largest=[...counts].sort((a,b)=>b[1]-a[1])[0][0];
    const index=new Map();
    const vertices=verts.filter((v,i)=>{
        if (root(i)!==largest) return false;
        index.set(i,index.size);
        return true;
    });
    return {vertices,faces:faces.filter(([a])=>index.has(a)).map(f=>f.map(i=>index.get(i)))};
}
function blend(a,b) {
    const weight=new Map(a.w);
    for (const [id,x] of b.w) weight.set(id,(weight.get(id)||0)+x);
    const w=[...weight].sort((a,b)=>b[1]-a[1]).slice(0,4);
    const sum=w.reduce((s,p)=>s+p[1],0);
    return {p:mix(a.p,b.p,.5),w:w.map(([id,x])=>[id,x/sum])};
}
function normals({vertices,faces}) {
    for (const v of vertices) v.n=[0,0,0];
    for (const [a,b,c] of faces) {
        const n=cross(sub(vertices[b].p,vertices[a].p),sub(vertices[c].p,vertices[a].p));
        for (const i of [a,b,c]) vertices[i].n=add(vertices[i].n,n);
    }
    for (const v of vertices) v.n=unit(v.n);
}
// Sculpt the male chest on the rib cage, before computing normals and LODs.
// The lower pec edge rises into the armpit. Its upper fibres taper towards
// the clavicle, leaving a shallow groove where they meet the deltoid.
function maleTorso(p) {
    const [sx,y,z]=p,x=abs(sx);
    if (y<1220 || y>1530) return;
    const lateral=smooth((x-80)/95);
    const bottom=1289+48*lateral;
    const pec=smooth((y-bottom+34)/76)*smooth((1476-y)/92)
        *smooth((186-x)/63)*smooth((z-18)/55);
    const centre=smooth(x/38);
    p[2]+=pec*(6+10*centre+11*lateral);
    const cap=bump(x,y,230,1418,58,63)*smooth((x-154)/54);
    p[0]+=Math.sign(sx)*7*cap;
    p[2]+=z*.14*cap;
    p[1]+=7*bump(x,y,179,1482,55,46);
    p[2]-=4*bump(x,y,162+.46*(y-1390),1390,17,58)*smooth((z-25)/44);
}

// Subdivide and relax the entire body before deriving the two lighter versions.
function bodyLevels(input,scale,skin,mara) {
    const src=cage(input,scale);
    const vertices=src.vertices,count=vertices.length,edges=new Map(),faces=[];
    function split(a,b) {
        const k=min(a,b)*count+max(a,b);
        if (!edges.has(k)) edges.set(k,vertices.push(blend(vertices[a],vertices[b]))-1);
        return edges.get(k);
    }
    for (const [a,b,c] of src.faces) {
        const i=split(a,b),j=split(b,c),k=split(c,a);
        faces.push([a,i,k],[i,b,j],[k,j,c],[i,j,k]);
    }
    const neighbors=vertices.map(()=>new Set());
    for (const [a,b,c] of faces) {
        neighbors[a].add(b); neighbors[b].add(c); neighbors[c].add(a);
    }
    for (let pass=0;pass<3;pass++) {
        const moved=vertices.map((v,i)=>{
            const adj=[...neighbors[i]];
            const centre=mul(adj.reduce((s,j)=>add(s,vertices[j].p),[0,0,0]),1/adj.length);
            return mix(v.p,centre,v.p[1]<8 ? .06 : .52);
        });
        vertices.forEach((v,i)=>v.p=moved[i]);
    }
    for (const v of vertices) {
        const [x,y,z]=v.p;
        if (!mara) maleTorso(v.p);
        const collar=1448-18*cos(x*.02);
        const ridge=exp(-(((y-collar)/11)**2))*smooth((z-33)/52);
        v.p[2]+=2*ridge;
        const tone=1-.085*smooth((y-1490)/100)+.05*ridge-.04*exp(-(((y-500)/50)**2));
        v.c=mul(skin,tone);
    }
    const high={vertices,faces};
    normals(high);
    const medium={vertices:vertices.slice(0,count),faces:src.faces};
    return [high,medium,reduceBody(medium,990)];
}
// Collapse independent short edges first, penalizing curvature and preserving
// the two common neighbours on a closed triangular surface.
function reduceBody(mesh,goal) {
    let vertices=mesh.vertices.map(v=>({...v})),faces=mesh.faces;
    while (vertices.length>goal) {
        const adjacent=vertices.map(()=>new Set()),candidates=[];
        for (const f of faces) for (let i=0;i<3;i++) {
            const a=f[i],b=f[(i+1)%3];
            adjacent[a].add(b);
            if (a>=b) continue;
            const u=vertices[a],v=vertices[b],delta=sub(u.p,v.p);
            candidates.push([dot(delta,delta)*(1+10*(1-dot(u.n,v.n))),a,b]);
        }
        candidates.sort((a,b)=>a[0]-b[0]);
        const used=new Set(),ids=vertices.map((v,i)=>i);
        let left=vertices.length;
        for (const [,a,b] of candidates) {
            if (left<=goal) break;
            if (used.has(a)||used.has(b)) continue;
            if ([...adjacent[a]].filter(i=>adjacent[b].has(i)).length!==2) continue;
            const u=vertices[a],v=vertices[b],merged=blend(u,v);
            merged.c=mix(u.c,v.c,.5);
            vertices[a]=merged;
            ids[b]=a;
            used.add(a);used.add(b);
            for (const i of adjacent[a]) used.add(i);
            for (const i of adjacent[b]) used.add(i);
            left--;
        }
        if (left===vertices.length) throw new Error("Body reduction stalled");
        const remap=new Map();
        vertices=vertices.filter((v,i)=>{
            if (ids[i]!==i) return false;
            remap.set(i,remap.size);
            return true;
        });
        faces=faces.map(f=>f.map(i=>remap.get(ids[i]))).filter(([a,b,c])=>a!==b&&a!==c&&b!==c);
        normals({vertices,faces});
    }
    return {vertices,faces};
}
// Each region gets its own budget. Sample the master lattice at all three
// resolutions, carrying over normals, UVs and joint influences.
function rings(cols,rows,fn) {
    const [n,m]=[cols[0],rows[0]];
    const points=seq(m,j=>seq(n,i=>fn(i*2*pi/n,j/(m-1))));
    return cols.map((width,l)=>{
        const height=rows[l],vertices=[],faces=[];
        if (!width) return {vertices,faces};
        for (let j=0;j<height;j++) {
            const ring=points[round(j*(m-1)/(height-1))];
            for (let i=0;i<width;i++) {
                vertices.push({...ring[round(i*n/width)%n]});
                if (j+1<height) {
                    const a=j*width+i,b=j*width+(i+1)%width;
                    faces.push([a,b,b+width],[a,b+width,a+width]);
                }
            }
        }
        const last=width*(height-1);
        for (let i=1;i<width-1;i++) faces.push([0,i+1,i],[last,last+i,last+i+1]);
        if (l===0) {
            normals({vertices,faces});
            vertices.forEach((v,i)=>points[floor(i/n)][i%n].n=v.n);
        }
        return {vertices,faces};
    });
}
function join(meshes) {
    const vertices=[],faces=[];
    for (const part of meshes) {
        const offset=vertices.length;
        for (const f of part.faces) faces.push(f.map(i=>i+offset));
        vertices.push(...part.vertices);
    }
    return {vertices,faces};
}
function spline(path,t) {
    const s=t*(path.length-1),i=min(floor(s),path.length-2),u=s-i;
    const a=path[max(0,i-1)],b=path[i],c=path[i+1],d=path[min(i+2,path.length-1)];
    return b.map((v,k)=>v+.5*u*(c[k]-a[k]+u*(2*a[k]-5*v+4*c[k]-d[k]+u*(3*(v-c[k])+d[k]-a[k]))));
}
function bump(x,y,cx,cy,w,h) {
    return exp(-(((x-cx)/w)**2+((y-cy)/h)**2));
}
function face(mara,head) {
    const profile=[[-3,14,69,18,22],[1,29,53,44,50],[10,43,39,63,71],
        [32,mara?60:71,18,86,90],[61,83,9,86,103],[80,90,6,87,108],
        [105,91,4,90,109],[131,92,2,95,108],[161,90,0,95,107],
        [187,81,0,83,97],[208,64,1,64,78],[223,39,0,40,45],[230,8,0,8,10]];
    const levels=rings([104,48,22],[76,36,16],(t,v)=>{
        const [y,width,centre,front,back]=spline(profile,v);
        const x=width*sin(t),arc=(t>=pi?t-2*pi:t)*92,a=abs(arc),eye=mara?105:104;
        const relief=4.6*bump(a,y,49,78,28,21)-4*bump(a,y,35,eye,25,14)
            +4.7*bump(a,y,35,eye,16,8)+2.5*bump(a,y,35,eye+17,24,6)
            +3.8*bump(a,y,0,38,22,9)+1.3*bump(a,y,0,33,24,8)
            +2.2*bump(a,y,0,16,19,7)+10*bump(a,y,0,89,9,29)
            +(mara?17:20)*bump(a,y,0,72,10,10)+8*bump(a,y,10,68,6,5)
            +2*bump(a,y,0,44,20,4)-bump(a,y,0,51,3,5);
        const z=centre+(cos(t)>0?front:back)*cos(t)+relief*smooth((121-a)/34);
        return {p:[x,1571+y,z],uv:[max(.001,min(.999,.5+arc/296)),1-(y+12)/252],w:head};
    });
    for (const mesh of levels) {
        const seam=new Map();
        for (const f of mesh.faces) {
            const us=f.map(i=>mesh.vertices[i].uv[0]);
            if (min(...us)>.01||max(...us)<.99) continue;
            f.forEach((i,k)=>{
                const v=mesh.vertices[i];
                if (v.uv[0]<.01) {
                    if (!seam.has(i)) seam.set(i,mesh.vertices.push({...v,uv:[.999,v.uv[1]]})-1);
                    f[k]=seam.get(i);
                }
            });
        }
    }
    return levels;
}

function makeLevels(input,mara,scale) {
    const names=input.doc.skins[0].joints.map(i=>input.doc.nodes[i].name);
    const bone=name=>{
        if (!names.includes(name)) throw new Error(name);
        return [[names.indexOf(name),1]];
    };
    const head=bone('head');
    const skin=rgb(mara?'b87550':'e1a077'),hair=rgb(mara?'402633':'70402e');
    const nail=mix(skin,[255,209,199],.34);
    const parts=[bodyLevels(input,scale,skin,mara)];
    const oval=(origin,radius,c,w,cols=[12,7,4],rows=[9,6,4])=>{
        parts.push(rings(cols,rows,(t,f)=>{
            const a=(f-.5)*3.02;
            const q=[cos(a)*sin(t),sin(a),cos(a)*cos(t)];
            return {p:origin.map((x,i)=>x+radius[i]*q[i]),c,w};
        }));
    };
    for (const side of [-1,1]) {
        const label=side<0?'_R':'_L';
        const hand=bone('fingers'+label)[0][0],tip=bone('tips'+label)[0][0];
        for (const [i,len] of [64,78,85,78].entries()) {
            const x=side*((mara?188:212)+119),z=21+i*21,end=788-len,r=i?10.3:9;
            const knots=[[0,.24,8],[2,.65,7],[6,.88,6],[11,.95,5],[22,.92,3],[28,1,2],
                [39,.96,1],[45,1.02,0],[len,1.06,0],[len+14,1.08,0]];
            parts.push(rings([12,8,4],[12,7,5],(a,f)=>{
                const [h,width,curl]=spline(knots,f);
                const y=end+h,b=smooth((y-735)/22);
                return {p:[x-side*curl+r*width*sin(a),y,z+r*width*cos(a)],c:skin,w:[[hand,b],[tip,1-b]]};
            }));
            oval([x+side*4,end+12,z],[2,7,6],nail,[[tip,1]],[8,0,0],[7,0,0]);
        }
        const toe=bone('toe'+label);
        const toes=[[-33,194,15],[-8,195,11.5],[13,190,10.5],[32,183,9.6],[48,172,9]];
        for (const [i,[dx,depth,radius]] of toes.entries()) {
            const x=side*(103+dx);
            oval([x,21,depth-7],[radius,18-i,24],skin,toe,[12,6,4],[9,5,3]);
            oval([x,37-i,depth],[radius*.65,1.6,8],nail,toe,[8,0,0],[7,0,0]);
        }
        oval([side*91,1652,2],[18,33,17],skin,head,[16,10,5]);
        oval([side*97,1655,12],[9,19,7],skin.map((x,i)=>x*[.87,.69,.71][i]),head);
        oval([side*96,1651,18],[4,9,3],skin,head,[10,0,0],[7,0,0]);
        if (mara) oval([side*99,1627,13],[5.8,5.8,5.8],rgb('edb459'),head);
    }
    parts.push(rings([108,42,15],[22,11,6],(t,f)=>{
        const side=abs((t+pi)%(2*pi)-pi);
        const edge=-.25+.63*cos(t)+.11*cos(2*t)-.06*sin(3*t+.3)-.16*exp(-(((side-1.14)/.105)**2));
        const a=edge+f*(pi/2-.019-edge);
        const wave=28*t+f*13+1.2*cos(6*t+2*f)+.65*sin(4*t-6*f);
        const radius=cos(a)*(.994+.016*sin(wave)+.006*sin(2*wave));
        const shade=.8+.12*sin(wave)+.14*f+.045*sin(2*wave)+.07*cos(5*t);
        return {p:[102*radius*sin(t),1697+122*sin(a),-8+119*radius*cos(t)],w:head,c:mul(hair,shade)};
    }));
    function lock(path,normal,tint=1,cols=[14,7,4],rows=[17,10,5]) {
        parts.push(rings(cols,rows,(t,f)=>{
            const [x,y,z,w,h]=spline(path,f);
            const v=unit(sub(spline(path,clamp(f+.01)),spline(path,clamp(f-.01))).slice(0,3));
            const across=unit(cross(v,normal)),out=cross(across,v);
            const offset=add(mul(out,h*cos(t)),mul(across,w*sin(t)));
            const c=mul(hair,tint*(.91+.12*cos(t)+.12*sin(t*3+.45)+.08*sin(pi*f)));
            return {p:add([x,y+1571,z],offset),w:head,c};
        }));
    }
    for (const k of [-1,1])
        lock([[k*68,191,49,6,4],[k*85,164,40,18,10],[k*90,133,30,15,9],[k*86,mara?101:93,31,2,2]],[k,0,.25]);
    if (mara) {
        oval([0,1756,-124],[65,66,61],hair,head,[32,14,8],[10,7,5]);
        for (let i=0;i<6;i++) {
            const angle=i*pi/3;
            const path=seq(7,j=>{
                const s=pi*.94*j/6,r=63*sin(s);
                return [r*sin(angle+s*.44),185+r*cos(angle+s*.44),-122-57*cos(s),4+24*sin(s),5+8*sin(s)];
            });
            lock(path,[sin(angle+.65),cos(angle+.65),-.1],1+.04*(i%3),[10,6,4],[14,8,4]);
        }
        lock([[28,177,87,4,3],[-5,179,102,14,10],[-48,167,91,20,12],[-79,158,58,15,10],[-91,157,13,4,3]],
             [0,.52,1],1.07,[18,10,5],[23,12,6]);
        lock([[21,181,87,2,4],[52,170,88,17,11],[80,146,57,15,9],[91,139,22,4,5]],[0,.45,1],1.03);
        lock([[-42,164,90,1,1],[-72,144,73,3,3],[-79,121,62,2,2],[-84,107,50,.6,.6]],[-1,0,1],1.17,[8,0,0]);
    } else {
        for (let i=0;i<4;i++) {
            lock([[-73+i*5,156+i*7,47,5,5],[-48+i*3,179+i*7,87-i*7,15,13],[-10+i*5,176+i*11,106-i*7,17,13],
                  [24+i*7,160+i*14,101-i*7,11,9],[33+i*12,150+i*14,94-i*10,.7,.6]],
                 [0,.42,1],1.06-.038*i,[16,9,5],[22,12,6]);
        }
        lock([[22,203,53,6,6],[52,186,85,16,11],[75,163,68,13,11],[86,142,40,1,1]],[.5,.3,1]);
        lock([[-58,184,70,5,4],[-74,160,65,13,11],[-84,134,46,2,2]],[-1,.1,1],.98);
        lock([[-53,171,83,1,1],[-23,160,103,3,3],[4,154,106,2,2],[16,144,99,.6,.6]],[0,0,1],1.09,[8,0,0]);
    }
    return face(mara,head).map((portrait,i)=>[join(parts.map(p=>p[i])),portrait]);
}

// Paint the face in the same coordinates used for its relief. Work in sRGB,
// then downsample in linear light for the intermediate and distant figures.
const linear = v => v<=.04045 ? v/12.92 : ((v+.055)/1.055)**2.4;
const encode = v => v<=.0031308 ? v*12.92 : 1.055*v**(1/2.4)-.055;

function paint(mara, size=1024) {
    const buffer=new Uint8Array(size*size*3);
    const skin=rgb(mara?'b87550':'e1a077');
    const colours=new Map();
    let seed=mara?23:26;
    function random() {seed=seed*16807%2147483647; return seed/2147483647;}
    const freckles=seq(mara?34:16,i=>[(7+random()*61)*(i%2?1:-1),75+13*random(),.4+.7*random(),.1+.25*random()]);
    let R,G,B;
    function ink(code,amount) {
        if (amount<.001) return;
        if (!colours.has(code)) colours.set(code,rgb(code));
        const c=colours.get(code);
        R+=(c[0]-R)*clamp(amount);
        G+=(c[1]-G)*clamp(amount);
        B+=(c[2]-B)*clamp(amount);
    }
    const disc=(x,y,r,fade=.45)=>smooth((r+fade*.5-sqrt(x*x+y*y))/fade);
    for (let j=0;j<size;j++) for (let i=0;i<size;i++) {
        const y=240-252*(j+.5)/size,x=296*((i+.5)/size-.5),a=abs(x);
        R=skin[0]; G=skin[1]; B=skin[2];
        ink('713938',.20*bump(a,y,87,76,25,52));
        ink('ffcf9a',.20*bump(a,y,0,135,46,38));
        ink('fff1cb',.17*bump(a,y,0,18,16,7));
        ink(mara?'df6062':'ed7755',(mara?.37:.29)*bump(a,y,53,80,26,14));
        ink('fff0d2',.19*bump(a,y,44,84,16,4));
        ink('813f3f',.29*bump(a,y,34,103,24,13));
        ink('9b4840',.34*bump(a,y,0,63,15,5));
        ink('fff2cd',.28*bump(a,y,0,89,4,16));
        ink('ffedc4',.4*bump(a,y,0,74,4,2));
        if (!mara) {
            const beard=smooth((68+.004*a*a-y)/24)*smooth((a-17)/26)+smooth((36-y)/18);
            ink('6d4c40',.14*clamp(beard)*smooth((98-a)/20)*smooth((y+4)/11));
        }
        if (y>72&&y<91&&a<72)
            for (const [cx,cy,r,alpha] of freckles) ink('6a301f',alpha*disc(x-cx,y-cy,r,.6));
        if (a<66&&y>88&&y<138) {
            const X=a-36,u=X/(mara?20:19),Y=y-(mara?105:104)-(mara?1.15:.5)*u;
            const arch=max(0,1-u*u);
            const upper=(mara?9.7:8.1)*arch*(1-.16*u),lower=-(mara?7.1:6.4)*arch*(1+.20*u);
            const span=smooth((1.01-abs(u))*50);
            const eye=span*smooth((upper-Y+.24)*2.2)*smooth((Y-lower+.24)*2.2);
            ink('763630',.48*span*smooth((Y-lower+1.6)*1.4)*smooth((upper-Y+2)*2));
            ink('fff5e5',eye);
            ink('84615d',.22*eye*smooth((Y-upper+5)/4));
            const dx=X+1.5,dy=Y-.75,r=mara?8.5:7.6;
            const iris=disc(dx,dy,r)*eye;
            ink(mara?'2d171b':'172f34',iris);
            ink(mara?'975229':'357576',iris*disc(dx,dy,r-1.15));
            ink(mara?'ffa83e':'91d6b5',iris*.75*smooth((-dy+2)/9)*disc(dx,dy,r-1.8));
            ink('191426',.6*iris*smooth((dy+2.5)/7));
            ink('170f19',disc(dx,dy,r*.56)*eye);
            ink('fffef7',disc(dx+Math.sign(x)*2.85,dy-2.75,2.05)*eye);
            ink('fff5d3',disc(dx-Math.sign(x)*2.65,dy+3.1,.83)*eye*.88);
            ink('431e20',span*.38*smooth((1.25-abs(Y-upper-4.6*arch))/1.35));
            const stroke=(mara?2.25:1.45)*sqrt(arch)+.35;
            ink('301924',span*smooth((Y-upper+.55)*2)*smooth((upper+stroke-Y)*2));
            if (mara) ink('301924',smooth((u-.76)*12)*smooth((1.30-u)*6)*smooth((Y-12*(u-1)+.4)*2)*smooth((3+2*(u-1)-Y)*2));
            const b=(a-36)/25;
            const line=127+(mara?3.4:2.1)*cos(2.35*(b+.12))-2.5*b**3+(x>0?(mara?1.35:2.45):0);
            const thick=(.35+(mara?2.8:3.9)*sqrt(max(0,1-b*b)))*(1-.49*b);
            ink(mara?'39212a':'603227',smooth((1-abs(b))*20)*smooth((thick+.45-abs(y-line))*1.4));
        }
        if (a<40 && y<75) {
            ink('61272a',.74*disc((a-7.65)*.52,y-65.5-.14*(a-7.65),1.52,.95));
            ink('fcad80',.42*bump(a,y,0,68,3,3));
            const width=mara?26:27,v=a/width,lip=max(0,1-v*v);
            const edge=y-(37+v*v*(4.6+Math.sign(x)*1.4));
            const top=(mara?5.3:4)*lip*(1+.24*exp(-(((v-.31)/.23)**2))-.16*exp(-((v/.15)**2)));
            const bottom=-(mara?6.2:5)*lip;
            ink('843e36',.27*bump(a,y,0,29,13,2));
            ink(mara?'a73945':'ac5647',smooth((top-edge+.3)*2)*smooth((edge-bottom+.3)*2)*smooth((1-v)*20));
            ink(mara?'ef736b':'e48364',smooth((edge-bottom+.2)*1.7)*smooth(-edge)*smooth((1-v)*6)*.83);
            ink('501c2a',smooth((1.05-v)*12)*smooth((1.3-abs(edge-.43*cos(8*v)))*2));
            ink('ffbc9f',.59*smooth((.54-v)*4)*smooth((1-abs(edge+.6*bottom))*2));
            ink('70252c',.56*bump(a,y,width,42,2.5,2));
        }
        const k=3*(i+j*size);
        buffer[k]=round(R);buffer[k+1]=round(G);buffer[k+2]=round(B);
    }
    return buffer;
}

function downsample(src,size) {
    const pixels=new Uint8Array(size*size*3);
    const table=seq(256,i=>linear(i/255));
    for (let i=0;i<pixels.length;i++) {
        const row=floor(i/(3*size)),x=floor(i/3)%size;
        const k=(row*4*size+2*x)*3+i%3;
        const below=k+size*6;
        pixels[i]=round(255*encode((table[src[k]]+table[src[k+3]]+table[src[below]]+table[src[below+3]])*.25));
    }
    return pixels;
}
const ascii = str => Uint8Array.from(str,c=>c.charCodeAt(0));
function concat(...chunks) {
    const data=new Uint8Array(chunks.reduce((n,c)=>n+c.byteLength,0));
    let offset=0;
    for (const c of chunks) {
        data.set(new Uint8Array(c.buffer,c.byteOffset,c.byteLength),offset);
        offset+=c.byteLength;
    }
    return data;
}

function png(pixels,width,height=width) {
    const word=x=>Uint8Array.of(x>>>24,x>>>16,x>>>8,x);
    function chunk(id,payload) {
        const bytes=concat(ascii(id),payload);
        let crc=-1;
        for (const b of bytes) {
            crc^=b;
            for (let i=0;i<8;i++) crc=crc&1?(crc>>>1)^0xedb88320:crc>>>1;
        }
        return concat(word(payload.length),bytes,word(~crc));
    }
    const stride=width*3;
    const lines=new Uint8Array((stride+1)*height);
    for (let y=0;y<height;y++) {
        const offset=y*(stride+1);
        lines[offset]=1;
        for (let j=0;j<stride;j++) {
            const k=y*stride+j;
            lines[offset+1+j]=pixels[k]-(j>=3?pixels[k-3]:0);
        }
    }
    return concat(Uint8Array.of(137,80,78,71,13,10,26,10),
        chunk('IHDR',concat(word(width),word(height),Uint8Array.of(8,2,0,0,0))),
        chunk('IDAT',deflateSync(lines)),chunk('IEND',new Uint8Array()));
}

function glb(input,parts,scale,texture) {
    const {nodes,scene,scenes,skins}=input.doc;
    const doc={asset:{version:'2.0',generator:'Wayward character detail generator'},
        nodes,scene,scenes,skins:skins.map(s=>({...s})),accessors:[],bufferViews:[],buffers:[]};
    const chunks=[];
    let offset=0;
    function view(data,target) {
        const id=doc.bufferViews.push({buffer:0,byteOffset:offset,byteLength:data.byteLength,target})-1;
        const pad=new Uint8Array((4-data.byteLength%4)%4);
        chunks.push(data,pad);
        offset+=data.byteLength+pad.length;
        return id;
    }
    function accessor(data,type,target,extra={}) {
        const componentType=data instanceof Float32Array?5126:data instanceof Uint16Array?5123:5121;
        const count=data.length/{SCALAR:1,VEC2:2,VEC3:3,VEC4:4,MAT4:16}[type];
        return doc.accessors.push({bufferView:view(data,target),type,componentType,count,...extra})-1;
    }
    const primitives=parts.map(({vertices,faces},material)=>{
        const count=vertices.length;
        if (count>=65535) throw new Error("Mesh exceeds the 16-bit index budget");
        const position=new Float32Array(count*3), normal=new Float32Array(count*3);
        const uv=new Float32Array(count*2), color=new Uint8Array(count*4);
        const joints=new Uint8Array(count*4), weights=new Float32Array(count*4);
        const lo=[Infinity,Infinity,Infinity],hi=[-Infinity,-Infinity,-Infinity];
        vertices.forEach((v,i)=>{
            for (let j=0;j<3;j++) {
                const value=position[3*i+j]=v.p[j]*scale/1000;
                lo[j]=min(lo[j],position[3*i+j]);
                hi[j]=max(hi[j],position[3*i+j]);
                if (!Number.isFinite(value)) throw new Error("Invalid position");
            }
            if (abs(hypot(...v.n)-1)>.001) throw new Error("Invalid normal");
            normal.set(v.n,3*i);
            if (material===1) uv.set(v.uv,2*i);
            else color.set([...v.c.map(c=>round(255*linear(clamp(c/255)))),255],4*i);
            if (v.w.length>4||abs(v.w.reduce((s,p)=>s+p[1],0)-1)>.00001)
                throw new Error("Invalid skin weights");
            v.w.forEach(([bone,w],j)=>{
                joints[4*i+j]=bone;
                weights[4*i+j]=w;
            });
        });
        const attributes={
            POSITION:accessor(position,'VEC3',34962,{min:lo,max:hi}),
            NORMAL:accessor(normal,'VEC3',34962),
            JOINTS_0:accessor(joints,'VEC4',34962),
            WEIGHTS_0:accessor(weights,'VEC4',34962)
        };
        if (material===1) attributes.TEXCOORD_0=accessor(uv,'VEC2',34962);
        else attributes.COLOR_0=accessor(color,'VEC4',34962,{normalized:true});
        const indices=accessor(Uint16Array.from(faces.flat()),'SCALAR',34963);
        return {attributes,indices,material};
    });
    doc.meshes=[{name:nodes.find(n=>n.mesh===0).name,primitives}];
    doc.skins[0].inverseBindMatrices=accessor(input.array(skins[0].inverseBindMatrices),'MAT4');
    doc.images=[{bufferView:view(texture),mimeType:'image/png'}];
    doc.textures=[{source:0}];
    doc.materials=[
        {name:'Pigment',pbrMetallicRoughness:{metallicFactor:0,roughnessFactor:.74}},
        {name:'Portrait',pbrMetallicRoughness:{metallicFactor:0,roughnessFactor:.74,baseColorTexture:{index:0}}}
    ];
    doc.buffers=[{byteLength:offset}];
    const text=JSON.stringify(doc);
    const json=ascii(text.padEnd(4*Math.ceil(text.length/4),' '));
    return concat(Uint32Array.of(0x46546c67,2,28+json.length+offset,json.length,0x4e4f534a),
                  json,Uint32Array.of(offset,0x004e4942),...chunks);
}

// Keep the close-up mesh in standard glTF with small, aligned companion
// buffers. Each complete accessor or embedded texture stays in one buffer.
function splitMaster(bytes,stem,files) {
    const {doc}=read(bytes);
    const start=28+new DataView(bytes.buffer,bytes.byteOffset).getUint32(12,true);
    const chunks=[];
    for (const view of doc.bufferViews) {
        const begin=start+view.byteOffset;
        const length=4*Math.ceil(view.byteLength/4);
        let slot=chunks.findIndex(b=>b.length+length<=615000);
        if (slot===-1) slot=chunks.push(new Uint8Array())-1;
        view.buffer=slot;
        view.byteOffset=chunks[slot].length;
        chunks[slot]=concat(chunks[slot],bytes.subarray(begin,begin+length));
    }
    doc.buffers=chunks.map((buffer,i)=>{
        const uri=stem+'_'+i+'.bin';
        files[uri]=buffer;
        return {uri,byteLength:buffer.length};
    });
    files[stem+'.gltf']=JSON.stringify(doc,null,2)+'\n';
}

function generate(bytes,meta) {
    const input=read(bytes);
    const mara=meta.id==='mara';
    const meshes=makeLevels(input,mara,meta.scale);
    let pixels=paint(mara);
    const files={}, lods={};
    const levels=['high','medium','low'];
    for (const [i,parts] of meshes.entries()) {
        const model=meta.id+['_high.gltf','.glb','_low.glb'][i];
        const portrait_px=1024>>i;
        if (i) pixels=downsample(pixels,portrait_px);
        const triangles=parts[0].faces.length+parts[1].faces.length;
        if (triangles<[40000,12000,2000][i]||triangles>[80000,20000,4000][i])
            throw new Error("Triangle budget exceeded on "+model);
        const binary=glb(input,parts,meta.scale,png(pixels,portrait_px));
        if (i===0) splitMaster(binary,meta.id+'_high',files);
        else files[model]=binary;
        lods[levels[i]]={model,triangles,portrait_px};
    }
    const height_m=round(max(...meshes[0][0].vertices.map(v=>v.p[1]))*meta.scale)/1000;
    const spec={...meta,version:2,model:lods.medium.model,triangles:lods.medium.triangles,height_m,lods};
    return {files,spec};
}

const [, , cages, output] = process.argv;
if (!cages || !output) throw new Error("Run people.py in Blender to build the control cages first");
for (const name of ['mara','leo']) {
    const meta=JSON.parse(readFileSync(pathJoin(cages,name+'.json'),'utf8'));
    const bytes=readFileSync(pathJoin(cages,meta.model));
    const {files,spec}=generate(bytes,meta);
    for (const [file,data] of Object.entries(files)) writeFileSync(pathJoin(output,file),data);
    writeFileSync(pathJoin(output,name+'.json'),JSON.stringify(spec,null,2)+'\n');
    console.log(name,spec.lods);
}
