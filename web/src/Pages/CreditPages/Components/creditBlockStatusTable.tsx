/* eslint-disable @typescript-eslint/no-explicit-any */
import { Empty, Input, message, PaginationProps, Row, Col, Table, Tag } from 'antd';
import { useEffect, useRef, useState } from 'react';
import { useConnection } from '../../../Context/ConnectionContext/connectionContext';
import { API_PATHS } from '../../../Config/apiConfig';
import '../creditPageStyles.scss';
import { addCommSep } from '../../../Definitions/Definitions/programme.definitions';
import { CreditBlockStatusInterface } from '../Interfaces/creditBlockStatus.interface';

// Mongolia NCR demo (Phase 3.3): read-only credit-block lifecycle list —
// no existing page lists individual credit blocks (the other credit
// tables list CreditTransactionsEntity rows via filtered views). New
// surface, no existing page modified. Copy-adapted from
// creditTransactionsTable.tsx's shape.
const { Search } = Input;

// Values are keys under registry:creditTables.lifecycle.
const LIFECYCLE_LABEL_KEYS: Record<string, string> = {
  ISSUED: 'issued',
  HELD: 'held',
  SPLIT: 'split',
  TRANSFERRED: 'transferred',
  RETIREMENT_REQUESTED: 'retirementRequested',
  RETIREMENT_APPROVED: 'retirementApproved',
  RETIREMENT_REJECTED: 'retirementRejected',
  RETIREMENT_CANCELLED: 'retirementCancelled',
  RETIRED: 'retired',
  INTERNATIONAL_TRANSFER_REQUESTED: 'internationalTransferRequested',
  INTERNATIONAL_TRANSFER_APPROVED: 'internationalTransferApproved',
  INTERNATIONAL_TRANSFER_REJECTED: 'internationalTransferRejected',
  INTERNATIONAL_TRANSFER_CANCELLED: 'internationalTransferCancelled',
  INTERNATIONALLY_TRANSFERRED: 'internationallyTransferred',
  CANCELLED: 'cancelled',
};

const getLifecycleColor = (status?: string) => {
  switch (status) {
    case 'ISSUED':
      return 'gold';
    case 'HELD':
      return 'default';
    case 'SPLIT':
      return 'default';
    case 'TRANSFERRED':
      return 'cyan';
    case 'RETIREMENT_REQUESTED':
    case 'INTERNATIONAL_TRANSFER_REQUESTED':
      return 'purple';
    case 'RETIREMENT_APPROVED':
    case 'INTERNATIONAL_TRANSFER_APPROVED':
      return 'processing';
    case 'RETIREMENT_REJECTED':
    case 'INTERNATIONAL_TRANSFER_REJECTED':
      return 'orange';
    case 'RETIREMENT_CANCELLED':
    case 'INTERNATIONAL_TRANSFER_CANCELLED':
    case 'CANCELLED':
      return 'error';
    case 'RETIRED':
      return 'magenta';
    case 'INTERNATIONALLY_TRANSFERRED':
      return 'blue';
    default:
      return 'default';
  }
};

export const CreditBlockStatusTableComponent = (props: any) => {
  const { t } = props;
  const { post } = useConnection();
  const isInitialRender = useRef(false);
  const [total, setTotal] = useState<number>();
  const [loading, setLoading] = useState<boolean>(false);
  const [tableData, setTableData] = useState<CreditBlockStatusInterface[]>([]);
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
      const response: any = await post(API_PATHS.CREDIT_BLOCK_STATUSES_QUERY, {
        page: currentPage,
        size: pageSize,
        filterAnd: filter,
        sort: sort,
      });
      setTableData(response?.data ? response.data : []);
      setTotal(response.response?.data?.total ? response.response?.data?.total : 0);
      isInitialRender.current = true;
    } catch (error: any) {
      console.log('Error in getting Credit Block Statuses', error);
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
      key: 'creditBlockId',
      align: 'left' as const,
      render: (item: CreditBlockStatusInterface) => {
        return <span style={{ marginLeft: '20px' }}>{item?.creditBlockId}</span>;
      },
    },
    {
      title: t('projectName'),
      key: 'projectName',
      sorter: true,
      align: 'left' as const,
      render: (item: CreditBlockStatusInterface) => {
        return <span>{item?.projectName}</span>;
      },
    },
    {
      title: t('owner'),
      key: 'ownerCompanyName',
      sorter: true,
      align: 'left' as const,
      render: (item: CreditBlockStatusInterface) => {
        return <span>{item?.ownerCompanyName}</span>;
      },
    },
    {
      title: t('serialNo'),
      key: 'serialNumber',
      align: 'left' as const,
      render: (item: CreditBlockStatusInterface) => {
        return <span>{item?.serialNumber}</span>;
      },
    },
    {
      title: t('vintage'),
      key: 'vintage',
      align: 'left' as const,
      render: (item: CreditBlockStatusInterface) => {
        return <span>{item?.vintage}</span>;
      },
    },
    {
      title: t('credits'),
      key: 'creditAmount',
      align: 'left' as const,
      render: (item: CreditBlockStatusInterface) => {
        return (
          <span style={{ marginLeft: '20px' }}>
            {addCommSep(String(item?.creditAmount))}
          </span>
        );
      },
    },
    {
      title: t('lifecycleStatus'),
      key: 'creditLifecycleStatus',
      sorter: true,
      align: 'center' as const,
      render: (item: CreditBlockStatusInterface) => {
        return item.creditLifecycleStatus ? (
          <Tag color={getLifecycleColor(item.creditLifecycleStatus)}>
            {LIFECYCLE_LABEL_KEYS[item.creditLifecycleStatus]
              ? t(
                  `registry:creditTables.lifecycle.${
                    LIFECYCLE_LABEL_KEYS[item.creditLifecycleStatus]
                  }`
                )
              : item.creditLifecycleStatus}
          </Tag>
        ) : (
          <span>—</span>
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
                    description={tableData.length === 0 ? t('noCreditBlocks') : null}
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
