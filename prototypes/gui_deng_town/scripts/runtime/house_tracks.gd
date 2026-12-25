extends RefCounted
## Seconds since previous cue. Only quiet tracks are eligible in daylight.
const TRACKS={
	"intruder":[[.48,"close","clear",5.],[1.55,"above"],[2.85,"approach"],[1.18,"near"],[1.6,"cry"],[2.9,"giggle"],[3.3,"end"]],
	"bed":[[.6,"under"],[.94,"bed_laugh"],[.2,"quiet","near_bed",9.],[1.25,"giggle"],[2.7,"end"]],
	"window":[[.7,"shadow"],[1.18,"shriek"],[.42,"rattle"],[.65,"vanish"],[1.65,"end"]],
	"lodging":[[.72,"dark"],[1.4,"knock"],[1.65,"answer"],[2.35,"light"]],
	"echo":[[.05,"follow","walking",6.],[.12,"extra","stopped",9.],[.85,"extra"],[1.35,"end"]],
	"feast":[[0.,"feast"],[0.,"setting","opened",5.],[0.,"entered","inside",8.],[10.,"end"]]
}
