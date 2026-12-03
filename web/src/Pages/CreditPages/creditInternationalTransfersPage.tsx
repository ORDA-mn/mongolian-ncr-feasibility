import { useTranslation } from 'react-i18next';
import { CreditInternationalTransfersTableComponent } from './Components/creditInternationalTransfersTable';
import { MockupBadge } from '../../Components/MockupBadge/mockupBadge';
import './creditPageStyles.scss';

export const CreditInternationalTransfersPage = () => {
  const { t } = useTranslation(['creditPages', 'registry']);

  return (
    <MockupBadge label={t('registry:mockupBadges.internationalItmoTransfer')} placement="start">
      <div className="content-container credit-management">
        <div className="credit-title-bar">
          <div className="title-bar">
            <div className="body-title">{t('internationalTransfers')}</div>
            <CreditInternationalTransfersTableComponent t={t} />
          </div>
        </div>
      </div>
    </MockupBadge>
  );
};
