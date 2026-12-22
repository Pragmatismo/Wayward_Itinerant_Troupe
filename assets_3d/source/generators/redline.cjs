// Run with Node and sharp. Optional argument: directory with the supplied Turbo Luke
// artwork. Without it retain the cabinet prints from the installed kit.
const sharp = require('sharp'), fs = require('node:fs'), path = require('node:path')
const file = path.join(__dirname,'../../library/equipment/games/arcade_redline.kit')
const dir = process.argv[2]
const parts=[], moving_parts={}
const ink='171333', violet='422263', pink='ff2979', cyan='26eadf', gold='ffbe42', steel='a3aba8'
function box(x,y,z,w,h,d,c,shape='box',yaw=0){
  parts.push([shape,c,x,y+h/2,z,w,h,d,yaw].map(a=>typeof a==='number'?+a.toFixed(5):a))
}
function decal(x,y,z,w,h,yaw,...rect){
  box(x,y,z,w,h,.001,'ffffff','print',yaw)
  parts.at(-1).push(.65,0,0,'atlas',rect.map((n,i)=>n/(i%2?1120:1280)))
}
function moving(id,pivot,draw){
  const start=parts.length
  draw()
  moving_parts[id]={pivot,indices:parts.slice(start).map((_,i)=>start+i)}
}
// Wide CRT, two-tone stepped shell and a recessed service door.
box(0,0,0,.74,.08,.64,ink)
box(0,.08,-.046,.74,1.76,.64,violet)
box(0,.09,.29,.69,.65,.08,ink)
box(0,.16,.336,.45,.44,.016,violet)
box(0,.17,.348,.43,.42,.012,ink)
for(let i=0;i<6;i++) box(0,.22+i*.025,.358,.28,.01,.01,'070820')
box(0,.53,.356,.02,.02,.02,steel,'round')
box(0,.74,.298,.8,.1,.41,ink,'padded')
box(0,.765,.503,.784,.023,.008,pink,'lamp')
box(0,.844,.288,.724,.705,.04,ink)
box(0,.94,.31,.698,.466,.026,cyan)
box(0,.945,.32,.686,.456,.021,ink)
decal(0,.967,.333,.66,.4125,0,0,320,160,100)
parts.at(-1).push("screen")
box(0,1.46,.287,.794,.376,.198,ink)
decal(0,1.48,.388,.69,.337,0,0,0,640,320)
for(const s of [-1,1]){
  const col=s<0?cyan:pink
  box(.38*s,.075,-.018,.038,1.765,.714,ink)
  box(.38*s,.086,.344,.025,1.743,.012,col,'lamp')
  decal(.401*s,.797,-.015,.68,.68,s*90,s<0?640:960,0,320,320)
  decal(.401*s,1.48,-.015,.68,.34,s*90,0,0,640,320)
  for(let i=0;i<4;i++){
    box(.401*s,.26+i*.13,-.01,.008,.055,.70,[pink,pink,gold,cyan][i])
    parts.at(-1).push(.55,0,-18)
  }
  for(let i=0;i<6;i++) box(s*(.09+i*.034),1.416,.313,.015,.039,.014,steel)
  for(let i=0;i<3;i++) box(.37*s,1.528+i*.104,.39,.031,.056,.012,i===1?gold:col,'lamp')
}
// Coin chute, return cup, lever and illuminated turbo buttons.
box(.175,.60,.35,.123,.134,.048,steel)
box(.175,.605,.376,.108,.125,.012,ink)
box(.175,.683,.387,.054,.017,.012,gold,'lamp')
box(.175,.688,.394,.04,.007,.004,ink)
box(.175,.625,.39,.04,.028,.018,pink)
for(let i=0;i<3;i++){
  const x=.094+i*.067
  box(x,.84,.42,.06,.014,.06,steel,'round')
  box(x,.854,.42,.049,.016,.049,[cyan,gold,pink][i],'round')
}
box(-.174,.84,.41,.095,.014,.095,ink,'round')
moving('stick',[-.174,.852,.41],()=>{
  box(-.174,.852,.41,.019,.084,.019,steel,'round')
  box(-.174,.913,.41,.057,.057,.057,pink,'ball')
})
// Token starts hidden inside the body of the machine.
moving('token',[0,0,0],()=>box(0,.797,0,.03,.004,.03,gold,'round'))

