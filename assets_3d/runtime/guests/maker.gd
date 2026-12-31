extends RefCounted
## Invents people and the parties they travel in. Pure data, no scene needed.
const TITLES:=["The","Lady","Lord","Sir","Dame","Miss","Mrs","Mr","Ms","Dr","Doctor","Colonel","Captain","Major","Councillor","Reverend","Father","Professor"]
const Layers=preload("res://layers.gd")
const People=preload("res://people_library.gd")
const A=preload("res://appearance.gd")
const T=preload("res://temperament.gd")
const Voice=preload("res://runtime/guests/voice.gd")
const STARS=["an Aries","a Taurus","a Gemini","a Cancer","a Leo","a Virgo","a Libra","a Scorpio","a Sagittarius","a Capricorn","an Aquarius","a Pisces"]
# The side of each trait that belongs to a livelier sort of person.
const WILD={"energy":1,"sociability":1,"rules":-1,"patience":-1,"adventure":1,"tidiness":-1,"spending":1,"temper":1,"fun":1,"pleasant":-1,"modesty":-1}
var base:=""
var names:={}
var towns:={}
var jobs:={}
var hotel:={}
var pasts:={}
var reasons:={}
var companies:={}
var voice
var taken:={}
var count:=0

func setup(folder:String):
	base=folder
	var read:=func(file):return JSON.parse_string(Layers.text(base.path_join("people/"+file+".json")))
	names=read.call("names").families
	towns=read.call("towns").towns
	var work:Dictionary=read.call("jobs")
	jobs=work.jobs
	hotel=work.hotel
	pasts=read.call("pasts").pasts
	reasons=read.call("reasons").reasons
	companies=read.call("travel").companies
	voice=Voice.new(base.path_join("people/voices/dating.txt"))

# What somebody does all week, whether that is inspecting lifts or carrying bags here.
func card(job:String)->Dictionary:
	if jobs.has(job):return jobs[job]
	return hotel.get(job,{"a":"on the hotel staff","wage":2,"lean":{},"lines":"hotel"})

static func weighted(table:Dictionary):
	var total:=0.
	for w in table.values():total+=maxf(0.,w)
	var at:=randf()*total
	for key in table:
		at-=maxf(0.,table[key])
		if at<=0. and table[key]>0.:return key
	return table.keys()[-1] if table else ""

static func near(centre:float,spread:float)->float:return randfn(centre,spread)
static func light(skin:String)->float:
	var c:=Color(skin)
	return clampf((c.get_luminance()-.10)/.62,0.,1.)

# --- One person -------------------------------------------------------------

# o: template, age [low, high], model, surname, pack, family (shared nature), role
func person(o:={})->Dictionary:
	count+=1
	var spec:Dictionary=o.get("template",{})
	var body:Dictionary
	if o.has("body"):body=o.body
	elif spec:body=People.sample(spec,base,spec.get("regions"),o.get("model",""))
	else:
		body=A.random_adult()
		if o.get("model",""):body.model=o.model
	var r:={"id":"p%d"%count,"kind":o.get("kind","guest"),"appearance":body,"events":[],"links":[],"loves":[],"hates":[],"secret":"","twist":"","loud":[]}
	r.says="they" if randf()<.03 else ("she" if body.model=="mara" else "he")
	# What a design says about everybody made from it: what they do, how old they are, where they live.
	var who:Dictionary=spec.get("who",{}) if r.kind=="guest" else {}
	var span:Array=o.get("age",[21,82]).duplicate()
	if who.has("ages"):span=[clampi(span[0],who.ages[0],who.ages[1]),clampi(span[1],who.ages[0],who.ages[1])]
	# Somebody drawn already looks a certain age. Everybody else is given a face to match.
	if o.has("body") and not o.has("age"):
		var years:float=20.+62.*A.looks(body).age
		span=[roundi(years),roundi(years)]
	r.age=clampi(roundi(randf_range(span[0],span[1]) if not o.has("age_near") else near(o.age_near,4.)),maxi(21,span[0]),clampi(span[1],22,84))
	if not o.has("body"):body.age=snappedf(clampf((r.age-20)/62.,0.,1.),.001)
	hair(r,o.has("body"))
	r.pack=o.get("pack","")
	if not r.pack:r.pack=pack_for(light(body.skin))
	name_person(r,o.get("surname",""),o.get("called",""))
	r.home=o.get("home",home())
	r.job=o.get("job","")
	if not r.job and who.get("jobs"):
		var fit:Array=who.jobs.filter(func(id):return jobs.has(id) and r.age>=jobs[id].ages[0] and r.age<=jobs[id].ages[1])
		if fit:r.job=fit.pick_random()
	if not r.job:r.job=work_for(r.age,o.get("wage",0),["heir"] if o.has("family") else [])
	r.past=past_for(r,FAMILY_CLASH if o.has("family") else [])
	r.born=randi()%12
	nature(r,o)
	r.status=o.get("status","")
	if not r.status:
		r.status=weighted({"single":60 if r.age<40 else 26,"seeing":12 if r.age<50 else 4,"divorced":0 if r.age<27 else 34,"widowed":0 if r.age<48 else (r.age-44)*1.1,"married_away":0 if r.age<26 else 7})
	if r.status in ["divorced","widowed"] and r.age>=44 and randf()<.08:r.past="three_times"
	r.bond_line=r.status
	var partner:="he" if r.says=="she" else "she"
	if randf()<.07:partner=r.says if r.says!="they" else "she"
	r.ex=first_name(partner,r.age,r.pack)
	r.exrel={"she":"wife","he":"husband"}[partner]
	return r

