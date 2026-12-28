shader_type spatial;
render_mode cull_disabled, diffuse_lambert;

#include "../grove_wind.gdshaderinc"

// Pine needles read as cool shelves, the two broadleaf crowns as quiet
// clusters. Reserve the lightest ochre for the rim of the ginkgo sprays.
vec3 pigment(float tone) {
	vec3 shade = vec3(.082, .135, .141);
	vec3 mid = vec3(.189, .273, .237);
	vec3 light = vec3(.488, .528, .352);
	if (species == 1) {
		shade = vec3(.104, .132, .119);
		mid = vec3(.255, .296, .208);
		light = vec3(.512, .515, .355);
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

// Long sweeping channels follow the twisting rings of the two old trees.
// Both cosine fields close at the UV seam, even as the grain bends. The
// small brush stamps are sampled in rest space so they stay fixed in gusts.
vec3 furrows(vec3 p, vec2 coord, vec3 tint, float trunk) {
	float a = coord.x * 6.2831853;
	float y = coord.y;
	vec2 brush = texture(ink_sprig, vec2(p.x+p.z*.68,p.y-p.z*.48)*.53).rg;
	vec2 grain = texture(ink_sprig, vec2(coord.x * 6., y*.29)).rg;
	float turn = a + .082*sin(y*3.7 + a*2.) + .034*sin(8.1*y-a*3.) + .107*(brush.r-.5) + .105*(grain.g-.5);
	float ribs = turn * mix(6., species==1 ? 17. : 11., trunk) + .64*sin(5.*a - y*2.4);
	float edge = 1. - smoothstep(.24, 1., fwidth(ribs)*.22);
	float channel = cos(ribs);
	float ridges = .092*channel + .044*sin(ribs*2.);
	float plate = smoothstep(.27,.72,.68*grain.r + .32*brush.g);
	float split = smoothstep(.62,.99,-channel)*smoothstep(.24,.75,brush.g);
	float streak = sin(3.*ribs + 2.5*brush.g);
	float dry = 1.-smoothstep(.55,2.8,fwidth(ribs)*3.);
	float relief = 1. + edge*(ridges-.26*split) + dry*(.08*streak+.067*max(ridges,0.));
	relief *= .64 + .38*brush.r + .36*plate + .08*sin(5.*turn-y);
	relief += .28*max(0.,grain.g-grain.r);
	float moss = smoothstep(.38,.74,brush.g) * (1.-smoothstep(1.,2.6,p.y)) * trunk;
	vec3 wood = mix(vec3(.359,.314,.267),tint,.24);
	return mix(wood,vec3(.245,.282,.154),moss*.78)*relief;
}

// Project the dry strokes in rest space on roots and unwound limbs.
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

// Fraction of the coarser mesh in a single-surface transition. Shared
// triangles have integer part labels and are always drawn exactly once.
instance uniform float handoff = 0.;

void fragment() {
	float part = round(UV2.x);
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
		if (species == 1) tone += .49*(sky-.73) + .09*(wash-.55);
		// Pine UV2.y separates the ink bed, middle washes and dry tips.
		if (species == 0) tone += .52*(sky-.76) + .12*(wash-.5);
		if (species == 3) tone -= .056;
		if (species == 2) tone += .075 * sin(dot(page, vec2(3.7, .48))) + .031;
		ALBEDO = pigment(tone);
		// Fixed model-up normals keep overlapping leaves close in value
		// when approaching from the opposite bank or looking up in VR.
		NORMAL = normalize(mix(sky_normal, NORMAL * (FRONT_FACING ? 1. : -1.), .17));
	} else {
		float trunk = 1. - step(.5, part);
		if (UV.y > .5 && (species==0 || species==1)) ALBEDO = furrows(rest, UV, COLOR.rgb, trunk);
		else {
			ALBEDO = bark(rest, COLOR.rgb, trunk);
			if (species==1) ALBEDO *= .88;
		}
		// Thin tapered ends receive a little more canopy bounce. No emission
		// so that moonlight and local lanterns remain the sole light sources.
		float bounce = mix(.16, .28, smoothstep(.65, 3.7, rest.y));
		NORMAL = normalize(mix(NORMAL, sky_normal, bounce));
	}
	// Keep texture derivatives valid by masking only after shading.
	float lane = UV2.x - part;
	if (abs(lane) > .125) {
		float cell = fract(52.982 * fract(dot(floor(FRAGCOORD.xy), vec2(.06711056, .00583715))));
		if ((cell < handoff) == (lane > 0.)) discard;
	}
}
