import React, { useMemo } from "react";
import { Steps } from "antd";
import { FileOutlined } from "@ant-design/icons";
import { useLocation } from "react-router-dom";

import * as Icon from "react-bootstrap-icons";

import "./programmeHistoryStepComponent.scss";
import { DateTime } from "luxon";
import { dateTimeFormat } from "../../../Definitions/Definitions/common.definitions";
import { ProjectActivityStage } from "../../../Definitions/Enums/programmeStage.enum";
import {
  DemoOverrideTag,
  demoOverridesEnabled,
} from "../../DemoOverride/demoOverride";

interface ProgrammeLog {
  id: number;
  programmeId: string;
  logType: string;
  data: Record<string, any> | null;
  userId: number;
  createdTime: string;
  name: string;
  companyRole: string;
  role: string;
}

const logTypeIcons: Record<string, React.ReactNode> = {
  PENDING: <Icon.CaretRight />,
  REJECTED: <Icon.XCircle />,
  APPROVED: <Icon.Check2Circle />,
  PDD_SUBMITTED: <Icon.FileText />,
  NO_OBJECTION_LETTER_GENERATED: <Icon.FileText />,
  PDD_REJECTED_BY_CERTIFIER: <Icon.FileX />,
  PDD_APPROVED_BY_CERTIFIER: <Icon.Check2Circle />,
  PDD_REJECTED_BY_DNA: <Icon.FileX />,
  PDD_APPROVED_BY_DNA: <Icon.Check2Circle />,
  VALIDATION_REPORT_SUBMITTED: <Icon.FileText />,
  VALIDATION_REPORT_REJECTED: <Icon.FileX />,
  AUTHORISED: <Icon.ClipboardCheck />,
  CREDITS_AUTHORISED: <Icon.FileCheck />,
  MONITORING_REPORT_SUBMITTED: <Icon.ListCheck />,
  MONITORING_REPORT_REJECTED: <Icon.FileX />,
  MONITORING_REPORT_APPROVED: <Icon.Check2Circle />,
  VERIFICATION_REPORT_SUBMITTED: <Icon.FileEarmarkBarGraph />,
  VERIFICATION_REPORT_REJECTED: <Icon.FileX />,
  VERIFICATION_REPORT_APPROVED: <Icon.Check2Circle />,
  CREDITS_ISSUED: <Icon.CurrencyExchange />,
  CREDIT_TRANSFERED: <Icon.BoxArrowRight />,
  RETIRE_REQUESTED: <Icon.BoxArrowInDown />,
  RETIRE_APPROVED: <Icon.Check2Circle />,
  RETIRE_REJECTED: <Icon.FileX />,
  RETIRE_CANCELLED: <Icon.X />,
  DEFAULT: <FileOutlined />,
};

/**
 * Display-only audit-trail override — DEMO ONLY, OFF BY DEFAULT.
 *
 * Only active when the web build sets VITE_APP_ENABLE_DEMO_OVERRIDES="true"
 * (see ../../DemoOverride/demoOverride.tsx). Otherwise the localStorage key
 * below is never read and the timeline shows exactly what was recorded. When
 * active, every entry it rewrites carries a "Display override active" tag.
 *
 * Why it exists: under the Law on Climate Change the authorisation chain is
 * validation report -> NAMEM evaluates -> the Ministry of Economy and
 * Development consents -> MECC approves and issues the Letter of
 * Authorisation. The prototype does not implement that chain: a single
 * DNA_APPROVED on the validation report, taken by a NAMEM account, both
 * authorises the project and generates the letter (it writes the AUTHORISED
 * and CREDITS_AUTHORISED audit entries against that one NAMEM user). So the
 * recorded trail names one national authority — and the AUTHORISED entry's
 * stock wording even names UNDP — where the law assigns the determination to
 * MECC. The demo presents the process as the law describes it, so the trail
 * can be told which body acted at each step.
 *
 * This changes rendered text and NOTHING else. It does not alter what was
 * recorded, what is fetched, or anything sent to the server; the audit rows
 * themselves are untouched. Absent or empty, the timeline renders exactly as
 * it did before. A malformed value is ignored silently — it must never take
 * the page down.
 *
 * localStorage key: demoTimelineOverride
 *   JSON object keyed by audit log type (e.g. "AUTHORISED") or, for a single
 *   row, by that row's numeric entry id as a string (id wins over logType).
 *   Each value is either
 *     - a plain string, used as the acting body, or
 *     - an object: {
 *         body?:        acting organisation, substituted for the actor
 *         name?:        acting officer; with body it renders "name, body"
 *         title?:       replaces the step's title outright
 *         description?: replaces the step's description sentence outright
 *         time?:        replaces the rendered timestamp (verbatim string)
 *       }
 *   Any field left out falls through to the real value.
 *
 * Set / clear from the browser console:
 *   localStorage.setItem('demoTimelineOverride', JSON.stringify({
 *     VALIDATION_REPORT_APPROVED: { body: 'National Agency for Meteorology and Environmental Monitoring (NAMEM)' },
 *     AUTHORISED: {
 *       title: 'Project Authorised',
 *       description: 'The Letter of Authorisation was issued by the Ministry of Environment and Climate Change (MECC), on NAMEM\u2019s evaluation and the Ministry of Economy and Development\u2019s consent',
 *     },
 *     CREDITS_AUTHORISED: { body: 'Ministry of Environment and Climate Change (MECC)' },
 *   }));
 *   localStorage.removeItem('demoTimelineOverride');
 */
