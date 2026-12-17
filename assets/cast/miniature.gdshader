shader_type spatial;
render_mode unshaded;

uniform vec4 pigment : source_color;
uniform float gloss = 0.0;
uniform bool sculpted = false;
uniform bool jewel = false;
uniform bool dew = false;
uniform bool complexion = false;
uniform bool hair = false;
uniform bool cloth = false;
uniform bool leather = false;
uniform bool brass = false;
uniform bool fur = false;
varying vec3 surface;
varying float contact;
varying float stroke;
varying vec3 wash;

void vertex() {
	surface = VERTEX;
	contact = COLOR.r;
	stroke = 1. - COLOR.a;
	// Red carries baked contact. The other two channels carry the
	// relative warmth of the skin and fur, independent of clothing dyes.
	wash = vec3(1.0, COLOR.gb / max(COLOR.r, 0.001));
}

void fragment() {
	// View-space light keeps the sun above the character's left shoulder
	// on screen through all eight headings and in the portrait windows.
	vec3 n = normalize(NORMAL);
	vec3 key = normalize(vec3(-0.54, 0.78, 0.51));
	float sun = dot(n, key);
	float lift = smoothstep(-.71,.98,sun);
	float front = clamp(n.z,0.,1.);
	float edge = 1.-front;
	float rim = edge*edge*edge;
	float grain = fract(52.982 * fract(dot(surface,vec3(13.01,7.06,3.29))));
	vec3 h = normalize(key+VIEW);
	float half_dot = max(dot(n,h),0.);
	// Warm ground bounce under the chin and a cooler wrap from the open sky.
	vec3 floor_fill = vec3(.626,.49,.428)+vec3(.032,.047,.011)*max(-n.y,0.);
	vec3 daylight = mix(floor_fill,vec3(1.195,1.115,1.032),lift);
	daylight += vec3(.078,.078,.097)*max(0.,n.y);
	float occ = sculpted ? mix(.33,1.,smoothstep(.24,1.,contact)) : 1.;
	vec3 base = pigment.rgb*(sculpted ? wash : vec3(1.));
	vec3 paint = base*daylight;
	float glimmer = pow(half_dot,14.);
	float grazing = smoothstep(.14,.91,n.y-.66*n.x)*edge*edge;
	vec3 warm = vec3(1.,.78,.54);
	if (complexion) {
		// Side bounce describes the cheeks while preserving the painted blush.
		float bounce = smoothstep(-.44,.94,dot(n,normalize(vec3(-.36,.43,.81))));
		bounce = mix(bounce,smoothstep(.32,.48,bounce),.36);
		vec3 skin_fill = mix(vec3(.79,.57,.58),vec3(1.10,1.092,1.11),bounce);
		paint = base*skin_fill+vec3(.068,.049,.037)*glimmer;
		occ = mix(.35,1.,occ);
	} else if (hair) {
		// Painted strokes follow the locks. Fade them on the underside and at the roots.
		float silk = smoothstep(.14,.97,dot(n,normalize(vec3(-.39,.78,.54))));
		float cel = .32*smoothstep(.19,.27,lift) + .36*smoothstep(.63,.73,lift) + .32*lift;
		paint = base*mix(vec3(.49,.37,.49),vec3(1.13,1.065,1.06),cel);
		float sheen = smoothstep(.77,.87,silk)*(1.-smoothstep(.87,.96,silk));
		paint += vec3(.087,.066,.053)*sheen*occ;
		paint += vec3(.18,.093,.047)*silk*silk + vec3(.07,.029,.016)*glimmer;
		float flick = stroke * (.19 + .81*lift) * occ;
		paint += (vec3(.345,.216,.086) + .19*base)*flick;
		paint += warm*.065*grazing;
	} else if (cloth) {
		paint = mix(paint,base*mix(vec3(.62,.50,.62),vec3(1.14,1.08,1.02),smoothstep(.34,.53,lift)),.38);
		paint *= .991+.018*grain;
		paint += warm*(.025*pow(half_dot,4.)+.086*grazing);
	} else if (leather) {
		paint *= .975+.043*grain;
		paint += warm*(.122*glimmer+.048*pow(half_dot,32.));
	} else if (brass) {
		paint += warm*(.156*glimmer+.24*pow(half_dot,53.));
	} else if (fur) {
		paint *= vec3(.971,1.,1.023);
		paint += warm*(.048*glimmer+.19*grazing);
	} else if (jewel || dew) {
		vec3 mint = vec3(.72,1.,.84);
		paint = base * mix(.57,1.055,smoothstep(-.71,.92,sun));
		paint += mint*(.195*pow(half_dot,6.)+.257*pow(half_dot,48.));
		paint += mint*edge*edge*(jewel ? .43 : .12);
		if (dew) paint += vec3(.037,.033,-.011);
		if (jewel) {
			paint += mint*pow(max(0.,dot(n,normalize(vec3(.16,-.84,.56)))),13.)*.32;
			paint += vec3(.77,.98,.93)*pow(half_dot,87.);
		}
	} else {
		paint += warm*((.038+.11*gloss)*glimmer+.26*gloss*pow(half_dot,56.));
	}
	paint += vec3(.25,.195,.125)*grazing;
	paint *= mix(vec3(1.,.83,.70),vec3(1.),occ)*occ;
	// Cool edge of the silhouette opposite the warm key. Keep the
	// underside and the contact shadows dark, particularly on cloth.
	float sky = smoothstep(-.32,.82,dot(n,normalize(vec3(.85,.62,-.2))));
	float bounce = pow(edge,2.0)*sky;
	vec3 ink = mix(vec3(.82,.78,.91),vec3(1.),smoothstep(-.68,.08,sun));
	paint = paint*ink + vec3(.26,.37,.49)*bounce*occ;
	ALBEDO = paint*(1.-.31*rim);
}
