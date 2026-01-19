import React from 'react';
import { Html, Head, Preview, Body, Section, Text } from '@react-email/components';
import Header from '../components/Header';
import Footer from '../components/Footer';
import TopStoryCard from '../components/TopStoryCard';
import CategorySection from '../components/CategorySection';
import { colors } from '../styles';

type DigestGroup = {
  name: string;
  items: Array<{ title: string; summary: string; sourceUrl: string }>;
};

type Props = {
  date: string;
  headline: string;
  topStory: { title: string; summary: string; sourceUrl: string };
  groups: DigestGroup[];
  timeSavedMinutes: number;
};

export default function DigestEmail({
  date,
  headline,
  topStory,
  groups,
  timeSavedMinutes
}: Props) {
  return (
    <Html>
      <Head />
      <Preview>{headline}</Preview>
      <Body style={{ backgroundColor: colors.background, color: colors.text }}>
        <Header />
        <Section style={{ padding: '0 24px' }}>
          <Text style={{ color: colors.muted, fontSize: '12px' }}>{date}</Text>
          <Text style={{ color: colors.text, fontSize: '16px', fontWeight: 600 }}>
            {headline}
          </Text>
          <TopStoryCard
            title={topStory.title}
            summary={topStory.summary}
            sourceUrl={topStory.sourceUrl}
          />
          {groups.map((group) => (
            <CategorySection
              key={group.name}
              name={group.name}
              items={group.items.map((item) => ({
                title: item.title,
                summary: item.summary
              }))}
            />
          ))}
        </Section>
        <Footer timeSavedMinutes={timeSavedMinutes} />
      </Body>
    </Html>
  );
}

