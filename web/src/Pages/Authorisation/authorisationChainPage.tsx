import { useEffect, useState } from 'react';
import { Card, Col, Row, Steps, Table, Tag, Typography, Button, message } from 'antd';
import { CheckCircleOutlined, ClockCircleOutlined } from '@ant-design/icons';
import { MockupBadge } from '../../Components/MockupBadge/mockupBadge';
import {
  DemoOverrideTag,
  demoOverridesEnabled,
} from '../../Components/DemoOverride/demoOverride';
import { useTranslation } from 'react-i18next';

/**
 * The authorisation chain — demo-only feature for the feasibility study, not a
 * production feature.
 *
 * Stakeholder review of the demo flagged two gaps against the Law on Climate
 * Change adopted in July 2026, and both are real:
 *
 *   "NAMEM will evaluate projects based on the validation report of the
 *    project, national priorities, NDC goals, and national inventories.
 *    However, MECC will approve and issue the authorization letter based on the
 *    NAMEM's evaluation."
 *
 *   "Please include the process to receive a consent from Ministry of Economy
 *    and Development. It is critical step of the authorization flow."
 *
 * The law is a three-body flow:
 *   Art. 11.1.4  NAMEM reviews project documents, registers compliant projects,
 *                and forwards its proposal to MECC.
 *   Art. 8.3.5-8.3.8  MECC issues the no-objection and the authorisation
 *                determinations, in each case "эдийн засаг, хөгжлийн асуудал
 *                эрхэлсэн төрийн захиргааны төв байгууллагын саналыг үндэслэн"
 *                — on the basis of the Ministry of Economy and Development's
 *                proposal.
 *   Art. 23.5    lists the ten items the authorisation determination must carry.
 *
 * The registry implements a one-body flow: a single DNA_APPROVED action by
 * NAMEM on the validation report both authorises the project and generates the
 * Letter of Authorisation (document-management.service.ts, ~line 1700). MECC
 * exists as an organisation but has no approval capability; the Ministry of
 * Economy and Development does not exist in the system at all.
 *
 * This page shows the chain the law describes so the demo is accurate about
 * process. The actions here do not drive the underlying authorisation — that
 * still happens on the validation report — and they persist nothing: each
 * button only advances the row in page state (reload resets it), and its toast
 * says so.
 *
 * THE COPY IS DELIBERATELY BRIEF. An earlier version quoted the article numbers
 * (11.1.4, 8.3.5-8.3.8, 23.5) and gave each step a sentence of statute. That is
 * not how the rest of this registry writes a stage view - the roadmap timeline
 * says "Approved", "Issued", "Pending" - and it read as a legal notice rather
 * than a status panel. The institution names stay, in full, in the "With"
 * column, because naming one authority for a three-authority process was the
 * substance of the review comment.
 *
 * It presents the process as it should be, in plain action wording; the app's
 * "FEASIBILITY PROTOTYPE" banner already marks it as a demo. The MockupBadge
 * wrapper flags it as custom work, and can be hidden by building with
 * VITE_APP_ENABLE_MOCKUP_BADGES="false" (docker-compose.yml).
 */

type ChainStage = 'namem' | 'moed' | 'mecc' | 'issued';

interface ChainProject {
  refId: string;
  title: string;
  developer: string;
  pathway: string;
  stage: ChainStage;
  // True when the starting stage came from demoChainOverride, not the record.
  overridden: boolean;
}

const STAGE_ORDER: ChainStage[] = ['namem', 'moed', 'mecc', 'issued'];

// What the acting body does at each stage. The label used to be a two-way
// choice that said "Issue determination" for anything that was not MoED, so a
// project awaiting NAMEM's evaluation offered to issue MECC's determination.
// Translation keys under registry:chain (see public/locales/i18n/registry).
const ACTION_LABEL: Record<ChainStage, string> = {
  namem: 'registry:chain.action.namem',
  moed: 'registry:chain.action.moed',
  mecc: 'registry:chain.action.mecc',
  issued: '',
};

