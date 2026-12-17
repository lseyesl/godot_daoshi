extends Node
## Host supplies real foot contacts, movement and visibility. No input or quest ownership.
signal cue(beat:StringName)
signal finished(visual:bool)
signal cancelled

enum Phase { APPROACH, FOLLOW, WAIT_REAR, REAR, WAIT_FRONT, FRONT }
@export_range(1,24) var first_steps:=4
@export_range(1,24) var next_steps:=3
@export_range(.1,3.) var delay:=.6
@export_range(.05,1.) var dwell:=.22
@export_range(2.,90.) var timeout:=18.
@export_range(0.,60.) var retry:=4.
@export_range(.01,.5) var still_speed:=.08
var phase:=Phase.APPROACH
var contacts:=0
var quiet:=0.
var age:=0.
var cooldown:=0.
var watched:=0.
var seen:=false
var hidden:=0.

func active()->bool:
	return phase!=Phase.APPROACH

func reset():
	phase=Phase.APPROACH
	contacts=0
	quiet=0.
	age=0.
	cooldown=0.
	watched=0.
	hidden=0.
	seen=false

func interrupt():
	var engaged=active()
	var remaining=cooldown
	reset()
	cooldown=retry if engaged else remaining
	if engaged:cancelled.emit()

func enter(next:Phase,beat:StringName):
	phase=next
	contacts=0
	quiet=0.
	age=0.
	watched=0.
	hidden=0.
	seen=false
	cue.emit(beat)

func finish(visual:bool):
	reset()
	cooldown=retry
	finished.emit(visual)

func advance(dt:float,allowed:bool,visual:bool,speed:float,grounded:bool,step:bool,
		rear_visible:=false,front_visible:=false):
	cooldown=maxf(0.,cooldown-dt)
	if not allowed or (active() and not visual):
		interrupt()
		return
	if cooldown>0.:return
	age+=dt
	if age>=timeout and not ((phase==Phase.REAR and rear_visible) or (phase==Phase.FRONT and front_visible)):
		interrupt()
		return
	match phase:
		Phase.APPROACH,Phase.FOLLOW:
			if not grounded:
				contacts=0
				quiet=0.
				return
			if speed>still_speed:
				quiet=0.
				if step:
					contacts+=1
					if phase==Phase.APPROACH:age=0.
				return
			quiet+=dt
			var needed=first_steps if phase==Phase.APPROACH else next_steps
			if contacts<needed or quiet<delay:return
			if phase==Phase.FOLLOW:enter(Phase.WAIT_REAR,&"near")
			elif visual:enter(Phase.FOLLOW,&"extra")
			else:
				cue.emit(&"extra")
				finish(false)
		Phase.WAIT_REAR,Phase.WAIT_FRONT:
			var rear=phase==Phase.WAIT_REAR
			var visible_now=rear_visible if rear else front_visible
			hidden=0. if visible_now else hidden+dt
			if hidden>=.12:
				if rear:enter(Phase.REAR,&"rear")
				else:enter(Phase.FRONT,&"front")
		Phase.REAR,Phase.FRONT:
			var visible_now=rear_visible if phase==Phase.REAR else front_visible
			watched=watched+dt if visible_now else 0.
			hidden=0. if visible_now else hidden+dt
			if watched>=dwell and not seen:
				seen=true
				cue.emit(&"noticed" if phase==Phase.REAR else &"confronted")
			if seen and hidden>=.12:
				if phase==Phase.REAR:enter(Phase.WAIT_FRONT,&"vanish")
				else:finish(true)
