import { FC } from 'react';
import { Tag } from 'antd';

// Mongolia NCR demo: eight-role RBAC mockup (feasibility report Section
// 4.1) — see docs/PLAN.md Phase 1. Purely a display badge; designation itself
// is set via the User Profile/Edit User form.
export enum Designation {
  REGISTRY_ADMIN = 'REGISTRY_ADMIN',
  A6_COMPLIANCE_OFFICER = 'A6_COMPLIANCE_OFFICER',
  DATA_REPORTING_OFFICER = 'DATA_REPORTING_OFFICER',
  IT_SECURITY_OFFICER = 'IT_SECURITY_OFFICER',
  AUTHORITY_PRIMARY = 'AUTHORITY_PRIMARY',
  AUTHORITY_SECONDARY = 'AUTHORITY_SECONDARY',
  PROJECT_PARTICIPANT = 'PROJECT_PARTICIPANT',
  VERIFIER = 'VERIFIER',
}

const DESIGNATION_LABELS: Record<string, string> = {
  REGISTRY_ADMIN: 'Registry Administrator',
  A6_COMPLIANCE_OFFICER: 'Article 6 Compliance Officer',
  DATA_REPORTING_OFFICER: 'Data & Reporting Officer',
  IT_SECURITY_OFFICER: 'IT Security Officer',
  AUTHORITY_PRIMARY: 'Registry Authority — Primary',
  AUTHORITY_SECONDARY: 'Registry Authority — Secondary',
  PROJECT_PARTICIPANT: 'Project Participant',
  VERIFIER: 'Third-Party Verifier',
};

const DESIGNATION_COLORS: Record<string, string> = {
  REGISTRY_ADMIN: 'default',
  A6_COMPLIANCE_OFFICER: 'blue',
  DATA_REPORTING_OFFICER: 'cyan',
  IT_SECURITY_OFFICER: 'purple',
  AUTHORITY_PRIMARY: 'gold',
  AUTHORITY_SECONDARY: 'orange',
  PROJECT_PARTICIPANT: 'green',
  VERIFIER: 'geekblue',
};

export interface DesignationBadgeProps {
  designation?: string | null;
}

export const DesignationBadge: FC<DesignationBadgeProps> = ({ designation }) => {
  if (!designation) {
    return null;
  }
  return (
    <Tag color={DESIGNATION_COLORS[designation] || 'default'}>
      {DESIGNATION_LABELS[designation] || designation}
    </Tag>
  );
};

export default DesignationBadge;
