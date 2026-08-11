import { CheckOutlined } from '@ant-design/icons';
import * as Icon from 'react-bootstrap-icons';
import { ProjectLifecycleStatus } from '../../Definitions/Enums/programmeStage.enum';
import {
  getCycleCurrentStep,
  getMonitoringStepIcon,
  getVerificationStepIcon,
  isCycleCreditIssued,
} from './activityCycleSteps.util';

export { getCycleCurrentStep, isCycleCreditIssued };

// Display labels/colors for all 14 Art. 8.7.2 statuses. Four of these
// (AUTHORIZATION_REQUESTED, REGISTERED, SUSPENDED, CANCELLED_OR_INVALIDATED)
// have no backing data yet — deriveProjectLifecycleStatus never returns them
// (see backend project-lifecycle-status.enum.ts TODOs and docs/TODO.md) — they're
// labeled here so the reference sequence stays complete for whenever that
// data exists.
export const STATUS_LABELS: Record<ProjectLifecycleStatus, string> = {
  [ProjectLifecycleStatus.PROPOSED]: 'Proposed',
  [ProjectLifecycleStatus.NO_OBJECTION_LETTER_ISSUED]: 'No-Objection Letter Issued',
  [ProjectLifecycleStatus.UNDER_VALIDATION]: 'Under Validation',
  [ProjectLifecycleStatus.VALIDATION_COMPLETED]: 'Validation Completed',
  [ProjectLifecycleStatus.AUTHORIZATION_REQUESTED]: 'Authorization Requested',
  [ProjectLifecycleStatus.AUTHORIZED]: 'Authorized — Awaiting Monitoring Report',
  [ProjectLifecycleStatus.REGISTERED]: 'Registered',
  [ProjectLifecycleStatus.IMPLEMENTING]: 'Implementing',
  [ProjectLifecycleStatus.VERIFICATION_COMPLETED]: 'Verification Completed',
  [ProjectLifecycleStatus.CREDIT_ISSUANCE_IN_PROGRESS]: 'Credit Issuance In Progress',
  [ProjectLifecycleStatus.TRANSFER_IN_PROGRESS]: 'Transfer In Progress',
  [ProjectLifecycleStatus.SUSPENDED]: 'Suspended',
  [ProjectLifecycleStatus.CLOSED]: 'Closed',
  [ProjectLifecycleStatus.CANCELLED_OR_INVALIDATED]: 'Cancelled Or Invalidated',
};

// Plain per-status names (Art. 8.7.2 wording) for the historical checklist —
// distinct from STATUS_LABELS above, which carries richer current-status
// phrasing (e.g. "Authorized — Awaiting Monitoring Report") meant for a
// single active tag, not a list of 14 step titles.
export const STATUS_TITLES: Record<ProjectLifecycleStatus, string> = {
  [ProjectLifecycleStatus.PROPOSED]: 'Proposed',
  [ProjectLifecycleStatus.NO_OBJECTION_LETTER_ISSUED]: 'No-Objection Letter Issued',
  [ProjectLifecycleStatus.UNDER_VALIDATION]: 'Under Validation',
  [ProjectLifecycleStatus.VALIDATION_COMPLETED]: 'Validation Completed',
  [ProjectLifecycleStatus.AUTHORIZATION_REQUESTED]: 'Authorization Requested',
  [ProjectLifecycleStatus.AUTHORIZED]: 'Authorized',
  [ProjectLifecycleStatus.REGISTERED]: 'Registered',
  [ProjectLifecycleStatus.IMPLEMENTING]: 'Implementing',
  [ProjectLifecycleStatus.VERIFICATION_COMPLETED]: 'Verification Completed',
  [ProjectLifecycleStatus.CREDIT_ISSUANCE_IN_PROGRESS]: 'Credit Issuance In Progress',
  [ProjectLifecycleStatus.TRANSFER_IN_PROGRESS]: 'Transfer In Progress',
  [ProjectLifecycleStatus.SUSPENDED]: 'Suspended',
  [ProjectLifecycleStatus.CLOSED]: 'Closed',
  [ProjectLifecycleStatus.CANCELLED_OR_INVALIDATED]: 'Cancelled Or Invalidated',
};

// Art. 8.7.2's own declaration order (8.7.2.1-14).
export const STATUS_ORDER: ProjectLifecycleStatus[] = [
  ProjectLifecycleStatus.PROPOSED,
  ProjectLifecycleStatus.NO_OBJECTION_LETTER_ISSUED,
  ProjectLifecycleStatus.UNDER_VALIDATION,
  ProjectLifecycleStatus.VALIDATION_COMPLETED,
  ProjectLifecycleStatus.AUTHORIZATION_REQUESTED,
  ProjectLifecycleStatus.AUTHORIZED,
  ProjectLifecycleStatus.REGISTERED,
  ProjectLifecycleStatus.IMPLEMENTING,
  ProjectLifecycleStatus.VERIFICATION_COMPLETED,
  ProjectLifecycleStatus.CREDIT_ISSUANCE_IN_PROGRESS,
  ProjectLifecycleStatus.TRANSFER_IN_PROGRESS,
  ProjectLifecycleStatus.SUSPENDED,
  ProjectLifecycleStatus.CLOSED,
  ProjectLifecycleStatus.CANCELLED_OR_INVALIDATED,
];

