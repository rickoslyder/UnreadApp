import { submitCapture, type CaptureRequest } from '../lib/api-client';
import { syncQueue } from './sync-queue';
import { getTagInput } from '../lib/storage';

export async function handleCapture(capture: CaptureRequest) {
  try {
    const tags = parseTags(await getTagInput());
    const response = await submitCapture({ ...capture, tags });
    const pending = await syncQueue.getPending();
    const last = pending.find((item) => item.url === capture.url);
    if (last) {
      await syncQueue.markSynced(last.id);
    }
    return response;
  } catch (error) {
    console.warn('Capture submission failed, will retry', error);
    return { id: 'queued', status: 'queued', message: 'Saved offline, will sync later' };
  }
}

export async function processQueue() {
  const pending = await syncQueue.getPending();

  for (const capture of pending) {
    try {
      const tags = parseTags(await getTagInput());
      await submitCapture({
        url: capture.url,
        title: capture.title,
        content: capture.content,
        contentType: capture.contentType,
        tags
      });
      await syncQueue.markSynced(capture.id);
    } catch (error) {
      await syncQueue.markFailed(capture.id);
    }
  }
}

function parseTags(input: string): string[] {
  return input
    .split(/\s+/)
    .map((tag) => tag.replace(/^#/, '').trim())
    .filter((tag) => tag.length > 0);
}

