extends RefCounted
## Editable pattern sources. The front and back each use 512 columns.
const Layers=preload("res://layers.gd")
const FABRIC=preload("res://fabric.gdshader")
const SLOTS={"tops":"Tops","bottoms":"Bottoms","full":"One-piece","feet":"Feet"}
# Global first and last row for each cut, excluding unused parts of the atlas.
const ROWS={"cami":[0,364],"tank":[0,384],"halter":[0,320],"bandeau":[64,220],
	"crop":[0,256],"pyjamas":[0,960],"tee":[0,392],"bikini_top":[0,256],"swimsuit":[0,480],
	"shorts":[288,624],"briefs":[304,480],"bikini_bottom":[304,480],
	"yoga":[264,968],"socks":[752,1024]}
const DEFAULTS={"style":0.,"smartness":.3,"frequency":.8,"condition":1.,"colour":1.}
var folder="user://wardrobe/clothing"
var items={}
var families={}
var textures={}
var worn={}
var material:ShaderMaterial
var editing_texture:ImageTexture

func read_catalogue(library):
	items.clear()
	families.clear()
	textures.clear()
	var definitions=JSON.parse_string(Layers.text(library+"/clothing/painted.json"))
	for family in definitions:
		families[family.id]=family
		for i in family.variants.size():
			var v=family.variants[i]
			var item=DEFAULTS.duplicate()
			item.merge({"id":family.id+"_"+v[4],"name":v[0],"family":family.id,"slot":family.slot,
				"style":family.style,"smartness":family.smartness,"design":v},true)
			items[item.id]=item
	if DirAccess.dir_exists_absolute(folder):
		for file in DirAccess.get_files_at(folder):
			if not file.ends_with(".json"):continue
			var f=FileAccess.open(folder.path_join(file),FileAccess.READ)
			if not f or f.get_length()>5000000:continue
			var item=JSON.parse_string(f.get_as_text())
			if valid_custom(item,file.get_basename()):items[item.id]=item

func valid_custom(item,id):
	if not item is Dictionary or item.get("version")!=1 or item.get("id")!=id or (not id.begins_with("custom_") and not items.has(id)):return false
	if not item.get("family") is String or not families.has(item.get("family")) or not item.get("name") is String or not item.get("png") is String:return false
	if item.get("slot")!=families[item.family].slot:return false
	for key in DEFAULTS:
		if not preload("res://motion.gd").number(item.get(key)) or item[key]>1 or item[key]<(-1 if key=="style" else 0):return false
	return true

func save(item,image,overwrite=null):
	var copy=item.duplicate()
	copy.erase("design")
	if overwrite==false or (overwrite==null and not copy.has("png")):copy.id="custom_"+Crypto.new().generate_random_bytes(12).hex_encode()
	copy.version=1
	copy.png=Marshalls.raw_to_base64(image.save_png_to_buffer())
	if not valid_custom(copy,copy.id) or copy.name.strip_edges().is_empty():return {}
	var dir=ProjectSettings.globalize_path(folder)
	if DirAccess.make_dir_recursive_absolute(dir)!=OK:return {}
	var path=dir.path_join(copy.id+".json")
	var out=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not out:return {}
	out.store_string(JSON.stringify(copy))
	out.flush()
	var ok=out.get_error()==OK
	out.close()
	if not ok or DirAccess.rename_absolute(path+".tmp",path)!=OK:return {}
	items[copy.id]=copy
	textures.erase(copy.id)
	return copy

func art(item):
	var crop=ROWS[item.family]
	var height=crop[1]-crop[0]
	var img=Image.new()
	if item.has("png"):
		var raw=Marshalls.base64_to_raw(item.png)
		if raw.size()<33 or raw.size()>3500000:return null
		var dims=raw.slice(16,24)
		dims.reverse()
		if dims.decode_u32(4)!=1024 or dims.decode_u32(0)!=height:return null
		if img.load_png_from_buffer(raw)!=OK:return null
	else:
		var svg='<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="%d" viewBox="0 %d 1024 %d">'%[height,crop[0],height]
		svg+=pattern(item,false)+'<g transform="translate(512 0)">'+pattern(item,true)+'</g></svg>'
		if img.load_svg_from_string(svg)!=OK:return null
	img.convert(Image.FORMAT_RGBA8)
	return img

