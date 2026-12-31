extends RefCounted
## Picking things up where they lie, letting go of them again and taking off
## what someone is wearing. Kits and clips opt in with plain data:
##   kit   pick_up {"low": clip, "high": clip}
##   prop  as_held true takes the design of whatever is in the hand. The name
##         of a state shows it in that state instead. own_grip keeps the clip's grips
##   clip  after {"state": [names]} changes the held item once the clip ends
##         after {"keep": [names]} puts something just taken off in the hand
##         after {"drop": [names], "at": [x, z]} leaves it on the ground
## The first name that the item has is used.
const Layers=preload("res://layers.gd")
const Props=preload("res://prop_library.gd")
const HIGH=.38
const REACH=1.15
static var worn_rules:={}

# Show the held design in a clip that was authored with a stand-in.
static func fit(clip:Dictionary,item:Dictionary)->Dictionary:
	for p in clip.get("props",[]):
		var held=p.get("as_held",false)
		if held is bool and not held:continue
		p.asset=item.asset
		p.variant=item.variant
		if not p.has("cloth"):
			p.state=first(item,[held]) if held is String else item.state
			if not p.get("own_grip",false):
				p.grip_R=item.grip_R.duplicate()
				p.grip_L=item.grip_L.duplicate()
		else:p.state=Props.assets[item.asset].variants[item.variant].keys()[0]
	return clip

static func first(item:Dictionary,names:Array)->String:
	var states:Dictionary=Props.assets[item.asset].variants[item.variant]
	for n in names:
		if states.has(n):return n
	return item.state

# Walk up to something on the floor or a table before reaching for it.
static func approach(p,o)->bool:
	var clips:Dictionary=Props.assets.get(o.f.model,{}).get("pick_up",{})
	if not clips or p.job or p.action or p.swim.phase:return false
	if o.node.position.y-p.position.y>REACH:return false
	var away:Vector2=p.here-o.at
	p.halt()
	if away.length()>.55:p.go(o.at+away.normalized()*.44,.3,true)
	p.fetching={"o":o,"clips":clips}
	return true

static func reach(p)->void:
	var o:Dictionary=p.fetching.o
	var clips:Dictionary=p.fetching.clips
	p.fetching={}
	var g=p.game
	if not g.world.objects.has(o.f.id) or p.here.distance_to(o.at)>1.85:return
	var face:Vector2=o.at-p.here
	if face.length()>.05:p.rotation.y=atan2(face.x,face.y)
	var at:Vector3=p.to_local(o.node.global_position)
	var yaw:=wrapf(rad_to_deg(o.node.rotation.y-p.rotation.y),-180.,180.)
	p.receive(o.f.model,o.f.variant,o.f.state)
	g.world.remove_prop(o)
	g.note("Picked up "+o.f.name)
	g.changed()
	var clip:Dictionary=g.clip(p.styles,"prop",clips.high if at.y>HIGH else clips.low)
	if not clip:return
	clip=fit(clip.duplicate(true),p.held)
	for prop in clip.props:
		# Start from where the thing really is. It eases into the hand.
		var flat:=lying(p.held) if prop.has("cloth") else []
		for row in prop.get("cloth",[]):
			if row[1]=="heap" and flat:
				var ahead:=Vector3(0,0,-flat[0]*.5).rotated(Vector3.UP,deg_to_rad(yaw))
				row[1]="stage"
				for i in 3:row[2+i]=at[i]+ahead[i]
				row[6]=yaw
				row[9]=flat[1]
				row[10]=flat[1]
				row[11]=.2*(1.-flat[1])
			elif row[1]=="heap":
				for i in 3:row[2+i]=at[i]
				row[6]=yaw
		var rows:Array=prop["keys"]
		if not prop.has("cloth") and rows.size()>1 and rows[0][1]=="stage":
			for k in 3:
				rows[0][2+k]=at[k]
			rows[0][6]=yaw
	p.action=clip
	p.clock=0.

# Length on the ground and fold for clothes that are not in a heap.
static func lying(item:Dictionary)->Array:
	for q in Props.assets[item.asset].variants[item.variant][item.state]:
		if q[0]=="cloth":
			if q[12].get("lie","")=="heap":return []
			return [q[7],1. if q[12].get("fold",0)>0 else 0.]
	return []

# Carry out what a finished clip asks for.
static func settle(p,clip:Dictionary)->void:
	var after:Dictionary=clip.get("after",{})
	if not after or not (p.held or clip.has("leaves")):return
	var g=p.game
	if after.has("keep") and clip.has("leaves"):
		p.receive(clip.leaves.asset,clip.leaves.variant,first(clip.leaves,after.keep))
		return
	if after.has("state"):
		p.held.state=first(p.held,after.state)
		p.equip(p.held)
	if after.has("drop"):
		var item:Dictionary=p.held.duplicate()
		if clip.has("leaves"):item=clip.leaves
		else:p.remove_held()
		item.state=first(item,after.drop)
		var spot:Vector3=p.position+p.basis*Vector3(after.at[0],0,after.at[1])
		var o=g.world.drop(item,g.world.ground(Vector2(spot.x,spot.z)))
		if o:o.node.rotation.y=p.rotation.y

static func rules(base:String)->Dictionary:
	if not worn_rules:worn_rules=JSON.parse_string(Layers.text(base+"/clothing/undressing.json"))
	return worn_rules

# What this person could take off now, as [key, label].
static func removable(p)->Array:
	var out:=[]
	if not p.outfit:return out
	var all:=rules(p.game.base)
	for key in all:
		var r:Dictionary=all[key]
		if r.has("under") and p.outfit.get("outer",{}).has(r.under):continue
		if p.outfit.get(r.layer,{}).has(r.slot) and look(p,r):out.append([key,r.label])
	return out

static func look(p,r:Dictionary)->String:
	var item=p.outfit[r.layer][r.slot]
	var text:=JSON.stringify(item)
	for id in r.get("looks",{}):
		if text.contains('"id":"%s"'%id) or text.contains('"shape":"%s"'%id):
			# One version of it can have a look of its own: "grand_hat/2".
			var one:String="%s/%s"%[id,item[1]] if item is Array and item.size()>1 else ""
			return r.looks.get(one,r.looks[id])
	return r.get("default","")

# What it is as a thing to hold: [asset, variant]. A look such as "tiara|Rubies" is not the usual asset.
static func piece(p,r:Dictionary)->Array:
	var what:=look(p,r)
	return [what.get_slice("|",0),what.get_slice("|",1)] if "|" in what else [r.asset,what]

static func take_off(p,key:String)->void:
	if p.job or p.action or p.order or p.swim.phase:return
	var r:Dictionary=rules(p.game.base)[key]
	var clip:Dictionary=p.game.clip(p.styles,"prop",r.clip)
	if not clip:return
	clip=clip.duplicate(true)
	var now:=piece(p,r)
	var kit:Dictionary=Props.assets[now[0]]
	for prop in clip.props:
		if prop.asset==r.asset:
			prop.asset=now[0]
			prop.variant=now[1]
			if not kit.variants[now[1]].has(prop.state):prop.state=kit.variants[now[1]].keys()[0]
	clip.leaves=load("res://attachments.gd").create([kit.title,now[0],now[1],kit.variants[now[1]].keys()[0]])
	var outfit:Dictionary=p.outfit.duplicate(true)
	outfit[r.layer].erase(r.slot)
	p.halt()
	p.game.outfits.dress(p,outfit)
	p.action=clip
	p.clock=0.
