# English → Mongolian glossary for the registry UI

The Mongolian interface (`mn.json` files) is a **machine translation** produced with an AI model. It is
offered for convenience so that domestic stakeholders can try the demo in Mongolian. It has not been
reviewed by a professional translator and may contain errors. Where the two differ, the English
interface is authoritative.

The terms below were chosen to match the client's own Mongolian texts, so that the interface uses the
same words as the regulation:

- **Draft regulation, Chapter 8** — `context/БҮЛЭГ 8. ҮНДЭСНИЙ НҮҮРСТӨРӨГЧИЙН БҮРТГЭЛ (1).docx.md`
  (§8.5.2 account types, §8.7.2 activity statuses, §8.8 credit types and statuses, §8.12 transfer types)
- **Data request memo (EN/MN)** — `context/Data Requirement EN_MN (1).docx.md`
- **MECC review of the feasibility deliverables** (uses *харгалзах тохируулга* for corresponding adjustment)

To change a term, change it here first, then search-and-replace it across every `mn.json`.

## Style rules

- Formal register (*та*), as in government forms. Sentence case for labels and buttons.
- Keep unchanged: JSON keys, `{{placeholders}}`, `$t(...)` references, HTML tags, URLs, e-mail addresses,
  numbers, units (`tCO₂e`, `tCO2e`, `%`), file formats, and these names and acronyms: ITMO, A6.4ER,
  AEF, CARP, UNFCCC (or НҮБУАӨСК in running text), CAD Trust, JCM, BTR, NIR, ISO, KYC, API, ID, PDF, CSV.
- Button "Cancel" (close a dialog without saving) = **Болих**. Do not use *Цуцлах* for it: in this
  registry *цуцлах* means cancelling credits.
- Upstream UNDP strings that refer to another country's laws or places (Sri Lanka, Ghana, …) are
  translated literally; they are not localised.

## Known limitations

- Some upstream messages are assembled in code by joining fragments in English word order
  (e.g. `"should be less than or equal to " + value`, or `{}` slots filled in order). Mongolian
  word order differs, so a few of these sentences read awkwardly. Fixing them needs code changes
  to upstream UNDP screens, which were out of scope for the feasibility demo.
- Background messages sent outside a web request (e-mails, scheduled jobs) stay in English.
- antd components (date pickers, pagination, empty states) and dates formatted with moment follow
  the selected language; timestamps formatted with the browser's `toLocaleString()` follow the
  browser's locale. Data entered by users (project names, comments) is not translated.

## Organisations and systems

| English | Mongolian |
|---|---|
| Ministry of Environment and Climate Change (MECC) | Байгаль орчин, уур амьсгалын өөрчлөлтийн яам (БОУАӨЯ) |
| National Agency for Meteorology and Environmental Monitoring (NAMEM) | Цаг уур, орчны шинжилгээний газар (ЦУОШГ) |
| Climate Change Research and Cooperation Centre (CCRCC) | Уур амьсгалын өөрчлөлт, судалгаа, хамтын ажиллагааны төв (УАӨСХАТ) |
| Designated National Authority (DNA) | Үндэсний эрх бүхий байгууллага (DNA) |
| National Carbon Registry | Үндэсний нүүрстөрөгчийн бүртгэл |
| National Data Center | Үндэсний дата төв (ҮДТ) |
| KHUR (state data exchange) | ХУР |
| DAN (state login) | ДАН |
| Joint Crediting Mechanism (JCM) | Хамтарсан кредитийн механизм (ХКМ / JCM) |
| Paris Agreement | Парисын хэлэлцээр |
| Article 6.2 / 6.4 | 6.2 дугаар зүйл / 6.4 дүгээр зүйл |
| UNFCCC | НҮБ-ын Уур амьсгалын өөрчлөлтийн суурь конвенц (НҮБУАӨСК) |
| Validation and verification body (VVB) | Магадалгаа, нотолгоо хийх байгууллага |
| Project developer | Төсөл хөгжүүлэгч |
| Organisation / Company | Байгууллага |
| Government | Засгийн газар |

## Core registry terms

| English | Mongolian |
|---|---|
| Corresponding adjustment (CA) | Харгалзах тохируулга (ХТ) |
| Nationally determined contribution (NDC) | Үндэсний тодорхойлсон хувь нэмэр (ҮТХН) |
| NDC headroom | ҮТХН-ий үлдэгдэл багтаамж |
| Domestic reserve ring-fence | Дотоодын нөөцийн хязгаар |
| Credit / unit | Кредит / нэгж |
| Mitigation outcome | Ялгарлыг бууруулах үр дүн |
| Authorised mitigation outcome | Зөвшөөрсөн ялгарлыг бууруулах үр дүн |
| ITMO | ITMO (олон улсад шилжүүлэн тооцсон ялгарлын бууралтын үр дүн) — first use; then ITMO |
| Voluntary carbon market | Сайн дурын нүүрстөрөгчийн зах зээл |
| Project | Төсөл |
| Mitigation activity | Ялгарлыг бууруулах үйл ажиллагаа |
| Methodology | Аргачлал |
| Sector / subsector | Салбар / дэд салбар |
| Crediting period | Кредитийн хугацаа |
| Vintage | Үүссэн он |
| Serial number | Серийн дугаар |
| Unique identifier | Дахин давтагдашгүй таних дугаар |
| Registry, register | Бүртгэл |
| Account | Данс |
| Balance | Үлдэгдэл |
| Emission reductions | Ялгарлын бууралт |
| Removals | Шингээлт |
| Baseline | Суурь түвшин |
| Monitoring | Хяналт-шинжилгээ |
| Reporting | Тайлагнал |
| Double counting | Давхар тооцох (давхар тоололт) |
| Audit trail / audit log | Аудитын бүртгэл |
| Third-party verifier (certifier role) | Гуравдагч талын нотлогч |
| Certify / certified | Гэрчилгээжүүлэх / гэрчилгээжүүлсэн |
| Project proponent | Төсөл санаачлагч |
| Additionality | Нэмэлт шинж |
| Leakage | Алдагдал (алдагдлын ялгарал) |
| Findings (validation/verification) | Илрүүлэлт |
| Greenhouse gas (GHG) | Хүлэмжийн хий |
| Business as usual (BAU) | Хэвшсэн хөгжлийн (BAU) хувилбар |
| Freeze / unfreeze credits | Царцаах / царцаалтыг гаргах |
| Feasibility study | Техник, эдийн засгийн үндэслэл (ТЭЗҮ) |

