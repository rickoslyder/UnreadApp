import { extractContent } from './dom-extractor';

let lastHovered: Element | null = null;

document.addEventListener('mousemove', (event) => {
  lastHovered = event.target as Element;
});

chrome.runtime.onMessage.addListener((message, _sender, sendResponse) => {
  if (message.type === 'EXTRACT_CONTENT') {
    const extracted = extractContent();
    sendResponse(extracted);
    return true;
  }

  if (message.type === 'EXTRACT_ELEMENT') {
    if (!lastHovered) {
      sendResponse({ content: '', contentType: 'unknown', metadata: {} });
      return true;
    }

    const text = lastHovered.textContent || '';
    sendResponse({
      content: text.slice(0, 50_000),
      contentType: 'image',
      metadata: {},
      elementHtml: lastHovered.outerHTML
    });
    return true;
  }

  return false;
});

