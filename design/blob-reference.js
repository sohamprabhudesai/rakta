// The motion code behind the Blob states prototype. Port the maths to Blood; do not ship this file.
class Blob {
  still = typeof matchMedia !== 'undefined' && matchMedia('(prefers-reduced-motion: reduce)').matches;
  shape(a, b, wob, t, cx, cy) {
    const N = 40, P = [];
    for (let i = 0; i < N; i++) {
      const q = i / N * Math.PI * 2, c = Math.cos(q), s = Math.sin(q), e = 0.78;
      const w = wob * (0.55 * Math.sin(2 * q + t * 1.9) + 0.5 * Math.sin(3 * q - t * 2.6 + 1) + 0.28 * Math.sin(5 * q + t * 3.4));
      P.push([cx + Math.sign(c) * Math.pow(Math.abs(c), e) * a + c * w, cy + Math.sign(s) * Math.pow(Math.abs(s), e) * b + s * w]);
    }
    const f = (v) => v.toFixed(1), m = (p, r) => f((p[0] + r[0]) / 2) + ' ' + f((p[1] + r[1]) / 2);
    let d = 'M' + m(P[N - 1], P[0]);
    for (let i = 0; i < N; i++) d += 'Q' + f(P[i][0]) + ' ' + f(P[i][1]) + ' ' + m(P[i], P[(i + 1) % N]);
    return d + 'Z';
  }
  goal(p) { return { ready: [30, 11, 0.6, 0], listening: [112, 42, 5, 1], free: [140, 42, 5, 1], finishing: [30, 30, 2.6, 0], inserted: [128, 32, 1.4, 0], problem: [166, 34, 1.4, 0] }[p]; }
  voice(t) { return Math.max(0, Math.sin(t * 1.3) * 0.5 + 0.62) * (0.45 + 0.55 * Math.abs(Math.sin(t * 6.3) * Math.sin(t * 3.7 + 1))); }
  make(p) { const g = this.goal(p); return { p, a: g[0], b: g[1], w: g[2], A: g[0] + 9, B: g[1] + 9, va: 0, vb: 0, vA: 0, vB: 0, amt: g[3], lv: 0.6 }; }
  step(o, dt, t) {
    const g = this.goal(o.p), lv = g[3] ? this.voice(t) : 0; o.lv += (lv - o.lv) * Math.min(1, dt * 14);
    const ga = g[0] + o.lv * 13, gb = g[1] + o.lv * 11, sp = (x, v, to, k, c) => { v += ((to - x) * k - v * c) * dt; return [x + v * dt, v]; };
    [o.a, o.va] = sp(o.a, o.va, ga, 210, 15); [o.b, o.vb] = sp(o.b, o.vb, gb, 210, 13);
    [o.A, o.vA] = sp(o.A, o.vA, o.a + 9, 120, 12); [o.B, o.vB] = sp(o.B, o.vB, o.b + 9, 120, 11);
    o.w += (g[2] * (g[3] ? 0.5 + o.lv * 1.3 : 1) + Math.min(9, Math.abs(o.va) * 0.02) - o.w) * Math.min(1, dt * 10); o.amt += (g[3] - o.amt) * Math.min(1, dt * 16);
  }
  paint(el, o, t) {
    if (!el) return; const k = el.querySelectorAll('path'), r = el.querySelectorAll('rect');
    const x = 220 + (o.p === 'problem' && o.shake > 0 ? Math.sin(o.shake * 46) * 9 * o.shake : 0);
    k[0].setAttribute('d', this.shape(Math.max(8, o.A), Math.max(6, o.B), o.w * 1.25, t - 0.35, x, 80)); k[1].setAttribute('d', this.shape(Math.max(6, o.a), Math.max(4, o.b), o.w, t, x, 80));
    const g0 = this.goal(o.p)[3]; for (let i = 0; i < r.length; i++) { const e = 1 - Math.abs(i - 6) / 9, h = 6 + 50 * Math.max(0.28 * g0, o.lv) * e * (0.35 + 0.65 * Math.abs(Math.sin(t * 7 + i * 1.7) * Math.cos(t * 3.1 + i))); r[i].setAttribute('height', h.toFixed(1)); r[i].setAttribute('y', (80 - h / 2).toFixed(1)); r[i].setAttribute('opacity', o.amt.toFixed(2)); }
  }
}
