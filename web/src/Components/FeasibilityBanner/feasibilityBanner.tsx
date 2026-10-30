import { useState } from 'react';
import './feasibilityBanner.scss';

const FeasibilityBanner = () => {
  const [dismissed, setDismissed] = useState(false);

  if (dismissed) {
    return null;
  }

  return (
    <div className="feasibility-banner">
      <span>Feasibility Prototype</span>
      <span className="feasibility-banner-close" onClick={() => setDismissed(true)}>
        &times;
      </span>
    </div>
  );
};

export default FeasibilityBanner;
