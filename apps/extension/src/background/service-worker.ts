import { handleCapture, processQueue } from './capture-handler';

chrome.runtime.onInstalled.addListener(() => {
  chrome.alarms.create('sync-captures', { periodInMinutes: 15 });
});

chrome.alarms.onAlarm.addListener((alarm) => {
  if (alarm.name === 'sync-captures') {
    processQueue();
  }
});

chrome.commands.onCommand.addListener(async (command) => {
  if (command !== 'capture') return;
  const [tab] = await chrome.tabs.query({ active: true, currentWindow: true });
  if (!tab?.id || !tab.url) return;

  try {
    await chrome.scripting.executeScript({
      target: { tabId: tab.id },
      files: ['content/content-script.js']
    });

    const response = await chrome.tabs.sendMessage(tab.id, { type: 'EXTRACT_CONTENT' });

    await handleCapture({
      url: tab.url,
      title: tab.title || '',
      content: response.content,
      contentType: response.contentType,
      favicon: tab.favIconUrl || ''
    });
  } catch (error) {
    console.error('Capture failed', error);
  }
});

