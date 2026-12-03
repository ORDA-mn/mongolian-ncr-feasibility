import React, { useEffect, useState } from "react";
import axios from "axios";
import { Table, Tag } from "antd";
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
  creditIssued: number;
  sector: string;
  sectoralScope: string;
  developer: string;
}


// ---------------------------------------------------------------------------
// Article 6 status — demo-only feature for the feasibility study, not a
// production feature.
//
// The JCM secretariat's review of the demo: "Not all projects are
// authorized. Only 4 projects are authorized. You should separate the projects
// authorized and implementing."
//
// They are right, and the distinction is real but invisible here. The JCM
// registry shows every Mongolian project as "Project registered", which is
// registration, NOT authorisation. The UNFCCC Article 6 technical expert review
// of Mongolia records six projects in the JCM registry and notes that "since
// the crediting period for three of the projects ended prior to 2022, those are
// not included as part of Mongolia's current cooperation under Article 6".
// Those three are MN001, MN002 and MN005 (crediting ended 2020, 2020 and 2018);
// MN003, MN004, MN006 and MN007 are the four inside it.
//
// The honest way to render this is from each project's crediting-period end,
// but that lives in document JSON rather than a queryable column, so surfacing
// it means changing the SQL view. Keyed on title instead — deliberately NOT on
// refId, which shifts whenever the seeded project list changes.
// The four inside Mongolia's current Article 6 cooperation, by title fragment.
// A POSITIVE list, not an exclusion list: defaulting to "authorised" would tag
// any project registered here that is not one of the four (for example one
// created through the project wizard), making more than the four the
// secretariat counts. Anything not matched here makes no Article 6 claim at
// all, which is the honest default for a project that is not in the JCM
// registry.
//
// MN007 is not pre-seeded; it is registered through the project wizard
// (docs/STAKEHOLDER_DEMO_GUIDE.md), so it appears once that is done.
const ARTICLE6_CURRENT = [
  "12.7 MW Solar Power Plant",        // MN003
  "Darkhan City",                     // MN004
  "near New Airport",                 // MN006
  "Zavkhan",                          // MN007 - registered via the wizard, not seeded
];

// Crediting ended before 2022, so outside the current cooperation:
// MN001 and MN002 (Heat Only Boilers, ended 2020) and MN005 (ended 2018).
const ARTICLE6_LAPSED = [
  "Heat Only Boilers",
  "Power Transmission and Distribution",
];

type Article6 = "current" | "lapsed" | "none";

const article6Status = (title: string): Article6 => {
  const t = (title ?? "").toLowerCase();
  if (ARTICLE6_CURRENT.some((f) => t.includes(f.toLowerCase()))) return "current";
  if (ARTICLE6_LAPSED.some((f) => t.includes(f.toLowerCase()))) return "lapsed";
  return "none";
};

const backendUrl = import.meta.env.VITE_APP_BACKEND || "http://localhost:3000";

const PublicProjects = () => {
  const { t } = useTranslation(["common", "homepage", "registry"]);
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
    // The generic "Status" column was REMOVED on 2026-08-19. It rendered
    // `projectProposalStage`, which is the internal workflow stage and reads
    // AUTHORISED for every seeded project — including the three whose crediting
    // period ended before 2022 and which are therefore NOT part of Mongolia's
    // current Article 6 cooperation. Sitting next to the Article 6 column it
    // produced a flat contradiction: "AUTHORISED" beside "crediting ended
    // pre-2022".
    //
    // That is the exact defect the JCM secretariat raised ("Not all projects
    // are authorized. Only 4 projects are authorized"), so answering it in one
    // column while contradicting it in the one alongside answered nothing. Two
    // different senses of the word "status" on one row is the confusion; there
    // is now one, and it is the one that means something to a public reader.
    {
      title: t("homepage:publicProjectsArticle6", "Article 6 Status"),
      key: "article6",
      render: (_: unknown, record: PublicProject) => {
        const st = article6Status(record.title ?? "");
        if (st === "current")
          return <Tag color="green">{t("registry:publicProjects.art62Authorised")}</Tag>;
        if (st === "lapsed")
          return <Tag>{t("registry:publicProjects.jcmRegisteredCreditingEnded")}</Tag>;
        return <Tag color="default">—</Tag>;
      },
    },
    {
      title: t("homepage:publicProjectsCreditsIssued", "Credits Issued"),
      dataIndex: "creditIssued",
      key: "creditsIssued",
      // Issued, not held. This used to add up balance + retired, which silently
      // dropped anything transferred out: MN006 read 120,177 against the 121,177
      // its JCM monitoring reports total, because 1,000 sit in a buyer's account.
      // A credit that changed hands was still issued.
      render: (_: number, record: PublicProject) =>
        (record.creditIssued ?? 0).toLocaleString(),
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