interface DemoTimelineEntryOverride {
  body?: string;
  name?: string;
  title?: string;
  description?: string;
  time?: string;
}

type DemoTimelineOverride = Record<string, DemoTimelineEntryOverride>;

const readDemoTimelineOverride = (): DemoTimelineOverride => {
  if (!demoOverridesEnabled()) return {};
  try {
    const raw = localStorage.getItem("demoTimelineOverride");
    if (!raw || !raw.trim()) return {};
    const parsed = JSON.parse(raw.trim());
    if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) return {};
    const out: DemoTimelineOverride = {};
    for (const key of Object.keys(parsed)) {
      const value = (parsed as Record<string, unknown>)[key];
      if (typeof value === "string") {
        out[key] = { body: value };
      } else if (value && typeof value === "object" && !Array.isArray(value)) {
        out[key] = value as DemoTimelineEntryOverride;
      }
      // Anything else (number, null, array) is ignored rather than thrown on.
    }
    return out;
  } catch {
    // A malformed value must never take the timeline down.
    return {};
  }
};

// Demo override only. Entry id is the more specific key, so it wins.
const overrideForLog = (
  overrides: DemoTimelineOverride,
  log: any
): DemoTimelineEntryOverride => {
  if (!log) return {};
  return (
    (log.id !== undefined && log.id !== null && overrides[String(log.id)]) ||
    (log.logType && overrides[log.logType]) ||
    {}
  );
};

// Demo override only. The stock descriptions interpolate log.name — the
// signed-in officer's personal name — so naming a body is done by swapping
// that value before the sentence is built, which covers every log type at
// once. With both a name and a body the two read together, matching the
// header's "name · org" chip.
const displayActor = (
  override: DemoTimelineEntryOverride,
  realName: string
): string => {
  if (override.name && override.body) return `${override.name}, ${override.body}`;
  return override.name || override.body || realName;
};

interface ProgrammeHistoryStepsProps {
  historyData: ProgrammeLog[];
  translator: any;
}

const formatString = (langTag: string, vargs: any[], t: any) => {
  const str = t(langTag);
  const parts = str.split("{}");
  let insertAt = 1;
  for (const arg of vargs) {
    parts.splice(insertAt, 0, arg);
    insertAt += 2;
  }
  return parts.join("");
};

