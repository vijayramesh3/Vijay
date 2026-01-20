import './Controls.css';

interface ControlsProps {
  onPrevious: () => void;
  onNext: () => void;
  onMarkKnown: () => void;
  onMarkUnknown: () => void;
  hasPrevious: boolean;
  hasNext: boolean;
  isCurrentKnown: boolean;
  isCurrentUnknown: boolean;
  disabled: boolean;
}

export function Controls({
  onPrevious,
  onNext,
  onMarkKnown,
  onMarkUnknown,
  hasPrevious,
  hasNext,
  isCurrentKnown,
  isCurrentUnknown,
  disabled,
}: ControlsProps) {
  return (
    <div className="controls">
      <div className="navigation">
        <button
          className="nav-btn"
          onClick={onPrevious}
          disabled={!hasPrevious || disabled}
          aria-label="Previous card"
        >
          <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
            <path d="M15 18l-6-6 6-6" />
          </svg>
        </button>
        <button
          className="nav-btn"
          onClick={onNext}
          disabled={!hasNext || disabled}
          aria-label="Next card"
        >
          <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
            <path d="M9 18l6-6-6-6" />
          </svg>
        </button>
      </div>
      <div className="marking">
        <button
          className={`mark-btn known ${isCurrentKnown ? 'active' : ''}`}
          onClick={onMarkKnown}
          disabled={disabled}
          aria-label="Mark as known"
          aria-pressed={isCurrentKnown}
        >
          <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.5">
            <path d="M20 6L9 17l-5-5" />
          </svg>
          <span>Know</span>
        </button>
        <button
          className={`mark-btn unknown ${isCurrentUnknown ? 'active' : ''}`}
          onClick={onMarkUnknown}
          disabled={disabled}
          aria-label="Mark as unknown"
          aria-pressed={isCurrentUnknown}
        >
          <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.5">
            <path d="M18 6L6 18M6 6l12 12" />
          </svg>
          <span>Don't Know</span>
        </button>
      </div>
    </div>
  );
}
