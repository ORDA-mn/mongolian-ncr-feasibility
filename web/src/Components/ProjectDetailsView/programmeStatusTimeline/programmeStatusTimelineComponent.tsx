/* eslint-disable no-unused-vars */
/* eslint-disable @typescript-eslint/no-unused-vars */
import React from 'react';
import { Collapse, Steps, Tag } from 'antd';
import {
  CloseCircleFilled,
  NotificationOutlined,
  ReadOutlined,
  CloseOutlined,
  FileDoneOutlined,
  SafetyCertificateOutlined,
  LikeOutlined,
  CheckOutlined,
  CloseCircleOutlined,
} from '@ant-design/icons';
import './programmeStatusTimelineComponent.scss';
import * as Icon from 'react-bootstrap-icons';
import { getProjectProposalStageEnumVal } from '../../../Definitions/Definitions/programme.definitions';
import {
  ProjectProposalStage,
  ProjectLifecycleStatus,
} from '../../../Definitions/Enums/programmeStage.enum';
import MockupBadge from '../../MockupBadge/mockupBadge';
import {
  getCycleCurrentStep,
  getMonitoringStepIcon,
  getVerificationStepIcon,
  isCycleCreditIssued,
} from '../activityCycleSteps.util';

interface ProgrammeStatusTimelineComponentProps {
  programmeDetails: any;
  translator: any;
}

enum StatusKeys {
  SUBMITTED = 'submitted',
  APPROVED = 'approved',
  REJECTED = 'rejected',
  PENDING = 'pending',
}

const getCurrentStep = (stage: ProjectProposalStage) => {
  switch (getProjectProposalStageEnumVal(stage)) {
    case ProjectProposalStage.PENDING:
      return 0;
    case ProjectProposalStage.REJECTED:
      return 0;
    case ProjectProposalStage.APPROVED:
      return 1;
    case ProjectProposalStage.PDD_SUBMITTED:
      return 2;
    case ProjectProposalStage.PDD_APPROVED_BY_CERTIFIER:
      return 2;
    case ProjectProposalStage.PDD_REJECTED_BY_CERTIFIER:
      return 2;
    case ProjectProposalStage.PDD_REJECTED_BY_DNA:
      return 2;
    case ProjectProposalStage.PDD_APPROVED_BY_DNA:
      return 2;
    case ProjectProposalStage.VALIDATION_REPORT_SUBMITTED:
      return 3;
    case ProjectProposalStage.VALIDATION_REPORT_REJECTED:
      return 3;
    case ProjectProposalStage.AUTHORISED:
      return 4;
    default:
      return 0;
  }
};

const getINFContent = (stage: ProjectProposalStage, t: any) => {
  switch (getProjectProposalStageEnumVal(stage)) {
    case ProjectProposalStage.PENDING:
      return {
        subTitle: t('slcfRoadmapTimeline:submitted'),
        statusKey: StatusKeys.SUBMITTED,
        icon: <NotificationOutlined />,
        className: 'inf-submitted',
        subTaskOne: true,
        subTaskTwo: false,
      };
    case ProjectProposalStage.APPROVED:
      return {
        subTitle: t('slcfRoadmapTimeline:approved'),
        statusKey: StatusKeys.APPROVED,
        icon: <Icon.CheckCircleFill />,
        className: 'inf-approved',
        subTaskOne: true,
        subTaskTwo: true,
      };

    case ProjectProposalStage.REJECTED:
      return {
        subTitle: t('slcfRoadMapTimeline:rejected'),
        statusKey: StatusKeys.REJECTED,
        icon: <CloseCircleOutlined />,
        subTaskOne: true,
        subTaskTwo: true,
      };
    default:
      return {
        subTitle: t('slcfRoadmapTimeline:approved'),
        statusKey: StatusKeys.APPROVED,
        icon: <Icon.CheckCircleFill />,
        // className: 'inf-approved',
        subTaskOne: true,
        subTaskTwo: true,
      };
  }
};
// future
const getNoObjectionLetterContent = (stage: ProjectProposalStage, t: any) => {
  console.log('-------------stage-----------', stage);
  switch (getProjectProposalStageEnumVal(stage)) {
    case ProjectProposalStage.PENDING:
      return {
        subTitle: t('slcfRoadmapTimeline:pending'),
        statusKey: StatusKeys.PENDING,
        icon: <ReadOutlined />,
        className: 'no-objection-letter-pending',
        subTaskOne: true,
      };
    case ProjectProposalStage.REJECTED:
      return {
        subTitle: t('slcfRoadmapTimeline:pending'),
        statusKey: StatusKeys.REJECTED,
        icon: <CloseOutlined />,
        className: 'no-objection-letter-pending',
        subTaskOne: true,
      };
    default:
      return {
        subTitle: t('slcfRoadmapTimeline:issued'),
        statusKey: StatusKeys.APPROVED,
        className: 'no-objection-letter-generated',
        icon: <Icon.CheckCircleFill />,
        subTaskOne: true,
      };
  }
};

