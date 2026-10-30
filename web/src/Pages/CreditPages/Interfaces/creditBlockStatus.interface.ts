export interface CreditBlockStatusInterface {
  creditBlockId: string;
  serialNumber: string;
  creditAmount: number;
  vintage: string;
  creditLifecycleStatus?: string;
  createdDate: string;
  projectId: string;
  projectName: string;
  ownerCompanyId: number;
  ownerCompanyName: string;
}
