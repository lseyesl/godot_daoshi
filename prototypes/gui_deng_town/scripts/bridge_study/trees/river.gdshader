shader_type spatial;
render_mode cull_disabled, diffuse_lambert;

// A single opaque surface. UV2.x identifies wood (0,1), folded sprays (4),
// crown masses (5) and large willow washes (7).
uniform int species = 0;
uniform sampler2D brush_atlas : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D ink_sprig : filter_linear_mipmap, repeat_enable;
uniform float wind_strength : hint_range(0., 2.) = .8;
uniform float wind_clock = -1.;
uniform vec2 wind_direction = vec2(.89, .46);

varying vec3 rest;
varying vec3 sky_normal;

void vertex() {
	rest = VERTEX;
	sky_normal = normalize(MODELVIEW_NORMAL_MATRIX * vec3(0., 1., 0.));
	if (wind_strength > 0.) {
		float t = wind_clock < 0. ? TIME : wind_clock;
		vec2 dir = wind_direction / max(length(wind_direction), .001);
		vec3 world = (MODEL_MATRIX * vec4(rest, 1.)).xyz;
		float phase = dot(world.xz, dir) * .31;
		float high = smoothstep(.7, 6., rest.y);
		float reach = smoothstep(.35, 3., length(rest.xz)) * smoothstep(.4, 2.1, rest.y);
		float sway = .043 * high * high * sin(t * 1.21 - phase * .38);
		sway += .049 * reach * sin(t * 1.94 - phase - rest.y * .18);
		if (UV2.x > 3.5 && UV2.x != 6.) {
			// COLOR.a is attachment, never opacity. Only the tips move
			// relative to the wood. Willow weight spans the whole strand.
			float free_end = 1. - COLOR.a;
			float lag = species == 2 ? free_end * 1.3 : 0.;
			float amplitude = species == 2 ? .19 : (species == 0 ? .033 : .059);
			sway += free_end * amplitude * sin(t * 2.87 - phase - lag);
			sway += .012 * free_end * free_end * sin(t * 6.2 - phase * 2.6 - lag);
		}
		vec3 local_dir = transpose(mat3(MODEL_MATRIX)) * vec3(dir.x, 0., dir.y);
		float gust = .74 + .26 * sin(t * .94 - phase * .64);
		VERTEX += local_dir / max(.001, length(local_dir)) * (sway * gust * wind_strength);
	}
}

vec3 pigment(float t) {
	vec3 shade=vec3(.071,.156,.178), body=vec3(.232,.417,.326), rim=vec3(.76,.79,.376);
	if(species==0) {body=vec3(.163,.323,.293);rim=vec3(.691,.744,.349);}
	return mix(mix(shade,body,smoothstep(.03,.54,t)),rim,smoothstep(.63,1.01,t));
}
void fragment(){
	ROUGHNESS=.97;
	SPECULAR=.08;
	vec3 n=NORMAL*(FRONT_FACING?1.:-1.);
	float t=UV.y;
	if(UV2.x>6.5){
		vec2 paper=vec2(UV.x*1.32,t*.64)+UV2.y;
		vec2 grain=texture(ink_sprig,paper).rg;
		float mark=texture(ink_sprig,paper*vec2(3.2,.84)).g;
		vec2 atlas=vec2(UV.x,t)*.25+vec2(.25,.5);
		vec2 bristles=texture(brush_atlas,atlas).rg;
		float cut=smoothstep(.3,.92,t);
		if(bristles.r<.36*cut && (abs(UV.x-.5)+cut*.42+.17*mark)>.51)discard;
		float glow=UV2.y*.62+.34*sin(t*4.2)+.43*(grain.g-.51)+.37*(mark-.5)+.17*bristles.g;
		ALBEDO=pigment(glow);
		NORMAL=normalize(mix(sky_normal,n,.31));
	}else if(UV2.x>4.5){
		float dry=texture(ink_sprig,rest.xy+rest.z*.32).r;
		ALBEDO=pigment(.63*UV.x+.25*dry);
		NORMAL=normalize(mix(sky_normal,n,.38));
	}else if(UV2.x>3.5){
		vec2 paint=texture(brush_atlas,UV).rg;
		if(paint.x<.385)discard;
		float ink=paint.g/paint.r;
		float value=.63*COLOR.g+.4*ink+.08*COLOR.a;
		if(species==0)value=.65*ink+1.09*COLOR.g-.19+.19*(COLOR.a-.5)+.075*sin(4.*rest.y-2.*rest.x);
		ALBEDO=pigment(value);
		NORMAL=normalize(mix(sky_normal,n,.21));
	}else{
		vec2 uv=UV*vec2(3.5,.34);
		vec2 grain=texture(ink_sprig,uv).rg;
		float groove=texture(ink_sprig,uv*vec2(3.,1.8)+.06*grain.g).r;
		float wash=.67*grain.g+.33*groove;
		float ridge=.5+.5*dot(n,sky_normal);
		float moss=smoothstep(.65,1.,ridge*.74+wash*.61)*(1.-smoothstep(.1,3.6,rest.y));
		vec3 wood=mix(vec3(.081,.124,.14),vec3(.42,.345,.211),wash*wash+.21*ridge);
		ALBEDO=mix(wood,vec3(.37,.488,.207),moss)*(.57+1.24*wash);
		NORMAL=n;
	}
}
