## **Appendix 1\. Summary of Technical Requirements**

### **1.1. System Foundation and Architecture**

The National Carbon Registry System (NCRS) will be based on the UNDP’s open-source code (v2.0, AGPL-3.0). The system will be deployed in a containerized form using Docker Compose on a standalone server at the Mongolian National Data Center (MNDC). This will be fully compatible with the State Information Exchange System (Khur) and will meet the standards of the Ministry of Digital Development, Innovation and Communications (MDDIC).

Key Technical Components:

- Backend: National and statistical API based on NestJS.  
- Frontend: User interface based on ReactJS (Vite).  
- Database server: PostgreSQL 15+ (Secured, encrypted).  
- Proxy: Manages TLS and secure access using Nginx.

### **1.2. Infrastructure Requirements**

The production and staging environments will be set up with the following technical specifications:

| Parameter | Production | Staging |
| :---- | :---- | :---- |
| Processor (vCPU) | 8 cores | 4 cores |
| Memory (RAM) | 16 GB | 8 GB |
| Storage  | 500 GB SSD | 200 GB SSD |
| Reliability | 99.5% SLA | At feasible level |
| TLS Certificate | Government CA or DV SSL | Can be self-signed |
| Backup | Daily, with 30-day retention  | Weekly |

### **1.3.  Security and Network Requirements**

- Isolation: The database will be completely isolated from the internet and only accessible via the internal network.  
- Authentication: SSH access will only be authorized with a Public-key.  
- Monitoring: The Mongolian National Data Center (MNDC) will conduct a security audit (Vulnerability scan) quarterly and retain log records for 12 months.  
- Gateway: Only necessary external API access, such as UNFCCC and CAD Trust, will be permitted.

### **1.4. Khur and DAN System /integration/**

The system will authenticate via the DAN (OIDC) and will retrieve the following data from the Khur in real-time: i) Citizen/Legal Entity Verification: 22 types of KYC service APIs (e.g., Citizen ID, Legal Entity, etc.) (ii) Project Data: Land ownership, vehicle data will be used for emission calculation. (iii) Timeline: The integration needs to be finalized by May 22, 2026, and the JWT claims will be validated.

## **Appendix 2\. Detailed Technical Requirements**

# **1\. TECHNICAL REQUIREMENTS**

*National Carbon Registry System (NCRS)*

# **1.1.  Introduction**

The NCRS will be developed based on the UNDP’s open-source National Carbon Registry core code (v2.0, AGPL-3.0), and the system will run as a containerized application using Docker Compose on an Ubuntu operating system.  

Following the joint meeting between the Ministry of Environment and Climate Change (MECC) and the UNDP on April 29, 2026, the National Data Center (NDC) was selected as the sovereign hosting environment for deploying the production and testing versions of the NCRS. 

The system is required to be deployed as a containerized application on the NDC's infrastructure, and by connecting with the State Information Exchange System (HUR), it will meet the Ministry of Digital Development, Innovation and Communications (MDDIC)'s state information interoperability standard.

Information such as the system architecture, server specifications, network requirements, security requirements, domain authorization, additional requirements, tasks to be performed, and the list of services required from the HUR system are included.

# **1.2.  System Architecture**

The NCRS will consist of the following Docker containers managed using docker-compose on a single application host. The database will run on a separate host.

| Container | Technology | Function |
| :---- | :---- | :---- |
| ncrs-national | NestJS / Node.js 20 | National API – all registry business logic, project lifecycle, credit issuance, and transfer |
| ncrs-stats | NestJS / Node.js 20 | Statistical API – dashboard analytics, output for reporting to UNFCCC |
| ncrs-ledger-replicator | NestJS / Node.js 20 | Asynchronously replicates ledger processes from PostgreSQL to the operational request database |
| ncrs-web | ReactJS (Vite) | Frontend SPA – served as static assets by Nginx |
| ncrs-db | PostgreSQL 15+ | Main ledger and operational database |
| ncrs-proxy | Nginx | TLS termination, reverse proxy, port redirection |

# 

# **1.3.  Server Specifications**

## **1.3.1  Production Environment /Out-of-Scope/**

| Server | Parameter | Requirements |
| :---- | :---- | :---- |
| Application Server | vCPU | Minimum 8 cores  |
|  | RAM | 16 GB |
|  | Үйлдлийн Системийн Диск | 100 GB SSD |
|  | Үйлдлийн Систем | Ubuntu 22.04 LTS |
|  | Runtime | Docker Engine 24+, Docker Compose v2 |
| Database Server | vCPU | Minimum 4 cores  |
|  | RAM | 16 GB |
|  | Storage | 500 GB SSD, scalable — encrypted at the storage level |
|  | Engine | PostgreSQL 15+ |
|  | Backup | Daily automated snapshot backup, with 30 days of retention |
| Network | Bandwidth | 100 Mbps  |
|  | Public IP | 1 × static IPv4 |
|  | TLS Certificate | Domain Validated SSL/TLS (at minimum); must be government CA |
|  | Public Ports | 443 (HTTPS), 80 (redirects only to 443\) |
|  | Restricted ports  | 5432 (PostgreSQL) — only on the internal subnet, not publicly accessible |
| Reliability |  | 99.5% SLA  |

