import { useCallback, useEffect, useState } from 'react';
import { Popover } from 'antd';
import { useAuthSession } from '../../../app/AuthSessionProvider';
import { subscribeToRealtimeStream } from '../../../services/realtimeStream';
import { NotificationBellButton } from '../../../shared/components/notifications/NotificationBellButton';
import { useReceptionCaseWork, type Item } from './ReceptionCaseWork';
import '../../../styles/reception-work.css';

export function ReceptionWorkBell({ onOpenCase = () => undefined }: { onOpenCase?: (item: Item) => void }) {
  const { stream } = useAuthSession();
  const [open, setOpen] = useState(false);
  const [arrival, setArrival] = useState(0);
  const onArrival = useCallback(() => setArrival(n => n + 1), []);
  const cases = useReceptionCaseWork(onArrival, item => { setOpen(false); onOpenCase(item); });
  useEffect(() => {
    if (!stream) return;
    const signal = (category: string) => window.dispatchEvent(new CustomEvent('reception-work-changed', { detail: category }));
    return subscribeToRealtimeStream({ url: '/api/notifications/reception/work-stream', streamFn: stream,
      onEvent: event => signal((event as unknown as { category?: string }).category ?? 'all'),
      onStatusChange: status => { if (status === 'CONNECTED') signal('all'); } });
  }, [stream]);
  return <>
    <span className="reception-reviews-sr" aria-live="polite">{arrival > 0 ? 'Có thông tin tiếp nhận mới.' : ''}</span>
    <Popover
      trigger="click"
      open={open}
      onOpenChange={setOpen}
      content={cases.panel}
      placement="bottomRight"
      align={{ overflow: { adjustX: true, adjustY: true, shiftX: true } }}
    >
      <NotificationBellButton
        key={arrival}
        unread={cases.unread}
        hasArrival={arrival > 0}
        aria-label={`Công việc tiếp nhận, ${cases.unread} chưa đọc`}
        aria-expanded={open}
      />
    </Popover>
  </>;
}
