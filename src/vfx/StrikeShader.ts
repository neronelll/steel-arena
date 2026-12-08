export const strikeVertex = `
varying vec2 p;
void main() {
  p = uv * 2.0 - 1.0;
  gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
}`;

export const strikeFragment = `
varying vec2 p;
uniform vec3 tint;
uniform float age;
uniform float style;
uniform float power;
float ink(float d, float w) {
  return 1.0 - smoothstep(w * .47, w, abs(d));
}
void main() {
  float r = length(p);
  float a = atan(p.x, p.y);
  float hot = 0.0, fringe = 0.0;
  float fade = 1.0 - smoothstep(.16, 1.0, age);
  if (style < .5 || style > 9.5) {
    float turn = mix(-1.32, .74, min(1., age * 3.2)) + (style > 9.5 ? 1.0 : 0.0);
    float sweep = atan(sin(a - turn), cos(a - turn));
    float span = mix(1.63, 2.98, power);
    float taper = pow(max(0., 1. - abs(sweep / span)), .80);
    float outer = .65 + .22 * sqrt(age) - .073 * sweep / span;
    float slice = r - outer;
    hot = ink(slice + .055 * taper, .009 + .102 * taper) * smoothstep(0., .20, taper);
    fringe = ink(slice + .033 * taper, .012 + .215 * taper) * taper;
    fringe += .65 * ink(slice + .18, .015 + .019 * taper) * taper;
    hot += .70 * ink(slice - .102, .017) * taper * taper;
    float teeth = sin(sweep * 23.0 + age * 8.) * .026;
    fringe += .95 * ink(slice + .11 + teeth, .045) * taper
      + .36 * ink(slice - .14 + teeth, .055) * taper;
    if (style > 9.5) hot += ink(slice + .09, .04) * taper * (1.0 - smoothstep(.5, .99, abs(p.y)));
  } else if (style < 1.5 || (style > 4.5 && style < 5.5)) {
    float jet = 1. - smoothstep(.47, 1., abs(p.y));
    float lead = clamp(.57 + p.y * .38, 0., 1.);
    float curl = .44 * pow(abs(p.y), 1.7);
    float spindle = .10 + .18 * lead + power * .105;
    hot = jet * (ink(p.x, spindle * .53) + .67 * ink(abs(p.x) - curl - .20, .06));
    fringe = jet * (ink(p.x, spindle + .27) + .37 * ink(abs(p.x) - curl - .42, .17));
  } else if (style < 2.5) {
    float spokes = min(abs(p.x * .91 + p.y * .42), abs(p.x * .52 - p.y * .86));
    float needles = min(abs(p.x + p.y * .16), abs(p.y - p.x * .15));
    float tip = 1. - smoothstep(.05, .96, r);
    hot = ink(spokes, .015 + .10 * tip) * pow(tip, .57) + .47 * ink(needles, .052) * tip;
    fringe = .83 * ink(spokes, .12 + .14 * tip) * tip + .9 * ink(r, .44);
    float slivers = pow(abs(cos(a * 11. + r * .38)), 28.) * ink(r - .52 - .33 * age, .24);
    hot += slivers * (.29 + power * .38);
  } else if (style < 3.5) {
    float wave = .13 + .82 * (1. - (1. - age) * (1. - age));
    float split = cos(a * 11. + r * 9.) * .017;
    hot = .92 * ink(r - wave + split, .035 + power * .030) + .38 * ink(r - wave * .69, .022);
    fringe = .74 * ink(r - wave, .12) + .32 * ink(r - wave * .82, .095);
  } else if (style < 4.5) {
    float y = .5 + p.y * .5;
    float tongues = sin(y * 12. + age * 14.) * .09 + sin(y * 27. + age * 9.) * .04;
    float width = mix(.62, .05, pow(y, .65));
    float tip = smoothstep(0., .11, y) * (1. - smoothstep(.61 + tongues, .99 + tongues, y));
    hot = ink(p.x - tongues, width * .39) * tip + .49 * ink(abs(p.x + tongues) - width * .75, .067) * tip;
    fringe = ink(p.x + tongues * .90, width + .13) * tip;
  } else if (style < 6.5) {
    float seal = .85 - .19 * age;
    float ticks = pow(abs(cos(a * 10. + age)), 7.);
    hot = ink(r - seal, .026) + .66 * ink(r - seal * .81, .033) * ticks;
    fringe = ink(r - seal, .085) + .3 * ink(r - seal * .76, .12);
    fade = min(1., age * 9.) * (1. - smoothstep(.78, 1., age));
  } else if (style < 7.5) {
    float wave = .21 + .72 * sqrt(age);
    float forks = ink(sin(a * 5. + r * 7. + sin(r * 26.) * .46), .09) * smoothstep(.08, .37, r);
    hot = forks * (1. - smoothstep(wave, wave + .06, r));
    fringe = .48 * hot + ink(r - wave, .065) * max(0., 1. - abs(a) * .59);
  }
  if (style > 7.5 && style < 8.5) {
    vec2 q = p;
    float swirl = .075 * sin(p.x * 8. + age * 6.) + .037 * sin(p.x * 19. - p.y * 11.);
    q.y += swirl;
    float belly = length(q * vec2(.93, 1.27)) + .074 * sin(a * 8. - age * 5.) + .035 * cos(a * 15.);
    float shell = 1.0 - smoothstep(.38 + age * .35, .50 + age * .37, belly);
    float curl = ink(belly - .29 - age * .31 + .07 * sin(a * 3.), .081)
      * smoothstep(-.85, .62, sin(a * 2. - age * 3.));
    float whisps = ink(q.y - .30 - .16 * sin(q.x * 8. - age * 9.), .061)
      * (1. - smoothstep(.36, 1., abs(q.x))) * smoothstep(.12, .66, q.x);
    vec3 ash = mix(vec3(.048, .052, .08), mix(tint, vec3(.82,.85,.97), .68), min(1., curl + whisps * 1.7));
    gl_FragColor = vec4(ash, min(1., shell * .61 + curl * .47 + whisps * .52) * fade * .78);
    #include <colorspace_fragment>
    return;
  }
  if (style > 8.5 && style < 9.5) {
    float turn = atan(sin(a - age * 5.), cos(a - age * 5.));
    float shape = smoothstep(-2.87,-1.89,turn) * (1.-smoothstep(1.37,2.83,turn));
    float drag = .70 + .14 * age - .08 * sin(a + age*4.);
    float sparks = pow(abs(sin(a * 51. + age*13.)), 16.)
      * ink(r - drag - .13 - .095 * sin(a * 13. + age*9.), .045);
    float lineCore = ink(r-drag, .063) * shape + .69*ink(r-drag+.127,.039) * (1.-shape*.46);
    vec3 inkColor = mix(tint * .55, vec3(.86,.36,.16), smoothstep(.56,.94,.5+sin(a+age*3.)*.52));
    inkColor = mix(inkColor, vec3(.96,.90,.80), clamp(lineCore*.87+sparks*.76,0.,1.));
    gl_FragColor = vec4(inkColor, min(.86, lineCore*.68 + sparks*.60 + .24*ink(r-drag,.19)*shape) * fade);
    #include <colorspace_fragment>
    return;
  }
  float colorMix = smoothstep(.30, .96, hot);
  vec3 pigment = mix(tint * .64, vec3(dot(tint, vec3(.2126, .7152, .0722))), .34);
  vec3 radiance = mix(pigment, vec3(.86, .87, .84), colorMix);
  gl_FragColor = vec4(radiance, min(.74, hot * .68 + fringe * .19) * fade);
  #include <colorspace_fragment>
}`;
