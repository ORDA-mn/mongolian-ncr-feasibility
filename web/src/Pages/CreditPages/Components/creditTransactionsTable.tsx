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
// only place all 10 CreditTransactionTypesEnum values are visible
// together. Copy-adapted from creditInternationalTransfersTable.tsx (own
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

const TYPE_LABELS: Record<string, string> = {
  Issued: 'Issued',
  Transfered: 'Domestic Transfer',
  Retired: 'Retired',
  InternationalTransfer: 'International Transfer',
  VoluntaryCancellation: 'Voluntary Cancellation',
  Article64Transfer: 'Article 6.4 Transfer',
  VoluntaryMarketTransfer: 'Voluntary Market Transfer',
  CorrespondingAdjustmentDebit: 'Corresponding Adjustment Debit',
  CreditBlockSplit: 'Credit Block Split',
  Reversal: 'Reversal',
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
    case 'VoluntaryMarketTransfer':
      return 'lime';
    case 'CorrespondingAdjustmentDebit':
      return 'volcano';
    case 'CreditBlockSplit':
      return 'default';
    case 'Reversal':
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
            {TYPE_LABELS[item.type] || item.type}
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
        return <Tag color={getStatusColor(item.status)}>{item.status}</Tag>;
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
              // eslint-disable-next-line no-unused-vars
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