const STAGE_LABEL: Record<ChainStage, string> = {
  namem: 'registry:chain.stage.namem',
  moed: 'registry:chain.stage.moed',
  mecc: 'registry:chain.stage.mecc',
  issued: 'registry:chain.stage.issued',
};

// DEMO OVERRIDE — OFF BY DEFAULT. Same pattern as demoOrgOverride and
// demoTimelineOverride: display-only, localStorage, no token and no request
// touched. Only active when the web build sets
// VITE_APP_ENABLE_DEMO_OVERRIDES="true" (see
// Components/DemoOverride/demoOverride.tsx); otherwise the key is never read.
// A row whose stage came from the override shows a "Display override active"
// tag.
//
//   localStorage.setItem('demoChainOverride', JSON.stringify({ '0006': 'namem' }));
//   localStorage.removeItem('demoChainOverride');
//
// It exists because the stage below is DERIVED from the project's real stage,
// and the seeded sample project is already AUTHORISED — so the page opens with
// it at "Letter of Authorisation issued" and the three-body sequence cannot be
// stepped through at all. Re-authorising the project is not an option: the
// approval is one-shot and the seeded data downstream of it depends on it.
//
// This only sets the STARTING stage. The steps themselves are advanced by the
// page's own buttons, exactly as a viewer would, and reload resets everything —
// so it cannot leave the registry in a state anyone has to clean up.
const overriddenStage = (refId: string): ChainStage | undefined => {
  if (!demoOverridesEnabled()) return undefined;
  try {
    const raw = localStorage.getItem('demoChainOverride');
    if (raw) {
      const forced = JSON.parse(raw)?.[refId];
      if (forced && STAGE_ORDER.includes(forced)) return forced as ChainStage;
    }
  } catch {
    // A malformed override must not take the page down.
  }
  return undefined;
};

const startingStage = (proposalStage: string): ChainStage => {
  // Derived from the project's real stage, not its position in the list. This
  // used to mark row 0 pending and every other row "Letter of Authorisation
  // issued", which showed projects as already authorised while the state had
  // yet to decide on them. A project that is not AUTHORISED is somewhere in the
  // chain; one that is, is out of it.
  return proposalStage === 'AUTHORISED' ? 'issued' : 'namem';
};

// The body that performs each step, spelled out. Naming one authority for a
// three-authority process was the gap stakeholders raised, so the full names
// have to be legible on the page and not only in an abbreviation.
const STAGE_BODY: Record<ChainStage, string> = {
  namem: 'registry:chain.body.namem',
  moed: 'registry:chain.body.moed',
  mecc: 'registry:chain.body.mecc',
  issued: 'registry:chain.body.mecc',
};

