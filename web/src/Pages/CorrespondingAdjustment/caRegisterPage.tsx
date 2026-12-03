import { useEffect, useState } from 'react';
import {
  Button,
  Card,
  Col,
  Empty,
  Form,
  InputNumber,
  Progress,
  Row,
  Space,
  Table,
  Tag,
  Tooltip,
  Typography,
} from 'antd';
import {
  CheckCircleFilled,
  ClockCircleOutlined,
  CloseCircleFilled,
  InfoCircleOutlined,
  ReloadOutlined,
} from '@ant-design/icons';
import { useConnection } from '../../Context/ConnectionContext/connectionContext';
import { useUserContext } from '../../Context/UserInformationContext/userInformationContext';
import { API_PATHS } from '../../Config/apiConfig';
import { MockupBadge } from '../../Components/MockupBadge/mockupBadge';
import { useTranslation } from 'react-i18next';
import type { TFunction } from 'i18next';
import './caRegisterPage.scss';

// Mongolia NCR demo: Corresponding Adjustment (CA) module mockup
// (feasibility report Section 5 / 9.4.3) — see docs/DEVELOPMENT_LOG.md Phase 2/3.
// Created when a cross-border ITMO transfer request is accepted by the
// DNA — see the International Transfers page for the request/accept
// flow itself. Displays the NDC headroom register and the CA register
// table. Sign-off for PENDING_APPROVAL entries happens on the existing
// Pending Sign-offs page (reused as-is, targetType CA_ENTRY) — this page
// is read-only for the register itself, plus an Authority-only control
// to edit the headroom configuration (also the mechanism for demoing
// the ring-fence block at realistic demo credit scale — see
// docs/DEMO_GUIDE.md).
//
// ---------------------------------------------------------------------------
// Multi-registry "Synchronisation" column — REAL vs MOCKED
// ---------------------------------------------------------------------------
// Added after stakeholder review of the demo asked, of the corresponding-
// adjustment step: "please add all the other
// registries of bilateral countries including Switzerland, Singapore through
// CAD Trust, and Korea. Also, include the UNFCCC system review and double
// check process."
//
// Exactly ONE of the four synchronisation tags is real:
//   * CAD Trust      — REAL. Driven by CaEntry.cadTrustSyncStatus from the
//                      backend (PENDING | SYNCED | FAILED), including the
//                      Retry Sync action, which calls the retry endpoint.
//   * Partner registry (Japan/JCM, Singapore, Switzerland, Rep. of Korea)
//   * UNFCCC Article 6 review / double-check
//   * NDC inventory
//                    — MOCKED. Presentational only. CaEntry carries no field
//                      for any of them and there is no integration behind
//                      them; their state is derived on the client from the
//                      entry's own lifecycle (status + cadTrustSyncStatus) so
//                      that it can never contradict what the register knows.
//
// Deliberately, no mocked tag ever claims a step has been completed by a third
// party: the strongest mocked states are "Notified" (we pushed, no
// acknowledgement modelled) and "Debited" (this platform's own headroom
// debit). Nothing renders "Confirmed" for a step the platform cannot support.
// The whole page is already wrapped in a MockupBadge, and the register card
// carries its own badge so the simulated nature is visible on the page too.
interface CaEntry {
  caEventId: string;
  projectRefId: string;
  projectName?: string;
  creditBlockId: string;
  caQuantityTco2e: number;
  caDirection: string;
  receivingPartyIso: string;
  fromCompanyName?: string;
  organizationName?: string;
  status: 'PENDING_APPROVAL' | 'CONFIRMED';
  caTimestamp: number;
  cadTrustSyncStatus?: 'PENDING' | 'SYNCED' | 'FAILED';
  cadTrustSyncedAt?: number;
}

interface Headroom {
  periodId: string;
  ndcTargetTco2e: number;
  domesticReserveRingFenceTco2e: number;
  totalCaDebitsTco2e: number;
  pendingCaDebitsTco2e: number;
  remainingHeadroomTco2e: number;
  availableForTransferTco2e: number;
  lastUpdatedTimestamp: number;
  lastSyncedAt?: number;
  syncSource?: string;
}

// Kept in step with BILATERAL_PARTNERS in
// Pages/CreditPages/Components/internationalTransferRequestModal.tsx - the two
// lists are separate and a party added to one but not the other shows as a bare
// ISO code here. Stakeholder review asked for the other bilateral partners so the
// registry does not read as Japan-only.
const PARTY_KEYS: Record<string, string> = {
  JP: 'japan',
  SG: 'singapore',
  CH: 'switzerland',
  KR: 'korea',
};
const partyLabel = (t: TFunction, iso: string) =>
  PARTY_KEYS[iso] ? t(`registry:ca.party.${PARTY_KEYS[iso]}`) : iso;

