import React, { useEffect, useState } from "react";
import axios from "axios";
import { Table } from "antd";
import { useTranslation } from "react-i18next";
import { API_PATHS } from "../../Config/apiConfig";
import "./PublicProjects.scss";

interface PublicProject {
  refId: string;
  title: string;
  projectProposalStage: string;
  createdTime: number;
  creditBalance: number;
  creditRetired: number;
  sector: string;
  sectoralScope: string;
  developer: string;
}

const backendUrl = import.meta.env.VITE_APP_BACKEND || "http://localhost:3000";

const PublicProjects = () => {
  const { t } = useTranslation(["common", "homepage"]);
  const [projects, setProjects] = useState<PublicProject[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    let isMounted = true;
    axios
      .get(`${backendUrl}/${API_PATHS.PUBLIC_PROJECTS}`)
      .then((res) => {
        if (isMounted) setProjects(res.data ?? []);
      })
      .catch(() => {
        if (isMounted) setProjects([]);
      })
      .finally(() => {
        if (isMounted) setLoading(false);
      });
    return () => {
      isMounted = false;
    };
  }, []);

  const columns = [
    {
      title: t("homepage:publicProjectsTitle", "Project"),
      dataIndex: "title",
      key: "title",
    },
    {
      title: t("homepage:publicProjectsDeveloper", "Developer"),
      dataIndex: "developer",
      key: "developer",
    },
    {
      title: t("homepage:publicProjectsSector", "Sector"),
      dataIndex: "sector",
      key: "sector",
    },
    {
      title: t("homepage:publicProjectsStatus", "Status"),
      dataIndex: "projectProposalStage",
      key: "projectProposalStage",
    },
    {
      title: t("homepage:publicProjectsCreditsIssued", "Credits Issued"),
      dataIndex: "creditRetired",
      key: "creditsIssued",
      render: (_: number, record: PublicProject) =>
        (
          (record.creditBalance ?? 0) + (record.creditRetired ?? 0)
        ).toLocaleString(),
    },
  ];

  if (!loading && projects.length === 0) {
    return null;
  }

  return (
    <div className="public-projects-section">
      <div className="public-projects-container">
        <h2 className="public-projects-title">
          {t("homepage:publicProjectsSectionTitle", "Registered Projects")}
        </h2>
        <Table
          rowKey="refId"
          columns={columns}
          dataSource={projects}
          loading={loading}
          pagination={{ pageSize: 10 }}
        />
      </div>
    </div>
  );
};

export default PublicProjects;
