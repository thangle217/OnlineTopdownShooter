shader_type canvas_item;
render_mode unshaded;
uniform float cells = 0.;
uniform float clock = 0.;
uniform float heat = 0.;
uniform float flash = 0.;
uniform vec4 tone : source_color = vec4(1.);

void fragment() {
	vec2 p = floor(UV * vec2(256.,32.)) + 0.5 - vec2(128.,16.);
	float x = p.x + 115. + p.y * 0.35;
	float edge = max(abs(p.y)-4.,abs(x-115.)-115.);
	float slot = mod(x,46.);
	float head = cells * 46.;
	float a = x*0.22 + p.y*0.49 - clock*6.2;
	float b = x*0.38 - p.y*0.67 - clock*8.4;
	float flow = sin(a) + 0.72*sin(b) + 0.48*cos(a*2.6+b*0.29) + 0.33*cos(x*1.8+clock*8.);
	float fire = floor(clamp((1.8+heat*3.2+flow*1.9-edge)*0.16,0.,1.)*6.)/6.;
	vec3 flame = mix(vec3(1.,0.085,0.02),vec3(1.,0.61,0.02),fire*fire);
	vec4 shade = vec4(flame,fire*clamp(heat*2.,0.,1.));
	if(edge<0.0){
		shade = vec4(0.036,0.066,0.096,0.95);
		if(slot>=1. && slot<44. && abs(p.y)<3.5){
			shade = vec4(mix(vec3(0.21,0.28,0.34),vec3(.25,.095,.095),heat),0.97);
			if(x<head){
				float f = floor(clamp(0.47+flow*0.26,0.,1.)*5.)/5.;
				vec3 hot = mix(vec3(1.,.16,.0),vec3(1.,.86,.16),min(f*1.6,1.));
				hot = mix(hot,vec3(1.,.98,.83),smoothstep(0.62,1.,f)*heat);
				vec3 face = mix(tone.rgb,hot,clamp(heat*1.65,0.,1.));
				if(p.y < -1.8) face+=vec3(.15);
				shade=vec4(mix(face,vec3(1.),flash*step(head-46.,x)),1.);
			}
		}
	}
	if(head>1. && head<229. && abs(head-x)<1. && abs(p.y)<5.) shade=vec4(1.,1.,.84,1.);
	// Inherit the loadout's HUD opacity from the white ColorRect.
	COLOR *= shade;
}
