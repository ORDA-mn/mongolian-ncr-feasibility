import { ActivityStateEnum } from "../enum/activity.state.enum";
import { ProjectLifecycleStatus } from "../enum/project-lifecycle-status.enum";
import { ProjectProposalStage } from "../enum/projectProposalStage.enum";

const AUTHORISED_STAGES = [
  ProjectProposalStage.AUTHORISED,
  ProjectProposalStage.AUTHORIZED,
];

// projectProposalStage -> Art. 8.7.2 pre-authorization status. Rejections
// (REJECTED_*, VALIDATION_DNA_REJECTED, PDD_REJECTED_*) are not distinct
// Art. 8.7.2 statuses - they loop back for resubmission rather than
// terminating the lifecycle, so they map to the status the project was at
// before the rejection. PROPOSED needs no list: it is the fall-through in
// derivePreAuthorisationStatus (SUBMITTED_INF, REJECTED_INF,
// SUBMITTED_PROPOSAL, REJECTED_PROPOSAL, PENDING, REJECTED, and anything
// unrecognised).

const NO_OBJECTION_LETTER_ISSUED_STAGES = [
  ProjectProposalStage.APPROVED_INF,
  ProjectProposalStage.SUBMITTED_COST_QUOTATION,
  ProjectProposalStage.SUBMITTED_VALIDATION_AGREEMENT,
  ProjectProposalStage.ACCEPTED_PROPOSAL,
  ProjectProposalStage.SUBMITTED_CMA,
  ProjectProposalStage.REJECTED_CMA,
  ProjectProposalStage.APPROVED_CMA,
  ProjectProposalStage.APPROVED,
  ProjectProposalStage.PDD_SUBMITTED,
  ProjectProposalStage.PDD_REJECTED_BY_CERTIFIER,
  ProjectProposalStage.PDD_APPROVED_BY_CERTIFIER,
  ProjectProposalStage.PDD_REJECTED_BY_DNA,
];

const UNDER_VALIDATION_STAGES = [
  ProjectProposalStage.VALIDATION_PENDING,
  ProjectProposalStage.REJECTED_VALIDATION,
  ProjectProposalStage.VALIDATION_REPORT_SUBMITTED,
  ProjectProposalStage.VALIDATION_DNA_REJECTED,
];

const VALIDATION_COMPLETED_STAGES = [
  ProjectProposalStage.PDD_APPROVED_BY_DNA,
  ProjectProposalStage.VALIDATION_DNA_APPROVED,
];

const ACTIVITY_STAGE_MAP: Record<ActivityStateEnum, ProjectLifecycleStatus> = {
  [ActivityStateEnum.MONITORING_REPORT_UPLOADED]:
    ProjectLifecycleStatus.IMPLEMENTING,
  [ActivityStateEnum.MONITORING_REPORT_VERIFIED]:
    ProjectLifecycleStatus.IMPLEMENTING,
  [ActivityStateEnum.MONITORING_REPORT_REJECTED]:
    ProjectLifecycleStatus.IMPLEMENTING,
  [ActivityStateEnum.VERIFICATION_REPORT_UPLOADED]:
    ProjectLifecycleStatus.IMPLEMENTING,
  [ActivityStateEnum.VERIFICATION_REPORT_VERIFIED]:
    ProjectLifecycleStatus.VERIFICATION_COMPLETED,
  [ActivityStateEnum.VERIFICATION_REPORT_REJECTED]:
    ProjectLifecycleStatus.IMPLEMENTING,
};

export interface ProjectLifecycleStatusProjectInput {
  projectProposalStage: ProjectProposalStage | string;
  creditIssued?: number;
  creditRetired?: number;
  creditTransferred?: number;
  creditInternationallyTransferred?: number;
}

export interface ProjectLifecycleStatusActivityInput {
  stage: ActivityStateEnum | string;
  activityLastUpdatedDate?: number;
}

function derivePreAuthorisationStatus(
  projectProposalStage: ProjectProposalStage | string
): ProjectLifecycleStatus {
  if (VALIDATION_COMPLETED_STAGES.includes(projectProposalStage as ProjectProposalStage)) {
    return ProjectLifecycleStatus.VALIDATION_COMPLETED;
  }
  if (UNDER_VALIDATION_STAGES.includes(projectProposalStage as ProjectProposalStage)) {
    return ProjectLifecycleStatus.UNDER_VALIDATION;
  }
  if (NO_OBJECTION_LETTER_ISSUED_STAGES.includes(projectProposalStage as ProjectProposalStage)) {
    return ProjectLifecycleStatus.NO_OBJECTION_LETTER_ISSUED;
  }
  return ProjectLifecycleStatus.PROPOSED;
}

// Computed on read from projectProposalStage, activities[], and cumulative
// credit fields - not a stored/gated field. Covers 10 of the 14 Art. 8.7.2
// statuses; AUTHORIZATION_REQUESTED, REGISTERED, SUSPENDED, and
// CANCELLED_OR_INVALIDATED have no backing data yet (see the TODOs on
// ProjectLifecycleStatus) so this function never returns them.
//
// Known limitation carried over from the prior version of this function:
// once project.creditIssued > 0 (true forever after the *first* cycle ever
// issues credits), this permanently takes the credit-disposition branch and
// never re-inspects activities[] again. So IMPLEMENTING/VERIFICATION_COMPLETED
// for a second monitoring/verification cycle that starts after the first
// credit issuance will not be reflected here. Fixing it means deriving status
// from the latest cycle's activities rather than from cumulative credit
// totals; see docs/HANDOVER.md (Known limitations).
export function deriveProjectLifecycleStatus(
  project: ProjectLifecycleStatusProjectInput,
  activities: ProjectLifecycleStatusActivityInput[] = []
): ProjectLifecycleStatus {
  const isAuthorised = AUTHORISED_STAGES.includes(
    project.projectProposalStage as ProjectProposalStage
  );

  if (!isAuthorised) {
    return derivePreAuthorisationStatus(project.projectProposalStage);
  }

  const creditIssued = project.creditIssued || 0;

  if (creditIssued <= 0) {
    const latestActivity = [...activities].sort(
      (a, b) => (b.activityLastUpdatedDate || 0) - (a.activityLastUpdatedDate || 0)
    )[0];
    if (latestActivity && ACTIVITY_STAGE_MAP[latestActivity.stage as ActivityStateEnum]) {
      return ACTIVITY_STAGE_MAP[latestActivity.stage as ActivityStateEnum];
    }
    return ProjectLifecycleStatus.AUTHORIZED;
  }

  const creditRetired = project.creditRetired || 0;
  const creditTransferred = project.creditTransferred || 0;
  const creditInternationallyTransferred =
    project.creditInternationallyTransferred || 0;
  const totalDisposed =
    creditRetired + creditTransferred + creditInternationallyTransferred;

  if (totalDisposed >= creditIssued) {
    return ProjectLifecycleStatus.CLOSED;
  }
  if (totalDisposed > 0) {
    return ProjectLifecycleStatus.TRANSFER_IN_PROGRESS;
  }
  return ProjectLifecycleStatus.CREDIT_ISSUANCE_IN_PROGRESS;
}
