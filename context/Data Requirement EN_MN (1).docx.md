**DATA REQUEST MEMORANDUM**

*Mongolia National Carbon Registry System (NCRS)*

# **1\.  Background**

This memo defines the datasets and data feeds required for the NCRS to be populated and operational. Data requirements fall into two categories: (a) seed data needed before the staging deployment on 10 June 2026, and (b) ongoing automated feeds required during live operation. All data will be stored on sovereign infrastructure at MNDC and governed in accordance with Mongolia's Law on Data Privacy.

# **2\.  Seed Data — Required Before Staging (10 June 2026\)**

The following datasets must be supplied to the NCRS technical team in structured electronic format (CSV, JSON, or Excel) prior to staging deployment.

| Dataset | Fields Required | Format | Source |
| :---- | :---- | :---- | :---- |
| JCM Project Records (5 projects) | Project name, JCM serial numbers, tCO₂e per vintage, crediting period, sector, geographic coordinates (lat/lng), developer organisation, current status | JSON / Excel | CCRCC / Japan JCM Secretariat |
| Organisation Register | Organisation name, registration number, type (DNA / Project Developer / Independent Certifier), authorised contact email, status | CSV | MECC / CCRCC |
| Admin User Accounts | Full name, email address, role (DNA Admin / Manager / Viewer), employing organisation | CSV | MECC / CCRCC HR |
| Sector & Subsector Reference | Mongolia NDC sector list, subsector codes, UNFCCC sector mapping (for dropdown menus and reporting) | JSON | MECC NDC Division |
| Authorization Reference Data | Administrative order numbers, authorisation dates, authorised use classification (Article 6.2 bilateral / NDC only / Cancelled) | Excel | MECC Legal Division |
| Geographic Boundaries | Aimag and soum boundary polygons for project location display on map layer | GeoJSON | MNGIS / NSO |
| ITMO Identifier Codes | Confirmed country code and activity type codes for Mongolia's UNFCCC-compliant ITMO serial number format (Decision 6/CMA.4, para. 17\) | Written confirmation | MECC Legal Division |

# 

# 

# **3\.  Ongoing Data Feeds — Live Operation**

The following connections must be established for the NCRS to maintain accurate records after go-live. Each agency listed is requested to designate a technical contact responsible for the integration by 01 June 2026\.

| Source System | Data Exchanged | Frequency | Integration Method |
| :---- | :---- | :---- | :---- |
| JCM Registry (Mongolia–Japan) | Credit issuance events, JCM serial numbers, transfer confirmations | Real-time / event-driven | JSON/XML REST API via KHUR ESB adapter (see Memo NCRS/KHUR/2026/003) |
| GHG National Inventory (MECC) | Sectoral emission baselines, NIR data used for corresponding adjustment calculation | Annual — NIR/BTR cycle | NIRView export or Excel upload via NCRS admin portal |
| Validation & Verification Bodies | Validation reports and verification statements | Per project milestone | PDF \+ structured data upload via authenticated certifier account on NCRS portal |
| UNFCCC CARP | Article 6 database submission confirmations, corresponding adjustment records | Annual by 15 April | CARP XML API — outbound from NCRS Layer 4 reporting module |
| CAD Trust (World Bank) | Cross-registry ITMO reconciliation records | Per transaction event | CAD Trust publisher microservice — outbound REST API from NCRS |

# **4\.  ITMO Unique Identifier Schema**

The NCRS issues a national project identifier at registration in the format:

At the point of ITMO authorization, this national ID is mapped to the UNFCCC-compliant serial number format specified in Decision 6/CMA.4, paragraph 17:

*\[Country Code\] – \[Activity Type\] – \[Sector\] – \[Serial Block Start\] – \[Serial Block End\] – \[Vintage Year\]*

# **5\.  Data Governance Rules**

* Data ownership remains with MECC; the NCRS is the custodian for storage and access control

* Public data (project name, sector, credit balance, authorisation status) displayed on the NCRS transparency dashboard without login

* Restricted data (developer commercial details, benefit-sharing terms) accessible to DNA Admin role only

* All data in transit encrypted via TLS 1.2 minimum; all data at rest encrypted on MNDC storage

* Retention policy: all registry records retained for a minimum of 15 years post-credit retirement, consistent with UNFCCC Article 6 reporting obligations

# **6\.  Recommended Response**

| Action Item |
| :---- |
| Confirm ITMO country code and activity type codes |
| Designate technical contact for each ongoing data feed |
| Deliver all seed datasets in agreed format |
| GHG Inventory integration tested on staging |

