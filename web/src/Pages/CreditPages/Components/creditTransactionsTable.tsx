/* eslint-disable @typescript-eslint/no-explicit-any */
import { Empty, Input, message, PaginationProps, Row, Col, Table, Tag } from 'antd';
import { useEffect, useRef, useState } from 'react';
import { useConnection } from '../../../Context/ConnectionContext/connectionContext';
import { API_PATHS } from '../../../Config/apiConfig';
import { ProfileIcon } from '../../../Components/IconComponents/ProfileIcon/profile.icon';
import '../creditPageStyles.scss';
import moment from 'moment';
import { addCommSep } from '../../../Definitions/Definitions/programme.definitions';
import { CreditTransactionInterface } from '../Interfaces/creditTransaction.interface';

// Mongolia NCR demo (Phase 3.2): unfiltered credit-transaction list — the
// existing Transfers/Retirements/International Transfers tables are each
// pre-filtered to one type by their backing SQL view; this page is the
// only place all CreditTransactionTypesEnum values are visible together,
// which makes it the one screen that demonstrates §8.12.1.1 coverage.
// Copy-adapted from creditInternationalTransfersTable.tsx (own
// component, not shared/modified).
const { Search } = Input;

enum TransactionColumns {
  REFERENCE = 'reference',
  PROJECT_NAME = 'projectName',
  ORGANIZATION_NAME = 'organizationName',
  TYPE = 'type',
  SERIAL_NO = 'serialNo',
  DATE = 'date',
  CREDITS = 'credits',
  STATUS = 'status',
}

// Display labels use draft NCR Regulation §8.12.1.1's own wording for the
// transfer types, so the table reads against the regulation a Mongolian
// reviewer will have in front of them. Keyed by the persisted enum string
// value, NOT the TS key name.
//
// Upstream's three values (Issued/Transfered/Retired) keep their stored
// names for mergeability with UNDP releases and are relabelled here — this
// map is the only place that translation happens. Values are keys under
// registry:creditTables.transactionTypes.
const TYPE_LABEL_KEYS: Record<string, string> = {
  // Not a §8.12.1 transfer type — an issuance.
  Issued: 'issued',
  // §8.12.1.1.1 — дотоодын данс хоорондын шилжүүлэг
  Transfered: 'domesticInterAccountTransfer',
  // §8.12.1.1.7 — Хаалтын данс руу хийх шилжүүлэг
  Retired: 'transferToClosureAccount',
  // §8.12.1.1.2/.3 — олон улсын анхны шилжүүлэг / хүлээн авагч талын
  // бүртгэл рүү хийх шилжүүлэг (modelled as one; see the enum comment)
  InternationalTransfer: 'internationalFirstTransfer',
  // §8.12.1.1.6 — Цуцлах данс руу хийх шилжүүлэг
  VoluntaryCancellation: 'transferToCancellationAccount',
  // §8.12.1.1.4 — Парисын хэлэлцээрийн 6 дугаар зүйлийн олон улсын
  // бүртгэл рүү хийх шилжүүлэг
  Article64Transfer: 'transferToArticle6InternationalRegistry',
  // §8.12.1.1.5 — бусад олон улсын ялгарлыг бууруулах зорилгод ашиглах
  // шилжүүлэг
  OtherInternationalMitigationPurpose: 'otherInternationalMitigationPurpose',
  // §8.12.1.1.8 — Нөөц данс руу хийх шилжүүлэг
  TransferToReserveAccount: 'transferToReserveAccount',
  // §8.12.1.1.9 — Засгийн газрын данс руу хийх шилжүүлэг
  TransferToGovernmentAccount: 'transferToGovernmentAccount',
  // §8.12.1.1.10 — залруулгын шилжүүлэг
  CorrectionTransfer: 'correctionTransfer',
  // Ledger events, not §8.12.1 transfer types.
  CorrespondingAdjustmentDebit: 'correspondingAdjustmentDebit',
  CreditBlockSplit: 'creditBlockSplit',
};

