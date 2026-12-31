shader_type spatial;
render_mode cull_disabled;
uniform int pattern = 0;
uniform vec4 base : source_color = vec4(0.71,0.69,0.65,1.0);
uniform vec4 accent : source_color = vec4(0.45,0.56,0.49,1.0);
uniform bool face = true;
float grain(vec2 q){return fract(sin(dot(q,vec2(12.9898,78.233)))*43758.5453);}
float cloud(vec2 q){
	vec2 i=floor(q);
	vec2 f=fract(q);
	f=f*f*(3.-2.*f);
	return mix(mix(grain(i),grain(i+vec2(1.,0.)),f.x),mix(grain(i+vec2(0.,1.)),grain(i+vec2(1.,1.)),f.x),f.y);
}
void fragment(){
	vec2 p=UV;
	vec3 col=base.rgb;
	if(face && pattern==1){
		vec2 q=vec2(p.x/.245+0.5*mod(floor(p.y/.083),2.),p.y/.083);
		vec2 edge=min(fract(q),1.-fract(q))/max(fwidth(q),vec2(.01));
		float mortar=smoothstep(.15,1.3,min(edge.x,edge.y));
		col=mix(accent.rgb,base.rgb*(.94+.10*fract(sin(dot(floor(q),vec2(13.7,51.9)))*471.2)),mortar);
	}
	if(face && pattern==2){
		vec2 q=abs(fract(p/vec2(.19,.27))-.5);
		float line=1.-smoothstep(.018,.045+fwidth(q.x),abs(q.x+q.y-.48));
		col=mix(col,accent.rgb,line*.58);
	}
	if(face && pattern==4)col=mix(col,accent.rgb,step(.82,fract(p.x/.12))*.65);
	if(face && pattern==5)col=mix(col,accent.rgb,(1.-smoothstep(.09,.14,length(fract(p/.12)-.5)))*.7);
	if(face && pattern>=2 && pattern<=5 && p.y<.105)col=accent.rgb*.64;
	if(face && pattern==3 && p.y<1.04)col=accent.rgb*(p.y<.095?.61:1.);
	if(face && pattern==3 && abs(p.y-1.04)<.022)col=base.rgb*.78;
	if(face && pattern==6){
		vec2 tile=fract(p/.15);
		vec2 edge=min(tile,1.-tile);
		float grout=smoothstep(.012,.022+length(fwidth(p)),min(edge.x,edge.y));
		col=mix(accent.rgb,base.rgb,grout);
	}
	if(face && (pattern==7 || pattern==8)){
		vec2 uv=p/.20;
		vec2 e=.5-abs(fract(uv)-.5);
		float seam=min(e.x,e.y);
		float glaze=smoothstep(.009,.018+length(fwidth(uv))*.4,seam);
		col=mix(accent.rgb,base.rgb,glaze);
		if(pattern==8){
			float stain_patch=.5+.25*sin(p.x*9.+sin(p.y*5.))+.25*cos(p.y*14.-p.x*5.);
			float grime=(.12+.68*exp(-seam*16.))*smoothstep(.15,.85,stain_patch);
			col=mix(col,vec3(.20,.16,.095),grime);
		}
	}
	if(face && (pattern==9 || pattern==10)){
		vec2 blocks=p/vec2(.44,.215);
		blocks.x+=.5*mod(floor(blocks.y),2.);
		vec2 edge=.5-abs(fract(blocks)-.5);
		vec2 grout=smoothstep(vec2(.012,.018),vec2(.021,.028)+fwidth(blocks)*.5,edge);
		float joint=grout.x*grout.y;
		float variation=fract(sin(dot(floor(blocks),vec2(14.9,53.2)))*475.3);
		if(pattern==9)col=mix(accent.rgb,col*(.93+.11*variation),joint);
		else{
			col=p.y<1.15?accent.rgb:base.rgb;
			if(abs(p.y-1.15)<.025)col=base.rgb*.63;
			col*=mix(.84,1.,joint)*(.97+.045*variation);
		}
	}
	if(face && pattern==11){
		float u=fract(p.x/.65);
		float joint=smoothstep(.002,.008+fwidth(p.x),min(u,1.-u));
		col=mix(accent.rgb,base.rgb*(.92+.08*cos(u*6.283)+.019*sin(p.y*410.)),joint);
		METALLIC=.38;
	}
	// Hotel finishes use metre coordinates shared across the whole wall run.
	if(face && pattern==12){
		vec2 slab=p/vec2(.92,.39);
		slab.x+=.5*mod(floor(slab.y),2.);
		vec2 edge=(.5-abs(fract(slab)-.5))*vec2(.92,.39);
		float seam=smoothstep(.002,.007+fwidth(p.x)*.5,min(edge.x,edge.y));
		float tone=fract(sin(dot(floor(slab),vec2(71.7,22.3)))*831.3);
		float strata=sin(p.y*87.+sin(p.x*6.)+tone*12.);
		col=mix(accent.rgb,col*(.92+.12*tone+.019*strata),seam);
		if(p.y<.18)col=accent.rgb*.85;
	}
	if(face && pattern==13){
		float ripple=sin(19.*p.x+sin(9.*p.y))*cos(15.*p.y);
		col*=1.+.023*ripple;
		if(p.y<.34 || abs(p.y-2.34)<.06)col=accent.rgb;
		if(abs(p.y-.34)<.014 || abs(p.y-2.28)<.012)col*=.64;
		if(abs(p.y-2.45)<.016)col=accent.rgb;
	}
	if(face && pattern==14){
		float rib=.5+.5*cos(p.x*62.83185);
		float fade=1.-smoothstep(.018,.084,fwidth(p.x));
		col*=1.-.28*rib*rib*fade;
		if(p.y<.26 || abs(p.y-2.36)<.085)col=accent.rgb;
		if(abs(p.y-.26)<.015 || abs(p.y-2.26)<.014)col=base.rgb*.57;
	}
	if(face && pattern==15){
		vec2 q=p/vec2(.37,.27);
		q.x+=.5*mod(floor(q.y),2.);
		vec2 fan=vec2(fract(q.x)-.5,fract(q.y)*.73);
		float r=length(fan);
		float rays=cos(16.*atan(fan.x,fan.y+.001));
		float line=1.-smoothstep(.007,.015+length(fwidth(p))*1.4,min(abs(r-.59),abs(r-.65)));
		float foil=max(line,step(.87,rays)*step(r,.59)*.63);
		foil=max(foil,1.-smoothstep(.045,.06,r));
		col=mix(col,accent.rgb,foil*(1.-smoothstep(.025,.08,length(fwidth(p)))));
	}
	if(face && pattern==16){
		vec2 q=p/vec2(.32,.36);
		q.x+=.5*mod(floor(q.y),2.);
		vec2 flower=fract(q)-.5;
		float r=length(flower);
		float petals=cos(6.*atan(flower.y,flower.x+.0001));
		float bloom=1.-smoothstep(.156,.17+fwidth(r),r-.077*petals);
		float vine=abs(flower.x)-.38+.054*cos(flower.y*6.283);
		float motif=max(bloom,.57*(1.-smoothstep(.006,.013+fwidth(r),abs(vine))));
		col=mix(col,accent.rgb,motif*(1.-smoothstep(.025,.08,length(fwidth(p)))));
		if(r<.047)col=base.rgb*.82;
	}
	if(face && (pattern==15 || pattern==16) && p.y<.12)col=accent.rgb*.47;
	if(face && pattern==17){
		if(p.y<1.04){
			vec2 margin=vec2((.5-abs(fract(p.x/.68)-.5))*.68,.46-abs(p.y-.55));
			float inset=min(margin.x,margin.y);
			col=accent.rgb;
			if(inset>.05)col*=.6;
			if(inset>.062)col*=2.04;
			if(inset>.078)col*=.70;
			if(p.y<.095)col=accent.rgb*.53;
		}
		if(abs(p.y-1.04)<.032)col=accent.rgb*.74;
		if(abs(p.y-1.062)<.008)col=base.rgb*.75;
	}
	// Tongue-and-groove panelling with a profiled rail and skirting.
	if(face && pattern==18 && p.y<1.09){
		float groove=abs(fract(p.x/.106)-.5);
		float seam=1.-smoothstep(.012,.047+fwidth(p.x)*3.,groove);
		col=accent.rgb*(1.-.34*seam);
		if(p.y<.104 || p.y>1.015)col=accent.rgb*.92;
		if(abs(p.y-.105)<.011 || abs(p.y-1.021)<.009)col=accent.rgb*.66;
		if(abs(p.y-1.075)<.009)col=accent.rgb;
	}
	if(face && pattern>=19 && pattern<=21){
		float fade=1.-smoothstep(.024,.10,length(fwidth(p)));
		float motif=0.;
		if(pattern==19){
			float u=abs(fract(p.x/.18)-.5);
			motif=.44*(1.-smoothstep(.12,.14,u))+.56*(1.-smoothstep(.01,.034,abs(u-.18)));
		}
		if(pattern==20){
			vec2 q=p/vec2(.22,.27);
			q.x+=.5*mod(floor(q.y),2.);
			vec2 sprig=fract(q)-.5;
			float stalk=abs(sprig.x)+max(abs(sprig.y)-.21,0.);
			sprig.y+=.05*sign(sprig.x);
			vec2 leaf=vec2(abs(sprig.x)-.09,abs(sprig.y)-.10);
			float blade=length(vec2(leaf.x+leaf.y,2.35*(leaf.x-leaf.y)));
			motif=max(1.-smoothstep(.006,.019,stalk),1.-smoothstep(.138,.16,blade));
		}
		if(pattern==21){
			vec2 cell=abs(fract(p/vec2(.24,.31))-.5);
			float diamond=abs(cell.x+cell.y-.5);
			motif=max(1.-smoothstep(.006,.022,diamond),1.-smoothstep(.042,.061,length(cell)));
		}
		col=mix(base.rgb,accent.rgb,motif*fade*.78);
		if(p.y<.107)col=vec3(.79,.75,.68);
	}
	if(face && pattern==22){
		float bands=abs(fract((p.y+abs(fract(p.x*.65)-.5)*.62)*2.)-.5);
		float light=1.-smoothstep(.009,.026+fwidth(p.y),bands);
		col=mix(base.rgb,accent.rgb,.85*light);
		EMISSION=accent.rgb*(light*.46+.14*exp(-bands*13.));
	}
	if(face && pattern==23){
		vec2 q=abs(fract(p/.44)-.5);
		float edge=max(q.x,q.y);
		col=mix(base.rgb,accent.rgb,.34*(1.-edge*2.)+.24*q.x);
		if(edge>.465)col=base.rgb*.38;
	}
	if(pattern==24){
		float u=p.x*5.7+p.y*8.2+sin(6.1*p.x+1.5*p.y)+.26*sin(18.*p.y-11.*p.x)+.06*sin(56.*p.x+32.*p.y);
		float seam=abs(sin(u));
		float vein=1.-smoothstep(.01,.073+fwidth(u),seam);
		col=mix(base.rgb,accent.rgb,vein*.55+.14*(1.-seam));
		vec2 joint=abs(fract(p/vec2(1.2,.8))-.5);
		if(max(joint.x,joint.y)>.497)col*=.74;
	}
	if(face && pattern==25){
		if(p.y<1.14)col=mix(base.rgb,accent.rgb,.44);
		if(p.y<.105 || abs(p.y-1.12)<.031 || abs(p.y-1.19)<.006)col=accent.rgb;
	}
	// Hand-glazed upright bricks. Every one catches the light a little differently.
	if(face && pattern==26){
		vec2 q=p/vec2(.066,.20);
		q.y+=.5*mod(floor(q.x),2.);
		vec2 id=floor(q);
		vec2 edge=(.5-abs(fract(q)-.5))*vec2(.066,.20);
		float seam=min(edge.x,edge.y);
		float tone=fract(sin(dot(id,vec2(41.3,17.9)))*631.7);
		float pool=.5+.5*sin(p.y*31.+tone*25.+sin(p.x*70.+tone*9.));
		vec3 glaze=base.rgb*(.80+.30*tone+.07*pool);
		glaze=mix(glaze*.86,glaze,smoothstep(.002,.012,seam));
		float grout=smoothstep(.0022,.0036+length(fwidth(p))*.5,seam);
		col=mix(accent.rgb,glaze,mix(grout,.93,smoothstep(.02,.06,length(fwidth(p)))));
	}
	// Overlapping fish-scale tiles, each row lapping the one above.
	if(face && pattern==27){
		vec2 size=vec2(.15,.092);
		float far=smoothstep(.02,.07,length(fwidth(p)));
		vec2 id=vec2(0.);
		float rim=0.;
		for(int k=0;k<3;k++){
			// The lowest row whose half round reaches this point is on top.
			float row=floor(p.y/size.y)+float(2-k);
			float shift=.5*mod(row,2.);
			float x=(fract(p.x/size.x+shift)-.5)*size.x;
			float y=p.y-row*size.y-size.x*.5;
			float r=y>0.?abs(x):length(vec2(x,y));
			if(r<size.x*.5 && p.y>=row*size.y){
				id=vec2(floor(p.x/size.x+shift),row);
				rim=size.x*.5-r;
			}
		}
		float tone=fract(sin(dot(id,vec2(23.1,61.7)))*417.3);
		vec3 scale=base.rgb*(.84+.26*tone)*(.95+.10*smoothstep(.0,.03,rim));
		col=mix(accent.rgb,scale,mix(smoothstep(.002,.004+length(fwidth(p))*.5,rim),.94,far));
	}
	// Split canes laced to three rails.
	if(face && pattern==28){
		float u=p.x/.045;
		float cane=floor(u);
		float tone=fract(sin(cane*37.7)*219.3);
		float round_=1.-pow(abs(fract(u)-.5)*2.,2.);
		float blur=1.-smoothstep(.010,.040,fwidth(p.x));
		float node=abs(fract(p.y/.46+tone*3.)-.5)*.46;
		vec3 wood=base.rgb*(.86+.22*tone)*(1.+.035*sin(p.x*900.+p.y*3.+tone*20.)*blur);
		col=wood*mix(.80,.45+.62*sqrt(max(0.,round_)),blur);
		col*=1.-.30*blur*(1.-smoothstep(.004,.010,node));
		col*=1.+.14*blur*(smoothstep(.010,.014,node)-smoothstep(.014,.024,node));
		for(int k=0;k<3;k++){
			float rail=abs(p.y-(.34+.98*float(k)));
			if(rail<.030)col=accent.rgb*(1.25-14.*rail+.16*sin(p.x*280.));
		}
		if(p.y<.09)col=accent.rgb*.9;
	}
	// Combed plaster like raked sand, over a smooth plinth.
	if(face && pattern==29){
		float wave=p.y+.050*sin(p.x*3.1)+.028*sin(p.x*7.3+1.4)+.012*sin(p.x*15.1+p.y*2.);
		float fine=1.-smoothstep(.008,.030,length(fwidth(p)));
		float comb=.5+.5*sin(wave*6.283/.042);
		col=base.rgb*(1.-.20*fine*comb*comb)*(1.+.05*sin(p.x*2.3+wave*4.));
		if(p.y<.30)col=base.rgb*.93*(1.+.02*sin(p.x*41.)*sin(p.y*57.));
		if(abs(p.y-.30)<.010)col=accent.rgb;
		if(p.y<.085)col=accent.rgb;
	}
	// Broad weatherboards, each with its own tone, grain and board ends.
	if(face && pattern==30){
		float row=floor(p.y/.165);
		float v=fract(p.y/.165);
		float shift=fract(sin(row*57.3)*91.7)*2.4;
		float board=floor((p.x+shift)/2.4);
		float tone=fract(sin(row*37.7+board*11.3)*219.3);
		float near_=1.-smoothstep(.008,.045,length(fwidth(p)));
		float grain=sin((p.y*210.+sin(p.x*2.7+tone*30.)*2.6+tone*50.))*.5+.5;
		col=base.rgb*(.84+.24*tone)*(1.-.10*grain*near_);
		col=mix(col,accent.rgb,.10*tone);
		float seam=min(v,1.-v)*.165;
		float end_=abs(fract((p.x+shift)/2.4+.5)-.5)*2.4;
		col=mix(accent.rgb*.62,col,smoothstep(.003,.009+length(fwidth(p))*.6,seam)*.75+.25);
		col*=1.-.42*near_*(1.-smoothstep(.002,.005,end_));
	}
	// Years of limewash, one coat over another, with the wall showing through where it has gone.
	if(face && pattern==31){
		float wide=cloud(p*.9)*.6+cloud(p*2.3+7.)*.4;
		float fine=cloud(p*9.)*.6+cloud(p*23.)*.4;
		col=base.rgb*(.90+.17*wide+.06*fine);
		col=mix(col,vec3(dot(col,vec3(.33)))*1.12,.10*cloud(p*vec2(3.1,.5)+3.));
		float gone=smoothstep(.775,.805,wide+.10*fine);
		vec2 q=vec2(p.x/.25+.5*mod(floor(p.y/.085),2.),p.y/.085);
		vec2 edge=.5-abs(fract(q)-.5);
		vec3 under=mix(accent.rgb*.72,accent.rgb*(.88+.24*grain(floor(q))),smoothstep(.02,.10+fwidth(q.x),min(edge.x*3.,edge.y)));
		col=mix(col,under,gone);
		col*=1.-.22*smoothstep(.735,.775,wide+.10*fine)*(1.-gone);
		// Damp comes up from the ground.
		float damp=smoothstep(.75,.0,p.y-.45*cloud(p*vec2(1.7,.1)));
		col=mix(col,col*vec3(.66,.70,.66),damp*.7);
	}
	// Whatever stones came to hand, with plenty of mortar.
	if(face && pattern==32){
		vec2 q=p/vec2(.34,.23);
		vec2 cell=floor(q);
		float near_=9.;
		float next_=9.;
		vec2 which=cell;
		for(int i=-1;i<=1;i++)for(int j=-1;j<=1;j++){
			vec2 c=cell+vec2(float(i),float(j));
			vec2 at=c+vec2(.5)+(vec2(grain(c),grain(c+31.7))-.5)*.62;
			vec2 d=abs(q-at);
			float r=pow(pow(d.x,3.)+pow(d.y,3.),.3333);
			if(r<near_){next_=near_;near_=r;which=c;}
			else if(r<next_)next_=r;
		}
		float tone=grain(which+5.);
		vec3 stone=base.rgb*(.74+.42*tone)*(.94+.12*cloud(p*14.));
		stone=mix(stone,stone*vec3(1.08,.97,.84),grain(which+17.));
		float seam=next_-near_;
		float blur=fwidth(q.x)*.7;
		col=mix(accent.rgb*(.92+.16*cloud(p*30.)),stone,smoothstep(.05,.13+blur,seam));
		col*=mix(1.,.80+.20*smoothstep(.05,.30,seam),1.-smoothstep(.1,.5,blur));
	}
	// Big squared blocks. Below nought is a harbour wall, and the tide has been at it.
	if(face && pattern==33){
		vec2 q=p/vec2(.95,.40);
		q.x+=.5*mod(floor(q.y),2.)+.13*grain(vec2(floor(q.y),3.));
		vec2 edge=(.5-abs(fract(q)-.5))*vec2(.95,.40);
		float seam=min(edge.x,edge.y);
		float tone=grain(floor(q));
		col=base.rgb*(.80+.28*tone)*(.93+.14*cloud(p*11.));
		col*=1.+.10*(grain(floor(p*70.))-.5);
		col=mix(accent.rgb*.8,col,smoothstep(.006,.020+length(fwidth(p))*.5,seam));
		float wet=smoothstep(-.35,-.95,p.y+.18*cloud(p*vec2(2.,1.)));
		col=mix(col,col*vec3(.44,.56,.42),wet*.85);
		col=mix(col,vec3(.13,.21,.12),smoothstep(-.8,-1.1,p.y+.22*cloud(p*4.))*.75);
	}
	// Half-round roof tiles. Down the slope is +y.
	if(face && pattern==34){
		vec2 q=p/vec2(.21,.36);
		vec2 id=floor(q);
		float u=fract(q.x);
		float v=fract(q.y);
		float far=smoothstep(.05,.16,length(fwidth(p)));
		float roll=sin(u*6.2832);
		float lit=mix(.80+.26*roll+.10*sin(u*12.566+1.),.86,far);
		float tone=grain(id+vec2(.0,3.));
		col=base.rgb*(.74+.44*tone)*lit;
		col=mix(col,vec3(.72,.62,.42),.25*smoothstep(.62,.8,cloud(p*1.6)));
		col=mix(col,accent.rgb*.7,(1.-far)*(1.-smoothstep(.0,.10,v)));
		col*=mix(1.,.90+.14*v,1.-far);
		col=mix(col,accent.rgb*.55,(1.-far)*(1.-smoothstep(.02,.06,abs(u-.78))));
	}
	if(face && pattern==35){
		vec2 q=p/vec2(.30,.20);
		q.x+=.5*mod(floor(q.y),2.);
		float tone=grain(floor(q));
		float far=smoothstep(.04,.14,length(fwidth(p)));
		vec2 at=fract(q);
		col=base.rgb*(.78+.40*tone)*(.95+.10*cloud(p*vec2(20.,5.)));
		float seam=min(min(at.x,1.-at.x)*.30,at.y*.20);
		col=mix(col,accent.rgb*.6,(1.-far)*(1.-smoothstep(.004,.014,seam)));
	}
	float fleck=fract(sin(dot(floor(p*160.),vec2(31.7,13.4)))*253.7);
	ALBEDO=col*(1.+(fleck-.5)*.065/(1.+length(fwidth(p))*160.));
	ROUGHNESS=pattern==26||pattern==27?.24:pattern==24?.26:pattern==11?.39:pattern==8?.58:(pattern>=6 && pattern<=7?.32:.84);
}
