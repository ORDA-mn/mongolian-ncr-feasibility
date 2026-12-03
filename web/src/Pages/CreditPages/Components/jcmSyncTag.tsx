import { useEffect, useState } from 'react';
import { Tag, Tooltip } from 'antd';
import { CheckCircleFilled, ClockCircleOutlined } from '@ant-design/icons';
import { useTranslation } from 'react-i18next';
import { useConnection } from '../../../Context/ConnectionContext/connectionContext';
import { API_PATHS } from '../../../Config/apiConfig';

// Mongolia NCR demo Phase 4.2: JCM/JCMA bilateral sync status for a
// completed international transfer (report Section 6 — the "ITMO
// Transfer Record" flow). Only COMPLETED transactions have a sync record
// (written synchronously during Accept — see jcm-api.service.ts), so
// PENDING/REJECTED/CANCELLED rows render nothing.
interface JcmSyncRecord {
  status: 'CONFIRMED' | 'PENDING_BILATERAL_CONFIRMATION';
  jcmConfirmationRef?: string;
  syncedAt: number;
}

export const JcmSyncTag = ({
  transactionId,
  status,
}: {
  transactionId: string;
  status: string;
}) => {
  const { t } = useTranslation(['registry']);
  const { post } = useConnection();
  const [sync, setSync] = useState<JcmSyncRecord | null>(null);

  useEffect(() => {
    if (status !== 'Completed') {
      return;
    }
    let cancelled = false;
    post(API_PATHS.INTERNATIONAL_TRANSFER_JCM_SYNC_STATUS, { transactionId })
      .then((response: any) => {
        if (!cancelled) {
          setSync(response?.data ?? null);
        }
      })
      .catch(() => undefined);
    return () => {
      cancelled = true;
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [transactionId, status]);

  if (!sync) {
    return null;
  }

  if (sync.status === 'CONFIRMED') {
    return (
      <Tooltip
        title={t('registry:badges.jcmSync.confirmedTooltip', {
          ref: sync.jcmConfirmationRef,
          date: new Date(Number(sync.syncedAt)).toLocaleString(),
          interpolation: { escapeValue: false },
        })}
      >
        <Tag icon={<CheckCircleFilled />} color="success">
          {t('registry:badges.jcmSync.confirmed')}
        </Tag>
      </Tooltip>
    );
  }

  return (
    <Tooltip title={t('registry:badges.jcmSync.pendingTooltip')}>
      <Tag icon={<ClockCircleOutlined />} color="warning">
        {t('registry:badges.jcmSync.pending')}
      </Tag>
    </Tooltip>
  );
};

export default JcmSyncTag;
