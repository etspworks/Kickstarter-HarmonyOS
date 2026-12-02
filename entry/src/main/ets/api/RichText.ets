import { J } from '../common/Json';

/** ServerDrivenUI RichTextElement. */
export type RichKind = 'text' | 'listItemOpen' | 'listItemClose' | 'listItem' | 'audio' | 'photo' | 'video' |
  'oembed' | 'unknown';

export class RichText {
  text: string = '';
  link?: string;
  styles: string[] = [];
  children: RichElement[] = [];
}

export class RichElement {
  kind: RichKind = 'unknown';
  text?: RichText;
  /** 1-4 for HEADING_1..4 */
  header: number = 0;
  altText?: string;
  caption?: string;
  url?: string;
  posterUrl?: string;
  link?: string;
  width: number = 0;
  height: number = 0;
  title: string = '';
  iframeUrl?: string;
}

const STYLES = ['STRONG', 'EMPHASIS', 'HEADING_1', 'HEADING_2', 'HEADING_3', 'HEADING_4'];

function headerLevel(styles: string[]): number {
  for (let i = 0; i < styles.length; i++) {
    const m = styles[i].match(/^HEADING_([1-4])$/);
    if (m) {
      return parseInt(m[1]);
    }
  }
  return 0;
}

function makeText(n: J, withChildren: boolean): RichText {
  const t = new RichText();
  t.text = n.str('text');
  t.link = n.optStr('link');
  t.styles = n.strArr('styles').filter((s: string) => STYLES.indexOf(s) >= 0);
  if (withChildren) {
    t.children = n.arr('children').map((c: J) => element(c, false));
  }
  return t;
}

function element(n: J, top: boolean): RichElement {
  const e = new RichElement();
  const type = n.str('__typename');
  switch (type) {
    case 'RichText':
      e.kind = 'text';
      e.text = makeText(n, top);
      break;
    case 'RichTextHeader':
      e.kind = 'text';
      e.text = makeText(n, top);
      e.header = headerLevel(e.text.styles);
      break;
    case 'RichTextListItem':
      e.kind = 'listItem';
      e.text = makeText(n, top);
      break;
    case 'RichTextListOpen':
      e.kind = 'listItemOpen';
      break;
    case 'RichTextListClose':
      e.kind = 'listItemClose';
      break;
    case 'RichTextPhoto':
      e.kind = 'photo';
      e.altText = n.optStr('altText');
      e.caption = n.optStr('caption');
      e.url = n.obj('asset').optStr('url');
      break;
    case 'RichTextAudio':
      e.kind = 'audio';
      e.altText = n.optStr('altText');
      e.caption = n.optStr('caption');
      e.url = n.optStr('url');
      break;
    case 'RichTextVideo':
      e.kind = 'video';
      e.altText = n.optStr('altText');
      e.caption = n.optStr('caption');
      e.url = n.optStr('url');
      e.posterUrl = n.obj('asset').optStr('poster');
      break;
    case 'RichTextOembed':
      e.kind = 'oembed';
      e.width = n.num('width');
      e.height = n.num('height');
      e.title = n.str('title');
      e.iframeUrl = n.optStr('iframeUrl');
      break;
    default:
      e.kind = 'unknown';
  }
  return e;
}

function textElement(t: RichText, header: number): RichElement {
  const e = new RichElement();
  e.kind = 'text';
  e.text = t;
  e.header = header;
  return e;
}

/** RichTextElement.withNormalizedNestedElements: photos nested in a text become their own blocks. */
function normalized(e: RichElement): RichElement[] {
  const t = e.text;
  if (e.kind !== 'text' || !t || !t.children.some((c: RichElement) => c.kind === 'photo')) {
    return [e];
  }
  const out: RichElement[] = [];
  let current: RichElement[] = [];
  if (t.text.length > 0) {
    const first = new RichText();
    first.text = t.text;
    first.link = t.link;
    first.styles = t.styles;
    current.push(textElement(first, 0));
  }
  t.children.forEach((c: RichElement) => {
    if (c.kind === 'photo') {
      const w = new RichText();
      w.children = current;
      out.push(textElement(w, e.header));
      c.link = t.link;
      out.push(c);
      current = [];
    } else {
      current.push(c);
    }
  });
  const last = new RichText();
  last.children = current;
  out.push(textElement(last, e.header));
  return out.filter((x: RichElement) => !(x.kind === 'text' && x.text !== undefined && x.text.text.length === 0 &&
    x.text.children.length === 0));
}

/** RichTextComponentFragment.asRichTextElements() */
export function richTextElements(component: J): RichElement[] | undefined {
  if (component.isNull || !component.has('items')) {
    return undefined;
  }
  const out: RichElement[] = [];
  component.arr('items').forEach((n: J) => {
    normalized(element(n, true)).forEach((x: RichElement) => {
      out.push(x);
    });
  });
  return out;
}