export const AuthorisationChainPage = () => {
  const { t } = useTranslation(['registry']);
  const [projects, setProjects] = useState<ChainProject[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    // Reads the public project list so the page reflects whatever is actually
    // seeded rather than a fixed fixture. Chain stage is presentational.
    const backendUrl = import.meta.env.VITE_APP_BACKEND || 'http://localhost:3000';
    fetch(`${backendUrl}/national/projectManagement/public`)
      .then((r) => r.json())
      .then((rows: any[]) => {
        setProjects(
          (rows ?? []).map((r) => {
            const forced = overriddenStage(r.refId);
            return {
              refId: r.refId,
              title: r.title,
              developer: r.developer,
              pathway: 'registry:chain.pathwayArt62',
              stage: forced ?? startingStage(r.projectProposalStage),
              overridden: forced !== undefined,
            };
          })
        );
      })
      .catch(() => setProjects([]))
      .finally(() => setLoading(false));
  }, []);

  const stageTag = (stage: ChainStage) =>
    stage === 'issued' ? (
      <Tag icon={<CheckCircleOutlined />} color="success">
        {t(STAGE_LABEL.issued)}
      </Tag>
    ) : (
      <Tag icon={<ClockCircleOutlined />} color="warning">
        {t('registry:chain.awaiting', { stage: t(STAGE_LABEL[stage]) })}
      </Tag>
    );

  const advance = (refId: string) => {
    setProjects((prev) =>
      prev.map((p) => {
        if (p.refId !== refId) return p;
        const next = STAGE_ORDER[Math.min(STAGE_ORDER.indexOf(p.stage) + 1, STAGE_ORDER.length - 1)];
        // Nothing is persisted: the stage lives in page state only.
        message.success(
          t('registry:chain.simulatedToast', { refId: p.refId, stage: t(STAGE_LABEL[next]) })
        );
        return { ...p, stage: next };
      })
    );
  };

  const columns = [
    { title: t('registry:chain.col.ref'), dataIndex: 'refId', key: 'refId', width: 90 },
    { title: t('registry:chain.col.project'), dataIndex: 'title', key: 'title' },
    { title: t('registry:chain.col.developer'), dataIndex: 'developer', key: 'developer' },
    {
      title: t('registry:chain.col.pathway'),
      dataIndex: 'pathway',
      key: 'pathway',
      render: (pathway: string) => t(pathway),
    },
    {
      title: t('registry:chain.col.stage'),
      key: 'stage',
      render: (_: unknown, r: ChainProject) => (
        <>
          {stageTag(r.stage)}
          {r.overridden && <DemoOverrideTag />}
        </>
      ),
    },
    {
      title: t('registry:chain.col.with'),
      key: 'body',
      render: (_: unknown, r: ChainProject) => (
        <Typography.Text type={r.stage === 'issued' ? 'secondary' : undefined}>
          {t(STAGE_BODY[r.stage])}
        </Typography.Text>
      ),
    },
    {
      title: '',
      key: 'action',
      render: (_: unknown, r: ChainProject) =>
        r.stage === 'issued' ? null : (
          <Button type="primary" size="small" onClick={() => advance(r.refId)}>
            {t(ACTION_LABEL[r.stage])}
          </Button>
        ),
    },
  ];

  const pending = projects.find((p) => p.stage !== 'issued');

  return (
    <div className="content-container">
      <div className="title-bar">
        <div className="body-title">{t('registry:chain.title')}</div>
      </div>

      <MockupBadge label={t('registry:chain.title')}>
        <Card
          size="small"
          title={t('registry:chain.sequenceTitle')}
          style={{ marginBottom: 16 }}
        >
          <Steps
            size="small"
            current={pending ? STAGE_ORDER.indexOf(pending.stage) : 3}
            items={[
              // The description is the BODY'S FULL NAME, not a restatement of the
              // title. Brief descriptors alone ("Validation report reviewed",
              // "Consent given") read well but dropped every institution name off
              // the page, and MoED then appeared NOWHERE until a project reached
              // its step — which is the exact gap stakeholder review raised. The
              // names are the substance; the step titles already say what happens.
              { title: t(STAGE_LABEL.namem), description: t(STAGE_BODY.namem) },
              { title: t(STAGE_LABEL.moed), description: t(STAGE_BODY.moed) },
              { title: t(STAGE_LABEL.mecc), description: t(STAGE_BODY.mecc) },
              { title: t('registry:chain.authorised'), description: t(STAGE_LABEL.issued) },
            ]}
          />
          <Row gutter={16} style={{ marginTop: 12 }}>
            <Col span={24}>
              <Typography.Text type="secondary">
                {t('registry:chain.allThreeNote')}
              </Typography.Text>
            </Col>
          </Row>
        </Card>
      </MockupBadge>

      <MockupBadge label={t('registry:chain.actionsBadge')}>
        <Card
          size="small"
          title={
            <span>{t('registry:chain.projectsTitle')}</span>
          }
        >
          <Table
            rowKey="refId"
            size="small"
            loading={loading}
            columns={columns}
            dataSource={projects}
            pagination={false}
          />
        </Card>
      </MockupBadge>
    </div>
  );
};

export default AuthorisationChainPage;
