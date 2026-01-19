export type DigestItem = {
  captureId: string;
  title: string;
  summary: string;
  confidence: number;
  sourceUrl: string;
  readingTimeSaved: string;
};

export type DigestGroup = {
  name: string;
  items: DigestItem[];
};

export type Digest = {
  id: string;
  date: string;
  headline: string;
  groups: DigestGroup[];
  stats: {
    totalItems: number;
    itemsReadByYou: number;
    timeSavedMinutes: number;
  };
};

