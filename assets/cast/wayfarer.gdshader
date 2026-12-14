shader_type spatial;
render_mode unshaded;

// Preserve the artist's brushwork. A small contribution from the same
// portrait light as miniature.gdshader keeps it consistent at every heading.
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool portrait = false;
uniform bool dye_locks = false;
uniform float blink : hint_range(0., 1.) = 0.;
uniform vec4 skin : source_color;
uniform vec4 hair : source_color;
uniform vec4 staff_jewel : source_color = vec4(0.);
varying vec3 local;

void vertex() {
	local = VERTEX;
}

vec3 srgb(vec3 c) {
	return OUTPUT_IS_SRGB ? c : pow(max(c, vec3(.0)), vec3(1./2.2));
}

void fragment() {
	vec3 ink = srgb(texture(atlas, UV).rgb);
	if (portrait) {
		// The eyes are painted on the face. Keep lashes, whites and iris
		// independent of hair and skin dyes, including on the blink frame.
		vec2 eye = vec2(abs(local.x-.004)-.138, local.y-.215);
		float socket = length(eye/vec2(.096,.078));
		float mask = (1.-smoothstep(.93,1.12,socket))*step(.22,local.z);
		float locks = 1.-smoothstep(.65,.85,ink.r);
		locks = max(locks, smoothstep(.40,.49,local.y));
		// The lips, chin shadow and nostrils use the same dark umber as
		// the hair. Limit dye below the temples to the locks and nape.
		if (local.y < .254 && local.z > -.025 && abs(local.x) < .234) {
			locks = 0.;
		}
		vec3 fiber = ink;
		if (dye_locks) {
			float value = dot(ink,vec3(.3,.6,.1));
			vec3 color = srgb(hair.rgb);
			fiber = color * min(1.,value*2.64);
			fiber = mix(fiber,vec3(1.),max(value-.38,0.)*1.1);
		}
		vec3 complexion = ink*srgb(skin.rgb)/vec3(.937,.741,.584);
		// The whites and teal iris are cool. Preserve the warm skin between
		// the eyelashes and the brow even with a deep complexion.
		float eye_paint = 1.-smoothstep(.025,.135,ink.r-ink.b);
		ink = mix(mix(complexion,fiber,locks),ink,mask*eye_paint);
		if (blink > 0. && mask > 0.) {
			float height = eye.y+.021-2.35*eye.x*eye.x;
			float upper = height-(1.-blink)*(.112-6.*eye.x*eye.x);
			float lower = -height-(1.-blink)*.076;
			float covered = smoothstep(-.006,0.,max(upper,lower));
			float lash = (1.-smoothstep(.003,.012,abs(upper)))*(1.-smoothstep(.058,.08,abs(eye.x)));
			vec3 lid = srgb(skin.rgb)*vec3(1.063,.95,.96);
			ink = mix(ink,mix(lid,vec3(.17,.075,.06),lash),mask*max(covered,lash));
		}
	} else if (staff_jewel.a > 0. && local.y > .72) {
		// Only the jade is cool in the painted crown. Preserve its white
		// glints, dark facets and the gold setting around the stone.
		float jade = smoothstep(.01,.15,min(ink.g,ink.b)-ink.r);
		vec3 stone = srgb(staff_jewel.rgb)*min(1.,ink.g*1.42);
		ink = mix(ink,mix(stone,vec3(1.),ink.r),jade);
	}
	vec3 n = normalize(NORMAL);
	float lift = smoothstep(-.71,.98,dot(n,normalize(vec3(-.54,.78,.51))));
	float rim = pow(1.-max(0.,dot(n,VIEW)),3.);
	ink *= mix(vec3(.80,.77,.80),vec3(1.08,1.065,1.03),lift);
	ink += vec3(.086,.064,.036)*lift*rim;
	ALBEDO = OUTPUT_IS_SRGB ? ink : pow(max(ink,vec3(.0)),vec3(2.2));
}