// Compact form of partyLabel() for the synchronisation tags, where the full
// label ("Singapore (via CAD Trust)") would wrap. Derived from partyLabel so
// the ISO mapping stays in one place; the full label is still shown in the
// Receiving Party column of the same row.
const shortPartyLabel = (t: TFunction, iso: string) =>
  partyLabel(t, iso).replace(/\s*\(.*\)$/, '');

interface MockSyncStep {
  key: string;
  label: string;
  state: string;
  color: string;
  tooltip: string;
}

// MOCKED — see the real-vs-mocked note at the top of this file. No CaEntry
// field or backend integration backs any of these; the state is derived from
// the entry's own lifecycle purely so the demo shows an honest, mixed
// picture rather than an all-green row.
const mockSyncSteps = (t: TFunction, entry: CaEntry): MockSyncStep[] => {
  const confirmed = entry.status === 'CONFIRMED';
  const cadTrustSynced = entry.cadTrustSyncStatus === 'SYNCED';

  return [
    {
      key: 'partnerRegistry',
      label: shortPartyLabel(t, entry.receivingPartyIso),
      state: confirmed
        ? cadTrustSynced
          ? t('registry:ca.sync.notified')
          : t('registry:ca.sync.queued')
        : t('registry:ca.sync.notStarted'),
      color: confirmed && cadTrustSynced ? 'processing' : 'default',
      tooltip: t('registry:ca.sync.partnerTooltip', {
        party: partyLabel(t, entry.receivingPartyIso),
      }),
    },
    {
      key: 'unfcccReview',
      label: t('registry:ca.sync.unfcccLabel'),
      state: confirmed ? t('registry:ca.sync.awaitingReview') : t('registry:ca.sync.notStarted'),
      color: 'default',
      tooltip: t('registry:ca.sync.unfcccTooltip'),
    },
    {
      key: 'ndcInventory',
      label: t('registry:ca.sync.ndcLabel'),
      state: confirmed ? t('registry:ca.sync.debited') : t('registry:ca.sync.provisional'),
      color: confirmed ? 'success' : 'default',
      tooltip: t('registry:ca.sync.ndcTooltip'),
    },
  ];
};

const formatTco2e = (value?: number) =>
  value === undefined ? '-' : `${value.toLocaleString()} tCO2e`;