## **1.3.2  Staging Environment**

For pre-production testing, a staging environment with the following reduced specifications, but at the same level as production, is required:

| Parameter | Production | Staging |
| :---- | :---- | :---- |
| Application vCPU | 8 cores | 4 cores |
| Application RAM | 16 GB | 8 GB |
| Database and Storage Capacity | 500 GB SSD | 200 GB SSD |
| Reliability | 99.5% SLA  | At a feasible level |
| TLS Certificate | Government CA or DV SSL | Can be self-signed |
| Backup | Daily, with 30 days of retention  | Weekly snapshot  |

# **1.4.  Security Requirements**

* The database server will not be visible on the public internet and will only be accessible from the application server within the National Data Center (NDC)'s internal subnet.

* SSH access to both hosts will only be authorized for designated NCRS DevOps personnel; public-key authentication is mandatory, and password login must be disabled.

* All admin access to the hosts will be logged and retained for a minimum of 12 months.

* The NDC will conduct a quarterly host-level vulnerability scan and share the report with the NCRS technical team.

* Outbound internet access is only required from the application server for the following external API calls: The Japan Joint Crediting Mechanism (JCM) Registry, Singapore's ICMF, UNFCCC's CARP (Climate Action Registry Platform), and the World Bank's CAD Trust, as well as foreign legal entity buyers in the event of sales within the voluntary carbon market.

* Database volumes must be encrypted at the storage level.

# **1.5.  Additional Requirements**