# **ӨГӨГДЛИЙН ХҮСЭЛТ**

*Монгол Улсын Үндэсний Нүүрстөрөгчийн Бүртгэлийн Систем (ҮНБС)*

# **1\.  Оршил**

Энэхүү хэсэгт ҮНБС-д холбогдох мэдээллийг оруулж, ашиглахад шаардлагатай өгөгдлийн багц болон өгөгдлийн урсгалуудыг тодорхойлсон. Өгөгдлийн шаардлагууд нь (a) туршилтын орчинд байршуулахаас өмнө шаардлагатай суурь өгөгдөл, (b) продакшн орчинд байрших үед шаардагдах автомат өгөгдлийн байнгын урсгал гэсэн хоёр ангилалд хуваагдана. Бүх өгөгдөл нь ҮДТ-ийн бие даасан дэд бүтцэд хадгалагдаж, Монгол Улсын өгөгдөлийн тухай холбогдох хууль тогтоомжийн дагуу зохицуулагдана.

# **2\.  Суурь өгөгдөл — туршилтын өмнө шаардлагатай (2026 оны 5-р сарын 25\)**

Дараах өгөгдлийн багцуудыг туршилтын орчинд байршуулхаас өмнө бүтэцлэгдсэн цахим хэлбэрээр (CSV, JSON, эсвэл Excel) ҮНБС-ийн техникийн багт өгөх хэрэгтэй.

| Өгөгдлийн багц | Шаардагдах талбарууд | Формат  | Эх сурвалж |
| :---- | :---- | :---- | :---- |
| ХКОМ (JCM)  бүртгэл (5 төсөл)  | Төслийн нэр, JCM серийн дугаар, винтэйж тус бүрийн tCO₂e, кредит олгох хугацаа, салбар, газарзүйн координат (өргөрөг/уртраг), хөгжүүлэгч байгууллага, одоогийн төлөв | JSON / Excel  | УАӨСХАТ (CCRCC) / ХКОМ (JCM) |
| Байгууллагын бүртгэл  | Байгууллагын нэр, бүртгэлийн дугаар, төрөл (DNA / Төсөл хөгжүүлэгч / Хөндлөнгийн баталгаажуулагч), эрх бүхий этгээдийн  холбоо барих имэйл, төлөв | CSV  | БОУАӨЯ / УАӨСХАТ (CCRCC)  |
| Админ хэрэглэгчийн бүртгэлүүд  | Овог нэр, имэйл хаяг, албан тушаал, байгууллага (DNA Админ / Менежер / Олон нийт) | CSV  | БОУАӨЯ / УАӨСХАТ (CCRCC) |
| Салбар болон дэд салбарын лавлах  | Монгол Улсын Үндэсний Тодорхойлсон Хувь Нэмэр (ҮТХН) салбарын жагсаалт, дэд салбарын код, НҮБ-ын Уур Амьсгалын Өөрчлөлтийн Суурь Конвенцийн салбарын зураглал (сонгох цэс болон тайлагнахад зориулсан) | JSON  | БОУАӨЯ /ҮТХН хариуцдаг нэгж  |
| Зөвшөөрлийн лавлах өгөгдөл  | Захирамжийн дугаар, зөвшөөрөл олгосон огноо, зөвшөөрөгдсөн ашиглалтын ангилал (Парисын хэлэлцээрийн 6.2-р заалтын хоёр талт гэрээ / зөвхөн ҮТХН-д зориулсан / Хүчингүй болсон) | Excel  | БОУАӨЯ / эрх бүхий этгээд   |
| Газарзүйн байршил, координат  | Төслийн байршлыг газрын зургийн давхарга дэар харуулахад зориулсан аймаг, сумын хилийн заагийн полигон | GeoJSON  | ГЗБГЗЗЕГ / ҮСХ  |
| ITMO таних кодууд  | Монгол Улсын НҮБУАӨСК-д нийцсэн ITMO серийн дугаарын формат (Шийдвэр 6/CMA.4, 17-р заалт)-ын батлагдсан улсын код болон үйл ажиллагааны төрлийн кодууд | Бичгээр өгсөн баталгаажуулалт  | БОУАӨЯ  |

# **3\. Өгөгдлийн байнгын урсгал — продакшн орчинд хамааралтай**

Системийг продакшн орчинд ашиглалтад оруулсны дараа бүртгэлийг үнэн зөв хөтлөхийн тулд дараах холболтуудыг хийх шаардлагатай ба жагсаалтад орсон агентлаг бүрийн систем нэгтгэл хариуцсан техникийн ажилтныг томилох хэрэгтэй.

