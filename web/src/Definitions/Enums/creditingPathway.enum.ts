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

export const CreditingPathwayLabel: Record<CreditingPathway, string> = {
  [CreditingPathway.ARTICLE_6_2_ITMO]:
    "Article 6.2 — cooperative approach (ITMO)",
  [CreditingPathway.ARTICLE_6_4_ITMO]:
    "Article 6.4 — PACM, authorised for use towards an NDC (ITMO)",
  [CreditingPathway.ARTICLE_6_4_MCU]:
    "Article 6.4 — mitigation contribution unit (MCU)",
  [CreditingPathway.VCM]: "Voluntary carbon market (VCM)",
};

// Only 6.2 and authorised 6.4 units are internationally transferred, so only
// those carry a corresponding-adjustment obligation on first transfer. MCUs and
// VCM credits do not. Shown as helper text under the selector.
export const CreditingPathwayNote: Record<CreditingPathway, string> = {
  [CreditingPathway.ARTICLE_6_2_ITMO]:
    "First international transfer creates an ITMO and a corresponding-adjustment obligation.",
  [CreditingPathway.ARTICLE_6_4_ITMO]:
    "Authorised units are ITMOs; a corresponding adjustment is required on first transfer.",
  [CreditingPathway.ARTICLE_6_4_MCU]:
    "Mitigation contribution units are not authorised for NDC use — no corresponding adjustment.",
  [CreditingPathway.VCM]:
    "Voluntary market credits are not internationally transferred under Article 6.",
};
