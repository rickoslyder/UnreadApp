import React from 'react';
import { Section, Text } from '@react-email/components';
import { colors } from '../styles';

export default function Header() {
  return (
    <Section style={{ backgroundColor: colors.background, padding: '24px' }}>
      <Text style={{ color: colors.text, fontSize: '20px', fontWeight: 600 }}>
        Unread
      </Text>
      <Text style={{ color: colors.muted, fontSize: '14px' }}>
        You do not read. We do.
      </Text>
    </Section>
  );
}

