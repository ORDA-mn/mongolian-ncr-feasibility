import React, { useEffect, useState } from "react";
import axios from "axios";
import { useTranslation } from "react-i18next";
import { API_PATHS } from "../../Config/apiConfig";
import "./PublicReserveAccount.scss";

interface PublicReserveAccount {
  accountType: string;
  balance: number;
}

const backendUrl = import.meta.env.VITE_APP_BACKEND || "http://localhost:3000";

const PublicReserveAccount = () => {
  const { t } = useTranslation(["common", "homepage"]);
  const [reserve, setReserve] = useState<PublicReserveAccount | null>(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    let isMounted = true;
    axios
      .get(`${backendUrl}/${API_PATHS.NATIONAL_ACCOUNTS_PUBLIC}`)
      .then((res) => {
        if (isMounted) setReserve(res.data ?? null);
      })
      .catch(() => {
        if (isMounted) setReserve(null);
      })
      .finally(() => {
        if (isMounted) setLoading(false);
      });
    return () => {
      isMounted = false;
    };
  }, []);

  if (loading || !reserve) {
    return null;
  }

  return (
    <div className="public-reserve-account-section">
      <div className="public-reserve-account-container">
        <div className="public-reserve-account-label">
          {t(
            "homepage:publicReserveAccountLabel",
            "National Reserve Account Balance"
          )}
        </div>
        <div className="public-reserve-account-value">
          {(reserve.balance ?? 0).toLocaleString()}
        </div>
        <div className="public-reserve-account-note">
          {t(
            "homepage:publicReserveAccountNote",
            "Credits withheld from issuance to cover non-permanence and over-issuance risk, per the National Carbon Registry regulation."
          )}
        </div>
      </div>
    </div>
  );
};

export default PublicReserveAccount;