// Display labels for the persisted status strings; keys under
// registry:creditTables.transactionStatus.
const STATUS_LABEL_KEYS: Record<string, string> = {
  Completed: 'completed',
  Rejected: 'rejected',
  Pending: 'pending',
  Cancelled: 'cancelled',
};

const getTypeColor = (type: string) => {
  switch (type) {
    case 'Issued':
      return 'gold';
    case 'Transfered':
      return 'cyan';
    case 'Retired':
      return 'purple';
    case 'InternationalTransfer':
      return 'blue';
    case 'VoluntaryCancellation':
      return 'magenta';
    case 'Article64Transfer':
      return 'geekblue';
    case 'OtherInternationalMitigationPurpose':
      return 'lime';
    case 'TransferToReserveAccount':
      return 'orange';
    case 'TransferToGovernmentAccount':
      return 'gold';
    case 'CorrespondingAdjustmentDebit':
      return 'volcano';
    case 'CreditBlockSplit':
      return 'default';
    case 'CorrectionTransfer':
      return 'error';
    default:
      return 'default';
  }
};

const getStatusColor = (status: string) => {
  switch (status) {
    case 'Completed':
      return 'processing';
    case 'Rejected':
      return 'orange';
    case 'Pending':
      return 'purple';
    case 'Cancelled':
      return 'error';
    default:
      return 'default';
  }
};

