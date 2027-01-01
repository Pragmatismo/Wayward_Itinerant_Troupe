extends RefCounted
## Everything on the Conversations page. These are viewing preferences rather than
## part of a hotel, so they are remembered between games.
const FILE="user://conversations.cfg"
const USUAL={"on":true,"style":"group","show":2.,"gap":.4,"lines":3.,"linger":7.,"quiet":.4,"lit":1.,"size":1.,"shrink":true,
	"chatty":1.,"curious":1.,"plans":1.,"most":10.,"length":1.,"spice":1.,"naughty":1.,"romance":1.,"fast":2.,"dance":.01,"animals":1.,"music":1.,"films":1.,"dice":false}
var values:=USUAL.duplicate()
var keep:=true
signal changed

func _init():
	keep="--check" not in OS.get_cmdline_user_args()
	var file:=ConfigFile.new()
	if not keep or file.load(FILE)!=OK:return
	for key in USUAL:
		var v=file.get_value("talk",key,USUAL[key])
		if typeof(v)==typeof(USUAL[key]):values[key]=v

func put(key:String,v):
	values[key]=v
	save()
	changed.emit()

func usual():
	values=USUAL.duplicate()
	save()
	changed.emit()

func save():
	if not keep:return
	var file:=ConfigFile.new()
	for key in values:file.set_value("talk",key,values[key])
	file.save(FILE)