const getPDDContent = (stage: ProjectProposalStage, t: any) => {
  switch (getProjectProposalStageEnumVal(stage)) {
    case ProjectProposalStage.PENDING:
    case ProjectProposalStage.APPROVED:
    case ProjectProposalStage.REJECTED:
      return {
        subTitle: t('slcfRoadmapTimeline:pending'),
        statusKey: StatusKeys.PENDING,
        icon: <FileDoneOutlined />,
        className: 'pdd-pending',
        subTaskOne: false,
        subTaskTwo: false,
      };
    case ProjectProposalStage.PDD_SUBMITTED:
      return {
        subTitle: t('slcfRoadmapTimeline:submitted'),
        statusKey: StatusKeys.SUBMITTED,
        icon: <FileDoneOutlined />,
        className: 'pdd-submitted',
        subTaskOne: true,
        subTaskTwo: false,
        subTaskThree: false,
      };
    case ProjectProposalStage.PDD_APPROVED_BY_CERTIFIER:
      return {
        subTitle: t('slcfRoadmapTimeline:submitted'),
        statusKey: StatusKeys.APPROVED,
        icon: <FileDoneOutlined />,
        className: 'pdd-submitted',
        subTaskOne: true,
        subTaskTwo: true,
        subTaskThree: false,
      };
    case ProjectProposalStage.PDD_REJECTED_BY_CERTIFIER:
      return {
        subTitle: t('slcfRoadmapTimeline:rejected'),
        statusKey: StatusKeys.REJECTED,
        icon: <CloseCircleFilled />,
        className: 'pdd-rejected',
        subTaskOne: true,
        subTaskTwo: false,
        subTaskThree: null,
      };
    case ProjectProposalStage.PDD_REJECTED_BY_DNA:
      return {
        subTitle: t('slcfRoadmapTimeline:rejected'),
        statusKey: StatusKeys.REJECTED,
        icon: <CloseCircleFilled />,
        className: 'pdd-rejected',
        subTaskOne: true,
        subTaskTwo: true,
        subTaskThree: false,
      };
    default:
      return {
        subTitle: t('slcfRoadmapTimeline:approved'),
        statusKey: 'approved',
        icon: <Icon.CheckCircleFill />,
        className: 'pdd-approved',
        subTaskOne: true,
        subTaskTwo: true,
        subTaskThree: true,
      };
  }
};

const getValidationContent = (stage: ProjectProposalStage, t: any) => {
  switch (getProjectProposalStageEnumVal(stage)) {
    case ProjectProposalStage.PENDING:
    case ProjectProposalStage.APPROVED:
    case ProjectProposalStage.REJECTED:
    case ProjectProposalStage.PDD_SUBMITTED:
    case ProjectProposalStage.PDD_APPROVED_BY_CERTIFIER:
    case ProjectProposalStage.PDD_APPROVED_BY_DNA:
    case ProjectProposalStage.PDD_REJECTED_BY_CERTIFIER:
    case ProjectProposalStage.PDD_REJECTED_BY_DNA:
      return {
        subTitle: t('slcfRoadmapTimeline:pending'),
        statusKey: StatusKeys.PENDING,
        icon: <SafetyCertificateOutlined />,
        className: 'validation-pending',
        subTaskOne: false,
        subTaskTwo: false,
        subTaskThree: false,
      };

    case ProjectProposalStage.VALIDATION_REPORT_SUBMITTED:
      return {
        subTitle: t('slcfRoadmapTimeline:submitted'),
        statusKey: StatusKeys.SUBMITTED,
        icon: <SafetyCertificateOutlined />,
        className: 'validation-submitted',
        subTaskOne: true,
        subTaskTwo: false,
        subTaskThree: false,
      };
    case ProjectProposalStage.VALIDATION_REPORT_REJECTED:
      return {
        subTitle: t('slcfRoadmapTimeline:rejected'),
        statusKey: StatusKeys.REJECTED,
        icon: <CloseCircleFilled />,
        className: 'validation-rejected',
        subTaskOne: true,
        subTaskTwo: false,
        subTaskThree: false,
      };
    default:
      return {
        subTitle: t('slcfRoadmapTimeline:approved'),
        statusKey: StatusKeys.APPROVED,
        icon: <Icon.CheckCircleFill />,
        className: 'validation-pending',
        subTaskOne: false,
        subTaskTwo: false,
      };
  }
};

