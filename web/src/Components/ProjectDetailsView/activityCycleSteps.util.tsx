import * as Icon from "react-bootstrap-icons";
import { CloseOutlined } from "@ant-design/icons";
import { ActivityStateEnum } from "../../Definitions/Enums/programmeStage.enum";

export const getMonitoringStepIcon = (stage: string) => {
  const className =
    stage === ActivityStateEnum.MONITORING_REPORT_UPLOADED
      ? "step-icon-submitted"
      : stage === ActivityStateEnum.MONITORING_REPORT_REJECTED
      ? "step-icon-rejected"
      : "step-icon-completed";

  const icon =
    stage === ActivityStateEnum.MONITORING_REPORT_UPLOADED ? (
      <Icon.FileText />
    ) : stage === ActivityStateEnum.MONITORING_REPORT_REJECTED ? (
      <CloseOutlined />
    ) : (
      <Icon.Check />
    );

  return { className, icon };
};

export const getVerificationStepIcon = (stage: string) => {
  const className =
    stage === ActivityStateEnum.VERIFICATION_REPORT_UPLOADED
      ? "step-icon-submitted"
      : stage === ActivityStateEnum.VERIFICATION_REPORT_REJECTED
      ? "step-icon-rejected"
      : stage === ActivityStateEnum.VERIFICATION_REPORT_VERIFIED
      ? "step-icon-completed"
      : "step-icon-pending";

  const icon =
    stage === ActivityStateEnum.VERIFICATION_REPORT_UPLOADED ? (
      <Icon.FileText />
    ) : stage === ActivityStateEnum.VERIFICATION_REPORT_REJECTED ? (
      <CloseOutlined />
    ) : stage === ActivityStateEnum.VERIFICATION_REPORT_VERIFIED ? (
      <Icon.Check />
    ) : (
      <Icon.Hourglass />
    );

  return { className, icon };
};

// Index into a 3-item [Monitoring, Verification, Credit Issuance] vertical <Steps>
// for a given activity's current ActivityStateEnum.
export const getCycleCurrentStep = (stage: string): number => {
  if (
    stage === ActivityStateEnum.MONITORING_REPORT_REJECTED ||
    stage === ActivityStateEnum.MONITORING_REPORT_UPLOADED ||
    stage === ActivityStateEnum.MONITORING_REPORT_VERIFIED
  ) {
    return 0;
  }
  if (stage === ActivityStateEnum.VERIFICATION_REPORT_VERIFIED) {
    return 2;
  }
  return 1;
};

export const isCycleCreditIssued = (stage: string): boolean =>
  stage === ActivityStateEnum.VERIFICATION_REPORT_VERIFIED;
