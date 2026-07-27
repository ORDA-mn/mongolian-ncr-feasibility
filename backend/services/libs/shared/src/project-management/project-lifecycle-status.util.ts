import { ActivityStateEnum } from "../enum/activity.state.enum";
import { ProjectLifecycleStatus } from "../enum/project-lifecycle-status.enum";
import { ProjectProposalStage } from "../enum/projectProposalStage.enum";

const AUTHORISED_STAGES = [
  ProjectProposalStage.AUTHORISED,
  ProjectProposalStage.AUTHORIZED,
];

const ACTIVITY_STAGE_MAP: Record<ActivityStateEnum, ProjectLifecycleStatus> = {
  [ActivityStateEnum.MONITORING_REPORT_UPLOADED]:
    ProjectLifecycleStatus.MONITORING_REPORT_SUBMITTED,
  [ActivityStateEnum.MONITORING_REPORT_VERIFIED]:
    ProjectLifecycleStatus.MONITORING_REPORT_APPROVED,
  [ActivityStateEnum.MONITORING_REPORT_REJECTED]:
    ProjectLifecycleStatus.MONITORING_REPORT_REJECTED,
  [ActivityStateEnum.VERIFICATION_REPORT_UPLOADED]:
    ProjectLifecycleStatus.VERIFICATION_REPORT_SUBMITTED,
  [ActivityStateEnum.VERIFICATION_REPORT_VERIFIED]:
    ProjectLifecycleStatus.VERIFICATION_REPORT_APPROVED,
  [ActivityStateEnum.VERIFICATION_REPORT_REJECTED]:
    ProjectLifecycleStatus.VERIFICATION_REPORT_REJECTED,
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

export function deriveProjectLifecycleStatus(
  project: ProjectLifecycleStatusProjectInput,
  activities: ProjectLifecycleStatusActivityInput[] = []
): ProjectLifecycleStatus {
  const isAuthorised = AUTHORISED_STAGES.includes(
    project.projectProposalStage as ProjectProposalStage
  );

  if (!isAuthorised) {
    return String(project.projectProposalStage).includes("REJECTED")
      ? ProjectLifecycleStatus.REJECTED
      : ProjectLifecycleStatus.PENDING;
  }

  const creditIssued = project.creditIssued || 0;

  if (creditIssued <= 0) {
    const latestActivity = [...activities].sort(
      (a, b) => (b.activityLastUpdatedDate || 0) - (a.activityLastUpdatedDate || 0)
    )[0];
    if (latestActivity && ACTIVITY_STAGE_MAP[latestActivity.stage as ActivityStateEnum]) {
      return ACTIVITY_STAGE_MAP[latestActivity.stage as ActivityStateEnum];
    }
    return ProjectLifecycleStatus.AUTHORISED;
  }

  const creditRetired = project.creditRetired || 0;
  const creditTransferred = project.creditTransferred || 0;
  const creditInternationallyTransferred =
    project.creditInternationallyTransferred || 0;
  const totalDisposed =
    creditRetired + creditTransferred + creditInternationallyTransferred;

  if (totalDisposed >= creditIssued) {
    return ProjectLifecycleStatus.PROJECT_CLOSED;
  }
  if (creditInternationallyTransferred > 0) {
    return ProjectLifecycleStatus.CREDIT_INTERNATIONALLY_TRANSFERRED;
  }
  if (creditTransferred > 0) {
    return ProjectLifecycleStatus.CREDIT_TRANSFERED;
  }
  if (creditRetired > 0) {
    return ProjectLifecycleStatus.CREDIT_RETIRED;
  }
  return ProjectLifecycleStatus.CREDITS_ISSUED;
}
