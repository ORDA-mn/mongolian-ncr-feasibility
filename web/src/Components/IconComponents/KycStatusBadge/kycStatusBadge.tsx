import { FC } from 'react';
import { Tag, Tooltip } from 'antd';
import { useTranslation } from 'react-i18next';

// Mongolia NCR demo Phase 4.4: KYC sanctions screening result (report
// Module 1 KYC layer / §7.3 GASR legal-entity-register data source) — see
// docs/DEVELOPMENT_LOG.md Phase 4.4. Purely a display badge; screened once server-side at
// registration (KycScreeningService), never editable in the UI.
export interface KycStatusBadgeProps {
  kycStatus?: 'CLEAR' | 'FLAGGED' | null;
  kycScreenedAt?: number | null;
}

export const KycStatusBadge: FC<KycStatusBadgeProps> = ({ kycStatus, kycScreenedAt }) => {
  const { t } = useTranslation(['registry']);
  if (!kycStatus) {
    return null;
  }
  const tooltip = kycScreenedAt
    ? t('registry:badges.kyc.screenedOn', {
        date: new Date(Number(kycScreenedAt)).toLocaleString(),
        interpolation: { escapeValue: false },
      })
    : undefined;
  return (
    <Tooltip title={tooltip}>
      <Tag color={kycStatus === 'FLAGGED' ? 'error' : 'success'}>
        {kycStatus === 'FLAGGED'
          ? t('registry:badges.kyc.flagged')
          : t('registry:badges.kyc.clear')}
      </Tag>
    </Tooltip>
  );
};

export default KycStatusBadge;
