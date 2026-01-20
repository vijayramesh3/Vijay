import { useState, useEffect, useCallback, useMemo } from 'react';
import type { Word, Difficulty, AppState } from '../types';
import { initialAppState } from '../types';
import {
  loadProgress,
  saveProgress,
  clearProgress,
  markWordKnown,
  markWordUnknown,
} from '../utils/storage';
import wordsData from '../../data/gre_words.json';

const words = wordsData as Word[];

function shuffleArray<T>(array: T[]): T[] {
  const shuffled = [...array];
  for (let i = shuffled.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [shuffled[i], shuffled[j]] = [shuffled[j], shuffled[i]];
  }
  return shuffled;
}

export function useFlashcards() {
  const [state, setState] = useState<AppState>(initialAppState);
  const [currentDifficulty, setCurrentDifficulty] = useState<Difficulty>('easy');
  const [currentIndex, setCurrentIndex] = useState(0);
  const [isFlipped, setIsFlipped] = useState(false);
  const [isShuffled, setIsShuffled] = useState(false);
  const [reviewMode, setReviewMode] = useState(false);
  const [shuffledOrder, setShuffledOrder] = useState<number[]>([]);

  // Load progress on mount
  useEffect(() => {
    const loaded = loadProgress();
    setState(loaded);
  }, []);

  // Save progress whenever state changes
  useEffect(() => {
    saveProgress(state);
  }, [state]);

  // Get words for current difficulty
  const difficultyWords = useMemo(() => {
    return words.filter((w) => w.difficulty === currentDifficulty);
  }, [currentDifficulty]);

  // Get filtered words based on review mode
  const filteredWords = useMemo(() => {
    if (reviewMode) {
      const unknownIds = state[currentDifficulty].unknownIds;
      return difficultyWords.filter((w) => unknownIds.includes(w.id));
    }
    return difficultyWords;
  }, [difficultyWords, reviewMode, state, currentDifficulty]);

  // Get display order (shuffled or not)
  const displayWords = useMemo(() => {
    if (isShuffled && shuffledOrder.length > 0) {
      return shuffledOrder
        .map((id) => filteredWords.find((w) => w.id === id))
        .filter((w): w is Word => w !== undefined);
    }
    return filteredWords;
  }, [filteredWords, isShuffled, shuffledOrder]);

  // Current word
  const currentWord = displayWords[currentIndex] || null;

  // Progress stats
  const stats = useMemo(() => {
    const total = difficultyWords.length;
    const known = state[currentDifficulty].knownIds.length;
    const unknown = state[currentDifficulty].unknownIds.length;
    return { total, known, unknown };
  }, [difficultyWords, state, currentDifficulty]);

  // Reset index when difficulty or review mode changes
  useEffect(() => {
    setCurrentIndex(0);
    setIsFlipped(false);
  }, [currentDifficulty, reviewMode]);

  // Handle shuffle toggle
  const toggleShuffle = useCallback(() => {
    if (!isShuffled) {
      const shuffled = shuffleArray(filteredWords.map((w) => w.id));
      setShuffledOrder(shuffled);
    }
    setIsShuffled(!isShuffled);
    setCurrentIndex(0);
    setIsFlipped(false);
  }, [isShuffled, filteredWords]);

  // Navigation
  const goToNext = useCallback(() => {
    if (currentIndex < displayWords.length - 1) {
      setCurrentIndex((i) => i + 1);
      setIsFlipped(false);
    }
  }, [currentIndex, displayWords.length]);

  const goToPrevious = useCallback(() => {
    if (currentIndex > 0) {
      setCurrentIndex((i) => i - 1);
      setIsFlipped(false);
    }
  }, [currentIndex]);

  const flipCard = useCallback(() => {
    setIsFlipped((f) => !f);
  }, []);

  // Mark word as known
  const markKnown = useCallback(() => {
    if (currentWord) {
      setState((s) => markWordKnown(s, currentDifficulty, currentWord.id));
    }
  }, [currentWord, currentDifficulty]);

  // Mark word as unknown
  const markUnknown = useCallback(() => {
    if (currentWord) {
      setState((s) => markWordUnknown(s, currentDifficulty, currentWord.id));
    }
  }, [currentWord, currentDifficulty]);

  // Check if current word is known/unknown
  const isCurrentKnown = currentWord
    ? state[currentDifficulty].knownIds.includes(currentWord.id)
    : false;
  const isCurrentUnknown = currentWord
    ? state[currentDifficulty].unknownIds.includes(currentWord.id)
    : false;

  // Reset progress
  const resetProgress = useCallback(() => {
    clearProgress();
    setState(initialAppState);
    setCurrentIndex(0);
    setIsFlipped(false);
  }, []);

  // Change difficulty
  const changeDifficulty = useCallback((difficulty: Difficulty) => {
    setCurrentDifficulty(difficulty);
    setReviewMode(false);
    setIsShuffled(false);
    setShuffledOrder([]);
  }, []);

  // Toggle review mode
  const toggleReviewMode = useCallback(() => {
    setReviewMode((r) => !r);
    setIsShuffled(false);
    setShuffledOrder([]);
  }, []);

  return {
    // State
    currentWord,
    currentIndex,
    isFlipped,
    isShuffled,
    reviewMode,
    currentDifficulty,
    stats,
    totalCards: displayWords.length,
    isCurrentKnown,
    isCurrentUnknown,

    // Actions
    goToNext,
    goToPrevious,
    flipCard,
    markKnown,
    markUnknown,
    toggleShuffle,
    toggleReviewMode,
    changeDifficulty,
    resetProgress,
  };
}
