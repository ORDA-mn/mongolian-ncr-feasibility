import { CSSProperties, FC } from 'react';
import { Tag, Tooltip } from 'antd';
import { useTranslation } from 'react-i18next';

// Display overrides (demoOrgOverride, demoTimelineOverride, demoChainOverride)
// let a value set in localStorage from the browser console rewrite what a
// screen shows — the header's acting body, audit-trail entries, the starting
// stage of the authorisation chain. They exist only so the feasibility demo can
// present the process as the Law on Climate Change describes it where the
// prototype records something narrower (see the comment above each override).
//
// They are OFF unless the web build sets VITE_APP_ENABLE_DEMO_OVERRIDES to the
// exact string "true". When off, no override key is ever read from
// localStorage, so displayed data is always what the server returned. When on,
// every place an override is actually applied shows <DemoOverrideTag /> so a
// viewer can tell the displayed value is not the recorded one.
export const demoOverridesEnabled = (): boolean =>
  import.meta.env.VITE_APP_ENABLE_DEMO_OVERRIDES === 'true';

export const DemoOverrideTag: FC<{ style?: CSSProperties }> = ({ style }) => {
  const { t } = useTranslation(['registry']);
  return (
    <Tooltip title={t('registry:badges.demoOverride.tooltip')}>
      <Tag color="orange" style={{ marginInlineEnd: 0, fontSize: 11, ...style }}>
        {t('registry:badges.demoOverride.label')}
      </Tag>
    </Tooltip>
  );
};

export default DemoOverrideTag;
