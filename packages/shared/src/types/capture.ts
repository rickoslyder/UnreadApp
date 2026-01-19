export type Capture = {
  id: string;
  url: string;
  title?: string;
  summary?: string | null;
  summaryConfidence?: number | null;
  contentType: 'article' | 'code' | 'thread' | 'image' | 'unknown';
  tags: string[];
  processedAt?: string | null;
  createdAt: string;
};

