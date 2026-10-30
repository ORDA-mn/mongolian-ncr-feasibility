import { FC } from 'react';
import { Tag, Tooltip } from 'antd';

// Mongolia NCR demo Phase 4.4: KYC sanctions screening result (report
// Module 1 KYC layer / §7.3 GASR legal-entity-register data source) — see
// docs/DEVELOPMENT_LOG.md Phase 4.4. Purely a display badge; screened once server-side at
// registration (KycScreeningService), never editable in the UI.
export interface KycStatusBadgeProps {
  kycStatus?: 'CLEAR' | 'FLAGGED' | null;
  kycScreenedAt?: number | null;
}

export const KycStatusBadge: FC<KycStatusBadgeProps> = ({ kycStatus, kycScreenedAt }) => {
  if (!kycStatus) {
    return null;
  }
  const tooltip = kycScreenedAt
    ? `Screened ${new Date(Number(kycScreenedAt)).toLocaleString()}`
    : undefined;
  return (
    <Tooltip title={tooltip}>
      <Tag color={kycStatus === 'FLAGGED' ? 'error' : 'success'}>
        KYC: {kycStatus === 'FLAGGED' ? 'Flagged' : 'Clear'}
      </Tag>
    </Tooltip>
  );
};

export default KycStatusBadge;
