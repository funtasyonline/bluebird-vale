shader_type spatial;
render_mode unshaded;

// Pigments and lighting stay in the same sRGB space as the miniature cast.
uniform vec4 thread : source_color;
uniform bool seam = false;
uniform bool brass = false;
uniform bool glass = false;
uniform bool suede = false;
uniform bool lava = false;
uniform bool stone = false;
uniform bool clay = false;
uniform bool frost = false;
uniform bool shadow_wool = false;
uniform bool alloy = false;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

float fuzz(vec3 cell) {
	vec3 p = fract(cell * vec3(.1031,.1030,.0973));
	p += dot(p,p.yxz+33.33);
	return fract((p.x+p.y)*p.z);
}

// Project a quilt pattern onto the entire volume so turning a toy never
// reveals a UV join. A soft contrasting welt follows the nearest panel.
vec2 panels(vec3 point) {
	vec3 cell = floor(point);
	vec3 uvw = fract(point);
	float first = 10., second = 10., dye = 0.;
	for (int x=-1; x<=1; x++) {
		for (int y=-1; y<=1; y++) {
			for (int z=-1; z<=1; z++) {
				vec3 offset = vec3(float(x),float(y),float(z));
				vec3 id = cell+offset;
				vec3 jitter = vec3(fuzz(id),fuzz(id+7.),fuzz(id-5.));
				vec3 delta = offset+.18+.64*jitter-uvw;
				float d = dot(delta,delta);
				second = min(second,max(first,d));
				if (d<first) {
					first = d;
					dye = jitter.x;
				}
			}
		}
	}
	return vec2(sqrt(second)-sqrt(first),dye);
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 key = normalize(vec3(-.51,.69,.62));
	float sun = smoothstep(-.76,1.,dot(n,key));
	float rim = pow(1.-clamp(n.z,0.,1.),2.);
	float spec = max(0.,dot(n,normalize(key+VIEW)));
	vec3 dye = thread.rgb;
	vec3 shade = dye * mix(vec3(.47,.32,.47),vec3(1.19,1.12,1.03),sun);
	vec3 gold = vec3(1.,.82,.53);
	if (glass) {
		shade = dye*mix(.68,1.27,1.-smoothstep(-.48,.22,n.y));
		shade += .32*pow(spec,26.) + vec3(.025,.023,.054)*rim;
	} else if (brass) {
		float band = n.y-.38*n.x;
		shade *= .82+.33*smoothstep(.03,.17,band);
		shade += gold*(.19*pow(spec,10.)+.57*pow(spec,52.)+.27*(1.-smoothstep(.025,.16,abs(band+.29))));
		shade += gold*.24*rim;
	} else if (suede) {
		shade = mix(vec3(.134,.055,.09),dye, smoothstep(.28,1.,length(local.xz)));
	} else {
		// Fine flecks tied to the surface and a soft nap around the edge.
		float fleck = fuzz(floor(local*238.));
		float stitch = sin(8.*local.z+46.*local.x+sin(53.*local.y));
		shade *= .88+.24*fleck+.018*stitch;
		shade += (.17+.15*fleck)*rim*(.5+.5*n.y)*vec3(1.,.87,.81);
		shade += .045*gold*pow(spec,6.);
		if (alloy) {
			// Gold satin, retaining the surface nap and a broad roll of light.
			shade *= .82+.25*smoothstep(-.08,.19,n.y-.34*n.x);
			shade += gold*(.21*pow(spec,12.)+.12*rim);
		}
		if (lava || stone || clay || frost || shadow_wool) {
			vec2 patchwork = panels(local*(stone ? 4.4 : 3.65));
			float edge = patchwork.x;
			float feather = clamp(fwidth(edge)*.6,.022,.15);
			float width = lava ? .065 : .036;
			float seam_line = 1.-smoothstep(width-feather,width+feather,edge);
			shade *= .85+.23*patchwork.y;
			vec3 piping = shade*.45;
			if (lava) {
				shade += vec3(.47,.05,.0)*exp(-edge*8.);
				piping = vec3(1.,.46+.32*patchwork.y,.08);
			} else if (frost) {
				piping = vec3(.98,1.,1.);
			} else if (clay) {
				piping = vec3(.98,.66,.29);
			} else if (shadow_wool) {
				piping = vec3(.43,.34,.92);
			}
			shade = mix(shade,piping,seam_line*.92);
		}
		if (seam) {
			// A dart follows the middle of the panel. Cream running
			// stitches either side of a recessed join fade at shelf size.
			float dist = abs(local.x);
			float alias = 1.-smoothstep(.009,.03,fwidth(dist));
			float joint = 1.-smoothstep(.001,.016,dist);
			float row = 1.-smoothstep(.001,.009,abs(dist-.016));
			float hem = smoothstep(.0,.37,sin(UV.y*157.08));
			shade *= 1.-.34*joint*alias;
			shade = mix(shade, mix(dye,gold,.67),.64*row*hem*alias);
		}
	}
	shade += vec3(.21,.28,.4)*rim*smoothstep(.02,.88,n.x+.43*n.y);
	ALBEDO = shade*(1.-.25*rim*rim);
}