const POST_AUTH_LABELS: Partial<Record<ProjectLifecycleStatus, string>> = {
  [ProjectLifecycleStatus.AUTHORISED]: 'Awaiting Monitoring Report',
  [ProjectLifecycleStatus.MONITORING_REPORT_SUBMITTED]: 'Monitoring Report Submitted',
  [ProjectLifecycleStatus.MONITORING_REPORT_REJECTED]: 'Monitoring Report Rejected',
  [ProjectLifecycleStatus.MONITORING_REPORT_APPROVED]: 'Monitoring Report Approved',
  [ProjectLifecycleStatus.VERIFICATION_REPORT_SUBMITTED]: 'Verification Report Submitted',
  [ProjectLifecycleStatus.VERIFICATION_REPORT_REJECTED]: 'Verification Report Rejected',
  [ProjectLifecycleStatus.VERIFICATION_REPORT_APPROVED]: 'Verification Report Approved',
  [ProjectLifecycleStatus.CREDITS_ISSUED]: 'Credits Issued',
  [ProjectLifecycleStatus.CREDIT_TRANSFERED]: 'Credits Transferred',
  [ProjectLifecycleStatus.CREDIT_INTERNATIONALLY_TRANSFERRED]:
    'Credits Transferred Internationally',
  [ProjectLifecycleStatus.CREDIT_RETIRED]: 'Credits Retired',
  [ProjectLifecycleStatus.PROJECT_CLOSED]: 'Project Closed',
};

const POST_AUTH_TAG_COLORS: Partial<Record<ProjectLifecycleStatus, string>> = {
  [ProjectLifecycleStatus.AUTHORISED]: 'default',
  [ProjectLifecycleStatus.MONITORING_REPORT_SUBMITTED]: 'processing',
  [ProjectLifecycleStatus.MONITORING_REPORT_REJECTED]: 'error',
  [ProjectLifecycleStatus.MONITORING_REPORT_APPROVED]: 'green',
  [ProjectLifecycleStatus.VERIFICATION_REPORT_SUBMITTED]: 'processing',
  [ProjectLifecycleStatus.VERIFICATION_REPORT_REJECTED]: 'error',
  [ProjectLifecycleStatus.VERIFICATION_REPORT_APPROVED]: 'green',
  [ProjectLifecycleStatus.CREDITS_ISSUED]: 'gold',
  [ProjectLifecycleStatus.CREDIT_TRANSFERED]: 'cyan',
  [ProjectLifecycleStatus.CREDIT_INTERNATIONALLY_TRANSFERRED]: 'blue',
  [ProjectLifecycleStatus.CREDIT_RETIRED]: 'purple',
  [ProjectLifecycleStatus.PROJECT_CLOSED]: 'default',
};

const isPostAuthorisationStage = (status?: ProjectLifecycleStatus) =>
  !!status &&
  status !== ProjectLifecycleStatus.PENDING &&
  status !== ProjectLifecycleStatus.REJECTED;

const getPostAuthorisationStepStatus = (status?: ProjectLifecycleStatus) => {
  if (!isPostAuthorisationStage(status)) {
    return 'wait';
  }
  if (
    status === ProjectLifecycleStatus.MONITORING_REPORT_REJECTED ||
    status === ProjectLifecycleStatus.VERIFICATION_REPORT_REJECTED
  ) {
    return 'error';
  }
  if (status === ProjectLifecycleStatus.AUTHORISED) {
    return 'process';
  }
  return 'finish';
};

