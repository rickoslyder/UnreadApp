import React, { useEffect, useState } from 'react';
import { createRoot } from 'react-dom/client';
import { getApiBase, setApiBase } from '../lib/storage';
import './styles.css';

function Options() {
  const [apiBase, setApiBaseState] = useState('https://api.tryunread.com');

  useEffect(() => {
    getApiBase().then(setApiBaseState);
  }, []);

  return (
    <div className="p-6 text-sm text-white">
      <h1 className="text-lg font-semibold">Unread Extension Settings</h1>
      <label className="mt-4 block text-xs text-zinc-400">API base URL</label>
      <input
        className="mt-1 w-full rounded-md border border-zinc-700 bg-zinc-900 px-3 py-2 text-sm"
        value={apiBase}
        onChange={(event) => {
          const next = event.target.value;
          setApiBaseState(next);
          setApiBase(next);
        }}
      />
      <p className="mt-2 text-xs text-zinc-500">
        Update if you are using a self-hosted API.
      </p>
    </div>
  );
}

const root = document.getElementById('root');
if (root) {
  createRoot(root).render(<Options />);
}

