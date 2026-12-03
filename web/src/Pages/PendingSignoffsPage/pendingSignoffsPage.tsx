import { useEffect, useState } from 'react';
import { Button, Card, Empty, Space, Tag, Typography } from 'antd';
import { CheckCircleFilled, ClockCircleOutlined } from '@ant-design/icons';
import { useTranslation } from 'react-i18next';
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

export const PendingSignoffsPage = () => {
  const { t } = useTranslation(['registry']);
  const targetTypeLabel = (targetType: string) => {
    switch (targetType) {
      case 'CREDIT_TRANSFER':
        return t('registry:signoffs.targetTypes.creditTransfer');
      case 'VERIFICATION_ISSUE':
        return t('registry:signoffs.targetTypes.verificationIssuance');
      case 'CA_ENTRY':
        return t('registry:signoffs.targetTypes.caEntry');
      case 'INTERNATIONAL_TRANSFER':
        return t('registry:signoffs.targetTypes.internationalTransfer');
      default:
        return targetType;
    }
  };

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
      <MockupBadge label={t('registry:signoffs.title')} placement="start">
        <div className="content-container pending-signoffs">
          <div className="pending-signoffs-title-bar">
            <div className="body-title">{t('registry:signoffs.title')}</div>
          </div>
          <Empty description={t('registry:signoffs.notAuthorised')} />
        </div>
      </MockupBadge>
    );
  }

  return (
    <MockupBadge label={t('registry:signoffs.title')} placement="start">
      <div className="content-container pending-signoffs">
        <div className="pending-signoffs-title-bar">
          <div className="body-title">{t('registry:signoffs.title')}</div>
        </div>
        {gates.length === 0 && !loading && (
          <Empty description={t('registry:signoffs.empty')} />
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
                    {t('registry:signoffs.ready')}
                  </Tag>
                ) : (
                  <Tag icon={<ClockCircleOutlined />} color="default">
                    {t('registry:signoffs.awaitingSignoff')}
                  </Tag>
                )
              }
            >
              {renderPayload(gate.payload)}
              <div className="pending-signoff-status">
                <Typography.Text>
                  {t('registry:signoffs.primaryLabel')}{' '}
                  {gate.primarySigned ? (
                    <Tag color="success">{t('registry:signoffs.signed')}</Tag>
                  ) : (
                    <Tag>{t('registry:signoffs.pending')}</Tag>
                  )}
                </Typography.Text>
                <Typography.Text>
                  {t('registry:signoffs.secondaryLabel')}{' '}
                  {gate.secondarySigned ? (
                    <Tag color="success">{t('registry:signoffs.signed')}</Tag>
                  ) : (
                    <Tag>{t('registry:signoffs.pending')}</Tag>
                  )}
                </Typography.Text>
              </div>
              <Button
                type="primary"
                size="small"
                loading={signingKey === key}
                onClick={() => signoff(gate)}
              >
                {isPrimary
                  ? t('registry:signoffs.signAsPrimary')
                  : t('registry:signoffs.signAsSecondary')}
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
