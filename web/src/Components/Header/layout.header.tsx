import { MenuProps } from 'antd';
import { useMemo, useState } from 'react';
import './layout.header.scss';
import { useTranslation } from 'react-i18next';
import { useLocation, useNavigate } from 'react-router-dom';
import { BankOutlined } from '@ant-design/icons';
import thumbnail from '../../Assets/Images/thumbnail.png';
import { HeaderProps } from '../../Definitions/Definitions/layout.header';
import { useConnection } from '../../Context/ConnectionContext/connectionContext';
import { useUserContext } from '../../Context/UserInformationContext/userInformationContext';
import { ROUTES } from '../../Config/uiRoutingConfig';
import { DemoOverrideTag, demoOverridesEnabled } from '../DemoOverride/demoOverride';

/**
 * Display-only organisation override — DEMO ONLY, OFF BY DEFAULT.
 *
 * Only active when the web build sets VITE_APP_ENABLE_DEMO_OVERRIDES="true"
 * (see ../DemoOverride/demoOverride.tsx). Otherwise the localStorage key below
 * is never read and the header shows the signed-in account. When active and a
 * value is applied, the header chip carries a "Display override active" tag.
 *
 * Why it exists: the prototype records a single national-authority approval —
 * one DNA_APPROVED by a NAMEM account on the validation report both authorises
 * the project and generates the Letter of Authorisation. Under the Law on
 * Climate Change the determination is MECC's to issue, on NAMEM's evaluation
 * and the Ministry of Economy and Development's consent. So during the
 * determination step the header would name NAMEM where the law names MECC.
 * The demo presents the process as the law describes it, so the header can be
 * told which body is acting.
 *
 * This changes rendered text and nothing else. It does not touch the token,
 * the real companyRole, permissions, or any request — every capability check
 * still runs against the signed-in account. Absent or empty, the header
 * behaves exactly as it did before.
 *
 * localStorage key: demoOrgOverride
 *   JSON:   {"role":"Ministry · MECC","org":"Ministry of Environment and Climate Change","name":"B. Otgonbayar"}
 *   or a plain string, which replaces the organisation line only.
 * Any field left out falls through to the real value.
 *
 * Set / clear from the browser console:
 *   localStorage.setItem('demoOrgOverride', JSON.stringify({role:'Ministry · MECC', org:'Ministry of Environment and Climate Change'}));
 *   localStorage.removeItem('demoOrgOverride');
 *
 * Read at render (and re-read on navigation, below) rather than cached for the
 * session, so a value set from the console between steps shows up on the next
 * screen without a reload.
 */
interface DemoOrgOverride {
  role?: string;
  org?: string;
  name?: string;
}

const readDemoOrgOverride = (): DemoOrgOverride => {
  if (!demoOverridesEnabled()) return {};
  try {
    const raw = localStorage.getItem('demoOrgOverride');
    if (!raw || !raw.trim()) return {};
    const trimmed = raw.trim();
    if (!trimmed.startsWith('{')) return { org: trimmed };
    const parsed = JSON.parse(trimmed);
    return parsed && typeof parsed === 'object' ? (parsed as DemoOrgOverride) : {};
  } catch {
    // A malformed value must never take the header down.
    return {};
  }
};

const LayoutHeader = (props: HeaderProps) => {
  const navigate = useNavigate();
  const location = useLocation();
  const { updateToken } = useConnection();
  const { removeUserInfo, userInfoState } = useUserContext();
  const { i18n, t } = useTranslation(['common', 'login', 'registry']);
  
  const handleLanguageChange = (lang: string) => {
    i18n.changeLanguage(lang);
  };
  
  const companyLogo = userInfoState?.companyLogo;

  // Who is acting, shown top-right.
  //
  // Added for the feasibility demo, at stakeholder request. The header used to
  // carry a company logo and nothing else — when switching between developer,
  // verifier, NAMEM, MoED and MECC accounts, nothing on screen said which of
  // them was acting.
  //
  // Role is the part that matters to a viewer, so it is the larger line. The
  // labels are spelled out rather than showing the stored CompanyRole codes
  // ("PD", "IC"), which mean nothing outside the codebase.
  const ROLE_LABEL_KEYS: Record<string, string> = {
    PD: 'registry:header.role.pd',
    IC: 'registry:header.role.ic',
    DNA: 'registry:header.role.dna',
    Ministry: 'registry:header.role.ministry',
    Government: 'registry:header.role.government',
    ClimateFund: 'registry:header.role.climateFund',
    ExecutiveCommittee: 'registry:header.role.executiveCommittee',
  };
  const roleKey = ROLE_LABEL_KEYS[userInfoState?.companyRole as string];
  const realRoleLabel = roleKey
    ? t(roleKey)
    : (userInfoState?.companyRole as string) || '';

  // Demo override only — see readDemoOrgOverride above (returns {} unless the
  // build flag is on). Keyed on the route so it is re-read on every navigation
  // instead of being cached for the session.
  const demoOverride = useMemo(() => readDemoOrgOverride(), [location.pathname, location.search]);
  const demoOverrideApplied = Boolean(demoOverride.role || demoOverride.name || demoOverride.org);

  const roleLabel = demoOverride.role || realRoleLabel;
  const displayName = demoOverride.name || userInfoState?.name;
  const displayCompany = demoOverride.org || userInfoState?.companyName;

  const signOut = (): void => {
    updateToken();
    removeUserInfo();
  };

  const items: MenuProps['items'] = [
    {
      key: '1',
      label: <a onClick={() => signOut()}>{t('registry:header.signOut')}</a>,
    },
  ];

  return (
    <div className="header-container">
      <div className="header-prof">
        <div className="header-user-chip">
          <div className="header-user-role">
            {roleLabel}
            {demoOverrideApplied && <DemoOverrideTag style={{ marginLeft: 6 }} />}
          </div>
          <div className="header-user-name">
            {displayName}
            {displayCompany ? ' · ' + displayCompany : ''}
          </div>
        </div>
        <div
          className="header-country-logo"
          onClick={() => {
            navigate(ROUTES.VIEW_USER_PROFILE);
          }}
        >
          {companyLogo ? (
            <img src={companyLogo as string} alt="logo" />
          ) : (
            <BankOutlined className="header-country-logo-placeholder" />
          )}
        </div>
        <img src={thumbnail} alt="thumbnail" style={{ display: 'none' }} />
      </div>
    </div>
  );
};

export default LayoutHeader;
