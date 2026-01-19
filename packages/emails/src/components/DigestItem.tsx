import React from 'react';
import { Text } from '@react-email/components';
import { colors } from '../styles';

type Props = {
  title: string;
  summary: string;
};

export default function DigestItem({ title, summary }: Props) {
  return (
    <>
      <Text style={{ color: colors.text, fontSize: '14px', marginBottom: '4px' }}>
        • {title}
      </Text>
      <Text style={{ color: colors.muted, fontSize: '12px', marginTop: 0 }}>
        {summary}
      </Text>
    </>
  );
}