func hair(r:Dictionary,fixed:bool):
	var body:Dictionary=r.appearance
	var grey:Array=People.HAIR_PALETTES["Grey and white"]
	r.natural=People.HAIR_PALETTES.Natural.pick_random() if body.hair in grey or body.hair not in People.HAIR_PALETTES.Natural else body.hair
	# Dark skin with fair natural hair is rare enough to leave to the dye bottle.
	if light(body.skin)<.42 and Color(r.natural).get_luminance()>.12:r.natural=["211b17","38281d"].pick_random()
	if fixed:return
	if body.hair in grey and r.age<46:body.hair=r.natural
	elif body.hair in People.HAIR_PALETTES.Natural:
		body.hair=r.natural
		if randf()<clampf((r.age-47.)/24.,0.,.86):body.hair=grey.pick_random()

func pack_for(tone:float)->String:
	var table:={}
	for id in names:
		var span:Array=names[id].tones
		if tone>=span[0] and tone<=span[1]:table[id]=names[id].weight
	return weighted(table)

func first_name(says:String,age:int,pack:String)->String:
	var set_of:Dictionary=names[pack]
	var list:Array=set_of[("she" if says=="she" else "he")+("_old" if age>=46 else "_young")].duplicate()
	if says=="they" and set_of.any:list=set_of.any
	elif randf()<.10:list+=set_of.any
	return list.pick_random()

func name_person(r:Dictionary,surname:String,called:String):
	if called:
		var words:PackedStringArray=called.split(" ",false)
		# Nobody calls a colonel by his first name, or an old lady by half of hers.
		r.first=words[0] if words.size()<2 or words[0] not in TITLES else called if words.size()==2 or words[0]=="The" else words[0]+" "+words[1]
		r.surname=called.substr(r.first.length()+1)
		r.name=called
		taken[r.name]=true
		return
	r.surname=surname if surname else names[r.pack].surnames.pick_random()
	for i in 40:
		r.first=first_name(r.says,r.age,r.pack)
		r.name=r.first+" "+r.surname
		if not taken.has(r.name) and r.first!=r.surname and r.name.length()<=32:break
		if not surname:r.surname=names[r.pack].surnames.pick_random()
	taken[r.name]=true

func home()->String:
	return towns[weighted({"coast":20,"town":44,"village":22,"city":22,"island":6})].pick_random()

func work_for(age:int,wage:=0,skip:=[])->String:
	var table:={}
	for id in jobs:
		var j:Dictionary=jobs[id]
		if age<j.ages[0] or age>j.ages[1] or id in skip:continue
		table[id]=j.weight*(1. if not wage else pow(.28,absf(j.wage-wage)))
	return weighted(table)

