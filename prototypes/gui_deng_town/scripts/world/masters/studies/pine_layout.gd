extends RefCounted
## Surveyed sites in the town, keyed by world XZ in centimetres. Values are
## yaw (degrees), horizontal scale, vertical scale and bank about world +Z
## (degrees). Only the visual basis changes. Roots and colliders stay put.
const SITES = {
	# Terrace courtyards. Leave room for the longest bough and wind at the eaves.
	Vector2i(-4244, -2145): Vector4(-25, 0.33, 0.51, 0),
	Vector2i(-3716, -4742): Vector4(-65, 0.43, 0.665, 0),
	# Approach and first bend. Stagger adjacent crowns above the rock shelf.
	Vector2i(-428, 2648): Vector4(165, 0.72, 0.93, -21),
	Vector2i(774, 4210): Vector4(60, 0.63, 0.69, 0),
	Vector2i(-443, 4562): Vector4(120, 0.63, 0.93, -12),
	Vector2i(746, 4588): Vector4(-100, 0.86, 1.3, 24),
	Vector2i(817, 4688): Vector4(-70, 0.5, 0.82, 24),
	Vector2i(-751, 5118): Vector4(100, 0.7, 0.82, 0),
	Vector2i(562, 5042): Vector4(-40, 0.63, 0.93, 18),
	Vector2i(-1014, 5378): Vector4(150, 0.63, 1.05, 0),
	Vector2i(58, 5513): Vector4(90, 0.7, 0.93, 0),
	# Stone lantern overlook. Keep the leader upright and the two flanks open.
	Vector2i(-1094, 5775): Vector4(110, 0.63, 0.82, 0),
	Vector2i(-141, 6037): Vector4(-90, 0.43, 0.69, 24),
	Vector2i(-1614, 6273): Vector4(-180, 0.83, 1.05, 0),
	Vector2i(-492, 6294): Vector4(0, 1, 1, 0),
	Vector2i(-278, 6702): Vector4(40, 0.43, 0.74, 24),
	Vector2i(-1609, 6814): Vector4(-105, 0.61, 0.8, 0),
	Vector2i(-353, 6921): Vector4(60, 0.8, 1.28, 7),
	# Upper switchbacks. Alternate the reach of the long arm along the slope.
	Vector2i(-1443, 7090): Vector4(-150, 0.72, 0.93, 0),
	Vector2i(-1606, 7415): Vector4(165, 0.83, 0.93, 0),
	Vector2i(-372, 7562): Vector4(-60, 0.83, 1.05, 0),
	Vector2i(-1298, 7805): Vector4(-105, 0.94, 1.17, 0),
	Vector2i(-229, 7700): Vector4(105, 0.61, 0.8, 0),
	Vector2i(-1120, 8133): Vector4(-75, 0.72, 0.93, 0),
	Vector2i(33, 8070): Vector4(-90, 0.94, 1.17, 7),
	Vector2i(-1011, 8428): Vector4(-105, 0.72, 0.93, 0),
	Vector2i(154, 8320): Vector4(45, 0.72, 0.93, 14),
	Vector2i(-891, 8609): Vector4(105, 0.83, 1.05, 0),
	Vector2i(252, 8603): Vector4(-10, 0.63, 0.69, 12),
	Vector2i(281, 9079): Vector4(-30, 0.56, 0.59, 0),
	Vector2i(-735, 9335): Vector4(-80, 0.56, 0.69, 0),
	Vector2i(400, 9268): Vector4(45, 0.61, 1.05, 14),
	Vector2i(-742, 9528): Vector4(100, 0.7, 0.82, 0),
	Vector2i(326, 9681): Vector4(130, 0.78, 1.3, 0),
	Vector2i(266, 9815): Vector4(-20, 0.63, 0.69, 12),
	Vector2i(-685, 10133): Vector4(150, 0.83, 1.05, 0),
	Vector2i(-926, 10558): Vector4(120, 0.94, 1.45, -7),
	Vector2i(-817, 10709): Vector4(140, 0.63, 0.82, -18),
	Vector2i(365, 10824): Vector4(0, 0.72, 0.93, 0),
}

static func basis_at(base:Vector3, authored:Basis) -> Basis:
	var site := Vector2i(roundi(base.x * 100.0), roundi(base.z * 100.0))
	if not SITES.has(site):
		return authored
	var shape:Vector4 = SITES[site]
	var turn := Basis(Vector3.UP, deg_to_rad(shape.x))
	var bank := Basis(Vector3.BACK, deg_to_rad(shape.w))
	return (bank * turn).scaled_local(Vector3(shape.y, shape.z, shape.y))