// One monitoring/verification/issuance cycle per ActivityEntity — a project can
// accumulate many of these over its life (one per monitoring period), so this
// renders as a repeating group rather than as fixed steps.
const getCycleVintageYear = (activity: any): string | undefined =>
  activity?.creditIssued?.[0]?.vintage;

// Same pattern as getDispositionTags' project-level "Credits Issued (N)"
// total below, just summed over this cycle's own creditIssued array
// instead of the project-wide aggregate.
const getCycleCreditAmount = (activity: any): number =>
  (activity?.creditIssued || []).reduce(
    (sum: number, c: any) => sum + (Number(c.creditAmount) || 0),
    0
  );

const getCycleTag = (activity: any): { color: string; label: string } => {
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

const buildCycleSteps = (activity: any) => {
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
// (backend/services/libs/shared/src/project-management/project-lifecycle-status.util.ts:64-83).
const getDispositionTags = (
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
    tags.push({ color: 'default', label: 'Project Closed' });
  }
  return tags;
};

const ProgrammeStatusTimelineComponent: React.FC<ProgrammeStatusTimelineComponentProps> = ({
  programmeDetails,
  translator,
}) => {
  const t = translator;
  // programmeDetails.projectProposalStage = ProjectProposalStage.VALIDATION_REPORT_REJECTED;
  const currentStep = getCurrentStep(programmeDetails.projectProposalStage);
  const infContent = getINFContent(programmeDetails.projectProposalStage, t);
  const noObjectionLetterContent = getNoObjectionLetterContent(
    programmeDetails.projectProposalStage,
    t
  );
  const pddContent = getPDDContent(programmeDetails.projectProposalStage, t); // need to update
  const validationContent = getValidationContent(programmeDetails.projectProposalStage, t); // need to update

  const projectLifecycleStatus: ProjectLifecycleStatus | undefined =
    programmeDetails.projectLifecycleStatus;
  const postAuthReached = isPostAuthorisationStage(projectLifecycleStatus);
  const postAuthStepStatus = getPostAuthorisationStepStatus(projectLifecycleStatus);
  const postAuthLabel =
    (projectLifecycleStatus && POST_AUTH_LABELS[projectLifecycleStatus]) ||
    'Pending Authorisation';
  const postAuthTagColor =
    (projectLifecycleStatus && POST_AUTH_TAG_COLORS[projectLifecycleStatus]) || 'default';
  const effectiveCurrentStep = postAuthReached ? 5 : currentStep;

  const activities: any[] = programmeDetails.activities || [];
  const cyclesMostRecentFirst = [...activities].sort(
    (a, b) => Number(b.activityLastUpdatedDate || 0) - Number(a.activityLastUpdatedDate || 0)
  );
  const dispositionTags = getDispositionTags(programmeDetails);

  // projectLifecycleStatus (and postAuthLabel derived from it) goes stale once a
  // later cycle starts after credits have ever been issued (see TODO.md) — while
  // the latest cycle is still in progress, prefer its own real status over the
  // stale enum so the step subtitle doesn't contradict the accordion below it.
  const latestCycle = cyclesMostRecentFirst[0];
  const effectivePostAuthSubTitle =
    latestCycle && !isCycleCreditIssued(latestCycle.stage)
      ? getCycleTag(latestCycle).label
      : postAuthLabel;

  return (
    <Steps
      current={effectiveCurrentStep}
      items={[
        {
          title: t('slcfRoadmapTimeline:infTitle'),
          subTitle: infContent.subTitle,
          description: (
            <div className="item-description">
              <ul>
                {infContent.statusKey === StatusKeys.SUBMITTED && (
                  <>
                    <li className="list-style-none ">
                      <span className="timeline-description-item-complete">
                        <CheckOutlined />
                      </span>
                      {t('slcfRoadmapTimeline:infSubTask1')}
                    </li>
                    <li className="list-style-circle list-style-next">
                      {t('slcfRoadmapTimeline:infSubTask2')}
                    </li>
                  </>
                )}
                {infContent.statusKey === StatusKeys.REJECTED && (
                  <>
                    <li className="list-style-none">
                      <span className="timeline-description-item-complete">
                        <CheckOutlined />
                      </span>
                      {t('slcfRoadmapTimeline:infSubTask1')}
                    </li>
                    <li className="list-style-none">
                      <span className="timeline-description-item-rejected">
                        <CloseOutlined />
                      </span>
                      {t('slcfRoadmapTimeline:infSubTask2')}
                    </li>
                  </>
                )}
                {infContent.statusKey === StatusKeys.APPROVED && (
                  <>
                    <li className="list-style-none">
                      <span className="timeline-description-item-complete">
                        <CheckOutlined />
                      </span>
                      {t('slcfRoadmapTimeline:infSubTask1')}
                    </li>
                    <li className="list-style-none">
                      <span className="timeline-description-item-complete">
                        <CheckOutlined />
                      </span>
                      {t('slcfRoadmapTimeline:infSubTask2')}
                    </li>
                  </>
                )}
                {/* <li className="timeline-description-approved-true">
                  {infContent.subTaskOne && (
                    <span className="timeline-description-item-complete">
                      <CheckOutlined />
                    </span>
                  )}
                  <div>{t('slcfRoadmapTimeline:infSubTask1')}</div>
                </li>
                <li
                  className={`timeline-description-${infContent.statusKey}-${infContent.subTaskTwo}`}
                >
                  {infContent.subTaskTwo ? (
                    infContent.statusKey === StatusKeys.REJECTED ? (
                      <span className="timeline-description-item-rejected">
                        <CloseOutlined />
                      </span>
                    ) : (
                      <span className="timeline-description-item-complete">
                        <CheckOutlined />
                      </span>
                    )
                  ) : null}
                  {t('slcfRoadmapTimeline:infSubTask2')}
                </li> */}
              </ul>
            </div>
          ),
          icon: (
            <div
              className={`${infContent.className}-${
                currentStep === 0 ? 'process' : 'finish'
              } timeline-icon`}
            >
              {infContent.icon}
            </div>
          ),
          status: currentStep === 0 ? 'process' : 'finish',
        },
        {
          title: t('slcfRoadmapTimeline:noObjection'),
          description: (
            <div className="item-description">
              <ul>
                <li
                  className={`timeline-description-${noObjectionLetterContent.statusKey}-${noObjectionLetterContent.subTaskOne}`}
                >
                  {noObjectionLetterContent?.subTaskOne ? (
                    noObjectionLetterContent.statusKey === StatusKeys.REJECTED ? (
                      <span className="timeline-description-item-rejected">
                        <CloseOutlined />
                      </span>
                    ) : noObjectionLetterContent.statusKey === StatusKeys.APPROVED ? (
                      <span className="timeline-description-item-complete">
                        <CheckOutlined />
                      </span>
                    ) : null
                  ) : null}
                  <div>{t('slcfRoadmapTimeline:noObjectionTask1')}</div>
                </li>
              </ul>
            </div>
          ),
          subTitle: noObjectionLetterContent.subTitle,
          icon: (
            <div
              className={`${noObjectionLetterContent.className}-${
                currentStep === 1 ? 'process' : currentStep > 1 ? 'finish' : 'wait'
              } timeline-icon`}
            >
              {noObjectionLetterContent.icon}
            </div>
          ),
          status: currentStep === 1 ? 'process' : currentStep > 1 ? 'finish' : 'wait',
        },
        {
          title: <div className="pdd-title">{t('slcfRoadmapTimeline:pddTitle')}</div>,
          description: (
            <div className="item-description">
              <ul>
                {pddContent?.statusKey === StatusKeys.PENDING && (
                  <>
                    <li className="list-style-circle">{t('slcfRoadmapTimeline:pddSubTask1')}</li>
                    <li className="list-style-circle">{t('slcfRoadmapTimeline:pddSubTask2')}</li>
                    <li className="list-style-circle">{t('slcfRoadmapTimeline:pddSubTask3')}</li>
                  </>
                )}

                {pddContent?.statusKey === StatusKeys.SUBMITTED && (
                  <>
                    <li className="list-style-none">
                      <span className="timeline-description-item-complete">
                        <CheckOutlined />
                      </span>
                      {t('slcfRoadmapTimeline:pddSubTask1')}
                    </li>
                    <li className="list-style-circle list-style-next">
                      {t('slcfRoadmapTimeline:pddSubTask2')}
                    </li>
                    <li className="list-style-circle">{t('slcfRoadmapTimeline:pddSubTask3')}</li>
                  </>
                )}
                {pddContent?.statusKey === StatusKeys.REJECTED && (
                  <>
                    <li className="list-style-none">
                      <span className="timeline-description-item-complete">
                        <CheckOutlined />
                      </span>
                      {t('slcfRoadmapTimeline:pddSubTask1')}
                    </li>
                    <li className={`list-style-none`}>
                      {pddContent.subTaskTwo ? (
                        <>
                          <span className="timeline-description-item-complete">
                            <CheckOutlined />
                          </span>
                          {t('slcfRoadmapTimeline:pddSubTask2')}
                        </>
                      ) : (
                        <>
                          <span className="timeline-description-item-rejected">
                            <CloseOutlined />
                          </span>
                          {t('slcfRoadmapTimeline:pddSubTask2')}
                        </>
                      )}
                    </li>

                    {pddContent.subTaskThree === null ? (
                      <li className="list-style-circle">
                        <span>{t('slcfRoadmapTimeline:pddSubTask3')}</span>
                      </li>
                    ) : pddContent.subTaskThree ? (
                      <li className="list-style-none">
                        <span className="timeline-description-item-complete">
                          <CheckOutlined />
                        </span>
                        {t('slcfRoadmapTimeline:pddSubTask3')}
                      </li>
                    ) : (
                      <li className="list-style-none">
                        <span className="timeline-description-item-rejected">
                          <CloseOutlined />
                        </span>
                        {t('slcfRoadmapTimeline:pddSubTask3')}
                      </li>
                    )}
                  </>
                )}
                {pddContent?.statusKey === StatusKeys.APPROVED && (
                  <>
                    <li className="list-style-none">
                      <span className="timeline-description-item-complete">
                        <CheckOutlined />
                      </span>
                      {t('slcfRoadmapTimeline:pddSubTask1')}
                    </li>
                    <li className={`list-style-none`}>
                      <span className="timeline-description-item-complete">
                        <CheckOutlined />
                      </span>
                      {t('slcfRoadmapTimeline:pddSubTask2')}
                    </li>
                    {pddContent?.subTaskThree ? (
                      <li className="list-style-none">
                        <span className="timeline-description-item-complete">
                          <CheckOutlined />
                        </span>
                        {t('slcfRoadmapTimeline:pddSubTask3')}
                      </li>
                    ) : (
                      <li className="list-style-circle list-style-next">
                        {t('slcfRoadmapTimeline:pddSubTask3')}
                      </li>
                    )}
                  </>
                )}
              </ul>
            </div>
          ),
          subTitle: pddContent.subTitle,
          icon: (
            <div
              className={`${pddContent.className}-${
                currentStep === 2 ? 'process' : currentStep > 2 ? 'finish' : 'wait'
              } timeline-icon`}
            >
              {pddContent.icon}
            </div>
          ),
          status: currentStep === 2 ? 'process' : currentStep > 2 ? 'finish' : 'wait',
        },
        {
          title: t('slcfRoadmapTimeline:validationTitle'),
          description: (
            <div className="item-description">
              <ul>
                {validationContent.statusKey === StatusKeys.PENDING && (
                  <>
                    <li className="list-style-circle">
                      {t('slcfRoadmapTimeline:validationSubTask1part1')}
                      <br />
                      {t('slcfRoadmapTimeline:validationSubTask1part2')}
                    </li>
                    <li className="list-style-circle">
                      {t('slcfRoadmapTimeline:validationSubTask2')}
                    </li>
                    <li className="list-style-circle">
                      {t('slcfRoadmapTimeline:validationSubTask3')}
                    </li>
                  </>
                )}

                {validationContent.statusKey === StatusKeys.SUBMITTED && (
                  <>
                    <li className="list-style-none">
                      <span className="timeline-description-item-complete">
                        <CheckOutlined />
                      </span>
                      {t('slcfRoadmapTimeline:validationSubTask1part1')}
                      <br />
                      {t('slcfRoadmapTimeline:validationSubTask1part2')}
                    </li>
                    <li className="list-style-circle list-style-next">
                      {t('slcfRoadmapTimeline:validationSubTask2')}
                    </li>
                    <li className="list-style-circle">
                      {t('slcfRoadmapTimeline:validationSubTask3')}
                    </li>
                  </>
                )}

                {validationContent.statusKey === StatusKeys.REJECTED && (
                  <>
                    <li className="list-style-none">
                      <span className="timeline-description-item-complete">
                        <CheckOutlined />
                      </span>
                      {t('slcfRoadmapTimeline:validationSubTask1part1')}
                      <br />
                      {t('slcfRoadmapTimeline:validationSubTask1part2')}
                    </li>
                    <li className="list-style-none">
                      <span className="timeline-description-item-rejected">
                        <CloseOutlined />
                      </span>
                      {t('slcfRoadmapTimeline:validationSubTask2')}
                    </li>
                    <li>{t('slcfRoadmapTimeline:validationSubTask3')}</li>
                  </>
                )}

                {validationContent.statusKey === StatusKeys.APPROVED && (
                  <>
                    <li className="list-style-none">
                      <span className="timeline-description-item-complete">
                        <CheckOutlined />
                      </span>
                      {t('slcfRoadmapTimeline:validationSubTask1part1')}
                      <br />
                      {t('slcfRoadmapTimeline:validationSubTask1part2')}
                    </li>
                    <li className="list-style-none">
                      <span className="timeline-description-item-complete">
                        <CheckOutlined />
                      </span>
                      {t('slcfRoadmapTimeline:validationSubTask2')}
                    </li>
                    <li className="list-style-none">
                      <span className="timeline-description-item-complete">
                        <CheckOutlined />
                      </span>
                      {t('slcfRoadmapTimeline:validationSubTask3')}
                    </li>
                  </>
                )}
              </ul>
            </div>
          ),
          subTitle: validationContent.subTitle,
          icon: (
            <div
              className={`${validationContent.className}-${
                currentStep === 3 ? 'process' : currentStep > 3 ? 'finish' : 'wait'
              } timeline-icon`}
            >
              {validationContent.icon}
            </div>
          ),
          status: currentStep === 3 ? 'process' : currentStep > 3 ? 'finish' : 'wait',
        },
        {
          title: 'Monitoring, Verification & Issuance',
          description: (
            <MockupBadge label="Monitoring, Verification, Issuance & Disposition Timeline">
              <div className="item-description post-auth-badge-wrap">
                {postAuthReached && cyclesMostRecentFirst.length > 0 ? (
                  <>
                    <Collapse
                      className="cycle-accordion"
                      defaultActiveKey={[cyclesMostRecentFirst[0].refId || '0']}
                    >
                      {cyclesMostRecentFirst.map((activity, index) => {
                        const cycleNumber = cyclesMostRecentFirst.length - index;
                        const vintage = getCycleVintageYear(activity);
                        const cycleTag = getCycleTag(activity);
                        return (
                          <Collapse.Panel
                            key={activity.refId || String(index)}
                            header={
                              <span className="cycle-panel-header">
                                <span className="cycle-panel-title">
                                  Cycle {cycleNumber}
                                  {vintage ? ` — Vintage ${vintage}` : ''}
                                </span>
                                <Tag color={cycleTag.color}>{cycleTag.label}</Tag>
                              </span>
                            }
                          >
                            <Steps
                              size="small"
                              direction="vertical"
                              current={getCycleCurrentStep(activity.stage)}
                              items={buildCycleSteps(activity)}
                            />
                          </Collapse.Panel>
                        );
                      })}
                    </Collapse>
                    {dispositionTags.length > 0 && (
                      <div className="disposition-summary">
                        <span className="disposition-summary-label">Credit Disposition:</span>
                        {dispositionTags.map((tag) => (
                          <Tag color={tag.color} key={tag.label}>
                            {tag.label}
                          </Tag>
                        ))}
                      </div>
                    )}
                  </>
                ) : (
                  <Tag color={postAuthTagColor}>{postAuthLabel}</Tag>
                )}
              </div>
            </MockupBadge>
          ),
          subTitle: effectivePostAuthSubTitle,
          icon: (
            <div className="timeline-icon">
              <LikeOutlined />
            </div>
          ),
          status: postAuthStepStatus,
        },
      ]}
    />
  );
};

export default ProgrammeStatusTimelineComponent;
