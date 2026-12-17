extends RefCounted
## The town owns timing, recollection and sound priority. No quest mutations.
var active:=""
var subject
var remaining:=0.
var cooldown:=9.
var used:={}
var dark:=false
var bed
var original_db:=0.
var shade
var shade_energy:=0.
var papers:Dictionary={}
var paper_energy:=0.

func bind(town):
	papers=town.walk.shades
	bed=town.soundscape.mixer.get_node("Wildlife")
	original_db=bed.night_db

func clear():
	if subject:
		subject.respond("")
		subject=null
	if shade:
		if papers.has(shade):papers[shade].emission_energy_multiplier=paper_energy
		shade.visible=true
		shade.light_energy=shade_energy
		shade=null
	if bed:bed.night_db=original_db
	active=""
	remaining=0.

func reset():
	clear()
	cooldown=9.
	used.clear()

func begin(key:String,h,light=null):
	clear()
	used[key]=true
	active=key
	subject=h
	remaining=5.6 if key=="reverse" else 4.
	cooldown=49.
	if key=="silence":
		if bed:bed.night_db=-80.
	else:
		h.respond(key)
		if key=="linger" and light:
			shade=light
			shade_energy=light.light_energy
			if papers.has(shade):paper_energy=papers[shade].emission_energy_multiplier
			shade.hide()

func advance(dt:float,night:bool,hour:float,blocked:bool,p:Vector3,groups:Array):
	cooldown=maxf(0.,cooldown-dt)
	remaining-=dt
	if dark!=night:
		dark=night
		clear()
		cooldown=maxf(cooldown,6.)
	if blocked or not night or remaining<=0. or (subject and p.distance_to(subject.global_position)>15.):
		if active!="":clear()
	if shade and papers.has(shade):papers[shade].emission_energy_multiplier=0.
	if blocked or not night or cooldown>0. or active!="":return
	for h in groups:
		var d=p.distance_to(h.global_position)
		if d>9. or not h.active_now():continue
		var key=""
		match h.species:
			"crow":key="reverse" if hour<1. or hour>=23. else "watch"
			"fish":key="freeze"
			"cat":key="stare"
			"rat":key="scatter"
			"moth":key="linger"
			"firefly","frog","bat":key="silence"
		if key=="" or used.has(key):continue
		if key=="watch" and (d<3. or h.fright<5.):continue
		if key=="linger" and not h.has_meta("lamp"):continue
		begin(key,h,h.get_meta("lamp",null) if h.has_meta("lamp") else null)
		return

func cat_plan(town)->Dictionary:
	var plan={"at":Vector3(2.52,.05,16.15),"route":Vector3(-.86,0,-1.62),"mode":""}
	if town.cycle==1:plan.mode="wait"
	elif town.cycle==2:
		plan.mode="wait"
		var seen=town.passage.previous(town).get("seen",{})
		if not seen.is_empty():
			var home=town.dwellings.homes[seen.keys().back()]
			plan.at=home.to_global(Vector3(home.entry,0,-2.25))
			plan.route=home.global_basis*Vector3(0,0,1.58)
			plan.mode="guide"
	elif town.cycle>=3:
		plan.at=town.regions.inn.anchor.to_global(Vector3(-.72,.06,.8))
		plan.route=Vector3.RIGHT
		plan.mode="rest" if town.cycle%2 else "rub"
	return plan
