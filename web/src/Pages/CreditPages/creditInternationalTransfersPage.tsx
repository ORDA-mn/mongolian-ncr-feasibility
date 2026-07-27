import { useTranslation } from 'react-i18next';
import { CreditInternationalTransfersTableComponent } from './Components/creditInternationalTransfersTable';
import { MockupRibbon } from '../../Components/MockupRibbon/mockupRibbon';
import './creditPageStyles.scss';

export const CreditInternationalTransfersPage = () => {
  const { t } = useTranslation(['creditPages']);

  return (
    <MockupRibbon label="International ITMO Transfer" placement="start">
      <div className="content-container credit-management">
        <div className="credit-title-bar">
          <div className="title-bar">
            <div className="body-title">{t('internationalTransfers')}</div>
            <CreditInternationalTransfersTableComponent t={t} />
          </div>
        </div>
      </div>
    </MockupRibbon>
  );
};