* Deployment of a government subdomain under the Mongolian .mn domain (suggested: [ncrs.gov.mn](http://ncrs.gov.mn) or [registry.mecc.gov.mn](http://registry.mecc.gov.mn)) — Domain approval to be granted by MDDIC;

* An internal container image registry or a GitHub Actions runner within the NDC perimeter for CI/CD pipeline deployment.

* Host-level monitoring metrics (CPU, RAM, disk, network) must be exposed via a Prometheus-compatible endpoint or equivalent for integration with the NCRS operational dashboard.

* An SMTP outbound relay for system notification emails.

* HUR ESB Registration: Register the NCRS as a client application and provide service account credentials (client\_id, client\_secret);

* Provide HUR ESB API documentation and access credentials to the NCRS technical team;

* DAN OIDC discovery endpoint URL (.well-known/openid-configuration) and token issuer URI;

* DAN OIDC client credentials for the staging environment;

* Validation of usable JWT claims in the DAN token (e.g., Citizen ID number, full name, email address, organization);

* Information on the DAN session timeout policy;

* Conduct joint system integration testing on HUR with the NCRS test adapter;

# **1.6. List of Services Required from the HUR State Information Exchange System**

Each service entry below includes the XYP service code, the WSDL method name, a plain-language description of the data returned, the specific purpose within the NCRS system, and the implementation priority.

| № | Code | Service Name | Description | NCRS Purpose | Priority |
| ----- | ----- | ----- | ----- | ----- | :---: |
| **1** | **WS100101** | getCitizenIDCardInfo | Citizen national ID card details (name, register number, photo, address)  | KYC / user identity verification for project developer & certifier account registration  | **High** |
| **2** | **WS100102** | getCitizenBirthInfo | Birth certificate data for citizens born after 1988  | Supporting identity verification and age validation for account holders  | **Medium** |
| **3** | **WS100103** | getCitizenAddressInfo | Current registered address (aimag/soum/bag level)  | Geographic mapping of community-level project stakeholders; SESP inputs  | **Medium** |
| **4** | **WS100104** | getCitizenMarriageInfo | Marital status and marriage registration data  | Beneficial ownership verification for project developer accounts (KYC/AML)  | **Low** |
| **5** | **WS100105** | getCitizenMarriageDivorceInfo | Divorce registration information  | Supporting KYC completeness for private sector account onboarding | **Low** |
| **6** | **WS100301** | getLegalEntityInfo | Business registration details: company name, registration number, type, founding date, address, status  | Mandatory verification for project developer, certification body, and commercial bank account registration on NCRS  | **High** |
| **7** | **WS100302** | getLegalEntityDirectorInfo | Director and authorised signatory details for registered entities  | Beneficial ownership check; authorization workflow signatory validation  | **High** |
| **8** | **WS100303** | getLegalEntityShareholderInfo | Shareholder structure and ownership percentages  | AML / beneficial ownership screening per FATF guidelines for carbon market participation  | **Medium** |
| **9** | **WS100201** | getPropertyInfo | Land and property registration data: parcel number, area, owner, location, cadastral boundaries  | Project boundary verification and land tenure confirmation for LULUCF and pastureland mitigation projects (NDC Agriculture 31.3%)  | **High** |
| **10** | **WS100202** | getPropertyOwnerHistory | Historical ownership records for land parcels  | Verifying uninterrupted land rights over project crediting period; additionality baseline documentation  | **Medium** |
| **11** | **WS100401** | getVehicleInfo | Vehicle registration details: make, model, year, engine type, fuel type, owner  | Transport sector MRV connector — baseline fleet emission data for transport mitigation projects (NDC Transport sector)  | **Medium** |
| **12** | **WS100402** | getVehicleOwnerHistoryList | Historical vehicle ownership transfer records  | Tracking emission reduction attribution across vehicle lifecycle for EV transition projects  | **Low** |
| **13** | **WS100406** | getCitizenVehicleList | All vehicles registered to a specific citizen or entity  | Fleet-level emission baseline calculations for transport sector projects  | **Medium** |
| **14** | **WS100407** | getDriverLicenseInfo | Driver licence validity and category  | Supporting KYC for transport project operators and MRV field verifiers  | **Low** |
| **15** | **WS100601** | getTaxpayerInfo | Taxpayer registration, VAT status, and tax compliance standing  | Financial due diligence for project developer accounts; eligibility screening for NCRS participation  | **High** |
| **16** | **WS100606** | getTaxUserInfo | Tax inspector and officer access rights and credentials  | Integration with government staff roles for regulatory oversight accounts on NCRS  | **Medium** |
| **17** | **WS100609** | getVehiclePaidTaxHistory | Vehicle tax payment history records  | Cross-referencing transport fleet compliance for transport MRV connector  | **Low** |
| **18** | **WS100610** | getVehicleTaxPayableInfo | Outstanding vehicle tax obligations  | Operational support for NCRS transport sector baseline data quality checks  | **Low** |
| **19** | **WS100501** | getCitizenSocialInsuranceInfo | Social insurance registration, contribution history, employment status  | Verification of herder and community beneficiary eligibility for community-level carbon projects; SESP inclusion data  | **Medium** |
| **20** | **WS100502** | getEmployerInfo | Employer registration and workforce data  | Verification of project developer organisational capacity; co-benefit employment data for SDG reporting on NCRS transparency dashboard  | **Low** |
| **21** | **WS100879** | ViolationPaymentByRegnum | Retrieve outstanding violation/fine payment data by citizen or legal entity register number  | Compliance screening for project developer and certifier accounts — flagging entities with unresolved regulatory violations prior to NCRS account activation  | **High** |
| **22** | **WS100880** | ViolationPaymentByPlateNumber | Retrieve outstanding fine data by vehicle plate number  | Fleet compliance check for transport sector project operators; cross-reference with vehicle MRV baseline data  |  **Medium** |

*\* The level of priority is defined as follows: High — before deployment in the test environment (May 2026); Medium — before production release; Low — within 3 months after production release.*

# **1.7.  Tasks to be performed**

| \# | Action Item | Target Date |
| :---: | ----- | :---: |
| **1** | KHUR ESB onboarding: register NCRS as a client application and issue service account credentials (client\_id, client\_secret) | **2026-05-22** |
| **2** | KHUR ESB API documentation and sandbox environment access credentials issued to the NCRS technical team | **2026-05-22** |
| **3** | Confirm hosting readiness and specifications, prepare the test environment, and grant access rights to the NCRS project team | **2026-05-22** |
| **4** | DAN OIDC discovery endpoint URL and token issuer URI | **2026-05-22** |
| **5** | DAN OIDC staging environment credentials (client\_id, client\_secret) | **2026-05-22** |
| **6** | Confirmation of available JWT claims in DAN tokens (national ID, full name, email, organisation) | **2026-05-22** |
| **7** | Confirmation of DAN session timeout policy for NCRS frontend refresh interval configuration | **2026-05-22** |
| **8** | Joint integration test on KHUR ESB sandbox with NCRS staging adapter | **2026-05-30** |

# 

# **1.8. NCRS Team Commitments**

* # The system integration will be executed in accordance with the rights granted by the Ministry of Digital Development, Innovation and Communications (MDDIC), the National Data Center (NDC), HUR, and DAN.

* Any changes within the scope of the system integration will be notified in writing to MDDIC at least 5 working days in advance.

* The NCRS adapter will be developed according to the MDDIC HUR ESB developer guidelines; inter-agency calls will not bypass the ESB routing.

* The HUR ESB adapter code will be published as open source under the AGPL-3.0 license in the NCRS GitHub repository, consistent with the license of the UNDP’s code repository.

* All data exchanged through the HUR system will be stored within the National Data Center's internal infrastructure and will not be transmitted to a third party without the MDDIC's permission.

* The NCRS will adhere to the principle of minimal data usage, storing personal information of citizens and legal entities only to the extent necessary for account verification.

*For technical queries regarding this service list, please contact the NCRS technical team at contact@orda.earth. Additional services outside of this list may be requested based on the project scope and the approval of the Ministry of Digital Development, Innovation and Communications (MDDIC).*