func fit(preview):
	# Override the body surface on this instance only. The designer and Studio
	# may be showing the very same cached appearance on another skeleton.
	var skin=preview.body_mesh.mesh.surface_get_material(0).duplicate()
	material=ShaderMaterial.new()
	material.shader=FABRIC
	material.set_shader_parameter("shoulder",.188 if preview.spec.id=="mara" else .212)
	skin.next_pass=material
	preview.body_mesh.set_surface_override_material(0,skin)

func equip(item):
	if item.slot=="full":
		worn.erase("tops")
		worn.erase("bottoms")
	elif item.slot in ["tops","bottoms"]:worn.erase("full")
	worn[item.slot]=item.id

func layer(item,tex):
	var key={"tops":"upper","full":"upper","bottoms":"lower","feet":"foot"}[item.slot]
	var rows=ROWS[item.family]
	material.set_shader_parameter(key+"_fit",Vector4(rows[0],rows[1]-rows[0],item.condition,item.colour))
	material.set_shader_parameter(key+"_print",tex)
	material.set_shader_parameter(key+"_length",item.get("length",1.))

func display(draft={},image=null):
	if not material:return
	for key in ["upper","lower","foot"]:
		material.set_shader_parameter(key+"_fit",Vector4.ZERO)
		material.set_shader_parameter(key+"_print",null)
	if draft:
		if not editing_texture or editing_texture.get_size()!=Vector2(image.get_size()):
			editing_texture=ImageTexture.create_from_image(image)
		else:editing_texture.update(image)
		layer(draft,editing_texture)
		return
	editing_texture=null
	for id in worn.values():
		if not items.has(id):continue
		if not textures.has(id):
			var img=art(items[id])
			if not img:continue
			textures[id]=ImageTexture.create_from_image(img)
		layer(items[id],textures[id])

