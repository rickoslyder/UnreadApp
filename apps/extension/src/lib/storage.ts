export async function getAuthToken(): Promise<string | null> {
  return new Promise((resolve) => {
    chrome.storage.local.get(['authToken'], (result) => resolve(result.authToken || null));
  });
}

export async function setAuthToken(token: string): Promise<void> {
  return new Promise((resolve) => {
    chrome.storage.local.set({ authToken: token }, () => resolve());
  });
}

export async function getApiBase(): Promise<string> {
  return new Promise((resolve) => {
    chrome.storage.local.get(['apiBase'], (result) => {
      resolve(result.apiBase || 'https://api.tryunread.com');
    });
  });
}

export async function setApiBase(apiBase: string): Promise<void> {
  return new Promise((resolve) => {
    chrome.storage.local.set({ apiBase }, () => resolve());
  });
}

export async function getTagInput(): Promise<string> {
  return new Promise((resolve) => {
    chrome.storage.local.get(['tagInput'], (result) => resolve(result.tagInput || ''));
  });
}

export async function setTagInput(tagInput: string): Promise<void> {
  return new Promise((resolve) => {
    chrome.storage.local.set({ tagInput }, () => resolve());
  });
}

