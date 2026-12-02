/**
 * A small Lottie player (the source uses lottie-ios for the onboarding animations).
 * Supports what the app's animation files use: precomps, null, image and shape layers, parenting,
 * groups, paths, rectangles, ellipses, fills, strokes, trim paths, alpha / inverted alpha track mattes and
 * the drop shadow effect. Keyframes with bezier easing, hold keys and spatial position tangents.
 */
import { util } from '@kit.ArkTS';
import { image } from '@kit.ImageKit';
import { abilityContext } from '../common/Res';
import { hilog } from '@kit.PerformanceAnalysisKit';

interface LEase {
  x: number | number[];
  y: number | number[];
}

export interface LBez {
  i: number[][];
  o: number[][];
  v: number[][];
  c: boolean;
}

interface LKey {
  t: number;
  s?: number[] | LBez[];
  e?: number[] | LBez[];
  i?: LEase;
  o?: LEase;
  h?: number;
  to?: number[];
  ti?: number[];
}

interface LProp {
  a?: number;
  k: number | number[] | LKey[] | LBez;
}

interface LTransform {
  a?: LProp;
  p?: LProp;
  s?: LProp;
  r?: LProp;
  o?: LProp;
  sk?: LProp;
  sa?: LProp;
}

interface LShape {
  ty: string;
  hd?: boolean;
  it?: LShape[];
  ks?: LProp;
  p?: LProp;
  s?: LProp;
  r?: LProp | number;
  c?: LProp;
  o?: LProp;
  w?: LProp;
  lc?: number;
  lj?: number;
  ml?: number;
  e?: LProp;
  m?: number;
  a?: LProp;
  sk?: LProp;
  sa?: LProp;
  d?: number;
}

interface LEffectValue {
  ty: number;
  v: LProp;
}

interface LEffect {
  ty: number;
  en?: number;
  ef?: LEffectValue[];
}

interface LLayer {
  ty: number;
  ind?: number;
  parent?: number;
  ip: number;
  op: number;
  st?: number;
  sr?: number;
  refId?: string;
  ks: LTransform;
  shapes?: LShape[];
  tt?: number;
  td?: number;
  w?: number;
  h?: number;
  ef?: LEffect[];
  hd?: boolean;
  pl?: LLayer;
}

interface LAsset {
  id: string;
  layers?: LLayer[];
  p?: string;
  w?: number;
  h?: number;
}

interface LAnimJson {
  w: number;
  h: number;
  fr: number;
  ip: number;
  op: number;
  layers: LLayer[];
  assets?: LAsset[];
}

type Mat = number[];

const IDENT: Mat = [1, 0, 0, 1, 0, 0];

function mul(m1: Mat, m2: Mat): Mat {
  return [
    m1[0] * m2[0] + m1[2] * m2[1],
    m1[1] * m2[0] + m1[3] * m2[1],
    m1[0] * m2[2] + m1[2] * m2[3],
    m1[1] * m2[2] + m1[3] * m2[3],
    m1[0] * m2[4] + m1[2] * m2[5] + m1[4],
    m1[1] * m2[4] + m1[3] * m2[5] + m1[5]
  ];
}

function invert(m: Mat): Mat {
  const det = m[0] * m[3] - m[1] * m[2];
  if (det === 0) {
    return IDENT;
  }
  return [m[3] / det, -m[1] / det, -m[2] / det, m[0] / det,
    (m[2] * m[5] - m[3] * m[4]) / det, (m[1] * m[4] - m[0] * m[5]) / det];
}

function tx(m: Mat, x: number, y: number): number[] {
  return [m[0] * x + m[2] * y + m[4], m[1] * x + m[3] * y + m[5]];
}

// ---- keyframes

function easeComp(v: number | number[], d: number): number {
  if (Array.isArray(v)) {
    const a = v as number[];
    return a.length === 0 ? 0 : a[Math.min(d, a.length - 1)];
  }
  return v as number;
}

function bezierEase(x1: number, y1: number, x2: number, y2: number, x: number): number {
  if (x <= 0) {
    return 0;
  }
  if (x >= 1) {
    return 1;
  }
  if (x1 === y1 && x2 === y2) {
    return x;
  }
  // Solve x(t) = x with Newton, fallback bisection.
  let t = x;
  for (let n = 0; n < 8; n++) {
    const it = 1 - t;
    const xt = 3 * it * it * t * x1 + 3 * it * t * t * x2 + t * t * t - x;
    const dx = 3 * it * it * x1 + 6 * it * t * (x2 - x1) + 3 * t * t * (1 - x2);
    if (Math.abs(xt) < 1e-5) {
      break;
    }
    if (Math.abs(dx) < 1e-6) {
      let lo = 0;
      let hi = 1;
      t = x;
      for (let k = 0; k < 20; k++) {
        const ii = 1 - t;
        const xv = 3 * ii * ii * t * x1 + 3 * ii * t * t * x2 + t * t * t;
        if (xv < x) {
          lo = t;
        } else {
          hi = t;
        }
        t = (lo + hi) / 2;
      }
      break;
    }
    t = t - xt / dx;
    t = Math.min(1, Math.max(0, t));
  }
  const it2 = 1 - t;
  return 3 * it2 * it2 * t * y1 + 3 * it2 * t * t * y2 + t * t * t;
}

