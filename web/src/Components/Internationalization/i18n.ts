import i18n from 'i18next';
import { initReactI18next } from 'react-i18next';
import Backend from 'i18next-http-backend';
import LanguageDetector from 'i18next-browser-languagedetector';
import { DEFAULT_LANGUAGE, SUPPORTED_LANGUAGE_CODES } from '../../Definitions/Constants/languages';

i18n
  .use(Backend)
  .use(LanguageDetector)
  .use(initReactI18next)
  .init({
    backend: {
      // translation file path
      loadPath: '/locales/i18n/{{ns}}/{{lng}}.json',
    },
    // English is the default and reference language. Only a language the user
    // picked (stored in localStorage) is used, not the browser's, so first-time
    // visitors see English. A stored language that is no longer offered
    // (es, fr) falls back to English.
    fallbackLng: DEFAULT_LANGUAGE,
    supportedLngs: SUPPORTED_LANGUAGE_CODES,
    nonExplicitSupportedLngs: true,
    load: 'languageOnly',
    detection: {
      order: ['localStorage'],
      lookupLocalStorage: 'i18nextLng',
      caches: ['localStorage'],
    },
    debug: false,
    // React escapes rendered text already; i18next's own escaping would show
    // interpolated dates and names as "12&#x2F;2&#x2F;2026". The app never
    // passes t() output to dangerouslySetInnerHTML.
    interpolation: { escapeValue: false },
    //separate name spaces for each pages
    ns: [
      'common',
      'login',
      'dashboard',
      'nav',
      'company',
      'user',
      'programme',
      'view',
      'homepage',
      'ndcAction',
      'coBenifits',
      'environment',
      'genderParity',
      'safeguards',
      'social',
      'economic',
      'creditTransfer',
      'addProgramme',
      'socialEnvironmentalRisk',
      'unfcccSdTool',
      'registry',
    ],
  });
export default i18n;
