# Changelog

This file has two parts. **ORDA's changes** for the Mongolia National Carbon
Registry feasibility study come first. **Upstream UNDP's changelog** follows
unchanged, from "UNDP National Carbon Registry" below.

# ORDA's changes (Mongolia National Carbon Registry feasibility demo)

| | |
|---|---|
| Upstream repository | https://github.com/undp/undp-national-carbon-registry |
| Upstream baseline | commit `771b7ce7d6c2e052cd2f8ad5ef9446ce624de02b` (`main`, 27 May 2026; after upstream tag `v2.0`, before `v2.1.0-beta.1`), tagged `upstream-771b7ce7d` and kept as branch `upstream-baseline` in this repository |
| Modified by | ORDA, July–December 2026 |
| Licence | AGPL-3.0, unchanged (`LICENSE`, `NOTICE`) |

Every change is a commit after the baseline. To see them:

```bash
git log --stat upstream-771b7ce7d..HEAD          # every ORDA commit and the files it touched
git diff --name-status upstream-771b7ce7d HEAD   # every file added (A), modified (M) or deleted (D)
git diff upstream-771b7ce7d HEAD -- <path>       # the change to one file
```

`docs/ORDA_MODIFICATIONS.md` lists each component and file with its purpose;
`docs/CUSTOM_FEATURES.md` describes each feature and how complete it is.

## v1.1-feasibility (December 2026)

Response to the client's review of the feasibility deliverables.

- **Version history.** The delivery repository now carries ORDA's full commit
  history on top of the upstream baseline, instead of one combined commit.
  Commits for internal material that was never part of the deliverable (demo
  video scripts, meeting preparation notes) were left out; every commit that
  changed delivered files is kept with its original date and author.
- **Mongolian interface (machine translation).** English (default) and
  Монгол in the language selector. Mongolian versions of every web namespace
  and backend message file; ORDA's own screens (CA register, authorisation
  chain, sign-off, credit lifecycle tables, badges) moved from hard-coded
  English to translation keys (`web/public/locales/i18n/registry/`); API
  messages follow the selected language; date pickers and other components
  switch locale. The translation was produced with an AI model, has not been
  reviewed by a professional translator, and may contain errors. Terminology
  follows the draft NCR regulation, Chapter 8 (`docs/i18n/glossary-mn.md`).
  `yarn i18n:check` (in `web/`) verifies every English string has a Mongolian
  counterpart.
- **Licence and changelog.** `NOTICE` and this section added; the README's
  licence summary corrected.

## v1.0-feasibility (October 2026)

The feasibility-study demo as presented to stakeholders. Relative to the
baseline: 276 files added (183 of them reference documents in `context/`),
160 upstream files modified, 15 removed. Features (numbers as in
`docs/CUSTOM_FEATURES.md`):

1. Corresponding Adjustment register with NDC headroom and a domestic-reserve
   ring-fence that blocks transfers which would breach it.
2. 14-status activity lifecycle (draft NCR Reg. §8.7.2).
3. 15-status credit-block lifecycle (§8.8.2).
4. Ten transfer types (§8.12.1.1).
5. Dual sign-off by Primary and Secondary Registry Authority officers
   (§8.19.3), enforced server-side, including on domestic transfers.
6. Pre-transfer validation chain (eligibility, sign-off, CA headroom).
7. NDC tracking system connector (simulated source).
8. GHG inventory connector (simulated source).
9. Signed MRV data ingestion gateway (simulated source).
10. KYC sanctions screening at registration (simulated list).
11. *(v1.1)* Mongolian interface.
12. OMGE and adaptation share-of-proceeds gates.
13. Reserve-account withholding at issuance.
14. JCM/JCMA bilateral connector (simulated partner).
15. CAD Trust sync of confirmed CA entries (simulated responder).
16. Consent capture at registration.
17. §8.6 registration documents and declarations.
18. KHUR legal-entity check (simulated).
19. §8.5.2 national registry accounts and public reserve balance.

Also: authorisation chain view (NAMEM → MoED → MECC), Mongolian branding and
place data, demo seed scripts with real JCM Mongolia project data, a deploy
bundle script for offline installation, and security and bug fixes to upstream
code (listed in `docs/ORDA_MODIFICATIONS.md`).

# UNDP National Carbon Registry (upstream changelog)

## v2.0 (2024-03-26)

### Breaking Changes

- **Update Project Create API Endpoint Payload Parameters:** The API endpoint for project creation has been updated with additional payload parameters.
    - Programme activity related fields
    - Set of additional documents
    - Supporting Owners field
    - Implementing User field

### Name Change

- **Programmes** has been renamed to **Project**.

### New Features

- **Project Creation from the Frontend:** Users now have the capability to create new projects directly from the frontend interface. This addition simplifies the project initiation process, making it more user-friendly and accessible.

- **Project Activities - Add and View:** It is now possible to add activities to projects and view these activities within the frontend.

- **Project Financing - Add and View:** Users can now add financing details to projects and access these financial insights easily.


## v2.0 (2025-03)

### Breaking Changes

- **Removed `carbon-services-lib` library**  
  All code related to the carbon registry has been migrated into this repository from `carbon-services-lib`.

- **Serial Number Format Update**  
  The serial number format has been updated to support individual token-level tracking.

- **Node.js Version Upgrade**  
  Node.js version has been upgraded from 16 to 20.

### Technical Changes

- **React Build Tool Migration from Craco to Vite**  
  The React application build tool has been switched to Vite for improved performance and faster builds.

### New Features

- **Removed Modules**
  - Financial modules have been removed.
  - Activity modules have been removed.

- **Dashboard Enhancements**
  - Refactored layout.
  - Added **My Pending Tasks** widget.

- **Project Ownership**
  - Project ownership now fully belongs to the project developer (no government share percentage).

- **AEF Reporting**
  - Added support for AEF reporting.

- **Authorization and Credit Issuance Flow**
  - Revised project authorization and credit issuance processes.

- **Project Details Page Enhancements**
  - Added an **Action Road Map** for each project.
  - **highlight the project location** on the map.
  - Enhanced **Activity Timeline** view.

- **Credit Section Revamp**
  - Added **Credit Balance** table.
  - Removed admin approval requirement for credit transfers.
  - Removed **Legal** and other **Retirement Types**.
  - Received credits can now be **transferred** and **retired**.