class Seg {
  k0: LKey;
  k1: LKey | undefined;
  hold: boolean;
  f: number;

  constructor(k0: LKey, k1: LKey | undefined, hold: boolean, f: number) {
    this.k0 = k0;
    this.k1 = k1;
    this.hold = hold;
    this.f = f;
  }
}

function findSeg(keys: LKey[], f: number): Seg {
  if (f <= keys[0].t || keys.length === 1) {
    return new Seg(keys[0], undefined, true, 0);
  }
  for (let i = 0; i < keys.length - 1; i++) {
    if (f < keys[i + 1].t) {
      const k0 = keys[i];
      const k1 = keys[i + 1];
      const span = k1.t - k0.t;
      return new Seg(k0, k1, k0.h === 1, span <= 0 ? 1 : (f - k0.t) / span);
    }
  }
  const last = keys[keys.length - 1];
  if (last.s === undefined && keys.length > 1) {
    // Old format: the last key has only t; the value is the previous key's end.
    const prev = keys[keys.length - 2];
    return new Seg(prev, last, false, 1);
  }
  return new Seg(last, undefined, true, 0);
}

function keyStart(k: LKey): Object | undefined {
  return k.s;
}

function keyEnd(seg: Seg): Object | undefined {
  if (seg.k0.e !== undefined) {
    return seg.k0.e;
  }
  return seg.k1 ? seg.k1.s : undefined;
}

function easeAt(seg: Seg, d: number): number {
  const o = seg.k0.o;
  const i = seg.k0.i;
  if (!o || !i) {
    return seg.f;
  }
  return bezierEase(easeComp(o.x, d), easeComp(o.y, d), easeComp(i.x, d), easeComp(i.y, d), seg.f);
}

function vec(p: LProp | undefined, f: number, def: number[]): number[] {
  if (!p) {
    return def;
  }
  if (p.a !== 1) {
    const k = p.k;
    if (typeof k === 'number') {
      return [k as number];
    }
    return k as number[];
  }
  const keys = p.k as LKey[];
  if (keys.length === 0) {
    return def;
  }
  const seg = findSeg(keys, f);
  const s = (keyStart(seg.k0) ?? keyEnd(seg)) as number[] | undefined;
  if (!s) {
    return def;
  }
  if (seg.hold && seg.f === 0 && seg.k1 === undefined) {
    return s;
  }
  if (seg.hold) {
    return s;
  }
  const e = keyEnd(seg) as number[] | undefined;
  if (!e) {
    return s;
  }
  if (seg.f >= 1) {
    return e;
  }
  const to = seg.k0.to;
  const ti = seg.k0.ti;
  if (to && ti && s.length >= 2 && (to[0] !== 0 || to[1] !== 0 || ti[0] !== 0 || ti[1] !== 0)) {
    const t = easeAt(seg, 0);
    const out: number[] = [];
    for (let d = 0; d < s.length; d++) {
      const p0 = s[d];
      const p1 = p0 + (to[d] ?? 0);
      const p3 = e[d];
      const p2 = p3 + (ti[d] ?? 0);
      const it = 1 - t;
      out.push(it * it * it * p0 + 3 * it * it * t * p1 + 3 * it * t * t * p2 + t * t * t * p3);
    }
    return out;
  }
  const out: number[] = [];
  for (let d = 0; d < s.length; d++) {
    const t = easeAt(seg, d);
    out.push(s[d] + ((e[d] ?? s[d]) - s[d]) * t);
  }
  return out;
}

function num(p: LProp | number | undefined, f: number, def: number): number {
  if (p === undefined) {
    return def;
  }
  if (typeof p === 'number') {
    return p as number;
  }
  const v = vec(p as LProp, f, [def]);
  return v.length > 0 ? v[0] : def;
}

function lerpPts(a: number[][], b: number[][], t: number): number[][] {
  const out: number[][] = [];
  for (let n = 0; n < a.length; n++) {
    const q = n < b.length ? b[n] : a[n];
    out.push([a[n][0] + (q[0] - a[n][0]) * t, a[n][1] + (q[1] - a[n][1]) * t]);
  }
  return out;
}

function bez(p: LProp | undefined, f: number): LBez | undefined {
  if (!p) {
    return undefined;
  }
  if (p.a !== 1) {
    return p.k as LBez;
  }
  const keys = p.k as LKey[];
  if (keys.length === 0) {
    return undefined;
  }
  const seg = findSeg(keys, f);
  const sArr = (keyStart(seg.k0) ?? keyEnd(seg)) as LBez[] | undefined;
  if (!sArr || sArr.length === 0) {
    return undefined;
  }
  const s = sArr[0];
  if (seg.hold) {
    return s;
  }
  const eArr = keyEnd(seg) as LBez[] | undefined;
  if (!eArr || eArr.length === 0) {
    return s;
  }
  const e = eArr[0];
  const t = easeAt(seg, 0);
  const r: LBez = {
    i: lerpPts(s.i, e.i, t),
    o: lerpPts(s.o, e.o, t),
    v: lerpPts(s.v, e.v, t),
    c: s.c
  };
  return r;
}

