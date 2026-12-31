uniform sampler2D trail_rock : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D soil_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D soil_roughness : filter_linear_mipmap, repeat_enable;

// World metres. Keep the rock strata and the underwater bed intact.
void town_ground(vec3 p, vec3 eye, inout vec3 n, inout vec3 tint, inout float rough) {
	// Extend the litter into the winding pass, with a soft edge before the cliffs.
	float lane=2.25-12.*smoothstep(43.,66.,p.z)+7.5*smoothstep(69.,94.,p.z);
	float verge=smoothstep(18.,26.,p.z)*(1.-smoothstep(7.,12.,abs(p.x-lane)));
	// Carry the same litter up the stepped trail, stopping short of the temple.
	float trail=smoothstep(30.,43.,p.x)*(1.-smoothstep(94.,100.,p.x))
		*(1.-smoothstep(23.,30.,abs(p.z+32.)))*smoothstep(1.,4.,p.y);
	float near_weight=1.-smoothstep(33.,58.,distance(p,eye));
	float gentle=smoothstep(.72,.93,n.y);
	// Side projections preserve the relief of the near-vertical switchback cuts.
	float rock=trail*near_weight*(1.-gentle);
	if (rock>0.) {
		vec2 weights=n.xz*n.xz;
		vec3 face=mix(texture(trail_rock,p.xy/4.9).rgb,texture(trail_rock,p.zy/4.9).rgb,
			weights.x/max(.001,weights.x+weights.y));
		tint=mix(tint,tint*(.48+face*1.43),rock*.68);
	}
	float blend = max(max(verge,trail),1.-smoothstep(39.,54.,max(abs(p.x),abs(p.z+15.))))
		* gentle*smoothstep(-1.1,-.45,p.y)*near_weight;
	vec2 dx=dFdx(p.zx/8.3), dy=dFdy(p.zx/8.3);
	if (blend>0.) {
		vec2 uv = p.xz/3.6;
		vec3 dirt = texture(soil_color,uv).rgb;
		float lum = dot(dirt,vec3(.25,.62,.13));
		// The second anisotropic projection contributes only on the pass.
		float patches=0.;
		if (verge>0.) patches=textureGrad(soil_color,p.zx/8.3,dx,dy).g;
		vec3 dust=mix(vec3(lum),dirt,.56)*mix(1.,.73+patches*.58,verge);
		tint = mix(tint, dust*vec3(.96,1.02,1.09)*(.46+tint*1.6),.85*blend);
		rough = mix(rough,texture(soil_roughness,uv).r*.76+.15,blend*.74);
		vec2 bump = texture(soil_normal,uv).rg*2.-1.;
		n = normalize(n + vec3(bump.x,0.,-bump.y)*.42*blend);
	}
}
