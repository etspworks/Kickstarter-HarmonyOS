/** Text styles of the source's design system (KDS fonts: Inter). */
export const INTER = 'Inter';

export class TextStyle implements AttributeModifier<TextAttribute> {
  size: number;
  weight: FontWeight | number;
  color?: ResourceColor;

  constructor(size: number, weight: FontWeight | number = FontWeight.Regular, color?: ResourceColor) {
    this.size = size;
    this.weight = weight;
    this.color = color;
  }

  applyNormalAttribute(instance: TextAttribute): void {
    instance.fontFamily(INTER);
    instance.fontSize(this.size);
    instance.fontWeight(this.weight);
    if (this.color !== undefined) {
      instance.fontColor(this.color);
    }
  }
}

export function T(size: number, weight: FontWeight | number = FontWeight.Regular, color?: ResourceColor): TextStyle {
  return new TextStyle(size, weight, color);
}

// Old design system.
export const title1 = 28;
export const title2 = 22;
export const title3 = 20;
export const headline = 17;
export const body = 17;
export const callout = 16;
export const subhead = 15;
export const footnote = 13;
export const caption1 = 12;
export const caption2 = 11;
// New design system.
export const heading2XL = 24;
export const headingXL = 20;
export const headingLG = 16;
export const headingMD = 14;
export const headingSM = 12;
export const bodyXL = 20;
export const bodyLG = 16;
export const bodyMD = 14;
export const bodySM = 12;
export const bodyXS = 11;
export const buttonLabel = 16;

/** Styles.grid(n) */
export function grid(n: number): number {
  return 6 * n;
}

/** Spacing.unit_xx */
export function unit(n: number): number {
  return 4 * n;
}
