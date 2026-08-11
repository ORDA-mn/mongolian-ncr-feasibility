import React from "react";
import "./Dashboard.scss";
import { useTranslation } from "react-i18next";

const DemoSite = () => {
  const { t } = useTranslation(["common", "homepage"]);
  return (
    <div className="demo-site-container">
      <h1 className="header-title">{t("homepage:demoSiteTitle")}</h1>
      <div className="demo-site-content">
        <div className="demo-site-text">
          <p className="main-description">{t("homepage:demoSiteBody")}</p>
        </div>
      </div>
    </div>
  );
};

export default DemoSite;
