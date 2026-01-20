import { describe, it, expect, beforeEach } from 'vitest';
import {
  loadProgress,
  saveProgress,
  clearProgress,
  markWordKnown,
  markWordUnknown,
} from './storage';
import type { AppState } from '../types';
import { initialAppState } from '../types';

describe('localStorage persistence helpers', () => {
  beforeEach(() => {
    localStorage.clear();
  });

  describe('loadProgress', () => {
    it('returns initial state when localStorage is empty', () => {
      const result = loadProgress();
      expect(result).toEqual(initialAppState);
    });

    it('returns stored state when valid data exists', () => {
      const storedState: AppState = {
        easy: { knownIds: [1, 2, 3], unknownIds: [4, 5] },
        medium: { knownIds: [10], unknownIds: [11, 12] },
        hard: { knownIds: [], unknownIds: [20] },
      };
      localStorage.setItem('gre-flashcards-progress', JSON.stringify(storedState));

      const result = loadProgress();
      expect(result).toEqual(storedState);
    });

    it('returns initial state when stored data is invalid JSON', () => {
      localStorage.setItem('gre-flashcards-progress', 'invalid json');
      const result = loadProgress();
      expect(result).toEqual(initialAppState);
    });

    it('returns initial state when stored data has wrong structure', () => {
      localStorage.setItem('gre-flashcards-progress', JSON.stringify({ foo: 'bar' }));
      const result = loadProgress();
      expect(result).toEqual(initialAppState);
    });
  });

  describe('saveProgress', () => {
    it('saves state to localStorage', () => {
      const state: AppState = {
        easy: { knownIds: [1, 2], unknownIds: [3] },
        medium: { knownIds: [], unknownIds: [] },
        hard: { knownIds: [100], unknownIds: [] },
      };

      saveProgress(state);

      const stored = localStorage.getItem('gre-flashcards-progress');
      expect(stored).toBeTruthy();
      expect(JSON.parse(stored!)).toEqual(state);
    });
  });

  describe('clearProgress', () => {
    it('removes progress from localStorage', () => {
      localStorage.setItem('gre-flashcards-progress', JSON.stringify(initialAppState));
      clearProgress();
      expect(localStorage.getItem('gre-flashcards-progress')).toBeNull();
    });
  });
});

describe('marking known/unknown updates counts correctly', () => {
  describe('markWordKnown', () => {
    it('adds word to known list when not already present', () => {
      const state: AppState = {
        easy: { knownIds: [1], unknownIds: [] },
        medium: { knownIds: [], unknownIds: [] },
        hard: { knownIds: [], unknownIds: [] },
      };

      const result = markWordKnown(state, 'easy', 2);

      expect(result.easy.knownIds).toContain(1);
      expect(result.easy.knownIds).toContain(2);
      expect(result.easy.knownIds).toHaveLength(2);
    });

    it('does not duplicate word if already known', () => {
      const state: AppState = {
        easy: { knownIds: [1, 2], unknownIds: [] },
        medium: { knownIds: [], unknownIds: [] },
        hard: { knownIds: [], unknownIds: [] },
      };

      const result = markWordKnown(state, 'easy', 1);

      expect(result.easy.knownIds).toHaveLength(2);
      expect(result.easy.knownIds).toEqual([1, 2]);
    });

    it('removes word from unknown list when marking as known', () => {
      const state: AppState = {
        easy: { knownIds: [], unknownIds: [5, 10, 15] },
        medium: { knownIds: [], unknownIds: [] },
        hard: { knownIds: [], unknownIds: [] },
      };

      const result = markWordKnown(state, 'easy', 10);

      expect(result.easy.knownIds).toContain(10);
      expect(result.easy.unknownIds).not.toContain(10);
      expect(result.easy.unknownIds).toHaveLength(2);
    });

    it('does not affect other difficulty levels', () => {
      const state: AppState = {
        easy: { knownIds: [1], unknownIds: [2] },
        medium: { knownIds: [100], unknownIds: [200] },
        hard: { knownIds: [300], unknownIds: [400] },
      };

      const result = markWordKnown(state, 'easy', 2);

      expect(result.medium).toEqual(state.medium);
      expect(result.hard).toEqual(state.hard);
    });
  });

  describe('markWordUnknown', () => {
    it('adds word to unknown list when not already present', () => {
      const state: AppState = {
        easy: { knownIds: [], unknownIds: [1] },
        medium: { knownIds: [], unknownIds: [] },
        hard: { knownIds: [], unknownIds: [] },
      };

      const result = markWordUnknown(state, 'easy', 2);

      expect(result.easy.unknownIds).toContain(1);
      expect(result.easy.unknownIds).toContain(2);
      expect(result.easy.unknownIds).toHaveLength(2);
    });

    it('does not duplicate word if already unknown', () => {
      const state: AppState = {
        easy: { knownIds: [], unknownIds: [1, 2] },
        medium: { knownIds: [], unknownIds: [] },
        hard: { knownIds: [], unknownIds: [] },
      };

      const result = markWordUnknown(state, 'easy', 1);

      expect(result.easy.unknownIds).toHaveLength(2);
      expect(result.easy.unknownIds).toEqual([1, 2]);
    });

    it('removes word from known list when marking as unknown', () => {
      const state: AppState = {
        easy: { knownIds: [5, 10, 15], unknownIds: [] },
        medium: { knownIds: [], unknownIds: [] },
        hard: { knownIds: [], unknownIds: [] },
      };

      const result = markWordUnknown(state, 'easy', 10);

      expect(result.easy.unknownIds).toContain(10);
      expect(result.easy.knownIds).not.toContain(10);
      expect(result.easy.knownIds).toHaveLength(2);
    });

    it('does not affect other difficulty levels', () => {
      const state: AppState = {
        easy: { knownIds: [1], unknownIds: [2] },
        medium: { knownIds: [100], unknownIds: [200] },
        hard: { knownIds: [300], unknownIds: [400] },
      };

      const result = markWordUnknown(state, 'medium', 100);

      expect(result.easy).toEqual(state.easy);
      expect(result.hard).toEqual(state.hard);
    });
  });

  describe('known and unknown counts', () => {
    it('correctly tracks count after multiple mark operations', () => {
      let state: AppState = initialAppState;

      // Mark some as known
      state = markWordKnown(state, 'easy', 1);
      state = markWordKnown(state, 'easy', 2);
      state = markWordKnown(state, 'easy', 3);

      expect(state.easy.knownIds).toHaveLength(3);
      expect(state.easy.unknownIds).toHaveLength(0);

      // Mark some as unknown
      state = markWordUnknown(state, 'easy', 4);
      state = markWordUnknown(state, 'easy', 5);

      expect(state.easy.knownIds).toHaveLength(3);
      expect(state.easy.unknownIds).toHaveLength(2);

      // Change known to unknown
      state = markWordUnknown(state, 'easy', 1);

      expect(state.easy.knownIds).toHaveLength(2);
      expect(state.easy.unknownIds).toHaveLength(3);
      expect(state.easy.knownIds).toEqual([2, 3]);
      expect(state.easy.unknownIds).toEqual([4, 5, 1]);
    });
  });
});