export const CARegisterPage = () => {
  const { t } = useTranslation(['registry']);
  const { post } = useConnection();
  const { userInfoState } = useUserContext();
  const [entries, setEntries] = useState<CaEntry[]>([]);
  const [headroom, setHeadroom] = useState<Headroom | null>(null);
  const [loading, setLoading] = useState(false);
  const [editing, setEditing] = useState(false);
  const [saving, setSaving] = useState(false);
  const [retryingId, setRetryingId] = useState<string | null>(null);
  const [syncing, setSyncing] = useState(false);
  const [form] = Form.useForm();

  const isAuthority =
    userInfoState?.designation === 'AUTHORITY_PRIMARY' ||
    userInfoState?.designation === 'AUTHORITY_SECONDARY';

  const fetchData = async () => {
    setLoading(true);
    try {
      const [registerResponse, headroomResponse]: any[] = await Promise.all([
        post(API_PATHS.CA_REGISTER, {}),
        post(API_PATHS.CA_HEADROOM, {}),
      ]);
      setEntries(registerResponse?.data ?? []);
      setHeadroom(headroomResponse?.data ?? null);
    } catch (error) {
      console.error('Failed to fetch CA register/headroom', error);
    }
    setLoading(false);
  };

  useEffect(() => {
    fetchData();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const startEditing = () => {
    form.setFieldsValue({
      ndcTargetTco2e: headroom?.ndcTargetTco2e,
      domesticReserveRingFenceTco2e: headroom?.domesticReserveRingFenceTco2e,
    });
    setEditing(true);
  };

  const saveHeadroom = async () => {
    try {
      const values = await form.validateFields();
      setSaving(true);
      const response: any = await post(API_PATHS.CA_HEADROOM_UPDATE, values);
      setHeadroom(response?.data ?? null);
      setEditing(false);
    } catch (error) {
      console.error('Failed to update NDC headroom configuration', error);
    }
    setSaving(false);
  };

  const syncFromNdcTracking = async () => {
    setSyncing(true);
    try {
      const response: any = await post(API_PATHS.CA_HEADROOM_SYNC_NDC, {});
      setHeadroom(response?.data ?? null);
    } catch (error) {
      console.error('Failed to sync from NDC tracking system', error);
    }
    setSyncing(false);
  };

  const retryCadTrustSync = async (caEventId: string) => {
    setRetryingId(caEventId);
    try {
      await post(`${API_PATHS.CA_RETRY_CADTRUST_SYNC}/${caEventId}/retryCadTrustSync`, {});
      await fetchData();
    } catch (error) {
      console.error('Failed to retry CAD Trust sync', error);
    }
    setRetryingId(null);
  };

  const usedPercent = headroom
    ? Math.min(
        100,
        (headroom.totalCaDebitsTco2e / headroom.ndcTargetTco2e) * 100
      )
    : 0;
  const ringFencePercent = headroom
    ? Math.min(
        100,
        (headroom.domesticReserveRingFenceTco2e / headroom.ndcTargetTco2e) * 100
      )
    : 0;

  // REAL — driven by record.cadTrustSyncStatus, including the retry action.
  const renderCadTrustTag = (record: CaEntry) => {
    const syncStatus = record.cadTrustSyncStatus;
    if (record.status !== 'CONFIRMED') {
      return <Tag color="default">{t('registry:ca.cadTrust.none')}</Tag>;
    }
    if (syncStatus === 'SYNCED') {
      return (
        <Tooltip
          title={
            record.cadTrustSyncedAt
              ? t('registry:ca.cadTrust.syncedAt', {
                  date: new Date(Number(record.cadTrustSyncedAt)).toLocaleString(),
                })
              : undefined
          }
        >
          <Tag icon={<CheckCircleFilled />} color="success">
            {t('registry:ca.cadTrust.synced')}
          </Tag>
        </Tooltip>
      );
    }
    if (syncStatus === 'FAILED') {
      return (
        <span className="ca-sync-retry">
          <Tag icon={<CloseCircleFilled />} color="error">
            {t('registry:ca.cadTrust.failed')}
          </Tag>
          <Button
            size="small"
            icon={<ReloadOutlined />}
            loading={retryingId === record.caEventId}
            onClick={() => retryCadTrustSync(record.caEventId)}
          >
            {t('registry:ca.cadTrust.retry')}
          </Button>
        </span>
      );
    }
    return (
      <Tag icon={<ClockCircleOutlined />} color="default">
        {t('registry:ca.cadTrust.pending')}
      </Tag>
    );
  };

  const columns = [
    {
      title: t('registry:ca.col.status'),
      dataIndex: 'status',
      key: 'status',
      render: (status: string) =>
        status === 'CONFIRMED' ? (
          <Tag icon={<CheckCircleFilled />} color="success">
            {t('registry:ca.status.confirmed')}
          </Tag>
        ) : (
          <Tag icon={<ClockCircleOutlined />} color="default">
            {t('registry:ca.status.pendingApproval')}
          </Tag>
        ),
    },
    { title: t('registry:ca.col.project'), dataIndex: 'projectRefId', key: 'projectRefId' },
    {
      title: t('registry:ca.col.from'),
      dataIndex: 'fromCompanyName',
      key: 'fromCompanyName',
    },
    {
      title: t('registry:ca.col.receivingParty'),
      dataIndex: 'receivingPartyIso',
      key: 'receivingPartyIso',
      render: (iso: string) => partyLabel(t, iso),
    },
    {
      title: t('registry:ca.col.foreignOrganization'),
      dataIndex: 'organizationName',
      key: 'organizationName',
    },
    {
      title: t('registry:ca.col.caQuantity'),
      dataIndex: 'caQuantityTco2e',
      key: 'caQuantityTco2e',
      render: (value: number) => formatTco2e(value),
    },
    {
      title: t('registry:ca.col.timestamp'),
      dataIndex: 'caTimestamp',
      key: 'caTimestamp',
      render: (value: number) => new Date(Number(value)).toLocaleString(),
    },
    {
      title: (
        <Space>
          {t('registry:ca.col.synchronisation')}
          <Tooltip title={t('registry:ca.col.synchronisationTooltip')}>
            <InfoCircleOutlined />
          </Tooltip>
        </Space>
      ),
      key: 'synchronisation',
      width: 360,
      render: (_value: unknown, record: CaEntry) => (
        <div className="ca-sync-cell">
          {renderCadTrustTag(record)}
          {mockSyncSteps(t, record).map((step) => (
            <Tooltip key={step.key} title={step.tooltip}>
              <Tag color={step.color}>
                {step.label} · {step.state}
              </Tag>
            </Tooltip>
          ))}
        </div>
      ),
    },
  ];

  return (
    <MockupBadge label={t('registry:ca.badge.page')} placement="start">
    <div className="content-container ca-register">
      <div className="ca-register-title-bar">
        <div className="body-title">{t('registry:ca.title')}</div>
      </div>

      <MockupBadge label={t('registry:ca.headroom.title')}>
      <Card
        size="small"
        className="ca-headroom-card"
        title={
          <Space>
            {t('registry:ca.headroom.title')}
            <Tooltip title={t('registry:ca.headroom.tooltip')}>
              <InfoCircleOutlined />
            </Tooltip>
          </Space>
        }
        extra={
          isAuthority &&
          !editing && (
            <Space>
              <Button size="small" loading={syncing} onClick={syncFromNdcTracking}>
                {t('registry:ca.headroom.syncFromNdc')}
              </Button>
              <Button size="small" onClick={startEditing}>
                {t('registry:ca.headroom.edit')}
              </Button>
            </Space>
          )
        }
      >
        {headroom ? (
          editing ? (
            <Form form={form} layout="vertical">
              <Row gutter={16}>
                <Col span={12}>
                  <Form.Item
                    label={t('registry:ca.headroom.ndcTargetInput')}
                    name="ndcTargetTco2e"
                    rules={[{ required: true }]}
                  >
                    <InputNumber style={{ width: '100%' }} min={1} />
                  </Form.Item>
                </Col>
                <Col span={12}>
                  <Form.Item
                    label={t('registry:ca.headroom.ringFenceInput')}
                    name="domesticReserveRingFenceTco2e"
                    rules={[{ required: true }]}
                  >
                    <InputNumber style={{ width: '100%' }} min={1} />
                  </Form.Item>
                </Col>
              </Row>
              <Space>
                <Button type="primary" loading={saving} onClick={saveHeadroom}>
                  {t('registry:ca.headroom.save')}
                </Button>
                <Button onClick={() => setEditing(false)}>{t('registry:ca.headroom.cancel')}</Button>
              </Space>
            </Form>
          ) : (
            <>
              <Progress
                percent={usedPercent}
                success={{ percent: ringFencePercent }}
                status="normal"
                format={() => t('registry:ca.headroom.debitedPercent', { percent: usedPercent.toFixed(4) })}
              />
              <Row gutter={16} className="ca-headroom-stats">
                <Col span={4}>
                  <Typography.Text type="secondary">{t('registry:ca.headroom.ndcTarget')}</Typography.Text>
                  <div>{formatTco2e(headroom.ndcTargetTco2e)}</div>
                </Col>
                <Col span={5}>
                  <Typography.Text type="secondary">{t('registry:ca.headroom.confirmedDebits')}</Typography.Text>
                  <div>{formatTco2e(headroom.totalCaDebitsTco2e)}</div>
                </Col>
                <Col span={5}>
                  <Typography.Text type="secondary">{t('registry:ca.headroom.pendingDebits')}</Typography.Text>
                  <div>{formatTco2e(headroom.pendingCaDebitsTco2e)}</div>
                </Col>
                <Col span={5}>
                  <Typography.Text type="secondary">{t('registry:ca.headroom.ringFence')}</Typography.Text>
                  <div>{formatTco2e(headroom.domesticReserveRingFenceTco2e)}</div>
                </Col>
                <Col span={5}>
                  <Typography.Text type="secondary">{t('registry:ca.headroom.available')}</Typography.Text>
                  <div>{formatTco2e(headroom.availableForTransferTco2e)}</div>
                </Col>
              </Row>
              {headroom.lastSyncedAt && (
                <Typography.Text type="secondary" style={{ display: 'block', marginTop: 8 }}>
                  {t('registry:ca.headroom.lastSynced', {
                    date: new Date(Number(headroom.lastSyncedAt)).toLocaleString(),
                    source: headroom.syncSource,
                  })}
                </Typography.Text>
              )}
            </>
          )
        ) : (
          <Empty description={t('registry:ca.headroom.empty')} />
        )}
      </Card>
      </MockupBadge>

      {/* Badge marks the Synchronisation column: only CAD Trust is a live
          integration, the partner registry / UNFCCC review / NDC inventory
          tags are simulated for the demo. */}
      <MockupBadge label={t('registry:ca.badge.sync')}>
      <Card size="small" className="ca-register-table-card" title={t('registry:ca.registerTitle')}>
        <Table
          rowKey="caEventId"
          loading={loading}
          columns={columns}
          dataSource={entries}
          pagination={{ pageSize: 10 }}
          locale={{ emptyText: <Empty description={t('registry:ca.registerEmpty')} /> }}
        />
      </Card>
      </MockupBadge>
    </div>
    </MockupBadge>
  );
};

export default CARegisterPage;
