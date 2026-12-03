/* eslint-disable @typescript-eslint/no-explicit-any */
import {
  Checkbox,
  Col,
  Empty,
  Input,
  message,
  PaginationProps,
  Row,
  Table,
  Popover,
  List,
  Typography,
  Tag,
} from "antd";
import { EllipsisOutlined } from "@ant-design/icons";
import { useEffect, useRef, useState } from "react";
import { CheckboxValueType } from "antd/lib/checkbox/Group";
import { CheckboxChangeEvent } from "antd/lib/checkbox";
import { useConnection } from "../../../Context/ConnectionContext/connectionContext";
import { useUserContext } from "../../../Context/UserInformationContext/userInformationContext";
import { API_PATHS } from "../../../Config/apiConfig";
import { ProfileIcon } from "../../../Components/IconComponents/ProfileIcon/profile.icon";
import "../creditPageStyles.scss";
import { CompanyRole } from "../../../Definitions/Enums/company.role.enum";
import { ActionResponseType } from "../../../Definitions/Enums/actionResponse.enum";
import * as Icon from "react-bootstrap-icons";
import {
  InternationalTransferActionModal,
  InternationalTransferProceedAction,
} from "./internationalTransferActionModal";
import { ActionResponseModal } from "../../../Components/Models/actionResponseModal";
import { HttpStatusCode } from "axios";
import { InternationalTransferInterface } from "../Interfaces/internationalTransfer.interface";
import { JcmSyncTag } from "./jcmSyncTag";
import moment from "moment";
import { addCommSep } from "../../../Definitions/Definitions/programme.definitions";
import { Role } from "../../../Definitions/Enums/role.enum";
import { COLOR_CONFIGS } from "../../../Config/colorConfigs";

// Mongolia NCR demo: cross-border ITMO transfer list — copy-adapted from
// creditRetirementsTable.tsx's shape (own component, not shared/
// modified, so retirement's page/behavior is untouched). See docs/DEVELOPMENT_LOG.md's
// Corresponding Adjustment correction note.
const { Search } = Input;

enum InternationalTransfersColumns {
  PROJECT_NAME = "projectName",
  ORGANIZATION_NAME = "organizationName",
  COUNTRY = "country",
  SERIAL_NO = "serialNo",
  REFERENCE = "reference",
  DATE = "date",
  CREDITS = "credits",
  STATUS = "status",
  JCM_SYNC = "jcmSync",
  ACTION = "action",
}

enum StatusOptions {
  ACCEPTED = "Completed",
  REJECTED = "Rejected",
  PENDING = "Pending",
  CANCELLED = "Cancelled",
}

// Display labels for the persisted status strings; keys under
// registry:creditTables.transactionStatus.
const STATUS_LABEL_KEYS: Record<string, string> = {
  [StatusOptions.ACCEPTED]: "completed",
  [StatusOptions.REJECTED]: "rejected",
  [StatusOptions.PENDING]: "pending",
  [StatusOptions.CANCELLED]: "cancelled",
};

export const getStatusColor = (status: string) => {
  switch (status) {
    case StatusOptions.ACCEPTED:
      return "processing";
    case StatusOptions.REJECTED:
      return "orange";
    case StatusOptions.PENDING:
      return "purple";
    case StatusOptions.CANCELLED:
      return "error";
    default:
      return "default";
  }
};