const getLogDescription = (log: any, t: any) => {
  const countryName = import.meta.env.VITE_APP_COUNTRY_NAME || "CountryX";
  switch (log.logType) {
    case ProjectActivityStage.PENDING:
      return formatString(
        "slcfProgrammeTimeline:programmeCreatedDescription",
        [log.name],
        t
      );
      break;
    case ProjectActivityStage.APPROVED:
      return formatString(
        "slcfProgrammeTimeline:infApprovedDescription",
        [log.name],
        t
      );
      break;
    case ProjectActivityStage.REJECTED:
      return formatString(
        "slcfProgrammeTimeline:infRejectedDescription",
        [log.name],
        t
      );
      break;
    case ProjectActivityStage.NO_OBJECTION_LETTER_GENERATED:
      return formatString(
        "slcfProgrammeTimeline:noObjectionLetterGeneratedDescription",
        [],
        t
      );
    case ProjectActivityStage.PDD_SUBMITTED:
      return formatString(
        "slcfProgrammeTimeline:pddSubmittedDescription",
        [log.name],
        t
      );
    case ProjectActivityStage.PDD_REJECTED_BY_CERTIFIER:
      return formatString(
        "slcfProgrammeTimeline:pddRejectedDescription",
        [log.name],
        t
      );
    case ProjectActivityStage.PDD_APPROVED_BY_CERTIFIER:
      return formatString(
        "slcfProgrammeTimeline:pddApprovedDescription",
        [log.name],
        t
      );
    case ProjectActivityStage.PDD_REJECTED_BY_DNA:
      return formatString(
        "slcfProgrammeTimeline:pddRejectedDescription",
        [log.name],
        t
      );
    case ProjectActivityStage.PDD_APPROVED_BY_DNA:
      return formatString(
        "slcfProgrammeTimeline:pddApprovedDescription",
        [log.name],
        t
      );
    case ProjectActivityStage.VALIDATION_REPORT_SUBMITTED:
      return formatString(
        "slcfProgrammeTimeline:validationReportCreatedDescription",
        [log.name],
        t
      );
    case ProjectActivityStage.VALIDATION_REPORT_REJECTED:
      return formatString(
        "slcfProgrammeTimeline:validationReportRejectedDescription",
        [log.name],
        t
      );
    case ProjectActivityStage.AUTHORISED:
      return formatString("slcfProgrammeTimeline:authorisedDescription", [], t);
    case ProjectActivityStage.CREDITS_AUTHORISED:
      return formatString(
        "slcfProgrammeTimeline:creditsAuthorisedDescription",
        [log.data.amount],
        t
      );
    case ProjectActivityStage.MONITORING_REPORT_SUBMITTED:
      return formatString(
        "slcfProgrammeTimeline:monitoringReportCreatedDescription",
        [log.name],
        t
      );
    case ProjectActivityStage.MONITORING_REPORT_REJECTED:
      return formatString(
        "slcfProgrammeTimeline:monitoringReportRejectedDescription",
        [log.name],
        t
      );
    case ProjectActivityStage.MONITORING_REPORT_APPROVED:
      return formatString(
        "slcfProgrammeTimeline:monitoringReportApprovedDescription",
        [log.name],
        t
      );
    case ProjectActivityStage.VERIFICATION_REPORT_SUBMITTED:
      return formatString(
        "slcfProgrammeTimeline:verificationReportCreatedDescription",
        [log.name],
        t
      );
    case ProjectActivityStage.VERIFICATION_REPORT_REJECTED:
      return formatString(
        "slcfProgrammeTimeline:verificationReportRejectedDescription",
        [log.name],
        t
      );
    case ProjectActivityStage.VERIFICATION_REPORT_APPROVED:
      return formatString(
        "slcfProgrammeTimeline:verificationReportApprovedDescription",
        [log.name],
        t
      );
    case ProjectActivityStage.CREDITS_ISSUED:
      return formatString(
        "slcfProgrammeTimeline:creditIssuedDescription",
        [log.data.amount],
        t
      );
    case ProjectActivityStage.CREDIT_TRANSFERED:
      return formatString(
        "slcfProgrammeTimeline:creditTransferedDescription",
        [log.data.amount, log.toCompanyName, log.fromCompanyName],
        t
      );
    case ProjectActivityStage.RETIRE_REQUESTED:
      return formatString(
        "slcfProgrammeTimeline:retireRequestedDescription",
        [log.data.amount, log.fromCompanyName, log.data.retirementType],
        t
      );
    case ProjectActivityStage.RETIRE_CANCELLED:
      return formatString(
        "slcfProgrammeTimeline:retirementCancelledDescription",
        [log.data.retirementType, log.data.amount, log.fromCompanyName],
        t
      );
    case ProjectActivityStage.RETIRE_APPROVED:
      return formatString(
        "slcfProgrammeTimeline:retirementApprovedDescription",
        [log.data.retirementType, log.data.amount, log.fromCompanyName],
        t
      );
    case ProjectActivityStage.RETIRE_REJECTED:
      return formatString(
        "slcfProgrammeTimeline:retirementRejectedDescription",
        [log.data.retirementType, log.data.amount, log.fromCompanyName],
        t
      );
    default:
      break;
    // case 'CREATE_COST_QUOTATION':
    //   return formatString(
    //     'slcfProgrammeTimeline:costQuoteCreatedDescription',
    //     [log.name, countryName],
    //     t
    //   );
    //   break;
    // case 'CREATE_PROJECT_PROPOSAL':
    //   return formatString(
    //     'slcfProgrammeTimeline:proposalCreatedDescription',
    //     [log.name, countryName],
    //     t
    //   );
    //   break;
    // case 'CREATE_VALIDATION_AGREEMENT':
    //   return formatString(
    //     'slcfProgrammeTimeline:validationAgreementCreatedDescription',
    //     [log.name, countryName],
    //     t
    //   );
    //   break;
    // case 'PROJECT_PROPOSAL_ACCEPTED':
    //   return formatString(
    //     'slcfProgrammeTimeline:projectProposalAcceptedDescription',
    //     [log.name],
    //     t
    //   );
    //   break;
    // case 'PROJECT_PROPOSAL_REJECTED':
    //   return formatString(
    //     'slcfProgrammeTimeline:projectProposalRejectedDescription',
    //     [log.name],
    //     t
    //   );
    //   break;
    // case 'CMA_CREATE':
    //   return formatString('slcfProgrammeTimeline:cmaCreatedDescription', [log.name], t);
    //   break;
    // case 'CMA_APPROVED':
    //   return formatString(
    //     'slcfProgrammeTimeline:cmaApprovedDescription',
    //     [log.name, countryName],
    //     t
    //   );
    //   break;
    // case 'CMA_REJECTED':
    //   return formatString(
    //     'slcfProgrammeTimeline:cmaRejectedDescription',
    //     [log.name, countryName],
    //     t
    //   );
    //   break;
    // case 'VALIDATION_REPORT_CREATED':
    //   return formatString(
    //     'slcfProgrammeTimeline:validationReportCreatedDescription',
    //     [log.name, countryName],
    //     t
    //   );
    //   break;
    // case 'VALIDATION_REPORT_APPROVED':
    //   return formatString(
    //     'slcfProgrammeTimeline:validationReportApprovedDescription',
    //     [log.name],
    //     t
    //   );
    //   break;
    // case 'AUTHORISED':
    //   return formatString('slcfProgrammeTimeline:authorisedDescription', [], t);
    //   break;
    // case 'VALIDATION_REPORT_REJECTED':
    //   return formatString(
    //     'slcfProgrammeTimeline:validationReportRejectedDescription',
    //     [log.name],
    //     t
    //   );
    //   break;
    // case 'MONITORING_CREATE':
    //   return formatString(
    //     'slcfProgrammeTimeline:monitoringReportCreatedDescription',
    //     [log.name],
    //     t
    //   );
    //   break;
    // case 'MONITORING_REJECTED':
    //   return formatString(
    //     'slcfProgrammeTimeline:monitoringReportRejectedDescription',
    //     [log.name, countryName],
    //     t
    //   );
    //   break;
    // case 'MONITORING_APPROVED':
    //   return formatString(
    //     'slcfProgrammeTimeline:monitoringReportApprovedDescription',
    //     [log.name, countryName],
    //     t
    //   );
    //   break;
    // case 'VERIFICATION_CREATE':
    //   return formatString(
    //     'slcfProgrammeTimeline:verificationReportCreatedDescription',
    //     [log.name, countryName],
    //     t
    //   );
    //   break;
    // case 'VERIFICATION_APPROVED':
    //   return formatString(
    //     'slcfProgrammeTimeline:verificationReportApprovedDescription',
    //     [log.name],
    //     t
    //   );
    //   break;
    // case 'VERIFICATION_REJECTED':
    //   return formatString(
    //     'slcfProgrammeTimeline:verificationReportRejectedDescription',
    //     [log.name],
    //     t
    //   );
    //   break;
    // case 'CREDIT_ISSUED':
    //   return formatString(
    //     'slcfProgrammeTimeline:creditIssuedDescription',
    //     [log.data.creditIssued],
    //     t
    //   );
    //   break;
    // case 'TRANSFER_REQUESTED':
    //   return formatString(
    //     'slcfProgrammeTimeline:transferRequestedDescription',
    //     [log.name, log.data.creditAmount, log.toCompanyName],
    //     t
    //   );
    //   break;
    // case 'TRANSFER_APPROVED':
    //   return formatString(
    //     'slcfProgrammeTimeline:transferApprovedDescription',
    //     [log.name, countryName],
    //     t
    //   );
    //   break;
    // case 'TRANSFER_CANCELLED':
    //   return formatString(
    //     'slcfProgrammeTimeline:transferCancelledDescription',
    //     [log.name, log.data.creditAmount],
    //     t
    //   );
    //   break;
    // case 'TRANSFER_REJECTED':
    //   return formatString(
    //     'slcfProgrammeTimeline:transferRejectedDescription',
    //     [log.name, countryName, log.data.creditAmount, log.toCompanyName],
    //     t
    //   );
    //   break;
    // case 'RETIRE_REQUESTED':
    //   return formatString(
    //     'slcfProgrammeTimeline:retireRequestedDescription',
    //     [log.name, log.data.creditAmount],
    //     t
    //   );
    //   break;
    // case 'RETIRE_APPROVED':
    //   return formatString(
    //     'slcfProgrammeTimeline:retireApprovedDescription',
    //     [log.name, countryName],
    //     t
    //   );
    //   break;
    // case 'RETIRE_CANCELLED':
    //   return formatString(
    //     'slcfProgrammeTimeline:retireCancelledDescription',
    //     [log.name, log.data.creditAmount],
    //     t
    //   );
    //   break;
    // case 'RETIRE_REJECTED':
    //   return formatString(
    //     'slcfProgrammeTimeline:retireRejectedDescription',
    //     [log.name, countryName, log.data.creditAmount],
    //     t
    //   );
    //   break;
  }
};

