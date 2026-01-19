import React, { useState } from 'react';

export default function TagInput() {
  const [value, setValue] = useState('');

  return (
    <div className="space-y-1">
      <label className="text-xs text-zinc-400">Add tags (optional)</label>
      <input
        className="w-full rounded-md border border-zinc-700 bg-zinc-900 px-2 py-1 text-xs text-white"
        placeholder="#engineering #react"
        value={value}
        onChange={(event) => setValue(event.target.value)}
      />
    </div>
  );
}

