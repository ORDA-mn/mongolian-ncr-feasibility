import { useTranslation } from 'react-i18next';
import { NationalAccountsTableComponent } from './Components/nationalAccountsTable';
import './creditPageStyles.scss';

export const NationalAccountsPage = () => {
  const { t } = useTranslation(['creditPages']);
  return (
    <div className="content-container credit-management">
      <div className="credit-title-bar">
        <div className="title-bar">
          <div className="body-title">{t('nationalAccounts')}</div>
          <NationalAccountsTableComponent t={t} />
        </div>
      </div>
    </div>
  );
};
