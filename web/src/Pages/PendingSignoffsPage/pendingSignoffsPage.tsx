import { useEffect, useState } from 'react';
import { Button, Card, Empty, Space, Tag, Typography } from 'antd';
import { CheckCircleFilled, ClockCircleOutlined } from '@ant-design/icons';
import { useConnection } from '../../Context/ConnectionContext/connectionContext';
import { useUserContext } from '../../Context/UserInformationContext/userInformationContext';
import { API_PATHS } from '../../Config/apiConfig';
import { MockupBadge } from '../../Components/MockupBadge/mockupBadge';
import './pendingSignoffsPage.scss';

// Mongolia NCR demo: lets an AUTHORITY_PRIMARY/AUTHORITY_SECONDARY user act
// on a pending dual-signature gate directly, without needing to be the
// initiator of the underlying record (e.g. the credit-transfer modal is
// only reachable by the PD who owns the block). See docs/DEVELOPMENT_LOG.md Phase 1
// follow-up and DualSignoffPanel.
interface PendingGate {
  targetType: string;
  targetRef: string;
  payload?: Record<string, unknown>;
  primarySigned: boolean;
  secondarySigned: boolean;
  ready: boolean;
}

const targetTypeLabel = (targetType: string) => {
  switch (targetType) {
    case 'CREDIT_TRANSFER':
      return 'Credit Transfer';
    case 'VERIFICATION_ISSUE':
      return 'Verification Issuance';
    case 'CA_ENTRY':
      return 'Corresponding Adjustment Entry';
    case 'INTERNATIONAL_TRANSFER':
      return 'International Transfer';
    default:
      return targetType;
  }
};

export const PendingSignoffsPage = () => {
  const { post } = useConnection();
  const { userInfoState } = useUserContext();
  const [gates, setGates] = useState<PendingGate[]>([]);
  const [loading, setLoading] = useState(false);
  const [signingKey, setSigningKey] = useState<string | null>(null);

  const isPrimary = userInfoState?.designation === 'AUTHORITY_PRIMARY';
  const isSecondary = userInfoState?.designation === 'AUTHORITY_SECONDARY';

  const fetchPending = async () => {
    setLoading(true);
    try {
      const response: any = await post(API_PATHS.APPROVAL_GATE_PENDING, {});
      setGates(response?.data ?? []);
    } catch (error) {
      console.error('Failed to fetch pending sign-offs', error);
    }
    setLoading(false);
  };

  useEffect(() => {
    fetchPending();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const signoff = async (gate: PendingGate) => {
    const key = `${gate.targetType}:${gate.targetRef}`;
    setSigningKey(key);
    try {
      await post(API_PATHS.APPROVAL_GATE_SIGNOFF, {
        targetType: gate.targetType,
        targetRef: gate.targetRef,
        signoffRole: isPrimary ? 'PRIMARY' : 'SECONDARY',
      });
      await fetchPending();
    } catch (error) {
      console.error('Signoff failed', error);
    }
    setSigningKey(null);
  };

  const renderPayload = (payload?: Record<string, unknown>) => {
    if (!payload) {
      return null;
    }
    return (
      <div className="pending-signoff-payload">
        {/* Keys starting with "_" are for the initiator's form, not display. */}
        {Object.entries(payload)
          .filter(([key]) => !key.startsWith('_'))
          .map(([key, value]) => (
            <div key={key} className="pending-signoff-payload-row">
              <span className="pending-signoff-payload-key">{key}</span>
              <span className="pending-signoff-payload-value">
                {value === undefined || value === null || value === ''
                  ? '-'
                  : String(value)}
              </span>
            </div>
          ))}
      </div>
    );
  };

  if (!isPrimary && !isSecondary) {
    return (
      <MockupBadge label="Pending Sign-offs" placement="start">
        <div className="content-container pending-signoffs">
          <div className="pending-signoffs-title-bar">
            <div className="body-title">Pending Sign-offs</div>
          </div>
          <Empty description="Only Registry Authority (Primary/Secondary) users can view pending sign-offs" />
        </div>
      </MockupBadge>
    );
  }

  return (
    <MockupBadge label="Pending Sign-offs" placement="start">
      <div className="content-container pending-signoffs">
        <div className="pending-signoffs-title-bar">
          <div className="body-title">Pending Sign-offs</div>
        </div>
        {gates.length === 0 && !loading && (
          <Empty description="No pending sign-offs" />
        )}
        <Space direction="vertical" style={{ width: '100%' }} size="middle">
          {gates.map((gate) => {
          const key = `${gate.targetType}:${gate.targetRef}`;
          return (
            <Card
              key={key}
              size="small"
              // A transfer request's ref is "<blockId>:<request>"; show the block.
              title={`${targetTypeLabel(gate.targetType)} #${gate.targetRef.split(':')[0]}`}
              extra={
                gate.ready ? (
                  <Tag icon={<CheckCircleFilled />} color="success">
                    Ready
                  </Tag>
                ) : (
                  <Tag icon={<ClockCircleOutlined />} color="default">
                    Awaiting Sign-off
                  </Tag>
                )
              }
            >
              {renderPayload(gate.payload)}
              <div className="pending-signoff-status">
                <Typography.Text>
                  Primary:{' '}
                  {gate.primarySigned ? (
                    <Tag color="success">Signed</Tag>
                  ) : (
                    <Tag>Pending</Tag>
                  )}
                </Typography.Text>
                <Typography.Text>
                  Secondary:{' '}
                  {gate.secondarySigned ? (
                    <Tag color="success">Signed</Tag>
                  ) : (
                    <Tag>Pending</Tag>
                  )}
                </Typography.Text>
              </div>
              <Button
                type="primary"
                size="small"
                loading={signingKey === key}
                onClick={() => signoff(gate)}
              >
                Sign as {isPrimary ? 'Primary' : 'Secondary'}
              </Button>
            </Card>
          );
        })}
        </Space>
      </div>
    </MockupBadge>
  );
};

export default PendingSignoffsPage;
