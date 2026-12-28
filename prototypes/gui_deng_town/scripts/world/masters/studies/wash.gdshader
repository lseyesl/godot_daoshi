shader_type spatial;
render_mode cull_disabled, diffuse_lambert;

#include "../grove_wind.gdshaderinc"

// Pine needles read as cool shelves, the two broadleaf crowns as quiet
// clusters. Reserve the lightest ochre for the rim of the ginkgo sprays.
vec3 pigment(float tone) {
	vec3 shade = vec3(.095, .146, .149);
	vec3 mid = vec3(.187, .261, .227);
	vec3 light = vec3(.393, .451, .309);
	if (species == 1) {
		shade = vec3(.134, .156, .139);
		mid = vec3(.248, .273, .206);
		light = vec3(.469, .458, .306);
	} else if (species == 2) {
		shade = vec3(.124, .206, .188);
		mid = vec3(.285, .389, .316);
		light = vec3(.535, .599, .384);
	} else if (species == 3) {
		shade = vec3(.308, .237, .136);
		mid = vec3(.598, .465, .246);
		light = vec3(.841, .715, .425);
	}
	return mix(mix(shade, mid, smoothstep(.14, .57, tone)), light, smoothstep(.53, .99, tone));
}

// The tree generator has no bark UVs. Bend the projections in rest space,
// so the dry strokes stay attached through wind, camera motion and LOD.
vec3 bark(vec3 p, vec3 tint, float trunk) {
	vec2 plane = vec2(p.x + .54 * p.z, p.z - .78 * p.x);
	vec2 ground = texture(ink_sprig, vec2(plane.y, p.y + .32 * plane.x) * .46).rg;
	// Broad knotted plates at the foot and finer ripples along the limbs.
	float width = species == 1 ? 1.15 : 1.42;
	vec2 ridge = plane * width + vec2(.031, -.043) * ground.g;
	ridge += .117 * sin(p.y * vec2(2.1, 2.7) + plane.yx * 1.9);
	ridge += .033 * sin(p.y * vec2(6.5, 8.7) + plane.yx * 4.3);
	vec2 grain = texture(ink_sprig, vec2(ridge.x, p.y * .17 + plane.y * .11)).rg;
	vec2 dry = texture(ink_sprig, vec2(ridge.y * 1.34, p.y * .27 - plane.x * .21)).rg;
	float field = mix(grain.r, dry.g, .40);
	float furrow = 1. - smoothstep(.23, .36, field);
	float raised = smoothstep(.48, .75, field);
	float relief = 1. + .32 * (ground.r - .4) - .19 * furrow + .33 * raised;
	// Avoid projecting a long vertical fissure across a horizontal limb.
	float height = species == 1 ? 2.3 : 1.2;
	float base = trunk * (1. - smoothstep(height * .42, height * 1.43, p.y));
	// Thin chipped edges next to long cracks, softened with screen distance.
	float stroke = dot(ridge, vec2(5.7, 2.8)) + .44 * (dry.r - .4) + .18 * grain.r;
	float visibility = 1. - smoothstep(.09, .48, fwidth(stroke));
	float side = fract(stroke);
	float crack = 1. - smoothstep(.04, .18, abs(side - .25));
	float lip = 1. - smoothstep(.0, .25, abs(side - .49));
	relief += visibility * (.35 * lip - .32 * crack) * (.29 + .98 * ground.g) * base;
	vec3 wood = mix(vec3(.351, .304, .251), tint, .15);
	float moss = smoothstep(.44, .76, ground.g * .69 + grain.r * .31);
	moss *= trunk * (1. - smoothstep(.02, species == 1 ? 2.12 : 1.12, p.y));
	wood = mix(wood, vec3(.283, .309, .173), moss * .84);
	return wood * relief;
}

// Positive for the incoming tree, negative for the outgoing tree.
instance uniform float handoff = 0.;

void fragment() {
	float part = UV2.x;
	ROUGHNESS = .96;
	SPECULAR = .07;
	if (part > 7.5) {
		// Fallen fans are opaque, fixed to the paving and inherit their tint.
		ALBEDO = COLOR.rgb;
	} else if (part > 6.5) {
		ALBEDO = vec3(.109, .092, .073);
	} else if (part > 5.5) {
		ALBEDO = vec3(.483, .117, .085) * (.85 + .25 * COLOR.r);
	} else if (part > 3.5) {
		float sky = sqrt(clamp(UV2.y, 0., 1.));
		float tone;
		if (part < 4.5) {
			vec2 dab = brush_sample(UV);
			tone = .47 * dab.g / dab.r + .21 * sky + .13;
		} else {
			tone = .23 * UV.x + .19 * sky + .18;
		}
		// One broad wash spans neighbouring sprays, avoiding a separate
		// highlight at the end of every card. Break it up along the grain.
		vec2 page = vec2(rest.x + .64 * rest.z, rest.y - .36 * rest.z);
		if (species == 2) page *= vec2(1.22, .53);
		float wash = texture(ink_sprig, page * .39).g;
		tone += .25 * (wash - .42) + .26 * (COLOR.g - .5);
		tone += .20 * smoothstep(2.65, 6.1, rest.y) - .082;
		if (species == 3) tone -= .056;
		if (species == 2) tone += .075 * sin(dot(page, vec2(3.7, .48))) + .031;
		ALBEDO = pigment(tone);
		// Fixed model-up normals keep overlapping leaves close in value
		// when approaching from the opposite bank or looking up in VR.
		NORMAL = normalize(mix(sky_normal, NORMAL * (FRONT_FACING ? 1. : -1.), .17));
	} else {
		ALBEDO = bark(rest, COLOR.rgb, 1. - step(.5, part));
		// Thin tapered ends receive a little more canopy bounce. No emission
		// so that moonlight and local lanterns remain the sole light sources.
		float bounce = mix(.16, .28, smoothstep(.65, 3.7, rest.y));
		NORMAL = normalize(mix(NORMAL, sky_normal, bounce));
	}
	// Keep texture derivatives valid by masking only after shading.
	if (handoff != 0.) {
		float cell = fract(52.982 * fract(dot(floor(FRAGCOORD.xy), vec2(.06711056, .00583715))));
		if ((cell < abs(handoff)) == (handoff > 0.)) discard;
	}
}
