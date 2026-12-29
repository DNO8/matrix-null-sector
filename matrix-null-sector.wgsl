// @detail 0.8
// Six rows of five pixels per symbol, low row bits first.
const alphabet = array<u32,32>(
  0x1d1ad62eu, 0x1c421184u, 0x3f087c3fu, 0x1d10b83eu,
  0x4217e52u, 0x3c10fa1fu, 0x1d18fa0eu, 0x1042083fu,
  0x1d18ba2eu, 0x1c17c62eu, 0x249497e4u, 0x1043143fu,
  0x1822c5e8u, 0x1820c620u, 0x3e10bc3fu, 0x95713e4u,
  0x104f93e0u, 0x8252beau, 0x304213e4u, 0x1f0d5610u,
  0x9461041u, 0x20a22a42u, 0x3e4107e0u, 0x114ad690u,
  0x231fc62eu, 0x3d18fa3eu, 0x3f087a1fu, 0x21087a1fu,
  0xafabeau, 0x1041041u, 0x3f1ad63fu, 0x8e255c4u
);

fn glyph(cell: vec2f, id: u32) -> f32 {
  let q = cell*vec2f(7.0,8.0);
  let pixel = vec2u(q);
  if (pixel.x<1u || pixel.x>5u || pixel.y<1u || pixel.y>6u) { return 0.0; }
  let bit = (pixel.y-1u)*5u+pixel.x-1u;
  let lit = f32((alphabet[id] >> bit) & 1u);
  return lit*(0.86+0.14*sin(q.y*3.14159));
}

fn rain(p: vec2f, rows: f32, seed: f32, t: f32) -> vec3f {
  let col = floor(p.x*rows*1.27);
  let key = hash2(vec2f(col,seed));
  let q = vec2f(p.x*rows*1.27,p.y*rows+key.y*38.0);
  let period = 19.0+key.x*32.0;
  let head = floor(t*(3.2+8.0*key.y)+key.x*131.0);
  let age = fract((head-floor(q.y))/period)*period;
  let cell = fract(q);
  let tail = max(0.0,1.0-age/(period*(0.35+key.y*0.45)));
  if (tail<=0.0) { return vec3f(0.0); }
  let code = hash2(floor(q)+seed);
  let tick = floor(t*(0.27+code.y*1.1)+code.x*9.0);
  let id = u32(code.x*32.0+tick*7.0)&31u;
  let ink = glyph(cell,id);
  let beam = 1.0-abs(cell.x-0.5)*2.0;
  let tip = 1.0-smoothstep(0.0,2.6,age);
  let hue = mix(vec3f(0.015,0.95,0.31),vec3f(0.76,1.5,1.05),tip);
  return hue*tail*tail*((0.42+0.72*code.y)*ink+beam*(0.07+0.23*tip));
}

fn paint(uv: vec2f) -> vec4f {
  let t = scene.time;
  let metric = vec2f(scene.aspect,1.0);
  let p = (uv-0.5)*metric;
  let cursor = scene.pointer*0.5*metric;
  let d = length(p-cursor);
  let ripple = exp(-abs(d-0.155-0.035*sin(t*2.0))*95.0);
  let side = smoothstep(0.13,0.51,abs(uv.x-0.5));
  let horizon = 0.684+0.008*scene.pointer.y;
  let h = uv.y-horizon;
  let x = p.x-0.024*scene.pointer.x;
  var c = vec3f(0.001,0.014,0.011);
  c += vec3f(0.0,0.29,0.19)*exp(-abs(h)*10.0-abs(x)*1.7);
  if (h < 0.0) {
    c += vec3f(0.0,0.26,0.17)*exp(4.8*h);
    c += rain(p+0.009*scene.pointer,72.0,13.0,t*0.77)*0.32;
    // Backlit towers, with gaps around the vanishing point.
    for (var i=0; i<2; i++) {
      let layer = f32(i);
      let u = (x+layer*0.015*scene.pointer.x)*(31.0-12.0*layer);
      let tower = hash2(vec2f(floor(u),layer+5.0));
      let center = (floor(u)+0.45)/(31.0-12.0*layer);
      let high = (0.045+0.33*tower.x*tower.x)*smoothstep(0.048,0.42,abs(center));
      if (-h<high && fract(u)<0.9) {
        let window = vec2f(u*6.0,h*144.0);
        let grid = fract(window);
        let lit = step(0.69,hash(floor(window)))*step(0.54,grid.x)*step(0.64,grid.y);
        let edge = 1.0-smoothstep(0.0,0.055,fract(u));
        c = vec3f(0.0,0.092,0.065)*(1.0-0.65*layer)+vec3f(0.015,0.56,0.36)*(lit*(0.35+tower.y)+edge*0.62+exp(-350.0*abs(high+h)));
      }
    }
  } else {
    let z = 0.13/(h+0.009);
    let grid = abs(fract(vec2f(x*z*6.0,z*2.0+t*0.21))-0.5);
    let wire = exp(-min(grid.x,grid.y)*38.0);
    c += vec3f(0.0,0.32,0.21)*wire*smoothstep(0.0,0.085,h);
    c += rain(vec2f(p.x,0.19-h*0.64),72.0,13.0,t*0.77)*0.21;
  }
  c += vec3f(0.025,0.8,0.46)*exp(-abs(h)*370.0-abs(x)*4.0);
  let bend = (p-cursor)*ripple*0.055;
  c += rain(p+0.019*scene.pointer+bend,39.0,5.0,t)*(0.18+0.88*side+0.95*ripple);
  c += rain(p+0.04*scene.pointer+bend,23.0,8.0,t*0.79)*side*0.93;
  c += vec3f(0.02,0.27,0.16)*ripple;
  return vec4f(c,1.0);
}
