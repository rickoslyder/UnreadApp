import { tryReadability } from './reader-view';
import { detectContentType, ContentType } from './type-detector';

export type ExtractedContent = {
  content: string;
  contentType: ContentType;
  metadata: {
    author?: string;
    publishedAt?: string;
    estimatedReadTime?: number;
  };
};

export function extractContent(): ExtractedContent {
  const contentType = detectContentType();

  const readabilityResult = tryReadability(document.cloneNode(true) as Document);
  if (readabilityResult) {
    const words = readabilityResult.textContent.split(/\s+/).length;
    return {
      content: readabilityResult.textContent,
      contentType: 'article',
      metadata: {
        author: readabilityResult.byline || undefined,
        estimatedReadTime: Math.max(1, Math.ceil(words / 200))
      }
    };
  }

  if (contentType === 'code') {
    return extractCodeContent();
  }

  if (contentType === 'thread') {
    return extractThreadContent();
  }

  return {
    content: document.body?.innerText?.slice(0, 50_000) || '',
    contentType: 'unknown',
    metadata: {}
  };
}

function extractCodeContent(): ExtractedContent {
  const codeBlocks = Array.from(document.querySelectorAll('pre, code'))
    .map((node) => node.textContent || '')
    .join('\n');

  return {
    content: codeBlocks.slice(0, 50_000),
    contentType: 'code',
    metadata: {}
  };
}

function extractThreadContent(): ExtractedContent {
  const articles = Array.from(document.querySelectorAll('article'))
    .map((node) => node.textContent || '')
    .join('\n\n');

  return {
    content: articles.slice(0, 50_000),
    contentType: 'thread',
    metadata: {}
  };
}

