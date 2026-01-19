export type User = {
  id: string;
  email: string;
  plan: 'trial' | 'free' | 'pro' | 'team';
  digestTime: string;
  timezone: string;
};

