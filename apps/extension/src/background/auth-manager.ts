export async function getAuthToken(): Promise<string | null> {
  return new Promise((resolve) => {
    chrome.storage.local.get(['authToken'], (result) => {
      resolve(result.authToken || null);
    });
  });
}

export async function setAuthToken(token: string | null): Promise<void> {
  return new Promise((resolve) => {
    if (token) {
      chrome.storage.local.set({ authToken: token }, () => resolve());
    } else {
      chrome.storage.local.remove(['authToken'], () => resolve());
    }
  });
}

