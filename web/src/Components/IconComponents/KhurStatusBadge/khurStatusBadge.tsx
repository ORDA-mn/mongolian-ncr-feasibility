import { FC } from 'react';
import { Tag, Tooltip } from 'antd';

// Mongolia NCR demo Phase 5: KHUR legal-entity lookup result (Chapter
// 8.6.3 due-diligence check) — see docs/DEVELOPMENT_LOG.md Phase 5. Purely a display
// badge; checked once server-side at registration (KhurExchangeService),
// never editable in the UI. Modeled directly on KycStatusBadge.
export interface KhurStatusBadgeProps {
  khurStatus?: string | null;
  khurCheckedAt?: number | null;
}

export const KhurStatusBadge: FC<KhurStatusBadgeProps> = ({ khurStatus, khurCheckedAt }) => {
  if (!khurStatus) {
    return null;
  }
  const tooltip = khurCheckedAt
    ? `Checked ${new Date(Number(khurCheckedAt)).toLocaleString()}`
    : undefined;
  return (
    <Tooltip title={tooltip}>
      <Tag color={khurStatus === 'ACTIVE' ? 'success' : 'default'}>KHUR: {khurStatus}</Tag>
    </Tooltip>
  );
};

export default KhurStatusBadge;
