import { getApiBase, getAuthToken } from './storage';
import { syncQueue, type QueuedCapture } from '../background/sync-queue';

export type CaptureRequest = {
  url: string;
  title: string;
  content?: string;
  contentType: string;
  tags?: string[];
  urgent?: boolean;
  favicon?: string;
};

export type CaptureResponse =
  | {
      id: string;
      status: 'queued' | 'processing';
      message: string;
    }
  | {
      id: string;
      status: 'resurfaced' | 'similar';
      message: string;
      duplicate: {
        original_id: string;
        saved_at: string;
      };
    };

export async function submitCapture(capture: CaptureRequest): Promise<CaptureResponse> {
  const token = await getAuthToken();
  if (!token) {
    throw new Error('auth_required');
  }

  await syncQueue.add({
    url: capture.url,
    title: capture.title,
    content: capture.content,
    contentType: capture.contentType
  });

  const apiBase = await getApiBase();

  const response = await fetch(`${apiBase}/api/v1/captures`, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${token}`
    },
    body: JSON.stringify({
      url: capture.url,
      title: capture.title,
      content: capture.content,
      content_type: capture.contentType,
      tags: capture.tags,
      urgent: capture.urgent,
      favicon: capture.favicon
    })
  });

  if (!response.ok) {
    if (response.status === 429) {
      return { id: 'queued', status: 'queued', message: 'Queued for processing' };
    }
    throw new Error(`capture_failed_${response.status}`);
  }

  return response.json();
}

