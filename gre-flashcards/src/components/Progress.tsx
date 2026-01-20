import './Progress.css';

interface ProgressProps {
  known: number;
  unknown: number;
  total: number;
  currentIndex: number;
  totalCards: number;
}

export function Progress({ known, unknown, total, currentIndex, totalCards }: ProgressProps) {
  const progressPercent = total > 0 ? ((known / total) * 100).toFixed(0) : 0;

  return (
    <div className="progress">
      <div className="progress-bar-container">
        <div
          className="progress-bar"
          style={{ width: `${progressPercent}%` }}
          aria-valuenow={Number(progressPercent)}
          aria-valuemin={0}
          aria-valuemax={100}
          role="progressbar"
        />
      </div>
      <div className="progress-stats">
        <div className="stat">
          <span className="stat-value known">{known}</span>
          <span className="stat-label">Known</span>
        </div>
        <div className="stat">
          <span className="stat-value unknown">{unknown}</span>
          <span className="stat-label">Unknown</span>
        </div>
        <div className="stat">
          <span className="stat-value total">{total}</span>
          <span className="stat-label">Total</span>
        </div>
      </div>
      <div className="card-counter">
        Card {totalCards > 0 ? currentIndex + 1 : 0} of {totalCards}
      </div>
    </div>
  );
}
