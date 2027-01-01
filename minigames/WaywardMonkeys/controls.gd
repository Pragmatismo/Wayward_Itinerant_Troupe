extends RefCounted
## Keys, mouse and controller, in one place.
const DEAD:=.18
static var ready:=false

static func setup():
	if ready:return
	ready=true
	key("left",[KEY_A,KEY_LEFT],JOY_AXIS_LEFT_X,-1.)
	key("right",[KEY_D,KEY_RIGHT],JOY_AXIS_LEFT_X,1.)
	key("forward",[KEY_W,KEY_UP],JOY_AXIS_LEFT_Y,-1.)
	key("back",[KEY_S,KEY_DOWN],JOY_AXIS_LEFT_Y,1.)
	key("look_left",[],JOY_AXIS_RIGHT_X,-1.)
	key("look_right",[],JOY_AXIS_RIGHT_X,1.)
	key("look_up",[],JOY_AXIS_RIGHT_Y,-1.)
	key("look_down",[],JOY_AXIS_RIGHT_Y,1.)
	key("run",[KEY_SHIFT],JOY_AXIS_TRIGGER_RIGHT,1.)
	key("jump",[KEY_SPACE])
	key("menu",[KEY_ESCAPE])
	key("grab",[KEY_C])
	key("dance",[KEY_Q])
	key("scramble",[KEY_E])
	key("take",[KEY_F])
	mouse("grab",MOUSE_BUTTON_LEFT)
	mouse("scramble",MOUSE_BUTTON_RIGHT)
	press("grab",JOY_BUTTON_LEFT_SHOULDER)
	press("scramble",JOY_BUTTON_RIGHT_SHOULDER)
	mouse("take",MOUSE_BUTTON_MIDDLE)
	press("take",JOY_BUTTON_B)
	press("dance",JOY_BUTTON_Y)
	press("jump",JOY_BUTTON_A)
	press("run",JOY_BUTTON_X)
	press("menu",JOY_BUTTON_START)

static func key(id:String,keys:Array,axis:=-1,way:=0.):
	InputMap.add_action(id,DEAD)
	for k in keys:
		var e:=InputEventKey.new()
		# Where the key is, whatever is printed on it.
		e.physical_keycode=k
		InputMap.action_add_event(id,e)
	if axis>=0:
		var j:=InputEventJoypadMotion.new()
		j.axis=axis
		j.axis_value=way
		j.device=-1
		InputMap.action_add_event(id,j)

static func press(id:String,button:int):
	var b:=InputEventJoypadButton.new()
	b.button_index=button
	b.device=-1
	InputMap.action_add_event(id,b)

static func mouse(id:String,button:int):
	var e:=InputEventMouseButton.new()
	e.button_index=button
	e.device=-1
	InputMap.action_add_event(id,e)

# How hard, and which way on the screen.
static func push()->Vector2:return Input.get_vector("left","right","forward","back",DEAD)
static func quick()->bool:return Input.is_action_pressed("run")
static func grab()->bool:return Input.is_action_pressed("grab")
static func scramble()->bool:return Input.is_action_pressed("scramble")
static func look()->Vector2:return Input.get_vector("look_left","look_right","look_up","look_down",DEAD)
