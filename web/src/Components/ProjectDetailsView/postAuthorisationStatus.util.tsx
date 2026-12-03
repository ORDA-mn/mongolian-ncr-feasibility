import { CheckOutlined } from '@ant-design/icons';
import * as Icon from 'react-bootstrap-icons';
import i18next from 'i18next';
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
// (see the TODOs in backend project-lifecycle-status.enum.ts) — they're
// labeled here so the reference sequence stays complete for whenever that
// data exists.
//
// Values are keys under registry:postAuthorisation.statuses; the text is
// looked up when getStatusTitle/getStatusLabel is called, so it follows the
// current language.
const STATUS_KEYS: Record<ProjectLifecycleStatus, string> = {
  [ProjectLifecycleStatus.PROPOSED]: 'proposed',
  [ProjectLifecycleStatus.NO_OBJECTION_LETTER_ISSUED]: 'noObjectionLetterIssued',
  [ProjectLifecycleStatus.UNDER_VALIDATION]: 'underValidation',
  [ProjectLifecycleStatus.VALIDATION_COMPLETED]: 'validationCompleted',
  [ProjectLifecycleStatus.AUTHORIZATION_REQUESTED]: 'authorizationRequested',
  [ProjectLifecycleStatus.AUTHORIZED]: 'authorized',
  [ProjectLifecycleStatus.REGISTERED]: 'registered',
  [ProjectLifecycleStatus.IMPLEMENTING]: 'implementing',
  [ProjectLifecycleStatus.VERIFICATION_COMPLETED]: 'verificationCompleted',
  [ProjectLifecycleStatus.CREDIT_ISSUANCE_IN_PROGRESS]: 'creditIssuanceInProgress',
  [ProjectLifecycleStatus.TRANSFER_IN_PROGRESS]: 'transferInProgress',
  [ProjectLifecycleStatus.SUSPENDED]: 'suspended',
  [ProjectLifecycleStatus.CLOSED]: 'closed',
  [ProjectLifecycleStatus.CANCELLED_OR_INVALIDATED]: 'cancelledOrInvalidated',
};

// Plain per-status names (Art. 8.7.2 wording) for the historical checklist —
// distinct from getStatusLabel below, which carries richer current-status
// phrasing (e.g. "Authorized — Awaiting Monitoring Report") meant for a
// single active tag, not a list of 14 step titles.
export const getStatusTitle = (status: ProjectLifecycleStatus): string =>
  i18next.t(`registry:postAuthorisation.statuses.${STATUS_KEYS[status]}`);

export const getStatusLabel = (status: ProjectLifecycleStatus): string =>
  status === ProjectLifecycleStatus.AUTHORIZED
    ? i18next.t('registry:postAuthorisation.authorizedAwaitingMonitoringReport')
    : getStatusTitle(status);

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
      return {
        color: 'processing',
        label: i18next.t('registry:postAuthorisation.cycleTags.monitoringReportSubmitted'),
      };
    case 'MONITORING_REPORT_REJECTED':
      return {
        color: 'error',
        label: i18next.t('registry:postAuthorisation.cycleTags.monitoringReportRejected'),
      };
    case 'MONITORING_REPORT_VERIFIED':
      return {
        color: 'green',
        label: i18next.t('registry:postAuthorisation.cycleTags.monitoringReportApproved'),
      };
    case 'VERIFICATION_REPORT_UPLOADED':
      return {
        color: 'processing',
        label: i18next.t('registry:postAuthorisation.cycleTags.verificationReportSubmitted'),
      };
    case 'VERIFICATION_REPORT_REJECTED':
      return {
        color: 'error',
        label: i18next.t('registry:postAuthorisation.cycleTags.verificationReportRejected'),
      };
    case 'VERIFICATION_REPORT_VERIFIED':
      return {
        color: 'gold',
        label: i18next.t('registry:postAuthorisation.creditsIssued', {
          amount: getCycleCreditAmount(activity),
        }),
      };
    default:
      return {
        color: 'default',
        label: i18next.t('registry:postAuthorisation.cycleTags.inProgress'),
      };
  }
};

export const buildCycleSteps = (activity: any) => {
  const monitoringIcon = getMonitoringStepIcon(activity.stage);
  const verificationIcon = getVerificationStepIcon(activity.stage);
  return [
    {
      title: i18next.t('registry:postAuthorisation.cycleSteps.monitoringReport'),
      icon: <span className={monitoringIcon.className}>{monitoringIcon.icon}</span>,
    },
    {
      title: i18next.t('registry:postAuthorisation.cycleSteps.verificationReport'),
      icon: <span className={verificationIcon.className}>{verificationIcon.icon}</span>,
    },
    {
      title: i18next.t('registry:postAuthorisation.cycleSteps.creditIssuance'),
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
    {
      color: 'gold',
      label: i18next.t('registry:postAuthorisation.creditsIssued', { amount: creditIssued }),
    },
  ];
  if (creditTransferred > 0) {
    tags.push({
      color: 'cyan',
      label: i18next.t('registry:postAuthorisation.creditsTransferred', {
        amount: creditTransferred,
      }),
    });
  }
  if (creditInternationallyTransferred > 0) {
    tags.push({
      color: 'blue',
      label: i18next.t('registry:postAuthorisation.creditsTransferredInternationally', {
        amount: creditInternationallyTransferred,
      }),
    });
  }
  if (creditRetired > 0) {
    tags.push({
      color: 'purple',
      label: i18next.t('registry:postAuthorisation.creditsRetired', { amount: creditRetired }),
    });
  }
  if (totalDisposed >= creditIssued) {
    tags.push({
      color: 'default',
      label: i18next.t('registry:postAuthorisation.dispositionClosed'),
    });
  }
  return tags;
};
