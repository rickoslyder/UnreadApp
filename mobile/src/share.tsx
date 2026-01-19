export type SharePayload = {
  url: string;
  title?: string;
  content?: string;
};

export function captureFromShareSheet(payload: SharePayload) {
  // Placeholder for React Native share extension logic.
  console.log('Share sheet payload', payload);
}

