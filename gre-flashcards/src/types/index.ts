export type Difficulty = 'easy' | 'medium' | 'hard';

export interface Word {
  id: number;
  word: string;
  definition: string;
  difficulty: Difficulty;
}

export interface ProgressState {
  knownIds: number[];
  unknownIds: number[];
}

export interface AppState {
  easy: ProgressState;
  medium: ProgressState;
  hard: ProgressState;
}

export const initialProgressState: ProgressState = {
  knownIds: [],
  unknownIds: [],
};

export const initialAppState: AppState = {
  easy: { ...initialProgressState },
  medium: { ...initialProgressState },
  hard: { ...initialProgressState },
};
