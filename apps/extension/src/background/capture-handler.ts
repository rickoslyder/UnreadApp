import { submitCapture, type CaptureRequest } from '../lib/api-client';
import { syncQueue } from './sync-queue';

export async function handleCapture(capture: CaptureRequest) {
  try {
    const response = await submitCapture(capture);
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
      await submitCapture({
        url: capture.url,
        title: capture.title,
        content: capture.content,
        contentType: capture.contentType
      });
      await syncQueue.markSynced(capture.id);
    } catch (error) {
      await syncQueue.markFailed(capture.id);
    }
  }
}

