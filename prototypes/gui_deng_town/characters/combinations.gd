extends RefCounted
const MODELS = [preload("shen_zhao.tres"),preload("paper_artisan.tres")]
const MOTIONS = [preload("classic.tres"),preload("short_steps.tres")]

static func make(model:int,motion:int):
	var p = MODELS[model].duplicate()
	p.motion = MOTIONS[motion]
	p.auto_fit = true
	return p
