import { FC, useEffect, useState } from 'react';
import { Button, Card, Space, Tag } from 'antd';
import { CheckCircleFilled, ClockCircleOutlined } from '@ant-design/icons';
import { useConnection } from '../../Context/ConnectionContext/connectionContext';
import { useUserContext } from '../../Context/UserInformationContext/userInformationContext';
import { API_PATHS } from '../../Config/apiConfig';
import { MockupBadge } from '../MockupBadge/mockupBadge';
import './dualSignoffPanel.scss';

// Mongolia NCR demo: four-tier dual-signature mockup (feasibility report
// Section 4.2) — see docs/DEVELOPMENT_LOG.md Phase 1. Gates a signoff record via the
// approvalGate endpoints; does not itself perform the real
// documentManagement/verify or creditTransactionsManagement/transfer
// call — the parent component should only enable its own approve/
// transfer action once `onReadyChange` reports true.
export type ApprovalGateTargetType =
  | 'VERIFICATION_ISSUE'
  | 'CREDIT_TRANSFER'
  | 'INTERNATIONAL_TRANSFER';

export interface DualSignoffPanelProps {
  targetType: ApprovalGateTargetType;
  targetRef: string;
  onReadyChange?: (ready: boolean) => void;
  // When provided, registers this pending action (with a display payload)
  // so it shows up on Authority-designated users' Pending Sign-offs page
  // — needed because they otherwise have no path to this component (e.g.
  // they don't own the credit block being transferred, so they can't
  // open this same modal). Safe to pass on every render; the backend
  // upserts. See docs/DEVELOPMENT_LOG.md Phase 1, "Gap resolved".
  registerPayload?: Record<string, unknown>;
}

interface GateStatus {
  primarySigned: boolean;
  secondarySigned: boolean;
  ready: boolean;
}

export const DualSignoffPanel: FC<DualSignoffPanelProps> = ({
  targetType,
  targetRef,
  onReadyChange,
  registerPayload,
}) => {
  const { post } = useConnection();
  const { userInfoState } = useUserContext();
  const [status, setStatus] = useState<GateStatus | null>(null);
  const [loading, setLoading] = useState(false);

  const fetchStatus = async () => {
    try {
      const response: any = registerPayload
        ? await post(API_PATHS.APPROVAL_GATE_REGISTER, {
            targetType,
            targetRef,
            payload: registerPayload,
          })
        : await post(API_PATHS.APPROVAL_GATE_STATUS, {
            targetType,
            targetRef,
          });
      const data = response?.data;
      if (data) {
        setStatus(data);
        onReadyChange?.(data.ready);
      }
    } catch (error) {
      // demo-only feature — a failed status check shouldn't block the page
      console.error('Failed to fetch approval gate status', error);
    }
  };

  useEffect(() => {
    fetchStatus();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [targetType, targetRef, JSON.stringify(registerPayload)]);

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
        Signed
      </Tag>
    ) : (
      <Tag icon={<ClockCircleOutlined />} color="default">
        Pending
      </Tag>
    );

  return (
    <MockupBadge label="Dual Sign-off">
      <Card size="small" className="dual-signoff-panel" title="Dual Sign-off (Registry Authority)">
        <Space direction="vertical" style={{ width: '100%' }}>
          <div className="dual-signoff-row">
            <span>Primary {signoffTag(status?.primarySigned)}</span>
            {canSignPrimary && (
              <Button size="small" type="primary" loading={loading} onClick={() => signoff('PRIMARY')}>
                Sign as Primary
              </Button>
            )}
          </div>
          <div className="dual-signoff-row">
            <span>Secondary {signoffTag(status?.secondarySigned)}</span>
            {canSignSecondary && (
              <Button size="small" type="primary" loading={loading} onClick={() => signoff('SECONDARY')}>
                Sign as Secondary
              </Button>
            )}
          </div>
          {status?.ready && (
            <Tag icon={<CheckCircleFilled />} color="success">
              Both signatures collected — action may proceed
            </Tag>
          )}
        </Space>
      </Card>
    </MockupBadge>
  );
};

export default DualSignoffPanel;
