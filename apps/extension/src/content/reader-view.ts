import { Readability } from '@mozilla/readability';

type ReadabilityResult = {
  textContent: string;
  byline?: string | null;
};

export function tryReadability(doc: Document): ReadabilityResult | null {
  try {
    const reader = new Readability(doc);
    const parsed = reader.parse();
    if (!parsed || !parsed.textContent) return null;
    return { textContent: parsed.textContent, byline: parsed.byline };
  } catch {
    return null;
  }
}

