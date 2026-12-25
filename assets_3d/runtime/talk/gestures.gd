extends RefCounted
## Small movements for people standing about talking. Arms and head only, so the
## feet stay where they are.
const Motion=preload("res://motion.gd")
const Words=preload("res://runtime/talk/words.gd")
var clips:={}

func _init():
	add("open",96,{"head":[[0,0,0,0],[20,5,4,0],[48,-3,-4,0],[74,4,2,2],[95,0,0,0]],
		"upper_arm_R":[[0,0,0,4],[22,-30,0,9],[52,-16,0,13],[74,-27,0,8],[95,0,0,4]],"forearm_R":[[0,0,0,0],[22,-54,-9,0],[52,-80,-12,0],[74,-46,0,0],[95,0,0,0]]})
	add("both",104,{"head":[[0,0,0,0],[26,-4,0,3],[60,3,0,-3],[103,0,0,0]],
		"upper_arm_R":[[0,0,0,4],[28,-24,0,16],[66,-20,0,20],[103,0,0,4]],"forearm_R":[[0,0,0,0],[28,-62,-18,0],[66,-54,-26,0],[103,0,0,0]],
		"upper_arm_L":[[0,0,0,-4],[28,-24,0,-16],[66,-20,0,-20],[103,0,0,-4]],"forearm_L":[[0,0,0,0],[28,-62,18,0],[66,-54,26,0],[103,0,0,0]]})
	add("chin",110,{"head":[[0,0,0,0],[28,8,6,2],[80,7,-3,2],[109,0,0,0]],
		"upper_arm_R":[[0,0,0,4],[30,-46,0,-4],[80,-46,0,-4],[109,0,0,4]],"forearm_R":[[0,0,0,0],[30,-118,-34,0],[80,-116,-34,0],[109,0,0,0]]})
	add("nod",58,{"head":[[0,0,0,0],[10,11,0,0],[20,0,0,0],[30,10,0,0],[44,0,0,0],[57,0,0,0]]})
	add("no",66,{"head":[[0,0,0,0],[12,0,15,0],[27,0,-15,0],[42,0,11,0],[56,0,0,0],[65,0,0,0]]})
	add("laugh",92,{"chest":[[0,0,0,0],[16,-9,0,0],[30,8,0,0],[42,1,0,0],[54,7,0,0],[91,0,0,0]],"head":[[0,0,0,0],[16,-16,0,3],[32,12,0,0],[46,0,0,0],[58,9,0,0],[91,0,0,0]],
		"upper_arm_R":[[0,0,0,4],[24,-22,0,2],[62,-20,0,2],[91,0,0,4]],"forearm_R":[[0,0,0,0],[24,-88,-42,0],[62,-84,-42,0],[91,0,0,0]]})

func add(id:String,frames:int,tracks:Dictionary):
	var c:Dictionary=Motion.empty()
	c.name="Talking"
	c.frames=frames
	c.loop=false
	c.tracks=tracks
	clips[id]=c

func pick(bits:Array,gab:float)->Dictionary:
	var faces:=bits.filter(func(b):return b is Dictionary and Words.all.get(b.s,{}).get("kind","")=="face").map(func(b):return b.s)
	if "laugh" in faces or "face5" in faces:return clips.laugh
	if "face0" in faces or "face1" in faces:return clips.no
	if faces:return clips.nod
	if randf()>.35+gab*.6:return clips.nod if randf()<.4 else {}
	return clips[["open","both","chin","open"].pick_random()]
