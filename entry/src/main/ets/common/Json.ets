/** Typed reader for parsed JSON (ArkTS forbids untyped property access). */
export class J {
  raw: Record<string, Object> | null;

  constructor(o?: Object | null) {
    this.raw = (o === undefined || o === null) ? null : o as Record<string, Object>;
  }

  static parse(s: string): J {
    try {
      return new J(JSON.parse(s) as Object);
    } catch (e) {
      return new J(null);
    }
  }

  get isNull(): boolean {
    return this.raw === null;
  }

  value(k: string): Object | undefined {
    if (this.raw === null) {
      return undefined;
    }
    const v = this.raw[k];
    return v === null ? undefined : v;
  }

  keys(): string[] {
    return this.raw === null || Array.isArray(this.raw) ? [] : Object.keys(this.raw);
  }

  has(k: string): boolean {
    return this.value(k) !== undefined;
  }

  str(k: string, d: string = ''): string {
    const v = this.value(k);
    if (typeof v === 'string') {
      return v as string;
    }
    if (typeof v === 'number') {
      return String(v);
    }
    return d;
  }

  optStr(k: string): string | undefined {
    const v = this.value(k);
    return typeof v === 'string' ? v as string : (typeof v === 'number' ? String(v) : undefined);
  }

  num(k: string, d: number = 0): number {
    const v = this.value(k);
    if (typeof v === 'number') {
      return v as number;
    }
    if (typeof v === 'string') {
      const n = parseFloat(v as string);
      return isNaN(n) ? d : n;
    }
    return d;
  }

  optNum(k: string): number | undefined {
    const v = this.value(k);
    if (typeof v === 'number') {
      return v as number;
    }
    if (typeof v === 'string') {
      const n = parseFloat(v as string);
      return isNaN(n) ? undefined : n;
    }
    return undefined;
  }

  bool(k: string, d: boolean = false): boolean {
    const v = this.value(k);
    return typeof v === 'boolean' ? v as boolean : d;
  }

  obj(k: string): J {
    return new J(this.value(k));
  }

  arr(k: string): J[] {
    const v = this.value(k);
    if (Array.isArray(v)) {
      return (v as Object[]).map((x: Object) => new J(x));
    }
    return [];
  }

  strArr(k: string): string[] {
    const v = this.value(k);
    if (Array.isArray(v)) {
      return (v as Object[]).map((x: Object) => String(x));
    }
    return [];
  }

  /** Path like "a.b.c". */
  at(path: string): J {
    let cur: J = this;
    const parts = path.split('.');
    for (let i = 0; i < parts.length; i++) {
      cur = cur.obj(parts[i]);
    }
    return cur;
  }
}
