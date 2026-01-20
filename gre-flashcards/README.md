# GRE Flashcards

A clean, fast flashcard web app for studying the top 500 GRE vocabulary words, organized by difficulty level.

## Features

- **500 GRE Words** - Curated vocabulary list divided into Easy, Medium, and Hard sections
- **Interactive Flashcards** - Smooth flip animation to reveal definitions
- **Progress Tracking** - Track known vs. unknown words with localStorage persistence
- **Review Mode** - Focus on words you've marked as unknown
- **Shuffle Mode** - Randomize card order for better retention
- **Keyboard Shortcuts** - Full keyboard navigation support
- **Dark Mode** - Automatically follows system theme preference
- **Mobile-First** - Optimized for touch devices and iPhone

## Getting Started

### Prerequisites

- Node.js 18+
- npm or yarn

### Installation

```bash
# Clone the repository
git clone <repo-url>
cd gre-flashcards

# Install dependencies
npm install

# Start development server
npm run dev
```

The app will be available at `http://localhost:5173`

### Build for Production

```bash
npm run build
```

The built files will be in the `dist` directory, ready for static hosting.

### Run Tests

```bash
# Run tests in watch mode
npm test

# Run tests once
npm run test:run
```

## Usage

### Keyboard Shortcuts

| Key | Action |
|-----|--------|
| `Space` | Flip card |
| `←` | Previous card |
| `→` | Next card |
| `1` | Mark as "Know" |
| `2` | Mark as "Don't Know" |

### Controls

- **Difficulty Tabs** - Switch between Easy, Medium, and Hard word sets
- **Know / Don't Know** - Mark your familiarity with each word
- **Shuffle** - Toggle random card order
- **Review Unknown** - Only show words you've marked as unknown
- **Reset** - Clear all progress (with confirmation)

## Project Structure

```
gre-flashcards/
├── data/
│   └── gre_words.json      # 500 GRE vocabulary words
├── src/
│   ├── components/         # React UI components
│   │   ├── Controls.tsx    # Navigation and marking buttons
│   │   ├── DifficultyTabs.tsx
│   │   ├── Flashcard.tsx   # Flip card with animation
│   │   ├── Progress.tsx    # Progress statistics
│   │   └── Settings.tsx    # Mode toggles and reset
│   ├── hooks/
│   │   └── useFlashcards.ts # Main state management hook
│   ├── types/
│   │   └── index.ts        # TypeScript type definitions
│   ├── utils/
│   │   ├── storage.ts      # localStorage helpers
│   │   └── storage.test.ts # Unit tests
│   ├── test/
│   │   └── setup.ts        # Test configuration
│   ├── App.tsx             # Main application component
│   ├── App.css
│   ├── index.css           # Global styles with CSS variables
│   └── main.tsx            # Entry point
├── index.html
├── package.json
├── tsconfig.json
└── vite.config.ts
```

## Tech Stack

- **React 19** - UI library
- **TypeScript** - Type safety
- **Vite** - Build tool and dev server
- **Vitest** - Unit testing
- **CSS Variables** - Theming (light/dark mode)

## Data Format

Each word in `data/gre_words.json` follows this structure:

```json
{
  "id": 1,
  "word": "Aberration",
  "definition": "A departure from what is normal or expected",
  "difficulty": "medium"
}
```

## License

MIT