export const CreditTransactionsTableComponent = (props: any) => {
  const { t } = props;
  const { post } = useConnection();
  const isInitialRender = useRef(false);
  const [total, setTotal] = useState<number>();
  const [loading, setLoading] = useState<boolean>(false);
  const [tableData, setTableData] = useState<CreditTransactionInterface[]>([]);
  const [currentPage, setCurrentPage] = useState<number>(1);
  const [pageSize, setPageSize] = useState<number>(10);
  const [search, setSearch] = useState<string>();
  const [sortOrder, setSortOrder] = useState<string>();
  const [sortField, setSortField] = useState<string>();

  const getQueryData = async () => {
    setLoading(true);
    const filter: any[] = [];
    if (search && search.trim() !== '') {
      filter.push({
        key: 'projectName',
        operation: 'like',
        value: `%${search.trim()}%`,
      });
    }
    let sort: any;
    if (sortOrder && sortField) {
      sort = { key: sortField, order: sortOrder, nullFirst: false };
    } else {
      sort = { key: 'createdDate', order: 'DESC' };
    }
    try {
      const response: any = await post(API_PATHS.CREDIT_TRANSACTIONS_QUERY, {
        page: currentPage,
        size: pageSize,
        filterAnd: filter,
        sort: sort,
      });
      setTableData(response?.data ? response.data : []);
      setTotal(response.response?.data?.total ? response.response?.data?.total : 0);
      isInitialRender.current = true;
    } catch (error: any) {
      console.log('Error in getting Credit Transactions', error);
      message.open({
        type: 'error',
        content: error.message,
        duration: 3,
        style: { textAlign: 'right', marginRight: 15, marginTop: 10 },
      });
    } finally {
      setLoading(false);
    }
  };

  const columns = [
    {
      title: t('reference'),
      key: TransactionColumns.REFERENCE,
      align: 'left' as const,
      render: (item: CreditTransactionInterface) => {
        return <span style={{ marginLeft: '20px' }}>{item?.id}</span>;
      },
    },
    {
      title: t('projectName'),
      key: 'projectName',
      sorter: true,
      align: 'left' as const,
      render: (item: CreditTransactionInterface) => {
        return <span>{item?.projectName}</span>;
      },
    },
    {
      title: t('organizationName'),
      key: 'senderName',
      sorter: true,
      align: 'left' as const,
      render: (item: CreditTransactionInterface) => {
        const elements = (
          <Row>
            <ProfileIcon
              icon={item.senderLogo}
              bg={'rgba(185, 226, 244, 0.56)'}
              name={item.senderName}
            />
            <span style={{ marginTop: '6px' }}>{item.senderName}</span>
          </Row>
        );
        return <div className="org-list">{elements}</div>;
      },
    },
    {
      title: t('type'),
      key: 'type',
      sorter: true,
      align: 'center' as const,
      render: (item: CreditTransactionInterface) => {
        return (
          <Tag color={getTypeColor(item.type)}>
            {TYPE_LABEL_KEYS[item.type]
              ? t(`registry:creditTables.transactionTypes.${TYPE_LABEL_KEYS[item.type]}`)
              : item.type}
          </Tag>
        );
      },
    },
    {
      title: t('serialNo'),
      key: TransactionColumns.SERIAL_NO,
      align: 'left' as const,
      render: (item: CreditTransactionInterface) => {
        return <span>{item?.serialNumber}</span>;
      },
    },
    {
      title: t('date'),
      key: 'createdDate',
      sorter: true,
      align: 'left' as const,
      render: (item: CreditTransactionInterface) => {
        return (
          <span>
            {moment(parseInt(String(item?.createdDate))).format('YYYY-MM-DD HH:mm:ss')}
          </span>
        );
      },
    },
    {
      title: t('credits'),
      key: TransactionColumns.CREDITS,
      align: 'left' as const,
      render: (item: CreditTransactionInterface) => {
        return (
          <span style={{ marginLeft: '20px' }}>
            {addCommSep(String(item?.creditAmount))}
          </span>
        );
      },
    },
    {
      title: t('status'),
      key: 'status',
      sorter: true,
      align: 'center' as const,
      render: (item: CreditTransactionInterface) => {
        return (
          <Tag color={getStatusColor(item.status)}>
            {STATUS_LABEL_KEYS[item.status]
              ? t(`registry:creditTables.transactionStatus.${STATUS_LABEL_KEYS[item.status]}`)
              : item.status}
          </Tag>
        );
      },
    },
  ];

  const onSearch = async (value: string) => {
    setSearch(value ? value.toLowerCase() : '');
  };

  const onPaginationChange: PaginationProps['onChange'] = (page, size) => {
    setCurrentPage(page);
    setPageSize(size);
  };

  const onHandleTableChange = (page: any, sorter: any) => {
    setSortOrder(
      sorter.order === 'ascend' ? 'ASC' : sorter.order === 'descend' ? 'DESC' : undefined
    );
    setSortField(sorter.columnKey);
  };

  useEffect(() => {
    getQueryData();
    isInitialRender.current = true;
  }, []);

  useEffect(() => {
    if (isInitialRender.current) {
      getQueryData();
    }
  }, [currentPage, pageSize]);

  useEffect(() => {
    if (isInitialRender.current) {
      if (currentPage !== 1) {
        setCurrentPage(1);
      } else {
        getQueryData();
      }
    }
  }, [sortField, sortOrder, search]);

  return (
    <div className="content-card">
      <Row className="table-actions-section">
        <Col lg={{ span: 24 }} md={{ span: 24 }}>
          <div className="filter-section">
            <div className="search-bar">
              <Search
                onPressEnter={(e) => onSearch((e.target as HTMLInputElement).value)}
                placeholder={`${t('searchByNameProjectName')}`}
                allowClear
                onChange={(e) => setSearch(e.target.value)}
                style={{ width: 265 }}
              />
            </div>
          </div>
        </Col>
      </Row>
      <Row>
        <Col span={24}>
          <div className="credit-table-container">
            <Table
              dataSource={tableData.length ? tableData : []}
              columns={columns}
              className="common-table-class"
              loading={loading}
              pagination={{
                current: currentPage,
                pageSize: pageSize,
                total: total,
                showQuickJumper: true,
                showSizeChanger: true,
                onChange: onPaginationChange,
              }}
              onChange={(val: any, _: any, sorter: any) => onHandleTableChange(val, sorter)}
              locale={{
                emptyText: (
                  <Empty
                    image={Empty.PRESENTED_IMAGE_SIMPLE}
                    description={tableData.length === 0 ? t('noCreditTransactions') : null}
                  />
                ),
              }}
            />
          </div>
        </Col>
      </Row>
    </div>
  );
};