// ---- transforms

function transformMat(a: LProp | undefined, p: LProp | undefined, s: LProp | undefined, r: LProp | undefined,
  sk: LProp | undefined, sa: LProp | undefined, f: number): Mat {
  const av = vec(a, f, [0, 0]);
  const pv = vec(p, f, [0, 0]);
  const sv = vec(s, f, [100, 100]);
  const rot = num(r, f, 0) * Math.PI / 180;
  let m: Mat = [1, 0, 0, 1, pv[0] ?? 0, pv[1] ?? 0];
  if (rot !== 0) {
    const c = Math.cos(rot);
    const sn = Math.sin(rot);
    m = mul(m, [c, sn, -sn, c, 0, 0]);
  }
  const skew = num(sk, f, 0);
  if (skew !== 0) {
    const ang = num(sa, f, 0) * Math.PI / 180;
    const c = Math.cos(ang);
    const sn = Math.sin(ang);
    m = mul(m, [c, -sn, sn, c, 0, 0]);
    m = mul(m, [1, 0, Math.tan(-skew * Math.PI / 180), 1, 0, 0]);
    m = mul(m, [c, sn, -sn, c, 0, 0]);
  }
  m = mul(m, [(sv[0] ?? 100) / 100, 0, 0, (sv[1] ?? sv[0] ?? 100) / 100, 0, 0]);
  return mul(m, [1, 0, 0, 1, -(av[0] ?? 0), -(av[1] ?? 0)]);
}

function layerMat(l: LLayer, f: number): Mat {
  const own = transformMat(l.ks.a, l.ks.p, l.ks.s, l.ks.r, l.ks.sk, l.ks.sa, f);
  return l.pl ? mul(layerMat(l.pl, f), own) : own;
}

// ---- paths

class Cubic {
  // x0 y0 x1 y1 x2 y2 x3 y3
  p: number[];

  constructor(p: number[]) {
    this.p = p;
  }

  at(t: number): number[] {
    const it = 1 - t;
    const a = it * it * it;
    const b = 3 * it * it * t;
    const c = 3 * it * t * t;
    const d = t * t * t;
    return [a * this.p[0] + b * this.p[2] + c * this.p[4] + d * this.p[6],
      a * this.p[1] + b * this.p[3] + c * this.p[5] + d * this.p[7]];
  }

  length(): number {
    let len = 0;
    let prev = this.at(0);
    for (let n = 1; n <= 12; n++) {
      const q = this.at(n / 12);
      len += Math.hypot(q[0] - prev[0], q[1] - prev[1]);
      prev = q;
    }
    return len;
  }

  /** The part between t0 and t1. */
  sub(t0: number, t1: number): Cubic {
    const right = this.split(t0)[1];
    if (t0 >= 1) {
      return right;
    }
    return right.split((t1 - t0) / (1 - t0))[0];
  }

  split(t: number): Cubic[] {
    const p = this.p;
    const l = (a: number, b: number): number => a + (b - a) * t;
    const x01 = l(p[0], p[2]);
    const y01 = l(p[1], p[3]);
    const x12 = l(p[2], p[4]);
    const y12 = l(p[3], p[5]);
    const x23 = l(p[4], p[6]);
    const y23 = l(p[5], p[7]);
    const xa = l(x01, x12);
    const ya = l(y01, y12);
    const xb = l(x12, x23);
    const yb = l(y12, y23);
    const xm = l(xa, xb);
    const ym = l(ya, yb);
    return [new Cubic([p[0], p[1], x01, y01, xa, ya, xm, ym]), new Cubic([xm, ym, xb, yb, x23, y23, p[6], p[7]])];
  }
}

class Contour {
  segs: Cubic[] = [];
  closed: boolean = false;
}

function bezContour(b: LBez, m: Mat): Contour {
  const c = new Contour();
  c.closed = b.c;
  const n = b.v.length;
  const count = b.c ? n : n - 1;
  for (let j = 0; j < count; j++) {
    const k = (j + 1) % n;
    const v0 = b.v[j];
    const v1 = b.v[k];
    const o = b.o[j] ?? [0, 0];
    const i = b.i[k] ?? [0, 0];
    const p0 = tx(m, v0[0], v0[1]);
    const p1 = tx(m, v0[0] + o[0], v0[1] + o[1]);
    const p2 = tx(m, v1[0] + i[0], v1[1] + i[1]);
    const p3 = tx(m, v1[0], v1[1]);
    c.segs.push(new Cubic([p0[0], p0[1], p1[0], p1[1], p2[0], p2[1], p3[0], p3[1]]));
  }
  return c;
}

const KAPPA = 0.5522847498;