# Stories that make no sense with your parents or your sister standing there.
const FAMILY_CLASH=["only_child","seven_siblings","sailor_dad","carer","moved_back","twins"]
func past_for(r:Dictionary,skip:=[])->String:
	var table:={}
	for id in pasts:
		var p:Dictionary=pasts[id]
		if r.age>=p.ages[0] and r.age<=p.ages[1] and not p.has("needs") and id not in skip:table[id]=p.get("weight",10)
	return weighted(table)

# Two or three loud traits, the rest near the middle, and now and then a twist.
func nature(r:Dictionary,o:Dictionary):
	var lean:={}
	for source in [card(r.job).lean,pasts[r.past].lean,o.get("lean",{})]:
		for key in source:lean[key]=lean.get(key,0)+source[key]
	var limits:Dictionary=T.ranges(o.get("template",{}))
	var t:={}
	var family:Dictionary=o.get("family",{})
	for key in T.TRAITS:
		var span:Array=limits.get(key,[25,75])
		var centre:float=lerpf(50.,(span[0]+span[1])*.5,.6)
		if family:centre=lerpf(centre,family[key],.65)
		t[key]=clampf(near(centre+lean.get(key,0)*.6,8.),26.,74.)
	if o.has("keep"):
		# Somebody already designed keeps their nature. Only the loud ones are picked out.
		t=o.keep.duplicate()
		var order:=t.keys()
		order.sort_custom(func(a,b):return absf(t[a]-50.)>absf(t[b]-50.))
		r.loud=order.slice(0,3).filter(func(k):return absf(t[k]-50.)>14.)
		if r.loud.is_empty():r.loud=[order[0]]
	else:
		var wild:=1 if randf()<.5 else -1
		if family and not o.get("odd_one",false):wild=1 if family.fun>50. else -1
		elif o.get("odd_one",false):wild=-1 if family.fun>50. else 1
		var options:={}
		for key in T.TRAITS:
			for side in [1,-1]:
				var w:float=1.+side*lean.get(key,0)/7.
				if WILD[key]*side==wild:w+=1.6
				if family:w+=side*(family[key]-50.)*(-.03 if o.get("odd_one",false) else .05)
				options[[key,side]]=clampf(w,.06,6.)
		for i in weighted({2:62,3:30,1:8}):
			var choice=weighted(options)
			r.loud.append(choice[0])
			t[choice[0]]=randf_range(81.,98.) if choice[1]>0 else randf_range(2.,19.)
			options.erase([choice[0],1])
			options.erase([choice[0],-1])
		if randf()<.52:
			# The twist pulls against whatever they are loudest about.
			var first:String=r.loud[0]
			var lively:int=WILD[first]*(1 if t[first]>50. else -1)
			var against:={}
			for choice in options:
				if WILD[choice[0]]*choice[1]==-lively:against[choice]=1.
			var twist=weighted(against)
			r.twist=twist[0]
			t[r.twist]=randf_range(78.,95.) if twist[1]>0 else randf_range(5.,22.)
	for key in t:t[key]=roundi(clampf(t[key],0.,100.))
	r.traits=t
	r.appearance.personality=t
	tastes(r)

static func fancy(need:String,branch:String,t:Dictionary)->float:
	match need:
		"excitement":return t.fun*.6+t.adventure*.2+t.energy*.2
		"relaxation":return (100.-t.energy)*.5+t.patience*.25+t.pleasant*.25
		"wellness":return t.energy if branch=="fitness" else t.pleasant*.5+t.spending*.5
		"connection":return t.sociability
		"discovery":return t.adventure*.5+t.pleasant*.5
	return t.spending*.55+t.fun*.45

func tastes(r:Dictionary):
	var likes:={}
	var loathes:={}
	var curious:={}
	var tree=load("res://brochure/activity_library.gd")
	tree.read(base)
	for id in tree.activities:
		var a:Dictionary=tree.activities[id]
		var f:=clampf(fancy(a.need,a.branch,r.traits)/50.,.1,2.)
		if voice.has("love/"+id):likes[id]=pow(f,3.)
		if voice.has("hate/"+id):loathes[id]=pow(2.1-f,3.)
		if voice.has("noun/"+id):curious[id]=1.
	r.loves.clear()
	for i in 3:
		if likes.is_empty():break
		var id=weighted(likes)
		r.loves.append(id)
		likes.erase(id)
		loathes.erase(id)
		curious.erase(id)
	if loathes:r.hates=[weighted(loathes)]
	for id in r.hates:curious.erase(id)
	if curious:r.secret=weighted(curious)

