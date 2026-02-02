import { useEffect, useCallback } from 'react';
import { useFlashcards } from './hooks/useFlashcards';
import {
  Flashcard,
  DifficultyTabs,
  Progress,
  Controls,
  Settings,
  CalendarReminder,
} from './components';
import './App.css';

function App() {
  const {
    currentWord,
    currentIndex,
    isFlipped,
    isShuffled,
    reviewMode,
    currentDifficulty,
    stats,
    totalCards,
    isCurrentKnown,
    isCurrentUnknown,
    goToNext,
    goToPrevious,
    flipCard,
    markKnown,
    markUnknown,
    toggleShuffle,
    toggleReviewMode,
    changeDifficulty,
    resetProgress,
  } = useFlashcards();

  // Keyboard shortcuts
  const handleKeyDown = useCallback(
    (e: KeyboardEvent) => {
      // Ignore if user is typing in an input
      if (
        e.target instanceof HTMLInputElement ||
        e.target instanceof HTMLTextAreaElement
      ) {
        return;
      }

      switch (e.key) {
        case ' ':
          e.preventDefault();
          flipCard();
          break;
        case 'ArrowLeft':
          e.preventDefault();
          goToPrevious();
          break;
        case 'ArrowRight':
          e.preventDefault();
          goToNext();
          break;
        case '1':
          e.preventDefault();
          markKnown();
          break;
        case '2':
          e.preventDefault();
          markUnknown();
          break;
      }
    },
    [flipCard, goToNext, goToPrevious, markKnown, markUnknown]
  );

  useEffect(() => {
    window.addEventListener('keydown', handleKeyDown);
    return () => window.removeEventListener('keydown', handleKeyDown);
  }, [handleKeyDown]);

  return (
    <div className="app">
      <header className="header">
        <h1>GRE Flashcards</h1>
        <p className="subtitle">Master 500 essential vocabulary words</p>
      </header>

      <main className="main">
        <CalendarReminder />

        <DifficultyTabs current={currentDifficulty} onChange={changeDifficulty} />

        <Progress
          known={stats.known}
          unknown={stats.unknown}
          total={stats.total}
          currentIndex={currentIndex}
          totalCards={totalCards}
        />

        {reviewMode && (
          <div className="review-badge">
            Reviewing Unknown Words
          </div>
        )}

        <Flashcard
          word={currentWord}
          isFlipped={isFlipped}
          onFlip={flipCard}
        />

        <Controls
          onPrevious={goToPrevious}
          onNext={goToNext}
          onMarkKnown={markKnown}
          onMarkUnknown={markUnknown}
          hasPrevious={currentIndex > 0}
          hasNext={currentIndex < totalCards - 1}
          isCurrentKnown={isCurrentKnown}
          isCurrentUnknown={isCurrentUnknown}
          disabled={!currentWord}
        />

        <Settings
          isShuffled={isShuffled}
          reviewMode={reviewMode}
          onToggleShuffle={toggleShuffle}
          onToggleReview={toggleReviewMode}
          onReset={resetProgress}
          hasUnknown={stats.unknown > 0}
        />

        <div className="keyboard-hints">
          <span><kbd>Space</kbd> Flip</span>
          <span><kbd>←</kbd><kbd>→</kbd> Navigate</span>
          <span><kbd>1</kbd> Know</span>
          <span><kbd>2</kbd> Don't Know</span>
        </div>
      </main>
    </div>
  );
}

export default App;
