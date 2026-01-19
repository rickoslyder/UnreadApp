import React from 'react';

export default function LoginPrompt() {
  return (
    <div className="p-4 text-sm text-white">
      <h1 className="text-lg font-semibold">Unread</h1>
      <p className="mt-2 text-zinc-300">Sign in to start capturing.</p>
      <a
        className="mt-3 inline-flex rounded-md bg-indigo-500 px-3 py-2 text-xs text-white"
        href="https://app.tryunread.com/login"
        target="_blank"
        rel="noreferrer"
      >
        Open login
      </a>
    </div>
  );
}