## Lifecycle actions

| English | Mongolian |
|---|---|
| Issue / issuance | Кредит олгох / кредит олголт |
| Transfer | Шилжүүлэх / шилжүүлэг |
| First transfer | Анхны шилжүүлэг |
| International transfer | Олон улсын шилжүүлэг |
| Domestic transfer | Дотоодын шилжүүлэг |
| Retire / retirement (use against a claim) | Хаах / хаалт |
| Cancel / cancellation (of credits) | Цуцлах / цуцлалт |
| Suspend | Түдгэлзүүлэх |
| Authorise / authorisation | Зөвшөөрөх / зөвшөөрөл |
| Letter of Authorisation | Зөвшөөрлийн бичиг |
| Letter of No Objection | Татгалзалгүй тухай бичиг |
| Letter of Intent | Сонирхол илэрхийлсэн бичиг |
| Validation / validation report | Магадалгаа / магадалгааны тайлан |
| Verification / verification report | Нотолгоо / нотолгооны тайлан |
| Monitoring report | Хяналт-шинжилгээний тайлан |
| Project Design Document (PDD) | Төслийн баримт бичиг (PDD) |
| Request | Хүсэлт |
| Approve | Батлах |
| Reject | Татгалзах |
| Sign off (dual sign-off) | Баталгаажуулах (хоёр албан тушаалтны баталгаажуулалт) |
| Submit | Илгээх |
| Withdraw | Буцаан татах |

## Accounts (§8.5.2)

| English | Mongolian |
|---|---|
| Holding account | Эзэмшигчийн данс |
| Pending / escrow account | Түр байршуулах данс |
| Government account | Засгийн газрын данс |
| Reserve / buffer account | Нөөц данс |
| Cancellation account | Цуцлах данс |
| Retirement account | Хаалтын данс |
| OMGE cancellation account | Дэлхийн нийт ялгарлыг бууруулах арга хэмжээнд зориулсан цуцлах данс |
| Share of proceeds for adaptation account | Дасан зохицолд оруулах хувь нэмрийн данс |
| Transfer account | Шилжүүлгийн данс |
| Suspension account | Түдгэлзүүлэх данс |

## Statuses (§8.7.2, §8.8.2)

| English | Mongolian |
|---|---|
| Proposed | Санал болгосон |
| No-objection issued | Татгалзалгүй тухай бичиг олгосон |
| Under validation | Магадлах шатанд байгаа |
| Validated | Магадалгаа дууссан |
| Authorisation requested | Зөвшөөрөл хүссэн |
| Authorised | Зөвшөөрсөн |
| Registered | Бүртгэсэн |
| Implementing / in operation | Хэрэгжиж байгаа |
| Verified | Нотолгоо дууссан |
| Issuance in progress | Кредит олгох шатанд байгаа |
| Transfer in progress | Шилжүүлгийн шатанд байгаа |
| Suspended | Түдгэлзүүлсэн |
| Closed | Хаасан |
| Revoked / cancelled | Цуцалсан эсхүл хүчингүй болгосон |
| Pending | Хүлээгдэж байгаа |
| Issued | Кредит олгосон |
| Active | Идэвхтэй |
| Held in pending account | Түр байршуулсан |
| Reserved | Нөөцөлсөн |
| First transfer recorded | Анхны шилжүүлгийг бүртгэсэн |
| Transferred | Шилжүүлсэн |
| Retired | Хаасан |
| Cancelled (credits) | Цуцалсан |
| Expired | Хүчинтэй хугацаа дууссан |
| Replaced | Орлуулсан |
| Reversed | Буцаалт гарсан |
| Invalidated | Хүчингүй болгосон |
| Rejected | Татгалзсан |
| Approved | Батлагдсан |
| Signed | Баталгаажуулсан |

## Interface

| English | Mongolian |
|---|---|
| Dashboard | Хянах самбар |
| Login / Sign in | Нэвтрэх |
| Sign out / Log out | Гарах |
| Password | Нууц үг |
| User / users | Хэрэглэгч / хэрэглэгчид |
| Role | Эрх |
| Admin | Админ |
| Settings | Тохиргоо |
| Profile | Профайл |
| Search | Хайх |
| Filter | Шүүх |
| Save | Хадгалах |
| Edit | Засах |
| Delete | Устгах |
| Add | Нэмэх |
| View | Харах |
| Back | Буцах |
| Next | Дараах |
| Close | Хаах (dialogs only; for credits use the "Retire" row) |
| Yes / No | Тийм / Үгүй |
| Download | Татах |
| Upload | Байршуулах |
| Date | Огноо |
| Status | Төлөв |
| Action(s) | Үйлдэл |
| Details | Дэлгэрэнгүй |
| Document | Баримт бичиг |
| Required field | Заавал бөглөх талбар |
| Mock-up / demo only | Загвар (жишээ) |
