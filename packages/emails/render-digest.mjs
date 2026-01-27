#!/usr/bin/env node

import { render } from "@react-email/render";
import React from "react";
import { DigestEmail } from "./dist/index.js";

// Reads JSON on stdin:
// {
//   "date": "2026-01-27",
//   "headline": "...",
//   "topStory": {"title":"","summary":"","sourceUrl":""},
//   "groups": [{"name":"...","items":[{"title":"","summary":"","sourceUrl":""}]}],
//   "timeSavedMinutes": 47,
//   "trackingPixelUrl": "https://.../t/o/<token>"
// }

const chunks = [];
for await (const chunk of process.stdin) chunks.push(chunk);
const input = Buffer.concat(chunks).toString("utf8").trim();

if (!input) {
  console.error("Expected JSON on stdin");
  process.exit(2);
}

let payload;
try {
  payload = JSON.parse(input);
} catch (e) {
  console.error("Invalid JSON payload", e);
  process.exit(2);
}

const html = render(
  React.createElement(DigestEmail, {
    date: payload.date,
    headline: payload.headline,
    topStory: payload.topStory,
    groups: payload.groups,
    timeSavedMinutes: payload.timeSavedMinutes,
  }),
  {
    pretty: false,
  }
);

// Inject tracking pixel if provided (keeps email template clean)
let out = html;
if (payload.trackingPixelUrl) {
  out = out.replace(
    /<\/body>/i,
    `<img src="${payload.trackingPixelUrl}" width="1" height="1" alt="" /></body>`
  );
}

process.stdout.write(out);
