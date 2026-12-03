// The crediting pathway a project is proposed under.
//
// Added at stakeholder review's request: "In the beginning of
// the process, the project developer chooses from one of the carbon credit
// pathways such as Article 6.2 ITMO project, VCM project or Article 6.4 ITMO or
// MCU project. Include how to select the project pathway as a project
// developer." Without it the registry looked JCM-only.
//
// DISPLAY ONLY for now. The backend already carries unused article62trade /
// article64trade booleans on programme.entity.ts; wiring the selection through
// to them, and to the corresponding-adjustment obligation each pathway implies,
// is real work and is not done here.
export enum CreditingPathway {
  ARTICLE_6_2_ITMO = "ART62_ITMO",
  ARTICLE_6_4_ITMO = "ART64_ITMO",
  ARTICLE_6_4_MCU = "ART64_MCU",
  VCM = "VCM",
}

// i18n key per pathway. The label is registry:projectForm.creditingPathwayLabels.<key>
// and the helper text shown under the selector is
// registry:projectForm.creditingPathwayNotes.<key>. Only 6.2 and authorised 6.4
// units are internationally transferred, so only those carry a
// corresponding-adjustment obligation on first transfer. MCUs and VCM credits
// do not.
export const CreditingPathwayI18nKey: Record<CreditingPathway, string> = {
  [CreditingPathway.ARTICLE_6_2_ITMO]: "article62Itmo",
  [CreditingPathway.ARTICLE_6_4_ITMO]: "article64Itmo",
  [CreditingPathway.ARTICLE_6_4_MCU]: "article64Mcu",
  [CreditingPathway.VCM]: "vcm",
};
