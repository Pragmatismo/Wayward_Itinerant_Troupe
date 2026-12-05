// Orthographic voxel sprite baker. This file is only used by the art tools.
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <limits>

struct Grid {
    const uint8_t *vox;
    int n[3];
    uint8_t at(const int *i) const { return vox[(i[0]*n[1]+i[1])*n[2]+i[2]]; }
};
struct Hit { int idx, face, cell[3]; double t; };

static bool trace(const Grid &g,const double *o,const double *d,Hit &h) {
    double start=0., end=1e8, near_t=-1e8;
    int face=2, step[3], cell[3]; double next[3], delta[3];
    for (int a=0;a<3;a++) {
        if (std::abs(d[a])<1e-10) {
            if (o[a]<0 || o[a]>=g.n[a]) return false;
            continue;
        }
        double v=-o[a]/d[a], w=(g.n[a]-o[a])/d[a];
        if(v>w) std::swap(v,w);
        if(v>near_t) {near_t=v;face=a;}
        start=std::max(start,v); end=std::min(end,w);
    }
    if(start>=end) return false;
    start+=1e-6;
    for (int a=0;a<3;a++) {
        cell[a]=std::clamp(int(std::floor(o[a]+d[a]*start)),0,g.n[a]-1);
        step[a]=d[a]>=0?1:-1;
        delta[a]=std::abs(d[a])<1e-10?1e12:1./std::abs(d[a]);
        next[a]=std::abs(d[a])<1e-10?1e12:((cell[a]+(step[a]>0))-o[a])/d[a];
    }
    double t=start;
    for (;;) {
        int col=g.at(cell);
        if(col) {h={col,face,{cell[0],cell[1],cell[2]},t};return true;}
        face=(next[0]<next[1])?(next[0]<next[2]?0:2):(next[1]<next[2]?1:2);
        t=next[face]; next[face]+=delta[face]; cell[face]+=step[face];
        if(cell[face]<0 || cell[face]>=g.n[face]) return false;
    }
}
extern "C" void bake(const uint8_t *vox,int nx,int ny,int nz,const int *origin,
                     const uint8_t *pal,int w,int h,int left,int top,double ppu,
                     double az,double el,double spin,uint8_t *out) {
    Grid g{vox,{nx,ny,nz}};
    double r[3]={std::cos(az),std::sin(az),0};
    double down[3]={std::sin(az)*std::sin(el),-std::cos(az)*std::sin(el),-std::cos(el)};
    double view[3]={-std::sin(az)*std::cos(el),std::cos(az)*std::cos(el),-std::sin(el)};
    double light[3]={-.56*std::cos(spin)+.36*std::sin(spin),-.56*std::sin(spin)-.36*std::cos(spin),.747};
    const double ambient[3]={.705,.73,.78}, sun[3]={.43,.39,.31};
    for(int y=0;y<h;y++) for(int x=0;x<w;x++){
        int hits=0; double rgb[3]={0,0,0};
        for(int s=0;s<4;s++){
            double u=(left+x+(s%2+.5)*.5)/ppu,v=(top+y+(s/2+.5)*.5)/ppu;
            double o[3]; for(int a=0;a<3;a++) o[a]=r[a]*u+down[a]*v-view[a]*500-origin[a];
            Hit hit;
            if(!trace(g,o,view,hit)) continue;
            ++hits;
            double normal=view[hit.face]>0?-1:1, diffuse=std::max(0.,normal*light[hit.face]);
            double p[3]; for(int a=0;a<3;a++) p[a]=o[a]+view[a]*hit.t;
            p[hit.face]+=normal*.017;
            Hit shadow;
            bool shaded=diffuse>.01 && trace(g,p,light,shadow);
            int occupied=0;
            for(int a=0;a<3;a++) if(a!=hit.face) for(int side=-1;side<=1;side+=2){
                int c[3]={hit.cell[0],hit.cell[1],hit.cell[2]};
                c[hit.face]+=int(normal); c[a]+=side;
                if(c[0]>=0 && c[1]>=0 && c[2]>=0 && c[0]<nx && c[1]<ny && c[2]<nz && g.at(c)) occupied++;
            }
            for(int k=0;k<3;k++){
                double kLight=ambient[k]+sun[k]*(shaded?.12:diffuse);
                if(hit.face==2 && normal>0) kLight+=.035;
                rgb[k]+=pal[hit.idx*3+k]*kLight*(1-.045*occupied)*(shaded?.89:1);
            }
        }
        uint8_t *dst=out+4*(y*w+x);
        if(hits){
            for(int k=0;k<3;k++) dst[k]=uint8_t(std::clamp(rgb[k]/hits,0.,255.));
            dst[3]=uint8_t((hits*255+2)/4);
        }
    }
}