# --- Family likeness --------------------------------------------------------

static func mix_colour(a:String,b:String,jitter:=.03)->String:
	var c:=Color(a).lerp(Color(b),randf_range(.22,.78))
	c.v=clampf(c.v+randf_range(-jitter,jitter),.12,1.)
	return c.to_html(false)

func resemble(r:Dictionary,ma:Dictionary,pa:Dictionary):
	var body:Dictionary=r.appearance
	body.skin=mix_colour(ma.skin,pa.skin)
	for key in ["jaw","nose","cheeks","eye_spacing","freckles","height"]:
		var from:float=[ma[key],pa[key],(ma[key]+pa[key])*.5].pick_random()
		var small:=.008 if key=="height" else .10
		var lo:=.96 if key=="height" else (0. if key in A.DETAILS else -1.)
		var hi:float=1.04 if key=="height" else (1. if key in A.DETAILS else A.maximum(key))
		body[key]=clampf(from+randf_range(-small,small),lo,hi)
	for key in ["build","shoulders"]:body[key]=clampf(lerpf(body[key],(ma[key]+pa[key])*.5,.55),-1.,A.maximum(key))
	body.eyes=A.looks([ma,pa].pick_random()).eyes
	r.natural=[ma.natural,pa.natural,Color(ma.natural).lerp(Color(pa.natural),.5).to_html(false)].pick_random()
	if body.hair in People.HAIR_PALETTES.Natural or r.age<46 and body.hair in People.HAIR_PALETTES["Grey and white"]:body.hair=r.natural

# --- How well they get on ---------------------------------------------------

# Alike in habits, different in manner, and fond of the same things.
static func click(a:Dictionary,b:Dictionary)->int:
	var v:=52.
	for key in ["tidiness","energy","rules","spending"]:v+=9.-absf(a.traits[key]-b.traits[key])*.32
	for key in ["sociability","adventure"]:v+=9.-absf(absf(a.traits[key]-b.traits[key])-34.)*.34
	v-=maxf(0.,a.traits.temper+b.traits.temper-118.)*.42
	if absf(a.traits.temper-b.traits.temper)>40. and minf(a.traits.temper,b.traits.temper)<35.:v+=8.
	for id in a.loves:
		if id in b.loves:v+=9.
		if id in b.hates:v-=8.
	for id in b.loves:
		if id in a.hates:v-=8.
	return clampi(roundi(v),2,98)

static func link(a:Dictionary,b:Dictionary,calls_b:String,calls_a:String,bond:float):
	var c:=click(a,b)
	var closeness:=clampi(roundi(bond+(c-50)*.35),3,99)
	a.links.append({"id":b.id,"name":b.name,"first":b.first,"says":calls_b,"click":c,"bond":closeness})
	b.links.append({"id":a.id,"name":a.name,"first":a.first,"says":calls_a,"click":c,"bond":closeness})

static func word(r:Dictionary,she:String,he:String,they:String)->String:
	return {"she":she,"he":he}.get(r.says,they)

# --- Parties ----------------------------------------------------------------

