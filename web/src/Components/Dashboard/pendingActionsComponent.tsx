import { FC } from 'react';
import { List, Row, Col, Button, Skeleton, Tooltip, Empty } from 'antd';
import {
  ShieldPlus,
  ArrowRepeat,
  InfoCircle,
  ChevronDoubleRight,
  ClipboardData,
  PatchCheck,
} from 'react-bootstrap-icons';
import {
  ActivityEntityResponse,
  ProjectEntityResponse,
} from '../../Definitions/InterfacesAndType/dashboard.interface';
import { ProjectProposalStage } from '../../Definitions/Enums/projectProposalStage.enum';
import { ActivityStateEnum } from '../../Definitions/Enums/activityStatus.enum';
import { CompanyTableDataType } from '../../Definitions/Definitions/companyManagement.definitions';
import { ROUTES } from '../../Config/uiRoutingConfig';
import { useNavigate } from 'react-router-dom';

// Mongolia NCR demo: a pending dual-signature gate (see approvalGate
// register/pending endpoints and PendingSignoffsPage) surfaced here so
// AUTHORITY_PRIMARY/AUTHORITY_SECONDARY users see it without navigating
// away from the dashboard.
export interface PendingApprovalGateItem {
  targetType: string;
  targetRef: string;
  payload?: Record<string, unknown>;
  signAs: 'Primary' | 'Secondary';
}

export interface PendingActionsCardItemProps {
  pendingActionData?: ProjectEntityResponse[];
  approvalGatePending?: PendingApprovalGateItem[];
  pendingOrganisations?: CompanyTableDataType[];
  loading: boolean;
  toolTipText: string;
  t: any;
}

const patchCheckColor = 'rgba(24, 144, 255, 1)';

const clipBoardColor = 'rgba(133, 54, 255, 1)';
const shieldPlusColor = 'rgba(223, 197, 0, 1)';
const arrowRepeatColor = 'rgba(24, 144, 255, 1)';
const orgApprovalColor = 'rgba(114, 46, 209, 1)';

export function getNextTaskForProjectProposalStage(stage: ProjectProposalStage): {
  icon: JSX.Element;
  nextTask: string;
} {
  switch (stage) {
    case ProjectProposalStage.PENDING:
      return {
        icon: <ClipboardData color={clipBoardColor} />,
        nextTask: 'Approve/Reject the INF',
      };
    case ProjectProposalStage.APPROVED:
      return { icon: <ShieldPlus color={shieldPlusColor} />, nextTask: 'Submit the PDD' };
    case ProjectProposalStage.PDD_SUBMITTED:
      return {
        icon: <ClipboardData color="" />,
        nextTask: 'Approve/Reject the PDD',
      };
    case ProjectProposalStage.PDD_REJECTED_BY_CERTIFIER:
      return { icon: <ArrowRepeat color={arrowRepeatColor} />, nextTask: 'Re-submit the PDD' };
    case ProjectProposalStage.PDD_APPROVED_BY_CERTIFIER:
      return {
        icon: <ClipboardData color={clipBoardColor} />,
        nextTask: 'Approve/Reject the PDD',
      };
    case ProjectProposalStage.PDD_REJECTED_BY_DNA:
      return { icon: <ArrowRepeat color={arrowRepeatColor} />, nextTask: 'Re-submit the PDD' };
    case ProjectProposalStage.PDD_APPROVED_BY_DNA:
      return {
        icon: <ShieldPlus color={shieldPlusColor} />,
        nextTask: 'Submit the Validation Report',
      };
    case ProjectProposalStage.VALIDATION_REPORT_SUBMITTED:
      return {
        icon: <ClipboardData color={clipBoardColor} />,
        nextTask: 'Appove/Reject the Validation Report',
      };
    case ProjectProposalStage.VALIDATION_REPORT_REJECTED:
      return {
        icon: <ArrowRepeat color={arrowRepeatColor} />,
        nextTask: 'Re-submit the Validation Report',
      };
    case ProjectProposalStage.AUTHORISED:
      return {
        icon: <ShieldPlus color={shieldPlusColor} />,
        nextTask: 'Create the Monitoring Report',
      };
    default:
      return { icon: <ArrowRepeat />, nextTask: '' };
  }
}

export function getNextTaskForActivity(status: ActivityStateEnum): {
  icon: JSX.Element;
  nextTask: string;
} {
  switch (status) {
    case ActivityStateEnum.MONITORING_REPORT_UPLOADED:
      return {
        icon: <ClipboardData color={clipBoardColor} />,
        nextTask: 'Approve/Reject the Monitoring Report',
      };
    case ActivityStateEnum.MONITORING_REPORT_REJECTED:
      return {
        icon: <ArrowRepeat color={arrowRepeatColor} />,
        nextTask: 'Re-Submit the Monitoring Report',
      };
    case ActivityStateEnum.MONITORING_REPORT_VERIFIED:
      return {
        icon: <ShieldPlus color={shieldPlusColor} />,
        nextTask: 'Submit the Verification Report',
      };
    case ActivityStateEnum.VERIFICATION_REPORT_UPLOADED:
      return {
        icon: <ClipboardData color={clipBoardColor} />,
        nextTask: 'Approve/Reject Verification report',
      };
    case ActivityStateEnum.VERIFICATION_REPORT_REJECTED:
      return {
        icon: <ArrowRepeat color={arrowRepeatColor} />,
        nextTask: 'Re-Submit the Verification Report',
      };
    case ActivityStateEnum.VERIFICATION_REPORT_VERIFIED:
      return { icon: <ShieldPlus color={shieldPlusColor} />, nextTask: 'Issue Credits' };
    default:
      return { icon: <ArrowRepeat />, nextTask: '' };
  }
}

