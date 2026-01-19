import React from 'react';
import TagInput from './TagInput';

type Props = {
  message: string;
};

export default function CaptureSuccess({ message }: Props) {
  return (
    <div className="mt-3 space-y-2">
      <div className="rounded-md bg-zinc-800 p-3">
        <div className="text-zinc-100">{message}</div>
        <div className="text-xs text-zinc-400">We'll read this so you don't.</div>
      </div>
      <TagInput />
    </div>
  );
}