static func pattern(item,back):
	var v=item.design
	var base="#"+v[1]
	var trim="#"+v[2]
	var pop="#"+v[3]
	var style=v[4]
	var shape=""
	var detail=""
	var hem=""
	match item.family:
		"cami","tank","halter","bandeau","crop":
			var bottom={"cami":345,"tank":364,"halter":302,"bandeau":201,"crop":234}[item.family]
			var neck=""
			match item.family:
				"cami":neck="M110 132Q152 124 159 10H171L182 92Q256 126 330 92L341 10H353Q360 124 402 132"
				"tank":neck="M110 125Q160 92 141 9H190Q256 %d 322 9H371Q352 92 402 125"%(84 if back else 176)
				"halter":neck="M110 142L205 22H307L402 142" if not back else "M110 142H402"
				"bandeau":neck="M110 102Q177 68 256 103Q335 68 402 102"
				"crop":neck="M110 114H0V0H112V16H192Q256 97 320 16H400V0H512V114H402"
			shape=neck+"V%dH110Z"%bottom
			hem=neck+" M110 %dH402"%(bottom-6)
			if item.family=="crop":
				detail=stroke("M110 201H402 M0 91H110 M402 91H512",trim,14)+stroke("M110 185H402",pop,5)
			if item.family=="tank":detail=stroke("M125 112V372 M387 112V372",pop,9)
			if item.family=="halter" and not back:
				detail='<circle cx="256" cy="146" r="39" fill="%s"/>'%pop
				for i in 4:detail+=stroke("M170 %d q22 -10 44 0 t44 0 t44 0 t44 0"%(151+i*12),trim,7)
			if item.family=="cami":
				for x in range(116,400,12):detail+='<circle cx="%d" cy="336" r="5" fill="%s"/>'%[x,pop]
		"pyjamas":
			var short_set=style=="short"
			var cuff=163 if short_set else 377
			var bottom=578 if short_set else 943
			shape="M0 0H110V17H189Q256 %d 323 17H402V0H512V%dH402V%dH110V%dH0Z"%[52 if back else 150,cuff,bottom,cuff]
			hem="M0 %dH110 M402 %dH512 M110 374H402 M110 %dH402"%[cuff-9,cuff-9,bottom-9]
			if short_set:
				detail=stroke("M0 125H512 M110 537H402",trim,25)
				for x in range(128,393,36):detail+=stroke("M%d 137l6 -6 6 6 6 -6 6 6"%x,pop,3)
			else:
				for x in range(0,512,42):
					detail+=stroke("M%d 0V956"%x,trim,14 if style=="check" else 4)
					detail+=stroke("M%d 0V956"%(x+11),pop,2)
				if style=="check":
					for y in range(12,956,42):detail+=stroke("M0 %dH512"%y,trim,12)+stroke("M0 %dH512"%(y+10),pop,2)
			if not back:
				detail+=stroke("M256 80V374 M193 23L179 79L256 125L333 79L319 23 M301 145H358V209H301Z",trim,8)
				for y in range(134,370,46):detail+='<circle cx="256" cy="%d" r="5" fill="%s"/>'%[y,pop]
		"tee":
			var collar="Q256 48 405 13" if back else "C193 15 183 65 256 65S319 15 405 13"
			shape="M0 0H107V13"+collar+"V0H512V163H403V364Q256 378 109 364V163H0Z"
			hem="M107 13"+collar+" M0 156H109 M403 156H512"
			if style=="bellhop":
				detail=stroke("M110 332H402 M0 145H109 M403 145H512",pop,18)+stroke("M110 322H402 M0 134H109 M403 134H512",trim,6)
				if not back:
					for y in [102,156,210,264]:
						detail+=stroke("M202 %dQ256 %d 310 %d"%[y,y+21,y],trim,5)
						for x in [202,310]:detail+='<circle cx="%d" cy="%d" r="9" fill="%s"/>'%[x,y,trim]
			if style=="polo" and not back:
				detail='<path fill="%s" d="M172 18L256 67L223 101Z M340 18L256 67L289 101Z"/>'%trim
				detail+=stroke("M256 64v57",trim,9)
				for i in 3:detail+='<circle cx="256" cy="%d" r="3" fill="%s"/>'%[77+16*i,pop]
				detail+='<circle cx="319" cy="131" r="15" fill="%s"/>'%pop+stroke("M298 137h42 M298 145h42",trim,4)
			if style.begins_with("scrubs"):
				# V neck, breast pocket and stitched shoulder seams.
				if not back:
					detail='<path fill="%s" d="M176 12L256 118L336 12L318 8L256 92L194 8Z"/>'%trim
					detail+=stroke("M296 152H352V206H296Z",trim,4)+stroke("M296 162H352",trim,3)
					detail+=stroke("M334 146V176",pop,5)
				detail+=stroke("M0 146H109 M403 146H512 M110 348H402",trim,6)
			if style=="tunic":
				# Wrap-over beautician's tunic, buttoned to one side.
				detail=stroke("M0 146H109 M403 146H512 M110 350H402",trim,12)
				if not back:
					detail+='<path fill="%s" d="M172 16L256 66L226 100Z M340 16L256 66L286 100Z"/>'%trim
					detail+=stroke("M256 66Q318 96 322 150V352",trim,7)
					for y in range(150,340,46):detail+='<circle cx="338" cy="%d" r="6" fill="%s"/>'%[y,pop]
					detail+=stroke("M150 286H214V338H150Z M150 298H214",trim,4)
			if style=="overalls":
				# The top half of a boiler suit: a zip, two pockets and a name nobody can read.
				detail=stroke("M0 146H109 M403 146H512",trim,10)+stroke("M110 340H402",trim,16)
				if back:detail+=stroke("M150 96H362 M150 96V120 M362 96V120",trim,4)
				else:
					detail+='<path fill="%s" d="M172 14L256 66L214 112Z M340 14L256 66L298 112Z"/>'%trim
					detail+=stroke("M256 66V357",trim,9)+stroke("M256 72V357",pop,3)
					detail+=stroke("M152 154H218V216H152Z M294 154H360V216H294Z M152 170H218 M294 170H360",trim,5)
					detail+='<rect x="300" y="128" width="54" height="17" rx="5" fill="#f3ead0"/>'+stroke("M308 137h38",trim,3)
					detail+=stroke("M166 150V178 M176 150V178",pop,5)
			if style=="bib":
				# Yellow oilskin over a jersey: a bib in front, crossed braces behind.
				detail=stroke("M0 146H109 M403 146H512","#1c2740",14)
				for y in range(26,150,9):detail+=stroke("M0 %dH109 M403 %dH512"%[y,y],"#24324f",2)
				if back:
					detail+='<path fill="%s" d="M110 268Q256 250 402 268V372H110Z"/>'%trim+stroke("M166 8L322 262 M346 8L190 262",trim,24)
					detail+=stroke("M112 268Q256 250 400 268","#b98514",5)
				else:
					detail+='<path fill="%s" d="M176 142H336L356 262H402V372H110V262H156Z"/>'%trim
					detail+=stroke("M160 14L190 158 M352 14L322 158",trim,24)+stroke("M180 146H332L354 266 M180 146L158 266","#b98514",5)
					detail+=stroke("M206 186H306V246H206Z","#b98514",5)
					for x in [191,321]:detail+='<rect x="%d" y="140" width="22" height="20" rx="4" fill="%s"/>'%[x-11,pop]
			if style=="sun" and not back:
				detail='<circle cx="256" cy="144" r="54" fill="%s"/><path fill="%s" d="M202 144H310Q256 250 202 144"/>'%[trim,pop]
				for i in 4:detail+=stroke("M196 %d q28 -12 60 0 t60 0"%(147+12*i),base,6)
				detail+=stroke("M236 111 l9 5 9 -5 M261 101 l7 4 7 -4",base,3)
			detail+=stroke("M110 357Q256 370 402 357",trim,3)
		"bikini_top","swimsuit":
			var full=item.family=="swimsuit"
			var neck="Q256 304 345 16" if back and full else ("Q256 174 345 16" if back else "Q256 171 345 16")
			shape="M135 16H167"+neck+"H377Q337 114 402 127"
			if full:
				shape+="V374Q326 411 292 460H220Q186 411 110 374V127Q175 114 135 16Z"
				if style=="panel":
					detail=stroke("M120 106Q278 232 115 373 M392 106Q234 232 397 373",trim,49)
					detail+=stroke("M146 107Q288 237 142 392 M366 107Q224 237 370 392",pop,5)
			else:
				shape+="V204H110V127Q175 114 135 16Z"
				detail=stroke("M110 191H402",trim,11)
				if not back:detail+=stroke("M246 146L256 161L266 146",pop,6)
			hem=shape
		"briefs","bikini_bottom":
			var y=354 if item.family=="briefs" else 376
			var edge=y+(39 if item.family=="briefs" else 17)+(10 if back else 0)
			shape="M110 %dQ256 %d 402 %dV%dQ324 416 291 460H221Q188 416 110 %dZ"%[y,y+20,y,edge,edge]
			hem=shape
		"shorts","yoga":
			var yoga=item.family=="yoga"
			var waist=285 if yoga else 325
			var end=(748 if style=="canvas" else 930) if yoga else (519 if style=="stripe" else 574)
			shape="M110 %dH402V%dH110Z"%[waist,end]
			hem="M110 %dH402 M110 %dH402"%[waist+20,end-7]
			if style in ["stripe","panel"]:
				detail+=stroke("M124 %dV%d M388 %dV%d"%[waist,end,waist,end],trim,22)
				detail+=stroke("M144 %dV%d M368 %dV%d"%[waist,end,waist,end],pop,5)
			if style in ["tailored","flannels","dress","morning","tweed"]:
				if style=="morning":
					for x in range(116,402,15):detail+=stroke("M%d %dV%d"%[x,waist,end],trim,3)
				if style=="tweed":
					for x in range(116,402,26):detail+=stroke("M%d %dV%d"%[x,waist,end],trim,2)
					for y in range(waist,end,26):detail+=stroke("M110 %dH402"%y,trim,2)
				detail+=stroke("M111 311h290 M134 316l-22 68 M378 316l22 68",trim,9)
				detail+=stroke("M183 451V913 M329 451V913",pop,3)
				if not back:detail+=stroke("M245 300h22v16h-22Z",pop,4)
			if style=="overalls":
				detail+=stroke("M118 %dV%d M394 %dV%d"%[waist,end,waist,end],trim,5)+stroke("M110 %dH402"%(waist+18),trim,16)+stroke("M110 %dH402"%(end-22),trim,9)
				if back:detail+=stroke("M146 372H222V446H146Z M290 372H366V446H290Z",trim,5)
				else:
					detail+=stroke("M256 %dV372"%waist,pop,3)+stroke("M132 342L170 392 M380 342L342 392",trim,5)
					# Padded knees, well used.
					detail+='<rect x="140" y="628" width="84" height="96" rx="12" fill="%s"/><rect x="288" y="628" width="84" height="96" rx="12" fill="%s"/>'%[trim,trim]
			if style.begins_with("shell"):
				# To go with the top, and with nothing else.
				detail+='<path d="M110 %d L170 %d L110 %d Z M402 %d L342 %d L402 %d Z" fill="%s"/>'%[waist+90,waist+190,waist+290,waist+90,waist+190,waist+290,trim]
				detail+=stroke("M118 %dV%d M394 %dV%d"%[waist,end,waist,end],pop,10)+stroke("M110 %dH402"%(end-26),trim,26)+stroke("M110 %dH402"%(waist+14),trim,18)
			if style in ["acid","jeans"]:
				# Nobody knows what happened to these. There was a bucket involved.
				var n:=7
				for i in 120 if style=="acid" else 0:
					n=(n*193+71)%7919
					var x=116+n%280
					n=(n*193+71)%7919
					var y=waist+10+n%(end-waist-20)
					detail+='<ellipse cx="%d" cy="%d" rx="%d" ry="%d" fill="%s" opacity=".5"/>'%[x,y,9+n%17,14+n%31,pop if i%3 else trim]
				detail+=stroke("M118 %dV%d M394 %dV%d"%[waist,end,waist,end],trim,4)+stroke("M110 %dH402"%(waist+18),trim,7)
				if back:detail+=stroke("M146 372H222V446H146Z M290 372H366V446H290Z",trim,5)
				else:detail+=stroke("M256 %dV372"%waist,trim,4)+stroke("M132 342L170 392 M380 342L342 392",trim,5)
			if style=="oilskin":
				detail+=stroke("M118 %dV%d M394 %dV%d"%[waist,end,waist,end],trim,6)+stroke("M110 %dH402"%(waist+14),trim,8)
				detail+=stroke("M256 %dV470"%waist,trim,4)
				for y in [520,610,705,790]:detail+=stroke("M130 %dq40 18 88 4 M294 %dq44 20 88 2"%[y,y+22],trim,5)
			if style.begins_with("rating"):
				# A flap across the front with buttons down both sides, laced up behind.
				detail+=stroke("M110 %dH402"%(waist+16),trim,16)+stroke("M118 %dV%d M394 %dV%d"%[waist,end,waist,end],trim,4)
				detail+=stroke("M183 451V913 M329 451V913",trim,3)
				if back:detail+=stroke("M246 288l22 12 M246 300l22 12 M246 312l22 12 M268 288l-22 12 M268 300l-22 12 M268 312l-22 12",pop,3)
				else:
					detail+=stroke("M188 312H324V404H188Z",trim,4)
					for x in [200,312]:
						for y in [324,346,368,390]:detail+='<circle cx="%d" cy="%d" r="5" fill="%s"/>'%[x,y,pop]
			if style=="canvas":
				detail+=stroke("M118 %dV%d M394 %dV%d"%[waist,end,waist,end],trim,5)+stroke("M110 %dH402"%(waist+16),trim,14)
				detail+='<rect x="110" y="722" width="292" height="26" fill="%s"/>'%pop
				if back:detail+=stroke("M146 372H222V446H146Z M290 372H366V446H290Z",trim,5)
				else:
					detail+=stroke("M256 %dV372"%waist,trim,4)+stroke("M132 342L170 392 M380 342L342 392",trim,5)
					# A patch, and not the first.
					detail+='<rect x="146" y="612" width="58" height="62" rx="5" fill="#5d7391"/>'+stroke("M146 612h58v62h-58Z",pop,3)
			if style=="breeches":
				detail+=stroke("M118 %dV%d M394 %dV%d"%[waist,end,waist,end],trim,16)
				detail+=stroke("M110 %dH402"%(waist+22),pop,12)
				if not back:detail+=stroke("M206 %dV%d M306 %dV%d"%[waist+34,waist+92,waist+34,waist+92],pop,4)
			if style.begins_with("scrubs"):
				detail+=stroke("M118 %dV%d M394 %dV%d"%[waist,end,waist,end],trim,5)+stroke("M110 %dH402"%(waist+24),trim,5)
				if not back:detail+=stroke("M250 %dq-16 26 -10 52 M262 %dq16 26 8 48"%[waist+10,waist+10],pop,5)
				detail+=stroke("M110 %dH402"%(end-26),trim,4)
			if yoga and style=="panel":
				detail+=stroke("M92 684L185 774 M420 684L327 774",trim,42)
			if not yoga:
				if back:
					detail+=stroke("M289 381H348V431L320 443L289 431Z",trim,3)
					detail+=stroke("M289 392H348",trim,3)
				else:
					detail+=stroke("M244 373L256 344L264 369",pop,4)
					detail+=stroke("M127 354L162 399 M385 354L350 399",trim,4)
		"socks":
			shape="M110 800H402V1024H110Z"
			hem="M110 807H402 M110 827H402 M110 977H402"
	var key="rear" if back else "front"
	var result='<defs><clipPath id="%s"><path d="%s"/></clipPath></defs><g clip-path="url(#%s)"><path d="%s" fill="%s"/>'%[key,shape,key,shape,base]
	var range_y=ROWS[item.family]
	if style=="stripe" and item.family in ["tee","swimsuit","briefs"]:
		for y in range(range_y[0]+14,range_y[1],31):result+=stroke("M0 %dH512"%y,trim,10)
	if style=="wave":
		for i in 3:
			var y={"shorts":511,"briefs":394,"bikini_top":127,"bikini_bottom":389}[item.family]
			result+=stroke("M110 %d q37 -26 73 0 t73 0 t73 0 t73 0"%(y+i*16),pop if i==1 else trim,8)
	if style in ["dot","flower"]:
		var gap=26 if style=="dot" else 52
		for y in range(range_y[0]+6,range_y[1],gap):
			for x in range(110+gap/2*(int(y/gap)%2),412,gap):
				if style=="flower":
					for i in 5:
						result+='<ellipse cx="%d" cy="%d" rx="5" ry="10" transform="rotate(%d %d %d)" fill="%s"/>'%[x,y-9,i*72,x,y,trim]
				result+='<circle cx="%d" cy="%d" r="4" fill="%s"/>'%[x,y,pop]
	return result+detail+stroke(hem,trim,10 if item.family=="tee" else 6)+'</g>'

static func stroke(path,c,width):
	return '<path d="%s" fill="none" stroke="%s" stroke-width="%d" stroke-linejoin="round"/>'%[path,c,width]
