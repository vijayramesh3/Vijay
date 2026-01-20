import type { Word } from '../types';
import './Flashcard.css';

interface FlashcardProps {
  word: Word | null;
  isFlipped: boolean;
  onFlip: () => void;
}

export function Flashcard({ word, isFlipped, onFlip }: FlashcardProps) {
  if (!word) {
    return (
      <div className="flashcard-container">
        <div className="flashcard empty">
          <div className="flashcard-content">
            <p>No cards available</p>
          </div>
        </div>
      </div>
    );
  }

  return (
    <div className="flashcard-container" onClick={onFlip}>
      <div className={`flashcard ${isFlipped ? 'flipped' : ''}`}>
        <div className="flashcard-front">
          <div className="flashcard-content">
            <span className="word">{word.word}</span>
            <span className="hint">Tap to reveal definition</span>
          </div>
        </div>
        <div className="flashcard-back">
          <div className="flashcard-content">
            <span className="word-small">{word.word}</span>
            <span className="definition">{word.definition}</span>
          </div>
        </div>
      </div>
    </div>
  );
}
