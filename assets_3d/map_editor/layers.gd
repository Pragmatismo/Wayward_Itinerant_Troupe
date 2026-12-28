extends RefCounted
## Project first, then the shared library. A project is a folder with a game.json in it.
## Anything at the same place in the project as in assets_3d is used instead of it.
## Paths are always written as if they were in the library. The map editor keeps a copy
## of this file: change both.
static var project:=""
static var library:=""
static var holds:={}   # what is at the top of the project, so most lookups cost nothing

static func use(folder:String):
	project=folder.simplify_path() if folder else ""
	holds.clear()
	if not project:return
	for name in DirAccess.get_directories_at(project):holds[name]=true
	for name in DirAccess.get_files_at(project):holds[name]=true

static func root()->String:
	if not library:library=ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
	return library

# The project's own place for something in the library, whether or not there is anything there.
static func local(path:String)->String:
	if not project:return ""
	var full:=ProjectSettings.globalize_path(path).simplify_path()
	if full==root():return project
	return project.path_join(full.substr(root().length()+1)) if full.begins_with(root()+"/") else ""

static func mine(path:String)->String:
	if not project:return ""
	var own:=local(path)
	return own if own==project or own and holds.has(own.substr(project.length()+1).get_slice("/",0)) else ""

static func at(path:String)->String:
	var own:=mine(path)
	return own if own and FileAccess.file_exists(own) else path

# Where a save belongs. New things go in the project. Anything already there, or already in
# the library, is saved where it is.
static func place(path:String)->String:
	var own:=local(path)
	if not own or FileAccess.file_exists(path) and not FileAccess.file_exists(own):return path
	return own

static func has(path:String)->bool:return FileAccess.file_exists(at(path))
static func has_dir(path:String)->bool:
	var own:=mine(path)
	return DirAccess.dir_exists_absolute(path) or own!="" and DirAccess.dir_exists_absolute(own)
static func text(path:String)->String:return FileAccess.get_file_as_string(at(path))
static func bytes(path:String)->PackedByteArray:return FileAccess.get_file_as_bytes(at(path))
static func json(path:String):return JSON.parse_string(text(path))

# Names from both, each of them once.
static func files(path:String)->Array:return both(path,func(p):return DirAccess.get_files_at(p))
static func dirs(path:String)->Array:return both(path,func(p):return DirAccess.get_directories_at(p))
static func both(path:String,list:Callable)->Array:
	var out:=[]
	for place in [path,mine(path)]:
		if not place or not DirAccess.dir_exists_absolute(place):continue
		for name in list.call(place):if name not in out:out.append(name)
	return out

# --- Projects ---------------------------------------------------------------

static func is_project(folder:String)->bool:return folder!="" and FileAccess.file_exists(folder.path_join("game.json"))

# The ones beside the library.
static func projects()->Array:
	var out:=[]
	var games:=root().path_join("../minigames").simplify_path()
	if DirAccess.dir_exists_absolute(games):
		for name in DirAccess.get_directories_at(games):if is_project(games.path_join(name)):out.append(games.path_join(name))
	return out

# A name from the list, or any folder.
static func find(name:String)->String:
	for folder in projects():if folder.get_file().nocasecmp_to(name)==0:return folder
	var folder:=name.simplify_path().trim_suffix("/")
	return folder if folder.is_absolute_path() and is_project(folder) else ""

# Which project a map belongs to.
static func owner(path:String)->String:
	if not path or not path.is_absolute_path():return ""
	var folder:=ProjectSettings.globalize_path(path).get_base_dir()
	for i in 4:
		if is_project(folder):return folder
		if folder==folder.get_base_dir():break
		folder=folder.get_base_dir()
	return ""

# game.json with the gaps filled in. The least it can say is {"start": "My map.map"}.
static func config(folder:String)->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("game.json")))
	if not c is Dictionary:return {}
	if not c.get("title"):c.title=folder.get_file()
	if not c.get("maps") is Dictionary:
		c.maps={}
		if DirAccess.dir_exists_absolute(folder.path_join("maps")):
			for file in DirAccess.get_files_at(folder.path_join("maps")):
				if file.get_extension()=="map":c.maps[file.get_basename()]={"file":file}
	for id in c.maps:
		var m:Dictionary=c.maps[id]
		if not m.get("name"):m.name=str(id).replace("_"," ").capitalize()
		if not m.get("spawn"):m.spawn=[0,0]
		m.path=folder.path_join("maps").path_join(str(m.get("file","")))
		if not FileAccess.file_exists(m.path):m.path=folder.path_join(str(m.get("file","")))
	if not c.maps.has(c.get("start","")):
		var named:=str(c.get("start",""))
		c.start=""
		for id in c.maps:
			if c.maps[id].file==named or c.maps[id].file.get_basename()==named or not c.start:c.start=id
			if c.maps[id].file==named or c.maps[id].file.get_basename()==named:break
	return c

# --- Which one was open last ------------------------------------------------

static func remembered()->String:
	var folder:=FileAccess.get_file_as_string("user://project.txt").strip_edges() if FileAccess.file_exists("user://project.txt") else ""
	return folder if folder=="-" or is_project(folder) else ""
static func remember(folder:String):
	var f:=FileAccess.open("user://project.txt",FileAccess.WRITE)
	if f:f.store_string(folder if folder else "-")