// A seekable 12 fps sprite sheet. Each loop covers two lanes, a turbo charge
// and two enemy impacts. The last row sequence is a single non-looping crash.
function frame(i){
  const crash=i>=48, n=crash?0:i, a=n*Math.PI/24
  const x=80+34*Math.sin(a), y=65+1.6*Math.sin(4*a)
  const jet=n<16||n>=34
  let svg=`<svg xmlns="http://www.w3.org/2000/svg" width="480" height="300" viewBox="0 0 160 100">
  <defs>
  <linearGradient id="sky" x2="0" y2="1"><stop stop-color="#270b48"/><stop offset=".63" stop-color="#ed3389"/><stop offset="1" stop-color="#ffa966"/></linearGradient>
  <linearGradient id="road" x2="0" y2="1"><stop stop-color="#6b225b"/><stop offset="1" stop-color="#0e0934"/></linearGradient>
  <radialGradient id="fire"><stop stop-color="white"/><stop offset=".45" stop-color="#ffff6b"/><stop offset=".74" stop-color="#ff6213"/><stop offset="1" stop-color="#ff0039"/></radialGradient>
  </defs>
  <path fill="url(#sky)" d="M0 0H160V43H0Z"/>
  <circle cx="80" cy="33" r="17" fill="#ffdb72"/>
  <path d="M60 32h40M60 36h40M60 40h40" stroke="#fb8272" />
  <path fill="url(#road)" d="M0 42H160V100H0Z"/>`
  for(let j=0;j<40;j++){
    const xx=j*4-Math.sin(a)*4,h=3+(j*17%11)
    if(Math.abs(xx-80)>19)svg+=`<rect x="${xx}" y="${42-h}" width="5" height="${h}" fill="#501948"/><path stroke="#ff8e77" d="M${xx+1} ${44-h}v2"/>`
  }
  for(let j=-10;j<=10;j++)svg+=`<path stroke="${Math.abs(j)===3?'#32ffeb':'#b14dbe'}" stroke-width="${Math.abs(j)===3?2:.6}" d="M80 40L${80+j*24} 100"/>`
  for(let j=0;j<9;j++){
    const r=((j+n/8)%9)/9
    svg+=`<path stroke="#ff3899" stroke-width="${.35+r}" d="M0 ${42+60*r*r}h160"/>`
  }
  for(let j=0;j<3;j++){
    const xx=33+j*51+9*Math.sin(a+j),yy=47+5*Math.cos(a+j)
    svg+=`<g transform="translate(${xx} ${yy})"><path d="M-7 0L0 -5L7 0L3 3H-3Z" fill="#261439" stroke="#ffb546"/><circle r="2" fill="#ff3462"/></g>`
  }
  svg+=`<g transform="translate(${x} ${y}) rotate(${-9*Math.cos(a)})">
  <path d="M-21 1L0 -8L21 1L0 7Z" fill="#ff306f" stroke="white"/>
  <path d="M-7 3L-3 -11H3L7 3Z" fill="#1ddfdb"/><circle cy="-12" r="4" fill="white"/><circle cy="-12" r="3" fill="#362354"/>
  <path d="M0 -9Q${-7*Math.cos(a)} 2 ${-12*Math.cos(a)} 7" fill="none" stroke="#42fff2" stroke-width="3"/>`
  for(const s of [-1,1]){
    const len=jet?23+8*Math.sin(n*2+s):5
    svg+=`<g transform="translate(${s*11} 1)"><circle cy="-3" r="6" fill="#f7edf3"/><circle r="6" fill="#251337" stroke="#efac57" stroke-width="2"/>
    <path fill="#ff1531" d="M-5 0H5L${s*4} ${len}Z"/><path fill="#ffad1a" d="M-4 0H4L${s*3} ${.74*len}Z"/>
    <circle r="4" fill="url(#fire)"/></g>`
  }
  svg+='</g>'
  function blast(u,v,r){
    for(let k=0;k<9;k++){
      const angle=k*2.4
      svg+=`<circle cx="${u+r*.58*Math.sin(angle)}" cy="${v+r*.56*Math.cos(angle)}" r="${r*(.33+.21*Math.sin(k*7+i))}" fill="url(#fire)"/>`
    }
    svg+=`<circle cx="${u}" cy="${v}" r="${r*.7}" fill="url(#fire)"/>`
  }
  for(const [start,u] of [[7,36],[27,128]])if(n>=start&&n<start+10)blast(u,49-(n-start),2+13*Math.sin((n-start)*Math.PI/10))
  svg+=`<path d="M0 0H51L47 13H0ZM160 0H118L114 13H160Z" fill="#170e32"/>
  <g fill="white" font-family="DejaVu Sans" font-weight="bold" font-size="7"><text x="5" y="9">ZONE 1</text><text x="120" y="9">${10500+50*n}</text></g>
  <path d="M6 90h35v4H6Z" fill="#22ffed"/><path d="M118 90h${jet?34:16}v4H118Z" fill="#ff8843"/>`
  if(crash){
    blast(80,61,7+Math.min(90,(i-48)*11))
    if(i>=55)svg+=`<rect width="160" height="100" fill="#120a26" opacity="${Math.min(.92,(i-54)*.155)}"/>`
    if(i>=58)svg+='<g text-anchor="middle" font-family="DejaVu Sans" font-weight="bold"><text x="80" y="50" font-size="20" fill="#ff337a">GAME OVER</text><text x="80" y="64" font-size="8" fill="#ffdd67">INSERT COIN</text></g>'
  }
  return sharp(Buffer.from(svg+'</svg>')).resize(160,100).png().toBuffer()
}
async function build(){
  const tiles=[]
  const add=(input,left,top)=>tiles.push({input,left,top})
  if(dir){
    async function crop(name,left,top,width,height,w,h){
      return sharp(path.join(dir,name+'.webp')).extract({left,top,width,height}).resize(w,h,{fit:'fill'}).png().toBuffer()
    }
    add(await crop('celluloid-shot0005',0,20,736,366,640,320),0,0)
    add(await crop('celluloid-shot0002',42,0,720,720,320,320),640,0)
    add(await crop('celluloid-shot0001',540,0,720,720,320,320),960,0)
    add(await crop('turbo_luke_before_after (copy)',60,0,998,630,160,100),0,320)
  }else{
    const saved=Buffer.from(JSON.parse(fs.readFileSync(file)).texture,'base64')
    add(await sharp(saved).resize(1280,1120).png().toBuffer(),0,0)
  }
  for(let i=0;i<63;i++)add(await frame(i),((i+1)%8)*160,320+Math.floor((i+1)/8)*100)
  const sheet=await sharp({create:{width:1280,height:1120,channels:3,background:'#171333'}}).composite(tiles).png().toBuffer()
  const texture=await sharp(sheet).resize(1024,896).jpeg({quality:78}).toBuffer()
  const icon=await sharp({create:{width:96,height:96,channels:4,background:'#00000000'}}).composite([
    {input:Buffer.from('<svg width="96" height="96" xmlns="http://www.w3.org/2000/svg"><rect x="13" y="2" width="70" height="92" rx="6" fill="#221438" stroke="#ff3277" stroke-width="3"/><path stroke="#27ebed" stroke-width="5" d="M10 77H86"/></svg>')},
    {input:await sharp(sheet).extract({left:0,top:0,width:640,height:320}).resize(64).png().toBuffer(),left:16,top:5},
    {input:await frame(5).then(b=>sharp(b).resize(54).png().toBuffer()),left:21,top:39}
  ]).png().toBuffer()
  const kit={id:'arcade_redline',title:'Arcade machine · Turbo Luke - Redline',category:'equipment/games',
    tags:'indoor hotel arcade games racing bike rocket retro turbo luke redline'.split(' '),placement:'object',
    variants:{Default:{Default:parts}},icons:{Default:icon.toString('base64')},texture:texture.toString('base64'),moving_parts}
  fs.writeFileSync(file,JSON.stringify(kit)+'\n')
}
build().catch(e=>{console.error(e);process.exitCode=1})