export const STATUS_TAG_COLORS: Record<ProjectLifecycleStatus, string> = {
  [ProjectLifecycleStatus.PROPOSED]: 'default',
  [ProjectLifecycleStatus.NO_OBJECTION_LETTER_ISSUED]: 'blue',
  [ProjectLifecycleStatus.UNDER_VALIDATION]: 'processing',
  [ProjectLifecycleStatus.VALIDATION_COMPLETED]: 'green',
  [ProjectLifecycleStatus.AUTHORIZATION_REQUESTED]: 'processing',
  [ProjectLifecycleStatus.AUTHORIZED]: 'default',
  [ProjectLifecycleStatus.REGISTERED]: 'default',
  [ProjectLifecycleStatus.IMPLEMENTING]: 'processing',
  [ProjectLifecycleStatus.VERIFICATION_COMPLETED]: 'green',
  [ProjectLifecycleStatus.CREDIT_ISSUANCE_IN_PROGRESS]: 'gold',
  [ProjectLifecycleStatus.TRANSFER_IN_PROGRESS]: 'cyan',
  [ProjectLifecycleStatus.SUSPENDED]: 'error',
  [ProjectLifecycleStatus.CLOSED]: 'default',
  [ProjectLifecycleStatus.CANCELLED_OR_INVALIDATED]: 'error',
};

export const isPostAuthorisationStage = (status?: ProjectLifecycleStatus) =>
  !!status &&
  status !== ProjectLifecycleStatus.PROPOSED &&
  status !== ProjectLifecycleStatus.NO_OBJECTION_LETTER_ISSUED &&
  status !== ProjectLifecycleStatus.UNDER_VALIDATION &&
  status !== ProjectLifecycleStatus.VALIDATION_COMPLETED &&
  status !== ProjectLifecycleStatus.AUTHORIZATION_REQUESTED;

export const getPostAuthorisationStepStatus = (status?: ProjectLifecycleStatus) => {
  if (!isPostAuthorisationStage(status)) {
    return 'wait';
  }
  if (status === ProjectLifecycleStatus.AUTHORIZED) {
    return 'process';
  }
  return 'finish';
};

// One monitoring/verification/issuance cycle per ActivityEntity — a project can
// accumulate many of these over its life (one per monitoring period), so this
// renders as a repeating group rather than as fixed steps.
export const getCycleVintageYear = (activity: any): string | undefined =>
  activity?.creditIssued?.[0]?.vintage;

// Same pattern as getDispositionTags' project-level "Credits Issued (N)"
// total below, just summed over this cycle's own creditIssued array
// instead of the project-wide aggregate.
export const getCycleCreditAmount = (activity: any): number =>
  (activity?.creditIssued || []).reduce(
    (sum: number, c: any) => sum + (Number(c.creditAmount) || 0),
    0
  );

export const getCycleTag = (activity: any): { color: string; label: string } => {
  switch (activity?.stage) {
    case 'MONITORING_REPORT_UPLOADED':
      return { color: 'processing', label: 'Monitoring Report Submitted' };
    case 'MONITORING_REPORT_REJECTED':
      return { color: 'error', label: 'Monitoring Report Rejected' };
    case 'MONITORING_REPORT_VERIFIED':
      return { color: 'green', label: 'Monitoring Report Approved' };
    case 'VERIFICATION_REPORT_UPLOADED':
      return { color: 'processing', label: 'Verification Report Submitted' };
    case 'VERIFICATION_REPORT_REJECTED':
      return { color: 'error', label: 'Verification Report Rejected' };
    case 'VERIFICATION_REPORT_VERIFIED':
      return {
        color: 'gold',
        label: `Credits Issued (${getCycleCreditAmount(activity)})`,
      };
    default:
      return { color: 'default', label: 'In Progress' };
  }
};

export const buildCycleSteps = (activity: any) => {
  const monitoringIcon = getMonitoringStepIcon(activity.stage);
  const verificationIcon = getVerificationStepIcon(activity.stage);
  return [
    {
      title: 'Monitoring Report',
      icon: <span className={monitoringIcon.className}>{monitoringIcon.icon}</span>,
    },
    {
      title: 'Verification Report',
      icon: <span className={verificationIcon.className}>{verificationIcon.icon}</span>,
    },
    {
      title: 'Credit Issuance',
      icon: (
        <span
          className={isCycleCreditIssued(activity.stage) ? 'step-icon-completed' : 'step-icon-pending'}
        >
          {isCycleCreditIssued(activity.stage) ? <CheckOutlined /> : <Icon.Hourglass />}
        </span>
      ),
    },
  ];
};

// Non-repeating disposition against the cumulative credit pool, derived client-side
// from the same raw fields deriveProjectLifecycleStatus uses on the backend — this
// keeps the per-cycle accordion above from being confused by the single
// projectLifecycleStatus enum going stale once any credits have ever been issued
// (backend/services/libs/shared/src/project-management/project-lifecycle-status.util.ts).
export const getDispositionTags = (
  programmeDetails: any
): { color: string; label: string }[] => {
  const creditIssued = Number(programmeDetails?.creditIssued) || 0;
  if (creditIssued <= 0) {
    return [];
  }
  const creditRetired = Number(programmeDetails?.creditRetired) || 0;
  const creditTransferred = Number(programmeDetails?.creditTransferred) || 0;
  const creditInternationallyTransferred =
    Number(programmeDetails?.creditInternationallyTransferred) || 0;
  const totalDisposed = creditRetired + creditTransferred + creditInternationallyTransferred;

  const tags: { color: string; label: string }[] = [
    { color: 'gold', label: `Credits Issued (${creditIssued})` },
  ];
  if (creditTransferred > 0) {
    tags.push({ color: 'cyan', label: `Credits Transferred (${creditTransferred})` });
  }
  if (creditInternationallyTransferred > 0) {
    tags.push({
      color: 'blue',
      label: `Credits Transferred Internationally (${creditInternationallyTransferred})`,
    });
  }
  if (creditRetired > 0) {
    tags.push({ color: 'purple', label: `Credits Retired (${creditRetired})` });
  }
  if (totalDisposed >= creditIssued) {
    tags.push({ color: 'default', label: 'Closed' });
  }
  return tags;
};
