import { useTranslation } from 'react-i18next';
import { CreditBlockStatusTableComponent } from './Components/creditBlockStatusTable';
import { MockupBadge } from '../../Components/MockupBadge/mockupBadge';
import './creditPageStyles.scss';

export const CreditBlockStatusPage = () => {
  const { t } = useTranslation(['creditPages', 'registry']);

  return (
    <MockupBadge label={t('registry:mockupBadges.creditBlockLifecycle')} placement="start">
      <div className="content-container credit-management">
        <div className="credit-title-bar">
          <div className="title-bar">
            <div className="body-title">{t('creditBlockStatuses')}</div>
            <CreditBlockStatusTableComponent t={t} />
          </div>
        </div>
      </div>
    </MockupBadge>
  );
};