func party(template:={},limit:=4,kind:="")->Dictionary:
	var who:Dictionary=template.get("who",{})
	if not kind and who.get("parties"):
		var least:={"solo":1,"couple":2,"friends":2,"plus":3,"family":2}
		var some:={}
		for id in who.parties:if limit>=least.get(id,1):some[id]=who.parties[id]
		if some:kind=weighted(some)
	if not kind:
		var table:={"solo":26}
		if limit>=2:table.merge({"couple":32,"friends":17})
		if limit>=3:table.merge({"family":18,"plus":8})
		elif limit==2:table.family=6
		kind=weighted(table)
	# Everybody in the party is drawn from the same design, relatives included.
	var p:={"id":"party%d"%(count+1),"kind":kind,"members":[],"rooms":{},"template":template,"sort":str(template.get("body",{}).get("name",""))}
	var make:=func(o:={})->Dictionary:
		o.template=template
		var r:=person(o)
		p.members.append(r)
		return r
	match kind:
		"solo":
			var r:Dictionary=make.call({})
			if r.age<27 and r.status=="married_away":r.status="single"
		"couple":couple(make,p)
		"plus":
			couple(make,p)
			for i in mini(limit-2,weighted({1:75,2:25})):
				var lead:Dictionary=p.members[0]
				var f:Dictionary=make.call({"age":[maxi(20,lead.age-12),mini(84,lead.age+12)],"home":lead.home if randf()<.6 else home(),"status":weighted({"single":60,"divorced":40 if lead.age>28 else 0})})
				f.bond_line="plus"
				for m in p.members.slice(0,2):link(f,m,"friend","friend",randf_range(38.,74.))
		"friends":friends(make,p,mini(limit,weighted({2:40,3:36,4:24})))
		"family":family(make,p,mini(limit,weighted({2:30,3:38,4:32})))
	p.erase("template")
	travel(p)
	if reasons.has(who.get("reason","")):
		p.reason=who.reason
		for r in p.members:r.reason=who.reason
	if companies.has(who.get("company","")):p.company=who.company
	beds(p)
	for r in p.members:
		r.party=p.id
		r.leads=r==p.members[0]
		finish(r)
	return p

func couple(make:Callable,p:Dictionary,ages:=[22,82]):
	var a:Dictionary=make.call({"age":ages,"status":"married"})
	var wed:=randf()<clampf((a.age-20)/22.,.15,.90)
	var same:=randf()<.08
	var says:String=a.says if a.says!="they" else ["she","he"].pick_random()
	var model:=("mara" if says=="she" else "leo") if same else ("leo" if says=="she" else "mara")
	# Audition a few partners. Most people choose well. Some choose Gary.
	var o:={"age":[maxi(20,a.age-9),mini(86,a.age+9)],"age_near":a.age,"model":model,"home":a.home,"status":"married","wage":clampi(int(card(a.job).wage)+randi_range(-1,1),1,5)}
	if randf()<.72:o.pack=a.pack
	if wed and randf()<.74:o.surname=a.surname
	var choices:=[]
	for i in 5:
		o.template=p.get("template",{})
		choices.append(make.call(o.duplicate()))
		p.members.pop_back()
	choices.sort_custom(func(x,y):return click(a,x)-(20 if x.job==a.job else 0)>click(a,y)-(20 if y.job==a.job else 0))
	var b:Dictionary=choices[-1] if randf()<.16 else choices[0]
	for x in choices:
		if x!=b:taken.erase(x.name)
	p.members.append(b)
	for r in [a,b]:
		r.status="married" if wed else "seeing"
		r.bond_line="married" if wed else "dating"
	link(a,b,word(b,"wife","husband","spouse") if wed else word(b,"girlfriend","boyfriend","partner"),word(a,"wife","husband","spouse") if wed else word(a,"girlfriend","boyfriend","partner"),randf_range(56.,82.))

func friends(make:Callable,p:Dictionary,size:int):
	var lead:Dictionary=make.call({"age":[20,78]})
	var side:=randf()
	for i in size-1:
		var o:={"age":[maxi(19,lead.age-7),mini(84,lead.age+7)],"age_near":lead.age,"home":lead.home if randf()<.55 else home()}
		if side<.6:o.model=lead.appearance.model
		if randf()<.6:o.pack=lead.pack
		make.call(o)
	for r in p.members:r.bond_line="friends"
	for i in p.members.size():
		for j in range(i+1,p.members.size()):link(p.members[i],p.members[j],"friend","friend",randf_range(42.,80.))

