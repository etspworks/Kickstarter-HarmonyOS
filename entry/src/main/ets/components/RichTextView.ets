import { RichElement, RichText } from '../api/RichText';
import { ExternalEmbed } from './ExternalEmbed';
import { openExternal } from '../common/OpenUrl';
import { unit } from '../common/Styles';

/** A styled run of a TextBlock's attributed string. */
class Run {
  text: string = '';
  size: number = 16;
  weight: number = 400;
  italic: boolean = false;
  link?: string;
}

/** AutomaticRichTextStyle: Inter body LG; headings 2XL/XL/LG/MD (medium, bold when strong). */
function headerSize(h: number): number {
  return h === 1 ? 24 : h === 2 ? 20 : h === 3 ? 16 : h === 4 ? 14 : 16;
}

function runs(t: RichText, header: number, out: Run[]): void {
  let size = headerSize(header);
  let heading = header > 0;
  let bold = false;
  let italic = false;
  t.styles.forEach((s: string) => {
    if (s === 'STRONG') {
      bold = true;
    } else if (s === 'EMPHASIS') {
      italic = true;
    } else {
      const m = s.match(/^HEADING_([1-4])$/);
      if (m) {
        size = headerSize(parseInt(m[1]));
        heading = true;
      }
    }
  });
  if (t.text.length > 0) {
    const r = new Run();
    r.text = t.text;
    r.size = size;
    r.weight = heading ? (bold ? 700 : 500) : (bold ? 600 : 400);
    r.italic = italic;
    r.link = t.link;
    out.push(r);
  }
  t.children.forEach((c: RichElement) => {
    if (c.kind === 'text' && c.text) {
      runs(c.text, c.header, out);
    }
  });
}

function textRuns(t: RichText, header: number): Run[] {
  const out: Run[] = [];
  runs(t, header, out);
  return out;
}

/** ServerDrivenUI RichTextView. */
@ComponentV2
export struct RichTextView {
  @Param elements: RichElement[] = [];
  controllers: Map<number, VideoController> = new Map<number, VideoController>();

  controller(i: number): VideoController {
    let c = this.controllers.get(i);
    if (!c) {
      c = new VideoController();
      this.controllers.set(i, c);
    }
    return c;
  }

  @Builder
  textBlock(t: RichText, header: number) {
    Text() {
      ForEach(textRuns(t, header), (r: Run) => {
        Span(r.text)
          .fontSize(r.size)
          .fontWeight(r.weight)
          .fontStyle(r.italic ? FontStyle.Italic : FontStyle.Normal)
          .fontColor(r.link ? $r('app.color.kds_Text_Accent_Blue_bolder') : $r('app.color.kds_Text_primary'))
          .decoration({ type: r.link ? TextDecorationType.Underline : TextDecorationType.None })
          .onClick(() => {
            if (r.link) {
              openExternal(r.link);
            }
          })
      }, (r: Run, i: number) => i + r.text)
    }
    .fontFamily('Inter')
    .fontColor($r('app.color.kds_Text_primary'))
    .width('100%')
  }

  build() {
    Column({ space: unit(4) }) {
      ForEach(this.elements, (e: RichElement, i: number) => {
        if (e.kind === 'text' && e.text) {
          this.textBlock(e.text, e.header)
        } else if (e.kind === 'listItem' && e.text) {
          Row() {
            Text('•').fontFamily('Inter').fontSize(16).fontColor($r('app.color.kds_Text_primary'))
              .width(unit(6)).alignSelf(ItemAlign.Start)
            Column() {
              this.textBlock(e.text, 0)
            }
            .layoutWeight(1)
          }
          .width('100%')
        } else if (e.kind === 'photo') {
          Column({ space: 8 }) {
            if (e.url) {
              Image(e.url).width('100%').objectFit(ImageFit.Contain).autoResize(true)
                .borderRadius(unit(2))
                .backgroundColor($r('app.color.kds_Background_Surface_secondary'))
                .accessibilityText(e.altText ?? '')
            }
            if (e.caption) {
              Text(e.caption).fontFamily('Inter').fontSize(12).fontStyle(FontStyle.Italic)
                .fontColor($r('app.color.kds_Text_secondary'))
                .decoration({ type: e.link ? TextDecorationType.Underline : TextDecorationType.None })
                .textAlign(TextAlign.Center).width('100%')
            }
          }
          .width('100%')
          .onClick(() => {
            if (e.link) {
              openExternal(e.link);
            }
          })
        } else if (e.kind === 'video' || e.kind === 'audio') {
          Column({ space: unit(2) }) {
            if (e.url) {
              Video({ src: e.url, previewUri: e.posterUrl, controller: this.controller(i) })
                .controls(true)
                .width('100%').aspectRatio(16 / 9).borderRadius(unit(2)).clip(true)
                .accessibilityText(e.altText ?? e.caption ?? '')
                .onVisibleAreaChange([0.0], (visible: boolean) => {
                  if (!visible) {
                    this.controller(i).pause();
                  }
                })
            } else {
              Stack() {
                SymbolGlyph($r('sys.symbol.dot_video_slash')).fontSize(28).fontColor([$r('app.color.kds_Text_primary')])
              }
              .width('100%').aspectRatio(16 / 9).borderRadius(unit(2))
              .backgroundColor($r('app.color.kds_Background_Surface_primary'))
              .accessibilityText('Media unavailable')
            }
            if (e.caption) {
              Text(e.caption).fontFamily('Inter').fontSize(16).fontColor($r('app.color.kds_Text_primary')).width('100%')
            }
          }
          .width('100%')
        } else if (e.kind === 'oembed' && e.iframeUrl) {
          Column() {
            ExternalEmbed({ src: e.iframeUrl, fill: true })
          }
          .width('100%')
          .aspectRatio(e.width > 0 && e.height > 0 ? e.width / e.height : 16 / 9)
          .borderRadius(unit(2)).clip(true)
          .accessibilityText(e.title)
        }
      }, (e: RichElement, i: number) => 'rt' + i)
    }
    .padding({ left: unit(4), right: unit(4), top: unit(4), bottom: unit(4) })
    .width('100%')
  }
}
