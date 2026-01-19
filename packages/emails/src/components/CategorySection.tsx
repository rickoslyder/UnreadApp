import React from 'react';
import { Section, Text } from '@react-email/components';
import { colors } from '../styles';
import DigestItem from './DigestItem';

type Item = {
  title: string;
  summary: string;
};

type Props = {
  name: string;
  items: Item[];
};

export default function CategorySection({ name, items }: Props) {
  return (
    <Section style={{ padding: '12px 0' }}>
      <Text style={{ color: colors.text, fontSize: '14px', fontWeight: 600 }}>
        {name.toUpperCase()} ({items.length})
      </Text>
      {items.map((item) => (
        <DigestItem key={item.title} title={item.title} summary={item.summary} />
      ))}
    </Section>
  );
}