func family(make:Callable,p:Dictionary,size:int):
	# Invent both parents, whether or not they came.
	var ma:=person({"template":p.get("template",{}),"age":[44,76],"model":"mara","status":"married"})
	var pa:=person({"template":p.get("template",{}),"age":[maxi(44,ma.age-6),mini(80,ma.age+9)],"model":"leo","pack":ma.pack if randf()<.8 else "","status":"married","home":ma.home})
	taken.erase(ma.name)
	taken.erase(pa.name)
	if pa.pack==ma.pack or randf()<.8:
		ma.surname=pa.surname
		ma.name=ma.first+" "+ma.surname
	var look_ma:Dictionary=ma.appearance.duplicate()
	var look_pa:Dictionary=pa.appearance.duplicate()
	look_ma.natural=ma.natural
	look_pa.natural=pa.natural
	var shared:={}
	for key in T.TRAITS:shared[key]=(ma.traits[key]+pa.traits[key])*.5
	var both:=size>=3 and randf()<.62
	var parents:=[]
	var shape:=randf()
	if both:parents=[ma,pa]
	elif shape<.72:parents=[ma if randf()<.66 else pa]
	for r in parents:
		if r.says=="they":r.says="she" if r==ma else "he"
		p.members.append(r)
		taken[r.name]=true
		if not both:
			r.status=weighted({"widowed":40 if r.age>52 else 12,"divorced":42,"married_away":18})
		r.bond_line="married" if both else "parent"
		if both and randf()<.35:r.bond_line="parent"
	if both:link(ma,pa,"husband","wife",randf_range(52.,84.))
	var oldest:=mini(ma.age,pa.age)-20
	var kids:=[]
	for i in size-parents.size():
		var odd:=randf()<.2
		var r:=person({"template":p.get("template",{}),"age":[21,maxi(22,mini(54,oldest))],"surname":pa.surname,"pack":pa.pack,"family":shared,"odd_one":odd,"home":ma.home if randf()<.5 else home()})
		if r.status in ["married_away","widowed"]:r.status="single"
		resemble(r,look_ma,look_pa)
		r.odd_one=odd
		p.members.append(r)
		kids.append(r)
		r.bond_line="child" if parents and randf()<.75 else ("sibling" if size-parents.size()>1 else "child")
		for parent in parents:link(r,parent,word(parent,"mum","dad","parent"),word(r,"daughter","son","child"),randf_range(34.,60.) if odd else randf_range(56.,88.))
	for i in kids.size():
		for j in range(i+1,kids.size()):link(kids[i],kids[j],word(kids[j],"sister","brother","sibling"),word(kids[i],"sister","brother","sibling"),randf_range(40.,82.))
	p.surname=pa.surname

func travel(p:Dictionary):
	var lead:Dictionary=p.members[0]
	var wage:=0.
	var ages:=0.
	for r in p.members:
		wage=maxf(wage,card(r.job).wage)
		ages+=float(r.age)/p.members.size()
	var why:={}
	for id in reasons:
		var s:Dictionary=reasons[id]
		if p.kind not in s.parties:continue
		var need:String=s.get("needs","")
		if need=="free":
			if lead.status not in ["single","divorced","widowed"]:continue
		elif need and not p.members.any(func(r):return r.status==need):continue
		var span:Array=s.get("ages",[18,99])
		if ages<span[0] or ages>span[1]:continue
		if id=="retired" and not lead.job.begins_with("retired"):continue
		why[id]=s.weight
	p.reason=weighted(why)
	var table:={}
	for id in companies:
		var c:Dictionary=companies[id]
		if not c.parties.has(p.kind) or ages<c.ages[0] or ages>c.ages[1]:continue
		var gap:=maxf(0.,maxf(c.wealth[0]-wage,wage-c.wealth[1]))
		table[id]=c.parties[p.kind]*c.weight*.1*pow(.22,gap)
	if p.reason=="won":table={"raffle":1.}
	elif p.reason=="work":table={"business":1.}
	elif p.reason=="hen_stag":table={"regret":4.,"cheap":2.}
	elif p.reason=="honeymoon":table={"honeymoon":4.,"affluenza":1. if wage>3 else 0.,"cheap":1. if wage<3 else 0.}
	p.company=weighted(table) if table else "sunny"
	p.nights=weighted({3:38,4:38,7:24})
	for r in p.members:
		r.reason=p.reason
		# Only those a reason really belongs to should talk about it.
		var need:String=reasons[p.reason].get("needs","")
		if need and need!="free" and r.status!=need:r.reason="weather"
		if need=="free" and r.status not in ["single","divorced","widowed"]:r.reason="weather"
		if p.kind=="family" and p.reason in ["anniversary"] and r.bond_line in ["child","sibling"]:r.reason="weather"

