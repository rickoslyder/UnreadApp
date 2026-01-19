import type { Capture } from './capture';
import type { Digest } from './digest';

export type CaptureResponse =
  | {
      id: string;
      status: 'queued' | 'processing';
      message: string;
      estimatedProcessing?: string;
    }
  | {
      id: string;
      status: 'resurfaced' | 'similar';
      message: string;
      duplicate: {
        originalId: string;
        savedAt: string;
      };
    };

export type CapturesListResponse = {
  data: Capture[];
  meta: {
    page: number;
    perPage: number;
    total: number;
  };
};

export type DigestResponse = Digest;

