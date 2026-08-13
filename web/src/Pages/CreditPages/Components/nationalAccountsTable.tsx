import { Table, message } from "antd";
import { useEffect, useState } from "react";
import { useConnection } from "../../../Context/ConnectionContext/connectionContext";
import { API_PATHS } from "../../../Config/apiConfig";
import {
  NationalAccountBalanceInterface,
  NationalAccountsResponseInterface,
} from "../Interfaces/nationalAccount.interface";
import { addCommSep } from "../../../Definitions/Definitions/programme.definitions";
import "../creditPageStyles.scss";

export const NationalAccountsTableComponent = (props: any) => {
  const { t } = props;
  const { get } = useConnection();
  const [loading, setLoading] = useState<boolean>(false);
  const [balances, setBalances] = useState<NationalAccountBalanceInterface[]>(
    []
  );

  const getQueryData = async () => {
    setLoading(true);
    try {
      const response: any = await get(API_PATHS.NATIONAL_ACCOUNTS_QUERY);
      const data: NationalAccountsResponseInterface = response?.data;
      setBalances(data?.balances ?? []);
    } catch (error: any) {
      console.log("Error in getting National Accounts", error);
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

  useEffect(() => {
    getQueryData();
  }, []);

  const columns = [
    {
      title: t("accountType"),
      key: "accountTag",
      align: "left" as const,
      render: (record: NationalAccountBalanceInterface) => (
        <span>
          {t(`accountTypeLabel.${record.accountTag}`, record.accountTag)}
        </span>
      ),
    },
    {
      title: t("accountOwner"),
      key: "ownerName",
      align: "left" as const,
      render: (record: NationalAccountBalanceInterface) => (
        <span>{record.ownerName}</span>
      ),
    },
    {
      title: t("balance"),
      key: "balance",
      align: "left" as const,
      render: (record: NationalAccountBalanceInterface) => (
        <span>{addCommSep(String(record.balance))}</span>
      ),
    },
  ];

  return (
    <div className="content-card">
      <div className="credit-table-container">
        <Table
          rowKey={(record: NationalAccountBalanceInterface) =>
            `${record.accountTag}-${record.ownerCompanyId}`
          }
          dataSource={balances}
          columns={columns}
          className="common-table-class"
          loading={loading}
          pagination={false}
        />
      </div>
    </div>
  );
};
