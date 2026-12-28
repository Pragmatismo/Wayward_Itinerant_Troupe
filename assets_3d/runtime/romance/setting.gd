extends RefCounted
## What a place is like for two people: how lovely, how lively and who is about.
## Worked out from what is there, so it holds on any map with or without painted layers.
const Lib=preload("res://brochure/activity_library.gd")
const CELL=1.5
const FAR=8.
var g
var nice:=[]       # [where, how much] for flowers, fountains, benches and the like
var loud:=[]       # the same for machines and games
var known:={}

func floor_changed():
	nice.clear()
	loud.clear()
	known.clear()
	for o in g.world.objects.values():
		var good:=0.
		var busy:=0.
		var parts:Dictionary=Lib.objects.get(o.f.get("model",""),{})
		for id in parts:
			var a:Dictionary=Lib.activities.get(id,{})
			var v:float=parts[id].strength/9.
			if a.get("need")=="relaxation" or a.get("branch")=="nature":good=maxf(good,v)
			elif a.get("need")=="excitement":busy=maxf(busy,v)
		if good>.2:nice.append([o.at,good])
		if busy>.4:loud.append([o.at,busy])

# From 0, the bins, to 1, the butterfly garden. This part never changes during a visit.
func lovely(at:Vector2)->float:
	var key:=Vector2i((at/CELL).floor())
	if known.has(key):return known[key]
	var levels:Vector4i=g.behaviour.levels(at)
	var v:float=[0.,.22,.42,.62][clampi(levels.y,0,3)]-.12*levels.z
	var good:=0.
	for n in nice:
		var d:float=n[0].distance_to(at)
		if d<FAR:good+=n[1]*.15*(1.-d/FAR)
	v+=minf(.55,good)
	for n in loud:
		var d:float=n[0].distance_to(at)
		if d<FAR:v-=n[1]*.16*(1.-d/FAR)
	if water(at)!=Vector2.INF:v+=.18
	# Four walls and a carpet are never quite the same.
	if not g.behaviour.exposed(at) and levels.y<2:v*=.68
	known[key]=clampf(v,0.,1.)
	return known[key]

# How it is right now, with the weather, the hour, the mess and the noise.
func peace(at:Vector2)->float:
	var v:=lovely(at)
	var out:bool=g.behaviour.exposed(at)
	if out:
		if g.weather:v-=.16*minf(3.,g.weather)
		var clock:=fposmod(g.minutes,1440.)
		if clock>1080. or clock<360.:v+=.10
	for s in g.sessions:
		if s.phase=="approach" or not s.obj.has("at") or s.obj.at.distance_to(at)>7.:continue
		if Lib.activities.get(g.feelings.activity_of(s.doc.get("asset","")),{}).get("need","")=="excitement":v-=.07
	return clampf(v-.05*minf(4.,g.mess.near(g.mess.buckets,at,3.).size()),0.,1.)

# Somewhere everybody is having a good time out loud.
func lively(at:Vector2)->bool:
	return loud.any(func(n):return n[0].distance_to(at)<5.) or g.behaviour.levels(at).z>=2

# Who could see them. 1 for somebody at arm's length, less further off, nothing behind a wall.
func onlookers(at:Vector2,but:Array)->float:
	var sum:=0.
	for p in g.local_cast():
		if p in but or not p.visible or p.asleep:continue
		var d:float=p.here.distance_to(at)
		if d>9. or absf(p.position.y-but[0].position.y)>2.:continue
		if d>1.5 and g.world.routes.walled(at,p.here):continue
		var v:=clampf(1.15-d/9.,0.,1.)
		var way:=Vector2(sin(p.rotation.y),cos(p.rotation.y))
		if way.dot((at-p.here).normalized())<-.2:v*=.55
		# Another couple with eyes only for each other hardly counts.
		if g.romance.has(p):v*=.4
		sum+=v
	return sum

# The nearest water worth looking at.
func water(at:Vector2)->Vector2:
	var terrain=g.world.terrain
	for step in [3.,6.]:
		for i in 8:
			var q:Vector2=at+Vector2.RIGHT.rotated(TAU*i/8.)*step
			if (terrain.pool_at(q) or terrain.zone(q)==2) and not g.world.routes.walled(at,q):return q
	return Vector2.INF

# Which way anybody would look from here.
func outlook(at:Vector2)->Vector2:
	var w:=water(at)
	if w!=Vector2.INF:return (w-at).normalized()
	var sum:=Vector2.ZERO
	for n in nice:
		var d:float=n[0].distance_to(at)
		if d>.8 and d<FAR:sum+=(n[0]-at)/d*n[1]*(1.-d/FAR)
	return sum.normalized() if sum.length()>.05 else Vector2.ZERO
