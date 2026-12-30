extends RefCounted
const Cat=preload("res://catalog.gd")
const Plan = preload("res://plan.gd")

static func make(doc: Dictionary, map_name: String) -> String:
	var bounds:=Plan.bounds(doc)
	bounds=bounds.grow(maxf(2,bounds.size.length()*.06))
	var title := map_name.xml_escape()
	var out := "<!doctype html><meta charset='utf-8'><title>%s</title><style>body{font:16px system-ui;margin:2em;color:#21333a}svg{width:100%%;height:58vh;background:#f0f3ee}td,th{padding:.45em .7em;border-bottom:1px solid #ccc;text-align:left}table{border-collapse:collapse}</style><h1>%s</h1>"%[title,title]
	out+="<svg xmlns='http://www.w3.org/2000/svg' viewBox='%f %f %f %f'>"%[bounds.position.x,bounds.position.y,bounds.size.x,bounds.size.y]
	var extent:=Plan.bounds(doc)
	if Plan.WorldData.active(doc):
		out+="<rect x='%f' y='%f' width='%f' height='%f' fill='#dfebdf' stroke='#0b786e' stroke-width='.12'/>"%[extent.position.x,extent.position.y,extent.size.x,extent.size.y]
	var coverage:={}
	for key in doc.floor_tiles:
		var cell:=Plan.cell_at(key)
		if doc.get("floor_parts",{}).has(key):
			for part in doc.floor_parts[key]:
				if part.id=="":continue
				var poly:=Plan.points(part)
				var xy:=PackedStringArray()
				for v in poly:xy.append("%f,%f"%[cell.x+v.x,cell.y+v.y])
				out+="<polygon points='%s' fill='#%s'/>"%[" ".join(xy),Cat.tint(part.id).to_html(false)]
				coverage[part.id]=coverage.get(part.id,0.0)+Plan.area(poly)
			continue
		var id:String=doc.floor_tiles[key]
		out+="<rect x='%d' y='%d' width='1' height='1' fill='#%s'/>"%[cell.x,cell.y,Cat.tint(id).to_html(false)]
		coverage[id]=coverage.get(id,0)+1
	var rows := ""
	var labels := ""
	var n := 0
	var requirements := {}
	for kind in ["Floor","Region","Tower","Pool","Wall","Object","Person","Portal"]:
		for f in doc.features:
			if f.kind!=kind: continue
			n+=1
			var p := Plan.points(f)
			var xy := PackedStringArray()
			for v in p: xy.append("%f,%f"%[v.x,v.y])
			var colour:=Color(f.get("colour",Plan.COLORS[kind])).to_html(false)
			var dims := ""
			var r := Plan.footprint(f)
			match kind:
				"Floor","Region","Pool","Tower":
					out+="<polygon points='%s' fill='#%s' fill-opacity='.4' stroke='#%s' stroke-width='.05'/>"%[" ".join(xy),colour,colour]
					dims="%.2f m²"%Plan.area(p)
					if kind=="Tower":dims+=" · %d floors above · %s"%[f.floors,f.get("look","").xml_escape()]
					if kind=="Pool":dims+=" · %.2f m deep · %s"%[f.basin_depth,"water" if f.filled else "empty"]
				"Wall":
					out+="<polyline points='%s' stroke='#946637' stroke-width='%f'/>"%[" ".join(xy),f.width]
					dims="%.2f × %.2f × %.2f m (L/W/H)"%[p[0].distance_to(p[1]),f.width,f.height]
					if f.has("boundary"):dims+="<br>"+f.boundary.xml_escape()+" · "+f.finish.xml_escape()
					for side in [] if f.has("boundary") else ["A","B"]:
						var face:Dictionary=f.faces[side]
						dims+="<br>Face %s · %s"%[side,face.base.xml_escape()]
						for key in face.blocks:dims+=" · %s m: %s"%[key.xml_escape(),face.blocks[key].xml_escape()]
						for key in face.get("parts",{}):
							for part in face.parts[key]:dims+=" · %.2f to %.2f m: %s"%[int(key)+part[0],int(key)+part[1],part[2].xml_escape()]
					for it in f.inserts:
						dims+="<br>"+it.asset.xml_escape()
						for field in ["variant","state"]:
							if it.has(field):dims+=" · "+it[field].xml_escape()
						dims+=" · %.2f m along · %.2f m above floor"%[it.u,it.y]
				"Portal":
					out+="<circle cx='%f' cy='%f' r='.16' fill='#%s'/>"%[p[0].x,p[0].y,colour]
					dims=("%s → %s"%[f.target_map,f.target_point]).xml_escape()
				_:
					out+="<rect x='%f' y='%f' width='%f' height='%f' fill='#%s'/>"%[r.position.x,r.position.y,r.size.x,r.size.y,colour]
					dims="%.2f × %.2f × %.2f m (W/D/H)"%[f.width,f.depth,f.height]
			if kind=="Object" and f.has("model"):
				for field in ["variant","state"]:
					if f.has(field) and f[field]!="Default":dims+=" · "+str(f[field]).xml_escape()
			if kind=="Object" and not f.has("model"):
				var key: String=f.name
				requirements[key]=requirements.get(key,0)+1
			var caption: Vector2=(p[0]+p[1])/2 if p.size()>1 else p[0]
			if kind in ["Region","Pool","Tower"]:
				var site:=Plan.label_site(p)
				caption=Vector2(site.x,site.y)
			labels+="<text text-anchor='middle' dominant-baseline='middle' x='%f' y='%f' font-size='%f' fill='#153239'>%d</text>"%[caption.x,caption.y,maxf(.28,bounds.size.x/125),n]
			rows+="<tr><td>%d</td><td>%s</td><td>%s</td><td>%s</td><td>%s</td></tr>"%[n,f.name.xml_escape(),("Requested object" if not f.has("model") else "Library object") if kind=="Object" else kind,dims,f.notes.xml_escape()]
	if Plan.WorldData.active(doc):
		for gate in doc.world.gates:
			var site:=Plan.WorldData.point(extent,int(gate.edge),gate.offset)
			out+="<circle cx='%f' cy='%f' r='.42' fill='#d0602b'><title>%s</title></circle>"%[site.x,site.y,gate.name.xml_escape()]
	out+=labels+"</svg><p>Plan width %.2f m · depth %.2f m</p><table><tr><th>Key</th><th>Name</th><th>Type</th><th>Dimensions / destination</th><th>Design notes</th></tr>"%[extent.size.x,extent.size.y]+rows+"</table>"
	if Plan.WorldData.active(doc):
		out+="<h2>World</h2><p>Base ground · "+doc.world.ground.xml_escape()+"</p><ul>"
		for i in 4:
			var e:Dictionary=doc.world.edges[i]
			out+="<li>%s · %s · %s%s</li>"%[Plan.WorldData.SIDES[i],e.landscape,e.barrier," · Jetty" if e.get("jetty",false) else ""]
		for gate in doc.world.gates:
			out+="<li>%s · %s · %.1f m · %s · %s · %s → %s / %s</li>"%[gate.name.xml_escape(),Plan.WorldData.SIDES[int(gate.edge)],gate.offset,gate.get("kind","Arch"),gate.get("closure","Open"),gate.get("route","Off"),gate.target_map.xml_escape(),gate.target_point.xml_escape()]
		out+="</ul>"
	if not coverage.is_empty():
		out+="<h2>Floor coverage</h2><ul>"
		for id in coverage:out+="<li>%s · %.2f m²</li>"%[str(Cat.entries.get(id,{}).get("title",id)).xml_escape(),coverage[id]]
		out+="</ul>"
	if not requirements.is_empty():
		out+="<h2>Requested assets · awaiting replacement</h2><ul>"
		for key in requirements: out+="<li>%s × %d</li>"%[key.xml_escape(),requirements[key]]
		out+="</ul>"
	return out+"<details><summary>Map data</summary><pre>"+JSON.stringify(doc,"  ").xml_escape()+"</pre></details>"
