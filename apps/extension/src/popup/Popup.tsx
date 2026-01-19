import React, { useEffect, useState } from 'react';
import LoginPrompt from './LoginPrompt';
import CaptureSuccess from './CaptureSuccess';
import { getAuthToken } from '../lib/storage';

export default function Popup() {
  const [isAuthenticated, setIsAuthenticated] = useState(false);
  const [captureMessage] = useState<string | null>(null);

  useEffect(() => {
    getAuthToken().then((token) => setIsAuthenticated(Boolean(token)));
  }, []);

  if (!isAuthenticated) {
    return <LoginPrompt />;
  }

  return (
    <div className="p-4 text-sm text-white">
      <h1 className="text-lg font-semibold">Unread</h1>
      {captureMessage ? (
        <CaptureSuccess message={captureMessage} />
      ) : (
        <p className="text-zinc-300">Press ⌘+Shift+S to capture.</p>
      )}
    </div>
  );
}

