export type UserProps = {
  id: number;
  userRole: string;
  companyId: number;
  companyRole: string;
  companyLogo: string;
  companyName: string;
  companyState: number;
  name: string;
  // Mongolia NCR demo: eight-role RBAC mockup — see docs/DEVELOPMENT_LOG.md Phase 1.
  designation?: string;
};

export interface UserContextProps {
  userInfoState?: UserProps;
  setUserInfo: (val: UserProps) => void;
  removeUserInfo: () => void;
  IsAuthenticated: (tkn?: any) => boolean;
  isTokenExpired: boolean;
  setIsTokenExpired: (val: boolean) => void;
}