export const PendingActionsComponent: FC<PendingActionsCardItemProps> = ({
  pendingActionData,
  approvalGatePending,
  pendingOrganisations,
  loading,
  toolTipText,
  t,
}) => {
  const navigate = useNavigate();

  if (loading) {
    return (
      <div className="statistics-and-pie-card height-pie-rem">
        <div style={{ marginTop: '50px' }}>
          <Skeleton active />
          <Skeleton active />
        </div>
      </div>
    );
  }

  const hasApprovalGateItems = !!approvalGatePending && approvalGatePending.length > 0;
  const hasPendingOrgItems = !!pendingOrganisations && pendingOrganisations.length > 0;

  if (
    (!pendingActionData || pendingActionData.length === 0) &&
    !hasApprovalGateItems &&
    !hasPendingOrgItems
  ) {
    return (
      <div className="statistics-and-pie-card height-pie-rem">
        <div className="pending-task-section">
          <Row justify={'start'} className="title-section">
            <div className="title">{t('pendingTask')}</div>
            <div className="info-container">
              <Tooltip
                arrowPointAtCenter
                placement="bottomRight"
                trigger="hover"
                title={toolTipText}
              >
                <InfoCircle color="#000000" size={17} />
              </Tooltip>
            </div>
          </Row>
          <Empty image={Empty.PRESENTED_IMAGE_SIMPLE} description={t('noPendingActions')} />
        </div>
      </div>
    );
  }

  const flattenedData: Array<{
    id: string;
    projectTitle: string;
    icon: JSX.Element;
    nextTask: string;
    route?: string;
    navState?: Record<string, unknown>;
  }> = [];

  (pendingActionData ?? []).forEach((project) => {
    if (!project.activities || project.activities.length === 0) {
      const { icon, nextTask } = getNextTaskForProjectProposalStage(project.projectProposalStage);

      flattenedData.push({
        id: project.refId,
        projectTitle: project.title,
        icon,
        nextTask,
      });
    } else {
      project.activities.forEach((activity: ActivityEntityResponse) => {
        const { icon, nextTask } = getNextTaskForActivity(activity.state);
        flattenedData.push({
          id: project.refId,
          projectTitle: project.title,
          icon,
          nextTask,
        });
      });
    }
  });

  (approvalGatePending ?? []).forEach((gate) => {
    const projectTitle =
      (gate.payload?.projectName as string) ||
      (gate.payload?.blockId as string) ||
      `${gate.targetType} #${gate.targetRef}`;

    flattenedData.push({
      id: `${gate.targetType}:${gate.targetRef}`,
      projectTitle,
      icon: <PatchCheck color={patchCheckColor} />,
      nextTask:
        gate.signAs === 'Primary'
          ? t('registry:signoffs.signAsPrimary')
          : t('registry:signoffs.signAsSecondary'),
      route: ROUTES.PENDING_SIGNOFFS,
    });
  });

  (pendingOrganisations ?? []).forEach((org) => {
    flattenedData.push({
      id: `org:${org.companyId}`,
      projectTitle:
        org.name ?? t('registry:dashboard.organisationNumber', { id: org.companyId }),
      icon: <PatchCheck color={orgApprovalColor} />,
      nextTask: t('registry:dashboard.approveRejectOrganisation'),
      route: ROUTES.VIEW_ORGANIZATION_PROFILE,
      navState: { record: org },
    });
  });

  return (
    <div className="statistics-and-pie-card height-pie-rem">
      <div className="pending-task-section">
        <Row justify={'start'} className="title-section">
          <div className="title">{t('pendingTask')}</div>
          <div className="info-container">
            <Tooltip arrowPointAtCenter placement="bottomRight" trigger="hover" title={toolTipText}>
              <InfoCircle color="#000000" size={17} />
            </Tooltip>
          </div>
        </Row>

        <div className="pending-item-list">
          <List
            dataSource={flattenedData}
            locale={{
              emptyText: (
                <Empty
                  image={Empty.PRESENTED_IMAGE_SIMPLE}
                  description={flattenedData.length === 0 ? t('noPendingActions') : null}
                />
              ),
            }}
            renderItem={(item) => (
              <List.Item
                key={item.id}
                style={{
                  background: '#f9fafb',
                  marginBottom: 8,
                  borderRadius: 8,
                  padding: '12px 16px',
                }}
              >
                <Row
                  className="pending-action-row"
                  style={{ width: '100%' }}
                  gutter={[16, 16]}
                  align="middle"
                  wrap={true}
                >
                  <Col flex="auto">
                    <div style={{ fontWeight: 500 }}>{item.projectTitle}</div>
                  </Col>

                  <Col>
                    <Row justify={'start'} align="middle" gutter={8} wrap={true}>
                      <Col>{item.icon}</Col>
                      <Col>{item.nextTask}</Col>
                    </Row>
                  </Col>

                  <Col>
                    <Button
                      type="default"
                      className="pending-action-button"
                      icon={
                        <ChevronDoubleRight
                          className="pending-action-button-icon"
                          color="rgba(22, 177, 255, 1)"
                        />
                      }
                      onClick={() => {
                        navigate(
                          item.route ?? ROUTES.PROGRAMME_DETAILS_BY_ID(String(item.id)),
                          item.navState ? { state: item.navState } : undefined
                        );
                      }}
                    />
                  </Col>
                </Row>
              </List.Item>
            )}
          />
        </div>
      </div>
    </div>
  );
};