const getLogTitle = (logType: any) => {
  switch (logType) {
    case ProjectActivityStage.PENDING:
      return "slcfProgrammeTimeline:programmeCreatedTitle";
      break;
    case ProjectActivityStage.APPROVED:
      return "slcfProgrammeTimeline:infApprovedTitle";
      break;
    case ProjectActivityStage.REJECTED:
      return "slcfProgrammeTimeline:infRejectedTitle";
      break;
    case ProjectActivityStage.NO_OBJECTION_LETTER_GENERATED:
      return "slcfProgrammeTimeline:noObjectionLetterGeneratedTitle";
      break;
    case ProjectActivityStage.PDD_SUBMITTED:
      return "slcfProgrammeTimeline:pddSubmttedTitle";
      break;
    case ProjectActivityStage.PDD_APPROVED_BY_CERTIFIER:
      return "slcfProgrammeTimeline:pddApprovedICTitle";
      break;
    case ProjectActivityStage.PDD_REJECTED_BY_CERTIFIER:
      return "slcfProgrammeTimeline:pddRejectedICTitle";
      break;
    case ProjectActivityStage.PDD_APPROVED_BY_DNA:
      return "slcfProgrammeTimeline:pddApprovedDNATitle";
      break;
    case ProjectActivityStage.PDD_REJECTED_BY_DNA:
      return "slcfProgrammeTimeline:pddRejectedDNATitle";
      break;
    case ProjectActivityStage.VALIDATION_REPORT_SUBMITTED:
      return "slcfProgrammeTimeline:validationReportCreatedTitle";
      break;
    case ProjectActivityStage.VALIDATION_REPORT_REJECTED:
      return "slcfProgrammeTimeline:validationReportRejectedTitle";
      break;
    case ProjectActivityStage.AUTHORISED:
      return "slcfProgrammeTimeline:authorisedTitle";
      break;
    case ProjectActivityStage.CREDITS_AUTHORISED:
      return "slcfProgrammeTimeline:creditsAuthorisedTitle";
      break;
    case ProjectActivityStage.MONITORING_REPORT_SUBMITTED:
      return "slcfProgrammeTimeline:monitoringReportCreatedTitle";
      break;
    case ProjectActivityStage.MONITORING_REPORT_APPROVED:
      return "slcfProgrammeTimeline:monitoringReportApprovedTitle";
      break;
    case ProjectActivityStage.MONITORING_REPORT_REJECTED:
      return "slcfProgrammeTimeline:monitoringReportRejectedTitle";
      break;
    case ProjectActivityStage.VERIFICATION_REPORT_SUBMITTED:
      return "slcfProgrammeTimeline:verificationReportCreatedTitle";
      break;
    case ProjectActivityStage.VERIFICATION_REPORT_REJECTED:
      return "slcfProgrammeTimeline:verificationReportRejectedTitle";
      break;
    case ProjectActivityStage.VERIFICATION_REPORT_APPROVED:
      return "slcfProgrammeTimeline:verificationReportApprovedTitle";
      break;
    case ProjectActivityStage.CREDITS_ISSUED:
      return "slcfProgrammeTimeline:creditIssuedTitle";
      break;
    case ProjectActivityStage.CREDIT_TRANSFERED:
      return "slcfProgrammeTimeline:creditTransferedTitle";
      break;
    case ProjectActivityStage.RETIRE_APPROVED:
      return "slcfProgrammeTimeline:retirementApprovedTitle";
      break;
    case ProjectActivityStage.RETIRE_REJECTED:
      return "slcfProgrammeTimeline:retirementRejectedTitle";
      break;
    case ProjectActivityStage.RETIRE_CANCELLED:
      return "slcfProgrammeTimeline:retirementCancelledTitle";
      break;
    case ProjectActivityStage.RETIRE_REQUESTED:
      return "slcfProgrammeTimeline:retireRequestedTitle";
      break;
    default:
      break;
  }
};

