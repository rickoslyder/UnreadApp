export type QueuedCapture = {
  id: string;
  url: string;
  title: string;
  content?: string;
  contentType: string;
  capturedAt: string;
  syncStatus: 'pending' | 'synced' | 'failed';
};

const DB_NAME = 'unread';
const STORE = 'captures';

function openDb(): Promise<IDBDatabase> {
  return new Promise((resolve, reject) => {
    const request = indexedDB.open(DB_NAME, 1);
    request.onupgradeneeded = () => {
      const db = request.result;
      if (!db.objectStoreNames.contains(STORE)) {
        db.createObjectStore(STORE, { keyPath: 'id' });
      }
    };
    request.onsuccess = () => resolve(request.result);
    request.onerror = () => reject(request.error);
  });
}

async function withStore<T>(
  mode: IDBTransactionMode,
  fn: (store: IDBObjectStore) => IDBRequest
): Promise<T> {
  const db = await openDb();
  return new Promise((resolve, reject) => {
    const tx = db.transaction(STORE, mode);
    const store = tx.objectStore(STORE);
    const request = fn(store);
    request.onsuccess = () => resolve(request.result as T);
    request.onerror = () => reject(request.error);
  });
}

export const syncQueue = {
  async add(capture: Omit<QueuedCapture, 'id' | 'capturedAt' | 'syncStatus'>) {
    const record: QueuedCapture = {
      id: crypto.randomUUID(),
      capturedAt: new Date().toISOString(),
      syncStatus: 'pending',
      ...capture
    };
    await withStore('readwrite', (store) => store.add(record));
    return record;
  },

  async getPending() {
    const all = await withStore<QueuedCapture[]>('readonly', (store) => store.getAll());
    return all.filter((item) => item.syncStatus !== 'synced');
  },

  async markSynced(id: string) {
    const record = await withStore<QueuedCapture>('readonly', (store) => store.get(id));
    if (!record) return;
    await withStore('readwrite', (store) => store.put({ ...record, syncStatus: 'synced' }));
  },

  async markFailed(id: string) {
    const record = await withStore<QueuedCapture>('readonly', (store) => store.get(id));
    if (!record) return;
    await withStore('readwrite', (store) => store.put({ ...record, syncStatus: 'failed' }));
  }
};

