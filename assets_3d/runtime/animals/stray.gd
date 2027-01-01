extends "res://runtime/animals/winder.gd"
## A snake that somebody is looking for. It lives upstairs, and wherever they go it goes too, a few
## metres behind them. When they turn round it is not moving. It still cannot resist a monkey.
const NEAR:=2.0          # no nearer than this behind them
const FAR:=3.1           # and no further
var up                   # upstairs.gd
var who=null             # whoever is looking for it: here() for where, and ahead() for which way they face
var lag:=0.

func low(_at:Vector2)->float:return up.y
func stand(at:Vector2)->Vector2:return up.safe(at)
func wedged():pass
func dry(q:Vector2)->bool:return up.has(q)
func out_of_reach(q)->bool:return super(q) or not up.on(q.global_position)

func notice()->bool:
	return a.herd.quarry.any(func(q):return is_instance_valid(q) and up.on(q.global_position)) and super()

func tick(dt:float)->bool:
	if not super(dt) and doing=="":trail(dt)
	return true

# Can they see it from there, if they thought to look down?
func in_front()->bool:
	var by:Vector2=a.here-who.here()
	return by.length()<9. and by.normalized().dot(who.ahead())>.25

func trail(dt:float):
	settle(dt)
	if who==null or not is_instance_valid(who.p):return
	var far:float=a.here.distance_to(who.here())
	# About to be trodden on. Out of the way, quietly.
	if far<1.1:
		var side:Vector2=who.ahead().orthogonal()
		if side.dot(a.here-who.here())<0.:side=-side
		if run_to(up.safe(who.here()+side*1.5),d.glide*3.,dt):return a.body.play("walk",3.,.2)
	if in_front():
		lag=randf_range(.5,1.4)
		a.body.play("lie" if far>1.5 else "look_out",1.,.25)
		return
	lag-=dt
	if lag>0.:return
	if far>FAR or far>NEAR and a.body.clip=="walk":
		if run_to(who.here(),d.glide*(1.35 if far<5. else 2.2),dt):a.body.play("walk",2. if far<5. else 2.8,.3)
	else:
		a.face(who.here()-a.here,dt,3.)
		a.body.play("taste" if a.body.clip!="look_out" else "look_out",1.,.5)

func run_to(at:Vector2,fast:float,dt:float)->bool:
	plan-=dt
	if plan<=0. or path.is_empty():
		plan=.3
		path=up.route(a.here,at)
	var left:=fast*dt
	while left>0. and path:
		var by:Vector2=path[0]-a.here
		if by.length()<=left:
			left-=by.length()
			path.remove_at(0)
			continue
		var next:Vector2=a.here+by.normalized()*left
		a.global_position.x=next.x
		a.global_position.z=next.y
		a.face(by,dt,7.)
		settle(dt)
		return true
	settle(dt)
	return a.here.distance_to(at)<.5
