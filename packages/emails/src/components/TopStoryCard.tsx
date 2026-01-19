import React from 'react';
import { Section, Text, Link } from '@react-email/components';
import { colors } from '../styles';

type Props = {
  title: string;
  summary: string;
  sourceUrl: string;
};

export default function TopStoryCard({ title, summary, sourceUrl }: Props) {
  return (
    <Section
      style={{
        backgroundColor: colors.card,
        padding: '16px',
        borderRadius: '8px'
      }}
    >
      <Text style={{ color: colors.text, fontSize: '16px', fontWeight: 600 }}>
        {title}
      </Text>
      <Text style={{ color: colors.muted, fontSize: '13px' }}>{summary}</Text>
      <Link href={sourceUrl} style={{ color: colors.accent, fontSize: '12px' }}>
        Read original →
      </Link>
    </Section>
  );
}

