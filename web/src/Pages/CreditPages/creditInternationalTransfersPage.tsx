import { useTranslation } from 'react-i18next';
import { CreditInternationalTransfersTableComponent } from './Components/creditInternationalTransfersTable';
import './creditPageStyles.scss';

export const CreditInternationalTransfersPage = () => {
  const { t } = useTranslation(['creditPages']);

  return (
    <div className="content-container credit-management">
      <div className="credit-title-bar">
        <div className="title-bar">
          <div className="body-title">{t('internationalTransfers')}</div>
          <CreditInternationalTransfersTableComponent t={t} />
        </div>
      </div>
    </div>
  );
};
