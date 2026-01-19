import React from 'react';
import { Section, Text, Link } from '@react-email/components';
import { colors } from '../styles';

type Props = {
  timeSavedMinutes?: number;
};

export default function Footer({ timeSavedMinutes = 0 }: Props) {
  return (
    <Section style={{ padding: '24px', backgroundColor: colors.background }}>
      <Text style={{ color: colors.muted, fontSize: '12px' }}>
        {timeSavedMinutes} minutes saved · 0 read by you
      </Text>
      <Text style={{ color: colors.muted, fontSize: '12px' }}>
        <Link href="https://app.tryunread.com" style={{ color: colors.accent }}>
          View dashboard
        </Link>{' '}
        ·{' '}
        <Link href="https://app.tryunread.com/settings" style={{ color: colors.accent }}>
          Manage preferences
        </Link>
      </Text>
    </Section>
  );
}

