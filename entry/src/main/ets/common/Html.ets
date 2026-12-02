/** Minimal port of KsApi's HTMLParser: the project story as view elements. */
export class TextSpan {
  text: string = '';
  bold: boolean = false;
  italic: boolean = false;
  link?: string;
  header: number = 0;
}

export type HtmlElementKind = 'text' | 'image' | 'video' | 'audio' | 'external';

export class HtmlElement {
  kind: HtmlElementKind = 'text';
  spans: TextSpan[] = [];
  src: string = '';
  href?: string;
  caption?: string;
  thumbnail?: string;
  height?: number;
}

class Node {
  tag: string = '';
  attrs: Map<string, string> = new Map();
  children: Node[] = [];
  text?: string;
  parent?: Node;
}

const VOID = ['br', 'img', 'source', 'hr', 'meta', 'link', 'input', 'wbr'];

function decodeEntities(s: string): string {
  return s.replace(/&nbsp;/g, ' ').replace(/&amp;/g, '&').replace(/&lt;/g, '<').replace(/&gt;/g, '>')
    .replace(/&quot;/g, '"').replace(/&#39;/g, "'").replace(/&apos;/g, "'")
    .replace(/&#(\d+);/g, (m: string, d: string) => String.fromCharCode(parseInt(d)))
    .replace(/&#x([0-9a-fA-F]+);/g, (m: string, h: string) => String.fromCharCode(parseInt(h, 16)))
    .replace(/&rsquo;/g, '’').replace(/&lsquo;/g, '‘').replace(/&ldquo;/g, '“')
    .replace(/&rdquo;/g, '”').replace(/&mdash;/g, '—').replace(/&ndash;/g, '–')
    .replace(/&hellip;/g, '…');
}

function parseTree(html: string): Node {
  const root = new Node();
  root.tag = 'body';
  let cur = root;
  const re = /<!--[\s\S]*?-->|<\/?([a-zA-Z0-9]+)((?:\s+[^\s=>\/]+(?:\s*=\s*(?:"[^"]*"|'[^']*'|[^\s>]+))?)*)\s*\/?>|([^<]+)/g;
  let m = re.exec(html);
  while (m) {
    const whole = m[0];
    if (whole.startsWith('<!--')) {
      // comment
    } else if (m[3] !== undefined) {
      const t = new Node();
      t.text = decodeEntities(m[3]);
      t.parent = cur;
      cur.children.push(t);
    } else if (whole.startsWith('</')) {
      const tag = m[1].toLowerCase();
      let n: Node | undefined = cur;
      while (n && n.tag !== tag) {
        n = n.parent;
      }
      if (n && n.parent) {
        cur = n.parent;
      }
    } else {
      const n = new Node();
      n.tag = m[1].toLowerCase();
      n.parent = cur;
      const ar = /([^\s=>\/]+)(?:\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+)))?/g;
      const attrText = m[2] ?? '';
      let a = ar.exec(attrText);
      while (a) {
        n.attrs.set(a[1].toLowerCase(), decodeEntities(a[2] ?? a[3] ?? a[4] ?? ''));
        a = ar.exec(attrText);
      }
      cur.children.push(n);
      if (VOID.indexOf(n.tag) < 0 && !whole.endsWith('/>')) {
        cur = n;
      }
    }
    m = re.exec(html);
  }
  return root;
}

function find(n: Node, tag: string): Node | undefined {
  for (let i = 0; i < n.children.length; i++) {
    const c = n.children[i];
    if (c.tag === tag) {
      return c;
    }
    const f = find(c, tag);
    if (f) {
      return f;
    }
  }
  return undefined;
}

function hasClass(n: Node, cls: string): boolean {
  return (n.attrs.get('class') ?? '').split(/\s+/).indexOf(cls) >= 0;
}

class Style {
  bold: boolean = false;
  italic: boolean = false;
  link?: string;
  header: number = 0;

  copy(): Style {
    const s = new Style();
    s.bold = this.bold;
    s.italic = this.italic;
    s.link = this.link;
    s.header = this.header;
    return s;
  }
}

function collectText(n: Node, st: Style, out: TextSpan[]): void {
  if (n.text !== undefined) {
    const t = n.text.replace(/\s+/g, ' ');
    if (t.length > 0) {
      const s = new TextSpan();
      s.text = t;
      s.bold = st.bold;
      s.italic = st.italic;
      s.link = st.link;
      s.header = st.header;
      out.push(s);
    }
    return;
  }
  const s = st.copy();
  switch (n.tag) {
    case 'strong':
    case 'b':
      s.bold = true;
      break;
    case 'em':
    case 'i':
      s.italic = true;
      break;
    case 'a':
      s.link = n.attrs.get('href');
      break;
    case 'h1':
    case 'h2':
    case 'h3':
    case 'h4':
    case 'h5':
    case 'h6':
      s.header = parseInt(n.tag.substring(1));
      break;
    case 'br': {
      const b = new TextSpan();
      b.text = '\n';
      out.push(b);
      return;
    }
    default:
      break;
  }
  if (n.tag === 'li') {
    const b = new TextSpan();
    b.text = '•  ';
    out.push(b);
  }
  n.children.forEach((c: Node) => collectText(c, s, out));
  if (n.tag === 'li' || n.tag === 'p') {
    const b = new TextSpan();
    b.text = '\n';
    out.push(b);
  }
}

function trimSpans(spans: TextSpan[]): TextSpan[] {
  while (spans.length > 0 && spans[spans.length - 1].text.trim().length === 0) {
    spans.pop();
  }
  while (spans.length > 0 && spans[0].text.trim().length === 0) {
    spans.shift();
  }
  if (spans.length > 0) {
    spans[0].text = spans[0].text.replace(/^\s+/, '');
    spans[spans.length - 1].text = spans[spans.length - 1].text.replace(/\s+$/, '');
  }
  return spans;
}

export function parseHtml(html: string): HtmlElement[] {
  const root = parseTree(html);
  const out: HtmlElement[] = [];
  root.children.forEach((c: Node) => {
    if (c.tag === 'div' && hasClass(c, 'template') && hasClass(c, 'asset')) {
      const img = find(c, 'img');
      const video = find(c, 'video');
      const audio = find(c, 'audio');
      if (img && !video) {
        const e = new HtmlElement();
        e.kind = 'image';
        let src = img.attrs.get('src') ?? '';
        if (src.indexOf('.gif') >= 0 && (img.attrs.get('data-src') ?? '').length > 0) {
          src = img.attrs.get('data-src') ?? src;
        }
        e.src = src;
        e.caption = c.attrs.get('data-caption');
        const a = find(c, 'a');
        e.href = a?.attrs.get('href');
        if (e.src.length > 0) {
          out.push(e);
        }
      } else if (video) {
        const e = new HtmlElement();
        e.kind = 'video';
        const srcs = video.children.filter((x: Node) => x.tag === 'source').map((x: Node) => x.attrs.get('src') ?? '');
        e.src = srcs.find((x: string) => x.indexOf('high') >= 0) ?? (srcs.length > 0 ? srcs[0] : '');
        e.thumbnail = c.attrs.get('data-image');
        out.push(e);
      } else if (audio) {
        const e = new HtmlElement();
        e.kind = 'audio';
        const srcs = audio.children.filter((x: Node) => x.tag === 'source').map((x: Node) => x.attrs.get('src') ?? '');
        e.src = srcs.length > 0 ? srcs[0] : '';
        out.push(e);
      }
    } else if (c.tag === 'div' && hasClass(c, 'template') && hasClass(c, 'oembed')) {
      const f = find(c, 'iframe');
      const e = new HtmlElement();
      e.kind = 'external';
      let src = f?.attrs.get('src') ?? '';
      const m = src.match(/[?&]src=([^&]+)/);
      if (m) {
        src = decodeURIComponent(m[1]);
      }
      e.src = src;
      const h = parseInt(f?.attrs.get('height') ?? '');
      e.height = isNaN(h) ? undefined : h;
      out.push(e);
    } else if (c.text !== undefined && c.text.trim().length === 0) {
      // whitespace between blocks
    } else {
      const spans: TextSpan[] = [];
      collectText(c, new Style(), spans);
      const t = trimSpans(spans);
      if (t.length > 0) {
        const e = new HtmlElement();
        e.kind = 'text';
        e.spans = t;
        out.push(e);
      }
    }
  });
  return out;
}
