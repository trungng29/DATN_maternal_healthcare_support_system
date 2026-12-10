import type { ComponentPropsWithRef } from 'react';
import '../../../styles/notification-inbox.css';

type NotificationBellButtonProps = ComponentPropsWithRef<'button'> & {
  unread: number;
  hasArrival?: boolean;
};

export function NotificationBellButton({ unread, hasArrival, className, ...buttonProps }: NotificationBellButtonProps) {
  const classes = ['notification-bell', hasArrival && 'has-arrival', className].filter(Boolean).join(' ');

  return (
    <button type="button" className={classes} {...buttonProps}>
      <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
        <path d="M18 8a6 6 0 0 0-12 0c0 7-3 7-3 9h18c0-2-3-2-3-9" />
        <path d="M10 21h4" />
      </svg>
      {unread > 0 && <span className="notification-bell-badge" aria-hidden="true">{unread > 99 ? '99+' : unread}</span>}
    </button>
  );
}
