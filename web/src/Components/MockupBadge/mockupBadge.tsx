import { FC, ReactNode } from 'react';
import { Tooltip } from 'antd';
import { useTranslation } from 'react-i18next';
import './mockupBadge.scss';

// Marks a Phase 1/2/... custom mockup surface built on top of the real
// platform for the Mongolia NCR feasibility demo — see docs/DEVELOPMENT_LOG.md. Toggle
// with VITE_APP_ENABLE_MOCKUP_BADGES (default on).
export interface MockupBadgeProps {
  label: string;
  children: ReactNode;
  // 'start' (left) suits full-width page containers whose own title
  // sits at top-right or centered; 'end' (default, right) suits
  // narrower Cards/fields. Positive insets keep the pill fully inside
  // its wrapper so it never gets clipped by an ancestor's overflow.
  placement?: 'start' | 'end';
}

const PILL_COLOR = 'rgba(114, 46, 209, 0.4)';

export const MockupBadge: FC<MockupBadgeProps> = ({ label, children, placement = 'end' }) => {
  const { t } = useTranslation(['registry']);
  const enabled = import.meta.env.VITE_APP_ENABLE_MOCKUP_BADGES !== 'false';
  if (!enabled) {
    return <>{children}</>;
  }
  return (
    <div style={{ position: 'relative' }}>
      {children}
      <Tooltip
        title={t('registry:badges.mockup.tooltip', {
          label,
          interpolation: { escapeValue: false },
        })}
        overlayClassName="mockup-badge-tooltip"
      >
        <span
          style={{
            position: 'absolute',
            top: -18,
            [placement === 'start' ? 'left' : 'right']: 4,
            zIndex: 1,
            padding: '2px 8px',
            borderRadius: 10,
            fontSize: 11,
            lineHeight: '16px',
            color: '#fff',
            background: PILL_COLOR,
            backdropFilter: 'blur(2px)',
            cursor: 'default',
          }}
        >
          {t('registry:badges.mockup.customBuild')}
        </span>
      </Tooltip>
    </div>
  );
};

export default MockupBadge;