function rectBez(sh: LShape, f: number): LBez {
  const p = vec(sh.p, f, [0, 0]);
  const s = vec(sh.s, f, [0, 0]);
  const w = s[0] / 2;
  const h = s[1] / 2;
  const r = Math.min(num(sh.r, f, 0), w, h);
  const x0 = p[0] - w;
  const x1 = p[0] + w;
  const y0 = p[1] - h;
  const y1 = p[1] + h;
  if (r <= 0) {
    return {
      v: [[x1, y0], [x1, y1], [x0, y1], [x0, y0]],
      i: [[0, 0], [0, 0], [0, 0], [0, 0]],
      o: [[0, 0], [0, 0], [0, 0], [0, 0]],
      c: true
    };
  }
  const k = r * KAPPA;
  return {
    v: [[x1 - r, y0], [x1, y0 + r], [x1, y1 - r], [x1 - r, y1], [x0 + r, y1], [x0, y1 - r], [x0, y0 + r], [x0 + r, y0]],
    i: [[0, 0], [0, -k], [0, 0], [k, 0], [0, 0], [0, k], [0, 0], [-k, 0]],
    o: [[k, 0], [0, 0], [0, k], [0, 0], [-k, 0], [0, 0], [0, -k], [0, 0]],
    c: true
  };
}

function ellipseBez(sh: LShape, f: number): LBez {
  const p = vec(sh.p, f, [0, 0]);
  const s = vec(sh.s, f, [0, 0]);
  const rx = s[0] / 2;
  const ry = s[1] / 2;
  const kx = rx * KAPPA;
  const ky = ry * KAPPA;
  return {
    v: [[p[0], p[1] - ry], [p[0] + rx, p[1]], [p[0], p[1] + ry], [p[0] - rx, p[1]]],
    i: [[-kx, 0], [0, -ky], [kx, 0], [0, ky]],
    o: [[kx, 0], [0, ky], [-kx, 0], [0, -ky]],
    c: true
  };
}

function trimContour(c: Contour, s: number, e: number, o: number): Contour[] {
  const lens = c.segs.map((g: Cubic) => g.length());
  const total = lens.reduce((a: number, b: number) => a + b, 0);
  if (total <= 0) {
    return [];
  }
  let start = (s + o) % 1;
  let end = (e + o) % 1;
  if (start < 0) {
    start += 1;
  }
  if (end < 0) {
    end += 1;
  }
  if (Math.abs(e - s) >= 1) {
    return [c];
  }
  if (e - s <= 0) {
    return [];
  }
  const ranges: number[][] = end >= start ? [[start, end]] : [[start, 1], [0, end]];
  const out: Contour[] = [];
  ranges.forEach((rg: number[]) => {
    const a = rg[0] * total;
    const b = rg[1] * total;
    const part = new Contour();
    let acc = 0;
    for (let n = 0; n < c.segs.length; n++) {
      const l0 = acc;
      const l1 = acc + lens[n];
      acc = l1;
      if (l1 <= a || l0 >= b || lens[n] <= 0) {
        continue;
      }
      const t0 = Math.max(0, (a - l0) / lens[n]);
      const t1 = Math.min(1, (b - l0) / lens[n]);
      part.segs.push(t0 <= 0 && t1 >= 1 ? c.segs[n] : c.segs[n].sub(t0, t1));
    }
    out.push(part);
  });
  return out;
}

class TrimInfo {
  s: number;
  e: number;
  o: number;

  constructor(s: number, e: number, o: number) {
    this.s = s;
    this.e = e;
    this.o = o;
  }
}

function collect(items: LShape[], upto: number, m: Mat, f: number, out: Contour[], trim: TrimInfo | undefined): void {
  // A trim path applies to the shapes above it in the same group (and inner groups).
  let localTrim = trim;
  for (let j = upto - 1; j >= 0; j--) {
    if (items[j].ty === 'tm' && !items[j].hd) {
      const tm = items[j];
      localTrim = new TrimInfo(num(tm.s, f, 0) / 100, num(tm.e, f, 100) / 100, num(tm.o, f, 0) / 360);
      upto = j;
      break;
    }
  }
  for (let j = 0; j < upto; j++) {
    const it = items[j];
    if (it.hd) {
      continue;
    }
    let b: LBez | undefined = undefined;
    if (it.ty === 'sh') {
      b = bez(it.ks, f);
    } else if (it.ty === 'rc') {
      b = rectBez(it, f);
    } else if (it.ty === 'el') {
      b = ellipseBez(it, f);
    } else if (it.ty === 'gr' && it.it) {
      collect(it.it, it.it.length, mul(m, groupMat(it.it, f)), f, out, localTrim);
      continue;
    }
    if (b && b.v.length > 0) {
      const c = bezContour(b, m);
      if (localTrim) {
        trimContour(c, localTrim.s, localTrim.e, localTrim.o).forEach((x: Contour) => out.push(x));
      } else {
        out.push(c);
      }
    }
  }
}

function groupTr(items: LShape[]): LShape | undefined {
  for (let n = items.length - 1; n >= 0; n--) {
    if (items[n].ty === 'tr') {
      return items[n];
    }
  }
  return undefined;
}

