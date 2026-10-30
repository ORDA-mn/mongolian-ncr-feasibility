export interface CreditTransactionInterface {
  id: string;
  type: string;
  serialNumber: string;
  creditAmount: number;
  createdDate: string;
  status: string;
  projectId: string;
  projectName: string;
  senderId: number;
  senderName: string;
  senderLogo: string;
  organizationName?: string;
  remarks?: string;
}
