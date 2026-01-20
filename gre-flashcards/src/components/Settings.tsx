import { useState } from 'react';
import './Settings.css';

interface SettingsProps {
  isShuffled: boolean;
  reviewMode: boolean;
  onToggleShuffle: () => void;
  onToggleReview: () => void;
  onReset: () => void;
  hasUnknown: boolean;
}

export function Settings({
  isShuffled,
  reviewMode,
  onToggleShuffle,
  onToggleReview,
  onReset,
  hasUnknown,
}: SettingsProps) {
  const [showConfirm, setShowConfirm] = useState(false);

  const handleReset = () => {
    setShowConfirm(true);
  };

  const confirmReset = () => {
    onReset();
    setShowConfirm(false);
  };

  const cancelReset = () => {
    setShowConfirm(false);
  };

  return (
    <>
      <div className="settings">
        <button
          className={`toggle-btn ${isShuffled ? 'active' : ''}`}
          onClick={onToggleShuffle}
          aria-pressed={isShuffled}
        >
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
            <path d="M16 3h5v5M4 20L21 3M21 16v5h-5M15 15l6 6M4 4l5 5" />
          </svg>
          Shuffle
        </button>
        <button
          className={`toggle-btn ${reviewMode ? 'active' : ''}`}
          onClick={onToggleReview}
          disabled={!hasUnknown && !reviewMode}
          aria-pressed={reviewMode}
        >
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
            <circle cx="12" cy="12" r="10" />
            <path d="M12 6v6l4 2" />
          </svg>
          Review Unknown
        </button>
        <button className="toggle-btn reset" onClick={handleReset}>
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
            <path d="M3 12a9 9 0 1 0 9-9 9.75 9.75 0 0 0-6.74 2.74L3 8" />
            <path d="M3 3v5h5" />
          </svg>
          Reset
        </button>
      </div>

      {showConfirm && (
        <div className="modal-overlay" onClick={cancelReset}>
          <div className="modal" onClick={(e) => e.stopPropagation()}>
            <h3>Reset Progress?</h3>
            <p>This will clear all your progress for all difficulty levels. This action cannot be undone.</p>
            <div className="modal-actions">
              <button className="modal-btn cancel" onClick={cancelReset}>
                Cancel
              </button>
              <button className="modal-btn confirm" onClick={confirmReset}>
                Reset All
              </button>
            </div>
          </div>
        </div>
      )}
    </>
  );
}