function groupMat(items: LShape[], f: number): Mat {
  const tr = groupTr(items);
  if (!tr) {
    return IDENT;
  }
  return transformMat(tr.a, tr.p, tr.s, tr.r as LProp | undefined, tr.sk, tr.sa, f);
}


function toPath(cs: Contour[]): Path2D {
  const path = new Path2D();
  cs.forEach((c: Contour) => {
    if (c.segs.length === 0) {
      return;
    }
    path.moveTo(c.segs[0].p[0], c.segs[0].p[1]);
    c.segs.forEach((g: Cubic) => path.bezierCurveTo(g.p[2], g.p[3], g.p[4], g.p[5], g.p[6], g.p[7]));
    if (c.closed) {
      path.closePath();
    }
  });
  return path;
}

function polyPath(pts: number[][]): Path2D {
  const path = new Path2D();
  pts.forEach((q: number[], i: number) => {
    if (i === 0) {
      path.moveTo(q[0], q[1]);
    } else {
      path.lineTo(q[0], q[1]);
    }
  });
  path.closePath();
  return path;
}

function rgba(c: number[]): string {
  const r = Math.round(Math.min(1, Math.max(0, c[0] ?? 0)) * 255);
  const g = Math.round(Math.min(1, Math.max(0, c[1] ?? 0)) * 255);
  const b = Math.round(Math.min(1, Math.max(0, c[2] ?? 0)) * 255);
  return 'rgb(' + r + ',' + g + ',' + b + ')';
}

type Ctx = CanvasRenderingContext2D | OffscreenCanvasRenderingContext2D;

function stat(p: LProp | number | undefined): boolean {
  return p === undefined || typeof p === 'number' || (p as LProp).a !== 1;
}

/** Whether the geometry of items[0..upto) never changes (shapes, inner groups and their transforms). */
function staticGeometry(items: LShape[], upto: number): boolean {
  for (let j = 0; j < upto; j++) {
    const it = items[j];
    if (it.hd) {
      continue;
    }
    switch (it.ty) {
      case 'sh':
        if (!stat(it.ks)) {
          return false;
        }
        break;
      case 'rc':
      case 'el':
        if (!stat(it.p) || !stat(it.s) || !stat(it.r)) {
          return false;
        }
        break;
      case 'tm':
        return false;
      case 'gr':
        if (!it.it || !staticGeometry(it.it, it.it.length)) {
          return false;
        }
        const tr = groupTr(it.it);
        if (tr && (!stat(tr.a) || !stat(tr.p) || !stat(tr.s) || !stat(tr.r) || !stat(tr.sk) || !stat(tr.sa))) {
          return false;
        }
        break;
      default:
        break;
    }
  }
  return true;
}

/** Path2D in the group's own coordinates, built once for static geometry. */
const pathCache: Map<Object, Path2D | null> = new Map();

function cachedPath(key: Object, items: LShape[], upto: number): Path2D | null {
  const hit = pathCache.get(key);
  if (hit !== undefined) {
    return hit;
  }
  let p: Path2D | null = null;
  if (staticGeometry(items, upto)) {
    const cs: Contour[] = [];
    collect(items, upto, IDENT, 0, cs, undefined);
    p = toPath(cs);
  }
  pathCache.set(key, p);
  return p;
}

// ---- animation

class ShadowBitmap {
  bmp: ImageBitmap;
  w: number;
  h: number;
  pad: number;
  s: number;

  constructor(bmp: ImageBitmap, w: number, h: number, pad: number, s: number) {
    this.bmp = bmp;
    this.w = w;
    this.h = h;
    this.pad = pad;
    this.s = s;
  }
}

export class LottieAnimation {
  w: number = 0;
  h: number = 0;
  fr: number = 30;
  ip: number = 0;
  op: number = 0;
  layers: LLayer[] = [];
  assets: Map<string, LAsset> = new Map();
  images: Map<string, PixelMap> = new Map();

  static load(rawPath: string): LottieAnimation | undefined {
    try {
      const bytes = abilityContext().resourceManager.getRawFileContentSync(rawPath);
      const text = util.TextDecoder.create('utf-8').decodeToString(bytes);
      const json = JSON.parse(text) as LAnimJson;
      const a = new LottieAnimation();
      a.w = json.w;
      a.h = json.h;
      a.fr = json.fr;
      a.ip = json.ip;
      a.op = json.op;
      a.layers = json.layers;
      LottieAnimation.link(a.layers);
      (json.assets ?? []).forEach((as: LAsset) => {
        a.assets.set(as.id, as);
        if (as.layers) {
          LottieAnimation.link(as.layers);
        } else if (as.p && as.p.startsWith('data:')) {
          try {
            const b64 = as.p.substring(as.p.indexOf(',') + 1);
            const buf = new util.Base64Helper().decodeSync(b64);
            const src = image.createImageSource(buf.buffer as ArrayBuffer);
            a.images.set(as.id, src.createPixelMapSync());
            src.release();
          } catch (e) {
          }
        }
      });
      return a;
    } catch (e) {
      return undefined;
    }
  }

