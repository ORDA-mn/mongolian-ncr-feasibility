import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import './feasibilityBanner.scss';

const FeasibilityBanner = () => {
  const { t } = useTranslation(['registry']);
  const [dismissed, setDismissed] = useState(false);

  if (dismissed) {
    return null;
  }

  return (
    <div className="feasibility-banner">
      <span>{t('registry:banner.text')}</span>
      <span className="feasibility-banner-close" onClick={() => setDismissed(true)}>
        &times;
      </span>
    </div>
  );
};

export default FeasibilityBanner;
