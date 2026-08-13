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
import './caRegisterPage.scss';

// Mongolia NCR demo: Corresponding Adjustment (CA) module mockup
// (feasibility report Section 5 / 9.4.3) — see docs/PLAN.md Phase 2/3.
// Created when a cross-border ITMO transfer request is accepted by the
// DNA — see the International Transfers page for the request/accept
// flow itself. Displays the NDC headroom register and the CA register
// table. Sign-off for PENDING_APPROVAL entries happens on the existing
// Pending Sign-offs page (reused as-is, targetType CA_ENTRY) — this page
// is read-only for the register itself, plus an Authority-only control
// to edit the headroom configuration (also the mechanism for demoing
// the ring-fence block at realistic demo credit scale — see
// docs/DEMO_GUIDE.md).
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

const partyLabel = (iso: string) => {
  switch (iso) {
    case 'JP':
      return 'Japan (JCM)';
    case 'SG':
      return 'Singapore';
    case 'CH':
      return 'Switzerland';
    default:
      return iso;
  }
};

const formatTco2e = (value?: number) =>
  value === undefined ? '-' : `${value.toLocaleString()} tCO2e`;

export const CARegisterPage = () => {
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

  const columns = [
    {
      title: 'Status',
      dataIndex: 'status',
      key: 'status',
      render: (status: string) =>
        status === 'CONFIRMED' ? (
          <Tag icon={<CheckCircleFilled />} color="success">
            Confirmed
          </Tag>
        ) : (
          <Tag icon={<ClockCircleOutlined />} color="default">
            Pending Approval
          </Tag>
        ),
    },
    { title: 'Project', dataIndex: 'projectRefId', key: 'projectRefId' },
    {
      title: 'From',
      dataIndex: 'fromCompanyName',
      key: 'fromCompanyName',
    },
    {
      title: 'Receiving Party',
      dataIndex: 'receivingPartyIso',
      key: 'receivingPartyIso',
      render: (iso: string) => partyLabel(iso),
    },
    {
      title: 'Foreign Organization',
      dataIndex: 'organizationName',
      key: 'organizationName',
    },
    {
      title: 'CA Quantity',
      dataIndex: 'caQuantityTco2e',
      key: 'caQuantityTco2e',
      render: (value: number) => formatTco2e(value),
    },
    {
      title: 'Timestamp',
      dataIndex: 'caTimestamp',
      key: 'caTimestamp',
      render: (value: number) => new Date(Number(value)).toLocaleString(),
    },
    {
      title: (
        <Space>
          CAD Trust Sync
          <Tooltip title="Cross-registry deduplication sync (report Section 5.3 / Table 9.1 DC-2). Fires automatically once a CA entry is Confirmed; a failure never reopens the entry itself — the report documents no fallback procedure for this case (Section 9.4.1 Open Risk), demoed here via the Retry Sync action.">
            <InfoCircleOutlined />
          </Tooltip>
        </Space>
      ),
      dataIndex: 'cadTrustSyncStatus',
      key: 'cadTrustSyncStatus',
      render: (syncStatus: string | undefined, record: CaEntry) => {
        if (record.status !== 'CONFIRMED') {
          return <Tag color="default">—</Tag>;
        }
        if (syncStatus === 'SYNCED') {
          return (
            <Tooltip
              title={
                record.cadTrustSyncedAt
                  ? `Synced ${new Date(Number(record.cadTrustSyncedAt)).toLocaleString()}`
                  : undefined
              }
            >
              <Tag icon={<CheckCircleFilled />} color="success">
                Synced
              </Tag>
            </Tooltip>
          );
        }
        if (syncStatus === 'FAILED') {
          return (
            <Space>
              <Tag icon={<CloseCircleFilled />} color="error">
                Failed
              </Tag>
              <Button
                size="small"
                icon={<ReloadOutlined />}
                loading={retryingId === record.caEventId}
                onClick={() => retryCadTrustSync(record.caEventId)}
              >
                Retry Sync
              </Button>
            </Space>
          );
        }
        return (
          <Tag icon={<ClockCircleOutlined />} color="default">
            Pending
          </Tag>
        );
      },
    },
  ];

  return (
    <MockupBadge label="Corresponding Adjustment" placement="start">
    <div className="content-container ca-register">
      <div className="ca-register-title-bar">
        <div className="body-title">Corresponding Adjustment Register</div>
      </div>

      <MockupBadge label="NDC Headroom">
      <Card
        size="small"
        className="ca-headroom-card"
        title={
          <Space>
            NDC Headroom
            <Tooltip title="Prototype Configuration Parameter — NDC 3.0, Government Resolution No. 91 (10 September 2025). Not a final legal value; subject to subsidiary instruments.">
              <InfoCircleOutlined />
            </Tooltip>
          </Space>
        }
        extra={
          isAuthority &&
          !editing && (
            <Space>
              <Button size="small" loading={syncing} onClick={syncFromNdcTracking}>
                Sync from NDC Tracking System
              </Button>
              <Button size="small" onClick={startEditing}>
                Edit configuration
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
                    label="NDC target (tCO2e)"
                    name="ndcTargetTco2e"
                    rules={[{ required: true }]}
                  >
                    <InputNumber style={{ width: '100%' }} min={1} />
                  </Form.Item>
                </Col>
                <Col span={12}>
                  <Form.Item
                    label="Domestic reserve ring-fence (tCO2e)"
                    name="domesticReserveRingFenceTco2e"
                    rules={[{ required: true }]}
                  >
                    <InputNumber style={{ width: '100%' }} min={1} />
                  </Form.Item>
                </Col>
              </Row>
              <Space>
                <Button type="primary" loading={saving} onClick={saveHeadroom}>
                  Save
                </Button>
                <Button onClick={() => setEditing(false)}>Cancel</Button>
              </Space>
            </Form>
          ) : (
            <>
              <Progress
                percent={usedPercent}
                success={{ percent: ringFencePercent }}
                status="normal"
                format={() => `${usedPercent.toFixed(4)}% debited`}
              />
              <Row gutter={16} className="ca-headroom-stats">
                <Col span={4}>
                  <Typography.Text type="secondary">NDC Target</Typography.Text>
                  <div>{formatTco2e(headroom.ndcTargetTco2e)}</div>
                </Col>
                <Col span={5}>
                  <Typography.Text type="secondary">Confirmed Debits</Typography.Text>
                  <div>{formatTco2e(headroom.totalCaDebitsTco2e)}</div>
                </Col>
                <Col span={5}>
                  <Typography.Text type="secondary">Pending Debits</Typography.Text>
                  <div>{formatTco2e(headroom.pendingCaDebitsTco2e)}</div>
                </Col>
                <Col span={5}>
                  <Typography.Text type="secondary">Domestic Reserve Ring-fence</Typography.Text>
                  <div>{formatTco2e(headroom.domesticReserveRingFenceTco2e)}</div>
                </Col>
                <Col span={5}>
                  <Typography.Text type="secondary">Available for Transfer</Typography.Text>
                  <div>{formatTco2e(headroom.availableForTransferTco2e)}</div>
                </Col>
              </Row>
              {headroom.lastSyncedAt && (
                <Typography.Text type="secondary" style={{ display: 'block', marginTop: 8 }}>
                  Last synced: {new Date(Number(headroom.lastSyncedAt)).toLocaleString()} · source:{' '}
                  {headroom.syncSource}
                </Typography.Text>
              )}
            </>
          )
        ) : (
          <Empty description="No headroom data" />
        )}
      </Card>
      </MockupBadge>

      <Card size="small" className="ca-register-table-card" title="CA Register">
        <Table
          rowKey="caEventId"
          loading={loading}
          columns={columns}
          dataSource={entries}
          pagination={{ pageSize: 10 }}
          locale={{ emptyText: <Empty description="No Corresponding Adjustment entries yet" /> }}
        />
      </Card>
    </div>
    </MockupBadge>
  );
};

export default CARegisterPage;
