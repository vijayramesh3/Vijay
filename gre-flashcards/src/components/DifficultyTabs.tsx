import type { Difficulty } from '../types';
import './DifficultyTabs.css';

interface DifficultyTabsProps {
  current: Difficulty;
  onChange: (difficulty: Difficulty) => void;
}

const difficulties: { key: Difficulty; label: string }[] = [
  { key: 'easy', label: 'Easy' },
  { key: 'medium', label: 'Medium' },
  { key: 'hard', label: 'Hard' },
];

export function DifficultyTabs({ current, onChange }: DifficultyTabsProps) {
  return (
    <div className="difficulty-tabs">
      {difficulties.map(({ key, label }) => (
        <button
          key={key}
          className={`tab ${current === key ? 'active' : ''} ${key}`}
          onClick={() => onChange(key)}
          aria-pressed={current === key}
        >
          {label}
        </button>
      ))}
    </div>
  );
}
