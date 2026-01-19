export type ContentType = 'article' | 'code' | 'thread' | 'image' | 'unknown';

const codeHosts = ['github.com', 'gist.github.com', 'gitlab.com', 'stackoverflow.com'];
const threadHosts = ['twitter.com', 'x.com', 'reddit.com', 'news.ycombinator.com'];

export function detectContentType(): ContentType {
  const host = window.location.hostname;

  if (codeHosts.some((domain) => host.includes(domain))) {
    return 'code';
  }

  if (threadHosts.some((domain) => host.includes(domain))) {
    return 'thread';
  }

  return 'article';
}