  private static link(layers: LLayer[]): void {
    const byInd: Map<number, LLayer> = new Map();
    layers.forEach((l: LLayer) => {
      if (l.ind !== undefined) {
        byInd.set(l.ind, l);
      }
    });
    layers.forEach((l: LLayer) => {
      if (l.parent !== undefined) {
        l.pl = byInd.get(l.parent);
      }
    });
  }
}

/** Draws frames of an animation onto a canvas (aspect fit). */

export class LottieRenderer {
  anim: LottieAnimation;
  private W: number = 0;
  private H: number = 0;
  private pool: OffscreenCanvasRenderingContext2D[] = [];
  private used: number = 0;

  constructor(anim: LottieAnimation) {
    this.anim = anim;
  }

  private take(): OffscreenCanvasRenderingContext2D {
    if (this.used >= this.pool.length) {
      this.pool.push(new OffscreenCanvasRenderingContext2D(this.W, this.H, new RenderingContextSettings(true)));
    }
    const c = this.pool[this.used];
    this.used++;
    c.globalCompositeOperation = 'source-over';
    c.globalAlpha = 1;
    c.clearRect(0, 0, this.W, this.H);
    return c;
  }

  private give(): void {
    this.used--;
  }

  render(ctx: CanvasRenderingContext2D, W: number, H: number, frame: number): void {
    if (W !== this.W || H !== this.H) {
      this.W = W;
      this.H = H;
      this.pool = [];
    }
    this.used = 0;
    ctx.clearRect(0, 0, W, H);
    const a = this.anim;
    const scale = Math.min(W / a.w, H / a.h);
    const base: Mat = [scale, 0, 0, scale, (W - a.w * scale) / 2, (H - a.h * scale) / 2];
    this.comp(ctx, a.layers, frame, base, 1);
  }

  private comp(ctx: Ctx, layers: LLayer[], f: number, m: Mat, alpha: number): void {
    for (let i = layers.length - 1; i >= 0; i--) {
      const l = layers[i];
      if (l.td === 1 || l.hd || f < l.ip || f >= l.op) {
        continue;
      }
      if (l.tt && i > 0) {
        const matte = layers[i - 1];
        const matteOn = !(matte.hd || f < matte.ip || f >= matte.op);
        if (l.tt === 1 && matte.ty === 4) {
          // Alpha matte by an opaque shape layer: a clip path.
          if (!matteOn) {
            continue;
          }
          const shapes = matte.shapes ?? [];
          const mm = mul(m, layerMat(matte, f));
          ctx.save();
          const cp = cachedPath(matte, shapes, shapes.length);
          if (cp !== null) {
            ctx.transform(mm[0], mm[1], mm[2], mm[3], mm[4], mm[5]);
            ctx.clip(cp);
            const inv = invert(mm);
            ctx.transform(inv[0], inv[1], inv[2], inv[3], inv[4], inv[5]);
          } else {
            const cs: Contour[] = [];
            collect(shapes, shapes.length, mm, f, cs, undefined);
            ctx.clip(toPath(cs));
          }
          this.layer(ctx, l, f, m, alpha, false);
          ctx.restore();
          continue;
        }
        if (l.tt === 2 && matte.ty === 0 && matte.refId) {
          // Inverted matte by a precomp (the phone screen): clip to everything outside its frame(s).
          const mm = mul(m, layerMat(matte, f));
          const clipPath = new Path2D();
          clipPath.addPath(polyPath([[-10000, -10000], [10000, -10000], [10000, 10000], [-10000, 10000]]));
          if (matteOn) {
            const inner = this.anim.assets.get(matte.refId)?.layers ?? [];
            inner.forEach((x: LLayer) => {
              if (x.ty === 0 && x.w && x.h && !x.hd && f >= x.ip && f < x.op) {
                const xm = mul(mm, layerMat(x, f));
                const p0 = tx(xm, 0, 0);
                const p1 = tx(xm, x.w, 0);
                const p2 = tx(xm, x.w, x.h);
                const p3 = tx(xm, 0, x.h);
                clipPath.addPath(polyPath([p0, p1, p2, p3]));
              }
            });
          }
          ctx.save();
          ctx.clip(clipPath, 'evenodd');
          this.layer(ctx, l, f, m, alpha, false);
          ctx.restore();
          continue;
        }
        const A = this.take();
        this.layer(A, l, f, m, alpha, false);
        const B = this.take();
        if (matteOn) {
          this.layer(B, matte, f, m, 1, false);
        }
        A.globalAlpha = 1;
        A.globalCompositeOperation = l.tt === 2 ? 'destination-out' : 'destination-in';
        A.drawImage(B.transferToImageBitmap(), 0, 0, this.W, this.H);
        A.globalCompositeOperation = 'source-over';
        this.give();
        ctx.globalAlpha = 1;
        ctx.drawImage(A.transferToImageBitmap(), 0, 0, this.W, this.H);
        this.give();
      } else {
        this.layer(ctx, l, f, m, alpha, false);
      }
    }
  }

