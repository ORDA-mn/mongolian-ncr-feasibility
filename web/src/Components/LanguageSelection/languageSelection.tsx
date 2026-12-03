import React, { FC } from 'react';
import { Select } from 'antd';
import './languageSelection.scss';
import { SUPPORTED_LANGUAGES, toSupportedLanguage } from '../../Definitions/Constants/languages';

export interface LanguageSelectionProps {
  i18n: any;
}

const LanguageSelection: FC<LanguageSelectionProps> = (props: LanguageSelectionProps) => {
  const { i18n } = props;
  const handleLanguageChange = (lang: string) => {
    i18n.changeLanguage(lang);
  };

  return (
    <div className="login-language-selection-container mg-left-1">
      <span className="login-language-selection-txt">
        <Select
          placeholder="Search to Select"
          popupClassName="login-language-selection"
          defaultValue={toSupportedLanguage(i18n.resolvedLanguage || i18n.language)}
          placement="topRight"
          onChange={(lan: string) => handleLanguageChange(lan)}
          optionFilterProp="children"
          filterOption={(input, option) => (option?.label ?? '').includes(input)}
          filterSort={(optionA, optionB) =>
            (optionA?.label ?? '').toLowerCase().localeCompare((optionB?.label ?? '').toLowerCase())
          }
          options={SUPPORTED_LANGUAGES}
        />
      </span>
    </div>
  );
};

export default LanguageSelection;