| Эх систем  | Солилцох өгөгдөл  | Давтамж  | Интеграцчлалын арга  |
| :---- | :---- | :---- | :---- |
| ХКОМ (JCM) бүртгэл | Кредит олголтын үйл явц, JCM серийн дугаар, шилжүүлгийн баталгаажуулалт | Бодит хугацаанд / үйл явдалд суурилсан | ХУР Төрийн үйлчилгээний систем ашиглан JSON/XML REST API |
| Хүлэмжийн хийн үндэсний тооллого | Салбарын ялгарлын суурь түвшин, харгалзах зохицуулалтыг тооцоолоход ашиглах NIR өгөгдөл | Жил бүр — NIR/BTR мөчлөг | NIRView экспорт эсвэл ҮНБС-ийн админ порталаар дамжуулан Excel-ээр оруулах  |
| Хөндлөнгийн магадлагаа, нотолгооны  байгууллагууд  | Магадлагааны тайлан, нотолгооны мэдэгдэл | Төслийн үе шат тутамд | PDF болон бүтэцлэгдсэн өгөгдлийг ҮНБС-ийн портал дахь эрх бүхий аккаунтаар оруулах |
| НҮБУАӨСК-ийн CARP систем  | ПХ-ийн 6-р зүйлийн мэдээллийн сангийн  баталгаажуулалт, харгалзах тохируулгын  бүртгэл | Жил бүрийн 4-р сарын 15-ны дотор | CARP XML API — ҮНБС-ийн 4-р түвшний тайлагналын модулаас гарах урсгал |
| CAD Trust (Дэлхийн банк) | Бүртгэл хоорондын ITMO тулгалтын бүртгэлүүд | Гүйлгээ тутамд | CAD Trust publisher microservice — ҮНБС-аас гарах REST API урсгал |

# **4\.  ITMO-ын өвөрмөц танилтын схем**

ҮНБС нь бүртгэлийн үед дараах форматаар үндэсний төслийн таних кодыг олгоно.

ITMO-ыг зөвшөөрөх үед энэхүү үндэсний таних код нь Шийдвэр 6/CMA.4, 17-р зүйлд заасан НҮБУАӨСК-ийн шаардлага хангасан серийн дугаарын форматын дагуу байна.

*\[Улсын Код\] – \[Үйл Ажиллагааны Төрөл\] – \[Салбар\] – \[Серийн Блок Эхлэл\] – \[Серийн Блок Төгсгөл\] – \[Кредит үүссэн он\]*

# **5\.  Өгөгдлийн засаглал**

* Өгөгдлийн өмчлөл БОУАӨЯ-д хэвээр үлдэнэ; ҮНБС нь хадгалах болон хандалтын хяналтыг хариуцагч байна.

* Нээлттэй өгөгдөл (төслийн нэр, салбар, кредитийн үлдэгдэл, зөвшөөрлийн төлөв) нь нэвтрэлтгүйгээр ҮНБС-ийн ил тод байдлын хянах самбар дээр харагдана.

* Хязгаарлагдмал өгөгдөл (хөгжүүлэгчийн арилжааны дэлгэрэнгүй мэдээлэл, үр өгөөж хуваарилах нөхцөл зэрэг) нь зөвхөн DNA Админ үүрэгтэй хэрэглэгчдэд нээлттэй байна.

* Дамжуулж буй бүх өгөгдөл хамгийн багадаа TLS 1.2 ашиглан шифрлэгдсэн байх; хадгалагдаж буй бүх өгөгдөл ҮДТ-ийн хадгалах байгууламжид шифрлэгдсэн байна.

* Хадгалах бодлого: бүх бүртгэлийн бичиглэлүүдийг кредитийг цуцалснаас хойш хамгийн багадаа 15 жилийн турш хадгална, энэ нь НҮБУАӨСК-ийн 6-р зүйлийн тайлагналын үүрэгтэй нийцнэ.

# **6\.  Хийгдэх ажлууд**

| Ажлын жагсаалт |
| :---- |
| ITMO-ын улсын код болон үйл ажиллагааны төрлийн кодыг баталгаажуулах |
| Байнгын өгөгдөл дамжуулах урсгал тус бүрт техникийн ажилтан томилох |
| Бүх суурь өгөгдлийн багцыг тохиролцсон форматын дагуу ирүүлэх |
| Хүлэмжийн хийн тооллогын интеграцчлалыг туршилтын орчинд шалгах |