  private shadowOf(l: LLayer, f: number): number[] | undefined {
    if (!l.ef) {
      return undefined;
    }
    for (let n = 0; n < l.ef.length; n++) {
      const e = l.ef[n];
      if (e.ty === 25 && e.en !== 0 && e.ef && e.ef.length >= 5) {
        const c = vec(e.ef[0].v, f, [0, 0, 0]);
        return [c[0], c[1], c[2], num(e.ef[1].v, f, 0) / 255, num(e.ef[2].v, f, 0), num(e.ef[3].v, f, 0),
          num(e.ef[4].v, f, 0)];
      }
    }
    return undefined;
  }

  private shadowCache: Map<LLayer, ShadowBitmap> = new Map();
  private onlyShadows: number = 0;
  private shadowHolders: Map<LLayer, boolean> = new Map();

  private hasShadow(l: LLayer): boolean {
    const hit = this.shadowHolders.get(l);
    if (hit !== undefined) {
      return hit;
    }
    let r = (l.ef ?? []).some((e: LEffect) => e.ty === 25 && e.en !== 0);
    if (!r && l.ty === 0 && l.refId) {
      const asset = this.anim.assets.get(l.refId);
      r = (asset?.layers ?? []).some((x: LLayer) => this.hasShadow(x));
    }
    this.shadowHolders.set(l, r);
    return r;
  }
  private shadowStyle: string = '';
  private shadowAlpha: number = 0;

  private layer(ctx: Ctx, l: LLayer, f: number, base: Mat, alpha: number, shadowOnly: boolean): void {
    const m = mul(base, layerMat(l, f));
    const a = alpha * num(l.ks.o, f, 100) / 100;
    if (a <= 0.001 || l.ty === 3) {
      return;
    }
    const sh = this.shadowOf(l, f);
    if (sh && this.shadowStyle === '') {
      // Drop shadow: the layer's shapes in the shadow colour, blurred and offset, under the layer.
      const scale = Math.sqrt(Math.abs(base[0] * base[3] - base[1] * base[2]));
      const dir = (sh[4] - 90) * Math.PI / 180;
      const sm = mul([1, 0, 0, 1, Math.cos(dir) * sh[5] * scale, Math.sin(dir) * sh[5] * scale], m);
      const style = 'rgb(' + Math.round(sh[0] * 255) + ',' + Math.round(sh[1] * 255) + ',' +
        Math.round(sh[2] * 255) + ')';
      if (l.ty === 0 && l.w && l.h) {
        // Blurring is slow: blur the silhouette once into a bitmap and move it with the layer.
        let c = this.shadowCache.get(l);
        if (!c) {
          const pad = sh[6] * 1.5;
          const S = scale;
          const w = (l.w + 2 * pad) * S;
          const h = (l.h + 2 * pad) * S;
          const off = new OffscreenCanvasRenderingContext2D(w, h, new RenderingContextSettings(true));
          off.filter = 'blur(' + Math.max(0.5, sh[6] * S / 4).toFixed(1) + 'px)';
          this.shadowStyle = style;
          this.shadowAlpha = 1;
          this.content(off, l, f, [S, 0, 0, S, pad * S, pad * S], 1);
          this.shadowStyle = '';
          c = new ShadowBitmap(off.transferToImageBitmap(), w, h, pad, S);
          this.shadowCache.set(l, c);
        }
        const dm = mul(sm, [1 / c.s, 0, 0, 1 / c.s, -c.pad, -c.pad]);
        ctx.save();
        ctx.globalAlpha = Math.min(1, a * sh[3]);
        ctx.transform(dm[0], dm[1], dm[2], dm[3], dm[4], dm[5]);
        ctx.drawImage(c.bmp, 0, 0, c.w, c.h);
        ctx.restore();
      } else {
        ctx.save();
        ctx.filter = 'blur(' + Math.max(0.5, sh[6] * scale / 4).toFixed(1) + 'px)';
        this.shadowStyle = style;
        this.shadowAlpha = Math.min(1, sh[3]);
        this.content(ctx, l, f, sm, a);
        this.shadowStyle = '';
        ctx.restore();
      }
    }
    if (this.onlyShadows > 0 && !(l.ty === 0 && this.hasShadow(l) && !sh)) {
      return;
    }
    if (!shadowOnly) {
      this.content(ctx, l, f, m, a);
    }
  }

