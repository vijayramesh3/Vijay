import { useState } from 'react';

const EVENT = {
  title: 'Appointment with Swish Domain',
  date: '2026-02-02',
  startTime: '12:00',
  endTime: '13:00',
  description:
    'Appointment reserved for VIJAY with Swish Domain.\n\n⚠️ $50 cancellation fee if not cancelled at least 48 hours prior.',
};

function buildGoogleCalendarUrl(): string {
  const start = '20260202T120000';
  const end = '20260202T130000';
  const params = new URLSearchParams({
    action: 'TEMPLATE',
    text: EVENT.title,
    dates: `${start}/${end}`,
    details: EVENT.description,
  });
  return `https://calendar.google.com/calendar/render?${params.toString()}`;
}

export function CalendarReminder() {
  const [dismissed, setDismissed] = useState(false);

  if (dismissed) return null;

  return (
    <div className="calendar-reminder">
      <button
        className="calendar-reminder-close"
        onClick={() => setDismissed(true)}
        aria-label="Dismiss reminder"
      >
        ×
      </button>
      <div className="calendar-reminder-icon">📅</div>
      <div className="calendar-reminder-content">
        <strong>Upcoming Appointment</strong>
        <p>
          Swish Domain &mdash; Mon, Feb 2 at 12:00 PM
        </p>
        <p className="calendar-reminder-warning">
          $50 cancellation fee if not cancelled 48 hrs prior
        </p>
      </div>
      <a
        className="calendar-reminder-btn"
        href={buildGoogleCalendarUrl()}
        target="_blank"
        rel="noopener noreferrer"
      >
        Add to Google Calendar
      </a>
    </div>
  );
}
