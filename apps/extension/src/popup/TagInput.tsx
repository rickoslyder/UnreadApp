import React, { useEffect, useState } from 'react';
import { getTagInput, setTagInput } from '../lib/storage';

export default function TagInput() {
  const [value, setValue] = useState('');

  useEffect(() => {
    getTagInput().then(setValue);
  }, []);

  return (
    <div className="space-y-1">
      <label className="text-xs text-zinc-400">Add tags (optional)</label>
      <input
        className="w-full rounded-md border border-zinc-700 bg-zinc-900 px-2 py-1 text-xs text-white"
        placeholder="#engineering #react"
        value={value}
        onChange={(event) => {
          const next = event.target.value;
          setValue(next);
          setTagInput(next);
        }}
      />
    </div>
  );
}