export const CreditInternationalTransfersTableComponent = (props: any) => {
  const { t } = props;

  const statusLabel = (status: string) =>
    STATUS_LABEL_KEYS[status]
      ? t(`registry:creditTables.transactionStatus.${STATUS_LABEL_KEYS[status]}`)
      : status;

  const { post } = useConnection();
  const { userInfoState } = useUserContext();
  const isInitialRender = useRef(false);
  const [totalProgramme, setTotalProgramme] = useState<number>();
  const [loading, setLoading] = useState<boolean>(false);
  const [tableData, setTableData] = useState<InternationalTransferInterface[]>(
    []
  );
  const [currentPage, setCurrentPage] = useState<number>(1);
  const [pageSize, setPageSize] = useState<number>(10);
  const [search, setSearch] = useState<string>();
  const [sortOrder, setSortOrder] = useState<string>();
  const [sortField, setSortField] = useState<string>();
  const [indeterminate, setIndeterminate] = useState(false);
  const [checkAllBox, setCheckAllBox] = useState<boolean>(true);
  const checkBoxMenu = Object.keys(StatusOptions).map((k, index) => ({
    label: statusLabel(Object.values(StatusOptions)[index]),
    value: Object.values(StatusOptions)[index],
  }));
  const [checkBoxOptions, setCheckBoxOptions] = useState<any[]>(
    checkBoxMenu.map((e) => e.value)
  );
  const [modalActionVisible, setModalActionVisible] = useState<boolean>(false);
  const [modalActionLoading, setModalActionLoading] = useState<boolean>(false);
  const [modalActionData, setModalActionData] = useState<{
    action: InternationalTransferProceedAction;
    data: InternationalTransferInterface;
  }>();
  const [modalResponseVisible, setModalResponseVisible] =
    useState<boolean>(false);

  const [modalResponseData, setModalResponseData] = useState<{
    type: ActionResponseType;
    icon: any;
    title: string;
    buttonText: string;
  }>();

  const getQueryData = async () => {
    setLoading(true);

    const filter: any[] = [];
    const filterOr: any[] = [];

    if (checkBoxOptions && checkBoxOptions?.length > 0) {
      filter.push({
        key: 'creditTx"."status',
        operation: "in",
        value: checkBoxOptions,
      });
    }

    if (search && search.trim() !== "") {
      filter.push({
        key: "projectName",
        operation: "like",
        value: `%${search.trim()}%`,
      });
    }

    let sort: any;
    if (sortOrder && sortField) {
      sort = {
        key: sortField,
        order: sortOrder,
        nullFirst: false,
      };
    } else {
      sort = {
        key: "createdDate",
        order: "DESC",
      };
    }

    try {
      const response: any = await post(API_PATHS.INTERNATIONAL_TRANSFER_QUERY, {
        page: currentPage,
        size: pageSize,
        filterAnd: filter,
        filterOr: filterOr?.length > 0 ? filterOr : undefined,
        sort: sort,
      });
      if (checkBoxOptions?.length <= 0) {
        setTableData([]);
        setTotalProgramme(0);
        return true;
      }
      setTableData(response?.data ? response.data : []);
      setTotalProgramme(
        response.response?.data?.total ? response.response?.data?.total : 0
      );
      isInitialRender.current = true;
    } catch (error: any) {
      console.log("Error in getting International Transfers", error);
      message.open({
        type: "error",
        content: error.message,
        duration: 3,
        style: { textAlign: "right", marginRight: 15, marginTop: 10 },
      });
    } finally {
      setLoading(false);
    }
  };

  const actionMenu = (record: InternationalTransferInterface) => {
    return userInfoState?.companyRole ===
      CompanyRole.DESIGNATED_NATIONAL_AUTHORITY ? (
      <List
        className="action-menu"
        size="small"
        dataSource={[
          {
            text: t("accept"),
            icon: <Icon.Clipboard color="#6ACDFFFA" />,
            click: () => {
              setModalActionData({
                action: InternationalTransferProceedAction.ACCEPT,
                data: record,
              });
              setModalActionVisible(true);
            },
          },
          {
            text: t("reject"),
            icon: <Icon.XCircle color="#FF4D4F" />,
            click: () => {
              setModalActionData({
                action: InternationalTransferProceedAction.REJECT,
                data: record,
              });
              setModalActionVisible(true);
            },
          },
        ]}
        renderItem={(item: any) => (
          <List.Item onClick={item.click}>
            <Typography.Text className="action-icon color-primary">
              {item.icon}
            </Typography.Text>
            <span>{item.text}</span>
          </List.Item>
        )}
      />
    ) : (
      <List
        className="action-menu"
        size="small"
        dataSource={[
          {
            text: t("cancel"),
            icon: <Icon.XCircle color="#FF4D4F" />,
            click: () => {
              setModalActionData({
                action: InternationalTransferProceedAction.CANCEL,
                data: record,
              });
              setModalActionVisible(true);
            },
          },
        ]}
        renderItem={(item: any) => (
          <List.Item onClick={item.click}>
            <Typography.Text className="action-icon color-primary">
              {item.icon}
            </Typography.Text>
            <span>{item.text}</span>
          </List.Item>
        )}
      />
    );
  };

  const columns = [
    {
      title: t(InternationalTransfersColumns.REFERENCE),
      key: InternationalTransfersColumns.REFERENCE,
      align: "left" as const,
      render: (item: InternationalTransferInterface) => {
        return <span style={{ marginLeft: "20px" }}>{item?.id}</span>;
      },
    },
    {
      title: t(InternationalTransfersColumns.PROJECT_NAME),
      key: "projectName",
      sorter: true,
      align: "left" as const,
      render: (item: InternationalTransferInterface) => {
        return <span>{item?.projectName}</span>;
      },
    },
    {
      title: t(InternationalTransfersColumns.ORGANIZATION_NAME),
      key: "senderName",
      sorter: true,
      align: "left" as const,
      render: (item: InternationalTransferInterface) => {
        const elements = (
          <Row>
            <ProfileIcon
              icon={item.senderLogo}
              bg={"rgba(185, 226, 244, 0.56)"}
              name={item.senderName}
            />
            <span style={{ marginTop: "6px" }}>{item.senderName}</span>
          </Row>
        );
        return <div className="org-list">{elements}</div>;
      },
    },
    {
      title: t(InternationalTransfersColumns.COUNTRY),
      key: "country",
      sorter: true,
      align: "left" as const,
      render: (item: InternationalTransferInterface) => {
        return <span>{item?.country}</span>;
      },
    },
    {
      title: t(InternationalTransfersColumns.SERIAL_NO),
      key: InternationalTransfersColumns.SERIAL_NO,
      align: "left" as const,
      render: (item: InternationalTransferInterface) => {
        return <span>{item?.serialNumber}</span>;
      },
    },
    {
      title: t(InternationalTransfersColumns.DATE),
      key: "createdDate",
      sorter: true,
      align: "left" as const,
      render: (item: InternationalTransferInterface) => {
        return (
          <span>
            {moment(parseInt(String(item?.createdDate))).format(
              "YYYY-MM-DD HH:mm:ss"
            )}
          </span>
        );
      },
    },
    {
      title: t(InternationalTransfersColumns.CREDITS),
      key: InternationalTransfersColumns.CREDITS,
      align: "left" as const,
      render: (item: InternationalTransferInterface) => {
        return (
          <span style={{ marginLeft: "20px" }}>
            {addCommSep(String(item?.creditAmount))}
          </span>
        );
      },
    },
    {
      title: t(InternationalTransfersColumns.STATUS),
      key: "status",
      sorter: true,
      align: "center" as const,
      render: (item: InternationalTransferInterface) => {
        return (
          <Tag color={getStatusColor(item.status)}>{statusLabel(item.status)}</Tag>
        );
      },
    },
    {
      title: t("registry:creditTables.jcmSync"),
      key: InternationalTransfersColumns.JCM_SYNC,
      align: "center" as const,
      render: (item: InternationalTransferInterface) => {
        return <JcmSyncTag transactionId={item.id} status={item.status} />;
      },
    },
    {
      title: t(""),
      width: 6,
      align: "right" as const,
      key: InternationalTransfersColumns.ACTION,
      render: (record: InternationalTransferInterface) => {
        const menu = actionMenu(record);
        return (
          record.status === StatusOptions.PENDING &&
          (userInfoState?.userRole === Role.Admin ||
            userInfoState?.userRole === Role.Root) &&
          menu && (
            <Popover placement="bottomRight" content={menu} trigger="click">
              <EllipsisOutlined
                rotate={90}
                style={{ fontWeight: 600, fontSize: "1rem", cursor: "pointer" }}
              />
            </Popover>
          )
        );
      },
    },
  ];

  const onSearch = async (value: string) => {
    if (value) {
      setSearch(value.toLowerCase());
    } else {
      setSearch("");
    }
  };

  const onStatusQuery = async (checkedValues: CheckboxValueType[]) => {
    setCheckBoxOptions(checkedValues as string[]);
    setIndeterminate(
      !!checkedValues.length && checkedValues.length < checkBoxMenu.length
    );
    setCheckAllBox(checkedValues.length === checkBoxMenu.length);
  };

  const onCheckBoxesChange = (e: CheckboxChangeEvent) => {
    const checked = e.target.checked;
    setCheckAllBox(checked);
    setIndeterminate(false);
    if (checked) {
      const allValues = Object.values(StatusOptions);
      setCheckBoxOptions(allValues);
    } else {
      setCheckBoxOptions([]);
    }
  };

  const onPaginationChange: PaginationProps["onChange"] = (page, size) => {
    setCurrentPage(page);
    setPageSize(size);
  };

  const onHandleTableChange = (page: any, sorter: any) => {
    setSortOrder(
      sorter.order === "ascend"
        ? "ASC"
        : sorter.order === "descend"
        ? "DESC"
        : undefined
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
  }, [currentPage, pageSize, modalActionVisible, modalResponseVisible]);

  useEffect(() => {
    if (isInitialRender.current) {
      if (currentPage !== 1) {
        setCurrentPage(1);
      } else {
        getQueryData();
      }
    }
  }, [sortField, sortOrder, search, checkBoxOptions]);

  const onFinishAction = async (
    transactionId: string,
    action: InternationalTransferProceedAction,
    remark?: string
  ) => {
    try {
      setModalActionLoading(true);

      const response = await post(API_PATHS.INTERNATIONAL_TRANSFER_PERFORM, {
        transactionId: transactionId,
        action: action,
        remarks: remark,
      });

      if (response.status === HttpStatusCode.Created) {
        setModalResponseData({
          type: ActionResponseType.SUCCESS,
          icon: (
            <Icon.CheckCircle color={COLOR_CONFIGS.SUCCESS_RESPONSE_COLOR} />
          ),
          title: t(
            action === InternationalTransferProceedAction.ACCEPT
              ? "internationalTransferAcceptedSuccessfully"
              : action === InternationalTransferProceedAction.REJECT
              ? "internationalTransferRejectedSuccessfully"
              : "internationalTransferCancelledSuccessfully"
          ),
          buttonText: t("okay"),
        });
      } else {
        setModalResponseData({
          type: ActionResponseType.FAILED,
          icon: (
            <Icon.ExclamationCircle
              color={COLOR_CONFIGS.FAILED_RESPONSE_COLOR}
            />
          ),
          title: t("internationalTransferSubmittedFailed"),
          buttonText: t("okay"),
        });
      }
    } catch (error: any) {
      setModalResponseData({
        type: ActionResponseType.FAILED,
        icon: (
          <Icon.ExclamationCircle color={COLOR_CONFIGS.FAILED_RESPONSE_COLOR} />
        ),
        title: error.message || t("somethingWentWrong"),
        buttonText: t("okay"),
      });
    } finally {
      setModalActionVisible(false);
      setModalActionLoading(false);
      setModalResponseVisible(true);
    }
  };

  return (
    <div className="content-card">
      <Row className="table-actions-section">
        <Col lg={{ span: 15 }} md={{ span: 14 }}>
          <div className="action-bar">
            <Checkbox
              className="all-check"
              disabled={loading}
              indeterminate={indeterminate}
              onChange={onCheckBoxesChange}
              checked={checkAllBox}
              defaultChecked={true}
            >
              {t("all")}
            </Checkbox>
            <Checkbox.Group
              disabled={loading}
              options={checkBoxMenu}
              defaultValue={checkBoxMenu.map((e) => e.value)}
              value={checkBoxOptions}
              onChange={onStatusQuery}
            />
          </div>
        </Col>
        <Col lg={{ span: 9 }} md={{ span: 10 }}>
          <div className="filter-section">
            <div className="search-bar">
              <Search
                onPressEnter={(e) =>
                  onSearch((e.target as HTMLInputElement).value)
                }
                placeholder={`${t("searchByNameProjectName")}`}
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
                total: totalProgramme,
                showQuickJumper: true,
                showSizeChanger: true,
                onChange: onPaginationChange,
              }}
              onChange={(val: any, _: any, sorter: any) =>
                onHandleTableChange(val, sorter)
              }
              locale={{
                emptyText: (
                  <Empty
                    image={Empty.PRESENTED_IMAGE_SIMPLE}
                    description={
                      tableData.length === 0 ? t("noInternationalTransfers") : null
                    }
                  />
                ),
              }}
            />
          </div>
        </Col>
      </Row>
      <InternationalTransferActionModal
        open={modalActionVisible}
        loading={modalActionLoading}
        action={modalActionData?.action}
        data={modalActionData?.data}
        onCancel={() => setModalActionVisible(false)}
        onSubmit={onFinishAction}
        t={t}
      />
      <ActionResponseModal
        type={modalResponseData?.type}
        icon={modalResponseData?.icon}
        title={modalResponseData?.title}
        buttonText={modalResponseData?.buttonText || ""}
        onCancel={() => {
          setModalResponseVisible(false);
        }}
        openModal={modalResponseVisible}
      />
    </div>
  );
};