  private content(ctx: Ctx, l: LLayer, f: number, m: Mat, a: number): void {
    if (l.ty === 0 && l.refId) {
      const asset = this.anim.assets.get(l.refId);
      if (!asset || !asset.layers) {
        return;
      }
      const local = (f - (l.st ?? 0)) / (l.sr ?? 1);
      ctx.save();
      if (l.w && l.h) {
        const c = new Contour();
        c.closed = true;
        const p0 = tx(m, 0, 0);
        const p1 = tx(m, l.w, 0);
        const p2 = tx(m, l.w, l.h);
        const p3 = tx(m, 0, l.h);
        ctx.clip(polyPath([p0, p1, p2, p3]));
      }

      this.comp(ctx, asset.layers, local, m, a);
      ctx.restore();
    } else if (l.ty === 2 && l.refId) {
      const pm = this.anim.images.get(l.refId);
      const asset = this.anim.assets.get(l.refId);
      if (!pm || !asset || this.shadowStyle !== '') {
        return;
      }
      ctx.save();
      ctx.globalAlpha = a;
      ctx.transform(m[0], m[1], m[2], m[3], m[4], m[5]);
      ctx.drawImage(pm, 0, 0, asset.w ?? 0, asset.h ?? 0);
      ctx.restore();

    } else if (l.ty === 4 && l.shapes) {
      this.group(ctx, l.shapes, m, a, f);
    } else if (l.ty === 1) {
      // Solid layers are not used by the app's animations.
    }
  }

  private group(ctx: Ctx, items: LShape[], parent: Mat, alpha: number, f: number): void {
    this.group2(ctx, items, parent, alpha, f);
  }

  private depth: number = 0;

  private group2(ctx: Ctx, items: LShape[], parent: Mat, alpha: number, f: number): void {
    const tr = groupTr(items);
    const m = tr ? mul(parent, groupMat(items, f)) : parent;
    const a = tr ? alpha * num(tr.o, f, 100) / 100 : alpha;
    if (a <= 0.001) {
      return;
    }
    for (let k = items.length - 1; k >= 0; k--) {
      const it = items[k];
      if (it.hd) {
        continue;
      }
      if (it.ty === 'gr' && it.it) {
        this.depth++;
        this.group(ctx, it.it, m, a, f);
        this.depth--;
      } else if (it.ty === 'fl' || it.ty === 'st') {
        const color = vec(it.c, f, [0, 0, 0]);
        const op = num(it.o, f, 100) / 100 * (color.length > 3 ? color[3] : 1);
        if (op <= 0.001) {
          continue;
        }
        let path = cachedPath(it, items, k);
        let local = true;
        if (path === null) {
          const cs: Contour[] = [];
          collect(items, k, m, f, cs, undefined);
          if (cs.length === 0) {
            continue;
          }
          path = toPath(cs);
          local = false;
        }
        if (local) {
          ctx.save();
          ctx.transform(m[0], m[1], m[2], m[3], m[4], m[5]);
        }
        const shadow = this.shadowStyle !== '';
        ctx.globalAlpha = Math.min(1, a * (shadow ? this.shadowAlpha : op));
        if (it.ty === 'fl') {
          ctx.fillStyle = shadow ? this.shadowStyle : rgba(color);
          ctx.fill(path, (it.r as number) === 2 ? 'evenodd' : 'nonzero');
        } else {
          const scale = local ? 1 : Math.sqrt(Math.abs(m[0] * m[3] - m[1] * m[2]));
          ctx.strokeStyle = shadow ? this.shadowStyle : rgba(color);
          ctx.lineWidth = num(it.w, f, 1) * scale;
          ctx.lineCap = it.lc === 2 ? 'round' : (it.lc === 3 ? 'square' : 'butt');
          ctx.lineJoin = it.lj === 2 ? 'round' : (it.lj === 3 ? 'bevel' : 'miter');
          ctx.miterLimit = it.ml ?? 4;
          ctx.stroke(path);
        }
        if (local) {
          ctx.restore();
        }
      }
    }
  }
}

const cache: Map<string, LottieAnimation> = new Map();

export function loadLottie(rawPath: string): LottieAnimation | undefined {
  const hit = cache.get(rawPath);
  if (hit) {
    return hit;
  }
  const a = LottieAnimation.load(rawPath);
  if (a) {
    cache.set(rawPath, a);
  }
  return a;
}

/** LottieAnimationView (loop mode). */
@ComponentV2
export struct LottieView {
  @Param rawPath: string = '';
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private renderer?: LottieRenderer;
  private timer: number = -1;
  private started: number = 0;
  private frames: number = 0;

  aboutToDisappear(): void {
    clearInterval(this.timer);
  }

  start(): void {
    const anim = loadLottie(this.rawPath);
    if (!anim) {
      return;
    }
    this.renderer = new LottieRenderer(anim);
    this.started = Date.now();
    this.draw();
    clearInterval(this.timer);
    this.timer = setInterval(() => this.draw(), 33);
  }

  draw(): void {
    const r = this.renderer;
    if (!r) {
      return;
    }
    const a = r.anim;
    const len = a.op - a.ip;
    const frame = a.ip + ((Date.now() - this.started) / 1000 * a.fr) % len;
    const t0 = Date.now();
    const w = this.ctx.width;
    const h = this.ctx.height;
    r.render(this.ctx, w, h, frame);
    this.frames++;
    if (this.frames % 30 === 0) {
      hilog.warn(0, 'Lottie', 'frame %{public}d ms %{public}s', Date.now() - t0, this.rawPath);
    }
  }

  build() {
    Canvas(this.ctx)
      .width('100%')
      .height('100%')
      .onReady(() => this.start())
  }
}
