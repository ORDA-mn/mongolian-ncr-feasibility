// Languages offered in the interface. The Mongolian translation is a machine
// translation offered for convenience (see docs/i18n/glossary-mn.md); English
// is the default and the reference version.
//
// Upstream also ships Spanish and French files under public/locales; they are
// kept on disk but not offered, because they lag behind the English strings.
import type { Locale } from 'antd/lib/locale-provider';
import enUS from 'antd/lib/locale/en_US';
import mnMN from 'antd/lib/locale/mn_MN';
import moment from 'moment';
// The dist/ build of the locale registers on the same moment instance Vite
// resolves `import moment from 'moment'` to (dist/moment.js). The plain
// 'moment/locale/mn' would register on a second copy and have no effect.
import 'moment/dist/locale/mn';

export const DEFAULT_LANGUAGE = 'en';

export const SUPPORTED_LANGUAGES: { value: string; label: string }[] = [
  { value: 'en', label: 'English' },
  { value: 'mn', label: 'Монгол' },
];

export const SUPPORTED_LANGUAGE_CODES = SUPPORTED_LANGUAGES.map((l) => l.value);

const ANTD_LOCALES: Record<string, Locale> = { en: enUS, mn: mnMN };

/** The supported language closest to `lang`, or the default. */
export const toSupportedLanguage = (lang?: string | null): string => {
  const base = (lang || '').toLowerCase().split('-')[0];
  return SUPPORTED_LANGUAGE_CODES.includes(base) ? base : DEFAULT_LANGUAGE;
};

/** antd component locale (date pickers, pagination, empty states) for a language. */
export const antdLocaleFor = (lang?: string | null): Locale =>
  ANTD_LOCALES[toSupportedLanguage(lang)];

/** Switch moment's global locale (month and weekday names) to match the interface. */
export const applyMomentLocale = (lang?: string | null): void => {
  moment.locale(toSupportedLanguage(lang));
};
