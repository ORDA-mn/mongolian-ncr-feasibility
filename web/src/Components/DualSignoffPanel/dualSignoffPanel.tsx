import { FC, useEffect, useState } from 'react';
import { Button, Card, Space, Tag } from 'antd';
import { CheckCircleFilled, ClockCircleOutlined } from '@ant-design/icons';
import { useConnection } from '../../Context/ConnectionContext/connectionContext';
import { useUserContext } from '../../Context/UserInformationContext/userInformationContext';
import { API_PATHS } from '../../Config/apiConfig';
import { MockupBadge } from '../MockupBadge/mockupBadge';
import { useTranslation } from 'react-i18next';
import './dualSignoffPanel.scss';

// Mongolia NCR demo: four-tier dual-signature mockup (feasibility report
// Section 4.2) — see docs/DEVELOPMENT_LOG.md Phase 1. Gates a signoff record via the
// approvalGate endpoints; does not itself perform the real
// documentManagement/verify or creditTransactionsManagement/transfer
// call — the parent component should only enable its own approve/
// transfer action once `onReadyChange` reports true. It only reads the
// gate; the initiator registers the request itself (see creditActionModal's
// "Request sign-off"), which puts it on the Pending Sign-offs page.
export type ApprovalGateTargetType =
  | 'VERIFICATION_ISSUE'
  | 'CREDIT_TRANSFER'
  | 'INTERNATIONAL_TRANSFER';

export interface DualSignoffPanelProps {
  targetType: ApprovalGateTargetType;
  // Absent when there's nothing to sign yet: both rows show Pending.
  targetRef?: string;
  onReadyChange?: (ready: boolean) => void;
  // Reports the whole gate, including the payload the request was
  // registered with (absent if nobody has requested sign-off yet).
  onStatusChange?: (status: GateStatus) => void;
}

export interface GateStatus {
  targetRef?: string;
  payload?: Record<string, unknown>;
  primarySigned: boolean;
  secondarySigned: boolean;
  ready: boolean;
}

export const DualSignoffPanel: FC<DualSignoffPanelProps> = ({
  targetType,
  targetRef,
  onReadyChange,
  onStatusChange,
}) => {
  const { t } = useTranslation(['registry']);
  const { post } = useConnection();
  const { userInfoState } = useUserContext();
  const [status, setStatus] = useState<GateStatus | null>(null);
  const [loading, setLoading] = useState(false);

  const fetchStatus = async () => {
    if (!targetRef) {
      setStatus(null);
      return;
    }
    try {
      const response: any = await post(API_PATHS.APPROVAL_GATE_STATUS, {
        targetType,
        targetRef,
      });
      const data = response?.data;
      if (data) {
        setStatus(data);
        onReadyChange?.(data.ready);
        onStatusChange?.(data);
      }
    } catch (error) {
      // demo-only feature — a failed status check shouldn't block the page
      console.error('Failed to fetch approval gate status', error);
    }
  };

  useEffect(() => {
    fetchStatus();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [targetType, targetRef]);

  const signoff = async (signoffRole: 'PRIMARY' | 'SECONDARY') => {
    setLoading(true);
    try {
      const response: any = await post(API_PATHS.APPROVAL_GATE_SIGNOFF, {
        targetType,
        targetRef,
        signoffRole,
      });
      const data = response?.data;
      if (data) {
        setStatus(data);
        onReadyChange?.(data.ready);
        onStatusChange?.(data);
      }
    } catch (error) {
      console.error('Signoff failed', error);
    }
    setLoading(false);
  };

  const canSignPrimary =
    userInfoState?.designation === 'AUTHORITY_PRIMARY' && !status?.primarySigned;
  const canSignSecondary =
    userInfoState?.designation === 'AUTHORITY_SECONDARY' && !status?.secondarySigned;

  const signoffTag = (signed?: boolean) =>
    signed ? (
      <Tag icon={<CheckCircleFilled />} color="success">
        {t('registry:signoff.signed')}
      </Tag>
    ) : (
      <Tag icon={<ClockCircleOutlined />} color="default">
        {t('registry:signoff.pending')}
      </Tag>
    );

  return (
    <MockupBadge label={t('registry:signoff.badge')}>
      <Card size="small" className="dual-signoff-panel" title={t('registry:signoff.title')}>
        <Space direction="vertical" style={{ width: '100%' }}>
          <div className="dual-signoff-row">
            <span>{t('registry:signoff.primary')} {signoffTag(status?.primarySigned)}</span>
            {canSignPrimary && (
              <Button size="small" type="primary" loading={loading} onClick={() => signoff('PRIMARY')}>
                {t('registry:signoff.signPrimary')}
              </Button>
            )}
          </div>
          <div className="dual-signoff-row">
            <span>{t('registry:signoff.secondary')} {signoffTag(status?.secondarySigned)}</span>
            {canSignSecondary && (
              <Button size="small" type="primary" loading={loading} onClick={() => signoff('SECONDARY')}>
                {t('registry:signoff.signSecondary')}
              </Button>
            )}
          </div>
          {status?.ready && (
            <Tag icon={<CheckCircleFilled />} color="success">
              {t('registry:signoff.ready')}
            </Tag>
          )}
        </Space>
      </Card>
    </MockupBadge>
  );
};

export default DualSignoffPanel;
