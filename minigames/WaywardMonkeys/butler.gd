extends "res://keeper.gd"
## Somebody who has never run in his life. He walks, and only while you are watching. Look away and
## he is nearer. He has no net: he holds out a tray, and whatever you had is on it. Then he goes and
## puts it back. He goes round by the paths like anybody else, so a hedge is as good as a head start.
##
## In chasers.json: by "butler", run is how fast he walks, unseen how fast when nobody is looking, and
## reach how near he has to be.
const SOON:=.45          # seconds nobody has to look for before it counts
var alone:=0.
var pace:=0.
var served:={}
var hushed:=0.

func play(what:String,rate:=1.,ease_:=.18):
	what={"net_grab":"hold_silver_tray","net_walk":"carry_silver_tray","net_run":"carry_silver_tray","net_ready":"hold_silver_tray","net_shake":"bow_low","net_away":"hold_silver_tray","net_search":"look_down_your_nose","net_empty":"hold_silver_tray"}.get(what,what)
	if key==what and clip.get("loop",false):return
	super(what,rate,ease_)
	clip.props=clip.get("props",[]).duplicate(true)
	for q in clip.props:if q.asset=="silver_tray":q.variant="Empty"
	if what in ["hold_silver_tray","carry_silver_tray"]:clip.loop=true

# He does not get cross. He notes it.
func enrage()->bool:
	if doing!="chase" or shut>.3 or since_stamp()<STAMPS:return false
	stamped=g.behaviour.elapsed
	say("danced",3.)
	return true

# Anywhere on the screen, with nothing in the way.
func watched()->bool:
	var cam:Camera3D=g.cam
	var to:Vector3=p.global_position+Vector3.UP*1.2-cam.global_position
	if to.length()>34. or -cam.global_basis.z.dot(to.normalized())<.62:return false
	return posse.clear(cam.global_position,p.global_position+Vector3.UP*1.62) or posse.clear(cam.global_position,p.global_position+Vector3.UP*.9)

func grab(dt:float):
	slow(dt)
	face(quarry().here-p.here if shut<5. else last-p.here,dt,8.)
	if since>.9:start("chase" if shut<5. else "called_")

func chase(dt:float):
	if posse.over(self):return stop_here()
	# He does not lose people. He may take a while.
	if shut>d.get("loses",14.):
		beats=0
		return start("search")
	alone=0. if watched() else alone+dt
	var m=quarry()
	var high:=height()
	var far:=gap()
	if talk<=0. and far<9.:say("chase",2.4)
	if rest<=0. and far<float(d.get("reach",1.15)) and high<2.1 and posse.clear(p.global_position+Vector3.UP*1.1,m.heart()):return present()
	if high>TALLEST and far<2.4 and m.resting():return start("treed")
	pace=float(d.get("unseen",6.)) if alone>SOON and far>2.4 else float(d.run)
	if far<.8:slow(dt)
	else:run_to(m.here if shut<1.5 else last,pace,dt)
	stride()

func stride():
	if speed>.25:
		play("carry_silver_tray")
		clip.rate=clampf(speed/1.5,.6,1.5)
	else:play("hold_silver_tray")

# Allow me.
func present():
	speed=0.
	served={}
	play("offer_tray",1.7,.12)
	start("taking")

func taking(dt:float):
	slow(dt)
	var m=quarry()
	face(m.here-p.here,dt,14.)
	if served.is_empty() and since>.42:
		served={"at":since}
		if gap()<float(d.get("reach",1.15))+.45 and height()<2.2 and not m.scare.stage in ["netted","held"]:
			var had:Array=m.loot.holding().filter(func(w):return not w.get("stash",false))
			if had:
				count.got+=1
				# Not that one's hat. Everything.
				m.loot.give_all_back()
				m.scare.flinch(p)
				say("got",3.)
			else:
				m.scare.flinch(p)
				say("nothing",2.6)
			rest=3.
		else:
			count.miss+=1
			say("miss",1.8)
			rest=1.2
	if since>1.5:
		if posse.over(self):stop_here()
		else:start("chase")

func treed(dt:float):
	if posse.over(self):return stop_here()
	slow(dt)
	face(quarry().here-p.here,dt,6.)
	if gap()>2.8 or height()<TALLEST-.1:return start("chase")
	play("hold_silver_tray")
	if talk<=0.:say("treed",2.6)
	if since>d.get("waits",20.):
		say("bored",2.4)
		give_up()

func stay_out(dt:float):
	slow(dt)
	face(quarry().here-p.here,dt,7.)
	if not posse.over(self) and shut<1.:return start("chase")
	if over() or since>3.:
		play("net_away")
		start("away")

func away(dt:float):
	slow(dt)
	if since>.8:hand_back()

func search(dt:float):
	if posse.over(self):return stop_here()
	if shut<.1 and gap()<d.get("sees",14.):
		say("found",1.8)
		return start("chase")
	super(dt)
