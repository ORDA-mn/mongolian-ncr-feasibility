export interface InternationalTransferInterface {
  id: string;
  serialNumber: string;
  creditAmount: number;
  createdDate: string;
  country?: string;
  organizationName: string;
  status: string;
  projectId: number;
  projectName: string;
  senderId: number;
  senderName: string;
  senderLogo: string;
  remarks?: string;
}
