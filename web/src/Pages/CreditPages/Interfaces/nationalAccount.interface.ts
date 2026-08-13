export interface NationalAccountBalanceInterface {
  accountTag: string;
  ownerCompanyId: number;
  ownerName: string;
  balance: number;
}

export interface RegistryAccountConfigInterface {
  accountType: string;
  withholdingPercentage: number;
  updatedTime: number;
  updatedBy: number;
}

export interface NationalAccountsResponseInterface {
  balances: NationalAccountBalanceInterface[];
  config: RegistryAccountConfigInterface[];
}