const ProgrammeHistoryStepsComponent: React.FC<ProgrammeHistoryStepsProps> = ({
  historyData,
  translator,
}) => {
  const t = translator;
  const location = useLocation();

  // Demo override only — see readDemoTimelineOverride above (returns {} unless
  // the build flag is on). Keyed on the route so it is re-read on every
  // navigation instead of being cached for the session.
  const demoOverrides = useMemo(
    () => readDemoTimelineOverride(),
    [location.pathname, location.search]
  );

  const items = historyData.map((log) => {
    // Demo override only. Everything below affects rendered text alone —
    // `log` itself is never mutated and nothing is sent anywhere.
    const demo = overrideForLog(demoOverrides, log);
    const overridden = Boolean(
      demo.name || demo.body || demo.title || demo.description || demo.time
    );
    const displayLog =
      demo.name || demo.body
        ? { ...log, name: displayActor(demo, log.name) }
        : log;

    return {
      title: overridden ? (
        <span>
          {demo.title || t(getLogTitle(log.logType))}{" "}
          <DemoOverrideTag style={{ marginLeft: 6 }} />
        </span>
      ) : (
        t(getLogTitle(log.logType))
      ),
      subTitle:
        demo.time ||
        DateTime.fromMillis(Number(log.createdTime)).toFormat(dateTimeFormat),
      description: (
        <div>
          <div>{demo.description || getLogDescription(displayLog, t)}</div>
          {log.data?.ref && (
            <div>{`${t("slcfProgrammeTimeline:ref")} : ${log.data?.ref}`}</div>
          )}
          {log.data && log.data.remarks && (
            <p className="remarks">
              <span>{`${t("slcfProgrammeTimeline:remarks")}`}</span>:{" "}
              {log.data.remarks}
            </p>
          )}
        </div>
      ),
      icon: (
        <span className={`${log.logType.toLowerCase()} timeline-icon`}>
          {logTypeIcons[log.logType] || logTypeIcons.DEFAULT}
        </span>
      ),
    };
  });

  return (
    <Steps
      direction="vertical"
      current={0} // Set current step as needed
      items={items}
    />
  );
};

export default ProgrammeHistoryStepsComponent;
