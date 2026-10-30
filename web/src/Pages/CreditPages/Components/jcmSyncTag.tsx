import { useEffect, useState } from 'react';
import { Tag, Tooltip } from 'antd';
import { CheckCircleFilled, ClockCircleOutlined } from '@ant-design/icons';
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
        title={`JCM Secretariat confirmation: ${sync.jcmConfirmationRef} (${new Date(
          Number(sync.syncedAt)
        ).toLocaleString()})`}
      >
        <Tag icon={<CheckCircleFilled />} color="success">
          Confirmed (Bilateral)
        </Tag>
      </Tooltip>
    );
  }

  return (
    <Tooltip title="No 2xx confirmation from the JCM Secretariat within the retry window — Mongolia's sovereign ledger record still completed (report Section 6.1); pending manual reconciliation.">
      <Tag icon={<ClockCircleOutlined />} color="warning">
        Pending Bilateral Confirmation
      </Tag>
    </Tooltip>
  );
};

export default JcmSyncTag;
