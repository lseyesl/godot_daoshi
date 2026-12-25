@tool
extends Resource
## Hours are ascending on the service day. With rollover=6, 03:30 is 27.5.
## Stop names are resolved by the host, so one schedule can serve many maps.
@export_range(0.,23.99,.01) var rollover := 0.
@export var hours := PackedFloat64Array()
@export var stops := PackedStringArray()

func valid() -> bool:
	if hours.is_empty() or hours.size()!=stops.size():return false
	for i in hours.size():
		var t := hours[i]
		if stops[i].is_empty() or not is_finite(t) or t<rollover or t>=rollover+24.:return false
		if i>0 and hours[i-1]>=t:return false
	return true

func service_hour(hour:float) -> float:
	return fposmod(hour-rollover,24.)+rollover

func at(hour:float) -> String:
	var t := service_hour(hour)
	for i in range(hours.size()-1,-1,-1):
		if t>=hours[i]:return stops[i]
	return ""
