import { useTranslation } from 'react-i18next';
import { CreditTransactionsTableComponent } from './Components/creditTransactionsTable';
import { MockupBadge } from '../../Components/MockupBadge/mockupBadge';
import './creditPageStyles.scss';

export const CreditTransactionsPage = () => {
  const { t } = useTranslation(['creditPages', 'registry']);

  return (
    <MockupBadge label={t('registry:mockupBadges.creditTransactions')} placement="start">
      <div className="content-container credit-management">
        <div className="credit-title-bar">
          <div className="title-bar">
            <div className="body-title">{t('creditTransactions')}</div>
            <CreditTransactionsTableComponent t={t} />
          </div>
        </div>
      </div>
    </MockupBadge>
  );
};
