import type { AppState } from '../types';
import { initialAppState } from '../types';

const STORAGE_KEY = 'gre-flashcards-progress';

export function loadProgress(): AppState {
  try {
    const stored = localStorage.getItem(STORAGE_KEY);
    if (!stored) {
      return initialAppState;
    }
    const parsed = JSON.parse(stored);
    // Validate structure
    if (
      parsed &&
      typeof parsed === 'object' &&
      parsed.easy &&
      parsed.medium &&
      parsed.hard
    ) {
      return {
        easy: {
          knownIds: Array.isArray(parsed.easy.knownIds) ? parsed.easy.knownIds : [],
          unknownIds: Array.isArray(parsed.easy.unknownIds) ? parsed.easy.unknownIds : [],
        },
        medium: {
          knownIds: Array.isArray(parsed.medium.knownIds) ? parsed.medium.knownIds : [],
          unknownIds: Array.isArray(parsed.medium.unknownIds) ? parsed.medium.unknownIds : [],
        },
        hard: {
          knownIds: Array.isArray(parsed.hard.knownIds) ? parsed.hard.knownIds : [],
          unknownIds: Array.isArray(parsed.hard.unknownIds) ? parsed.hard.unknownIds : [],
        },
      };
    }
    return initialAppState;
  } catch {
    return initialAppState;
  }
}

export function saveProgress(state: AppState): void {
  try {
    localStorage.setItem(STORAGE_KEY, JSON.stringify(state));
  } catch {
    console.error('Failed to save progress to localStorage');
  }
}

export function clearProgress(): void {
  try {
    localStorage.removeItem(STORAGE_KEY);
  } catch {
    console.error('Failed to clear progress from localStorage');
  }
}

export function markWordKnown(
  state: AppState,
  difficulty: keyof AppState,
  wordId: number
): AppState {
  const difficultyState = state[difficulty];
  const newKnownIds = difficultyState.knownIds.includes(wordId)
    ? difficultyState.knownIds
    : [...difficultyState.knownIds, wordId];
  const newUnknownIds = difficultyState.unknownIds.filter((id) => id !== wordId);

  return {
    ...state,
    [difficulty]: {
      knownIds: newKnownIds,
      unknownIds: newUnknownIds,
    },
  };
}

export function markWordUnknown(
  state: AppState,
  difficulty: keyof AppState,
  wordId: number
): AppState {
  const difficultyState = state[difficulty];
  const newUnknownIds = difficultyState.unknownIds.includes(wordId)
    ? difficultyState.unknownIds
    : [...difficultyState.unknownIds, wordId];
  const newKnownIds = difficultyState.knownIds.filter((id) => id !== wordId);

  return {
    ...state,
    [difficulty]: {
      knownIds: newKnownIds,
      unknownIds: newUnknownIds,
    },
  };
}