# Couples share. Friends pair up. Grown-up children get their own key.
func beds(p:Dictionary):
	var room:=0
	var left:Array=p.members.duplicate()
	while left:
		var r:Dictionary=left.pop_front()
		p.rooms[r.id]=room
		for other in left:
			var close:Array=r.links.filter(func(l):return l.id==other.id and l.says in ["wife","husband","spouse","girlfriend","boyfriend","partner"])
			var mates:bool=p.kind=="friends" and r.says==other.says and randf()<.8
			if close or mates:
				p.rooms[other.id]=room
				left.erase(other)
				break
		room+=1
	p.room_count=room

func finish(r:Dictionary):
	var other:Dictionary={}
	for l in r.links:
		if other.is_empty():other=l
		if r.bond_line=="parent" and l.says in ["daughter","son","child"]:other=l
		if r.bond_line=="child" and l.says in ["mum","dad","parent"]:other=l
		if r.bond_line=="sibling" and l.says in ["sister","brother","sibling"]:other=l
		if r.bond_line in ["married","dating"] and l.says in ["wife","husband","spouse","girlfriend","boyfriend","partner"]:other=l
	var star:String=STARS[r.born]
	r.job_lines=card(r.job).get("lines",r.job)
	if not voice.has("job/"+r.job_lines):r.job_lines="hotel"
	if r.get("own_story",""):
		# Somebody has written this one.
		r.story=[]
		for part in str(r.own_story).split("\n",false):
			if part.strip_edges():r.story.append({"raw":part,"text":part.strip_edges(),"about":"","list":"own"})
		return
	r.story=voice.tell(r,{"job":card(r.job).a,"other":other.get("first",r.ex),"rel":other.get("says","friend"),"ex":r.ex,"exrel":r.exrel,"star":star,"stars":star.get_slice(" ",1)+("es" if star.ends_with("s") else "s")})

# --- One at a time ----------------------------------------------------------

# Somebody who came without a booking: saved characters, map people and staff.
func enrol(body:Dictionary,called:String,job:="")->Dictionary:
	var o:={"body":body,"called":called,"kind":"staff" if job else "guest"}
	if job:o.job=job
	var own:Dictionary=body.get("personality",{}).duplicate()
	# People designed before modesty came along sit in the middle.
	if own.size()>=10 and not own.has("modesty"):own.modesty=50
	if T.TRAITS.keys().all(func(k):return own.has(k)):o.keep=own
	var about:Dictionary=body.get("about",{})
	if about.get("age"):
		o.age=[int(about.age),int(about.age)]
		if not body.has("age"):body.age=snappedf(clampf((about.age-20)/62.,0.,1.),.001)
	for key in ["home","status"]:if about.get(key):o[key]=about[key]
	if not job and about.get("job"):o.job=about.job
	return own(person(o),body)

# The parts somebody has written down for them. Everything else was made up.
func own(r:Dictionary,body:Dictionary)->Dictionary:
	var about:Dictionary=body.get("about",{})
	r.appearance=body
	if about.get("says"):r.says=about.says
	if about.get("called"):r.first=about.called
	if about.get("job") and r.kind=="staff":r.trade=about.job
	for key in ["loves","hates"]:
		if not about.get(key):continue
		r[key]=about[key].filter(func(id):return voice.has(("love/" if key=="loves" else "hate/")+id))
		if key=="loves" and r[key].is_empty():r.loves=["yoga"] if voice.has("love/yoga") else []
	if r.secret in r.loves+r.hates:r.secret=""
	r.own_story=str(body.get("story","")).strip_edges()
	return r

func employ(template:Dictionary,job:String)->Dictionary:
	return person({"template":template,"kind":"staff","job":job,"age":[21,66]})

# The page a member of staff gets. Called again if they change jobs.
func brief(r:Dictionary):
	r.leads=true
	r.bond_line="staff" if randf()<.4 else r.status
	finish(r)

func alone(r:Dictionary)->Dictionary:
	var p:={"id":"party%d"%(count+1),"kind":"solo","members":[r],"rooms":{}}
	travel(p)
	beds(p)
	r.party=p.id
	r.leads=true
	r.bond_line=r.status
	finish(r)
	return p
