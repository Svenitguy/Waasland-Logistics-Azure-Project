# Waasland Logistics & Cloud Services (WLCS) - Azure Cloud Enterprise Project

Welkom bij het cloud-infrastructuurproject voor **Waasland Logistics & Cloud Services**. In dit project bouw ik een volledige enterprise-omgeving op van A tot Z binnen Microsoft Azure, strikt conform de richtlijnen van het **Microsoft Cloud Adoption Framework (CAF)** en het **Well-Architected Framework (WAF)**.

## Project Status & Voortgang
- [x] **Fase 1: Governance & Fundering** (Voltooid)
- [x] **Fase 2: Core Netwerkinfrastructuur (Hub-Spoke)** (Voltooid)
- [x] **Fase 3: Secure Cloud Storage, Key Vault & Database Layer** (Voltooid)
- [x] **Fase 4: Compute, Azure Bastion & Intern Logistiek Webportaal** (Voltooid)
- [x] **Fase 5: WAF Optimalisatie (Central Monitoring, Log Analytics & Budget Alerts)** (Voltooid)

---

## Fase 1: Governance & Beheershiërarchie (CAF)

Als eerste stap heb ik een robuuste beheerstructuur opgezet met behulp van **Azure Management Groups**. Dit zorgt voor een strikte scheiding tussen centrale platform-diensten en de daadwerkelijke applicatieworkloads.

### Ontworpen Hiërarchie (Management Groups & Subscriptions):
- **Tenant Root Group** (Overkoepelende Azure container - *ID afgeschermd*)
  └── **WLCS-Root-MG** (Hoofdmap van de organisatie)
       ├── **WLCS-Platform-MG** (Gedeelde core-infrastructuur)
       │    └── 🟡 *Subscription: WLCS-Platform-Prod* (Centrale netwerkhub, DNS, logging & security)
       └── **WLCS-Workloads-MG** (Bedrijfsapplicaties & workloads)
            ├── **WLCS-Prod-MG** (Live productieomgevingen)
            └── **WLCS-NonProd-MG** (Test-, acceptatie- en ontwikkelomgevingen)
                 └── 🟡 *Subscription: WLCS-Logistics-Dev* (Geïsoleerde sandbox voor applicatie-ontwikkeling)

### Architectuur Bewijs (Portal Implementatie)
![WLCS Beheergroepen Hiërarchie](docs/screenshots/01-fase1-management-groups.PNG)

![Enterprise Abonnementen Structuur](docs/screenshots/02-fase1-subscriptions-mapped.PNG)

---

## Identity & Access Management (RBAC & Least Privilege)
Toegang tot de cloudinfrastructuur is strikt ingericht op basis van groepsidentiteiten (Microsoft Entra ID) en Role-Based Access Control (RBAC) conform de WAF Security pijler.

![Azure RBAC Toewijzing](docs/screenshots/06-fase1-rbac-assigned.PNG)

### Geautomatiseerde Groepsynchronisatie (WAF Cost Optimization & Operational Excellence)
Voor een realistische simulatie zijn **150 unieke Belgische medewerkers** via een bulk-import toegevoegd. Om licentiekosten (Entra ID P1/P2) te besparen, is de sortering naar afdelingsgroepen (`dept-wlcs-`) volledig geautomatiseerd met een PowerShell-script (`scripts/sync-entra-users.ps1`) via de **Microsoft Graph PowerShell SDK**.

![PowerShell Console Output](docs/screenshots/08-fase1-powershell-output.PNG)
![Entra ID Groepsleden Overzicht](docs/screenshots/07-fase1-group-members.PNG)

---

## Azure Policy & Cloud Governance (WAF Security)
Om wildgroei aan resources te voorkomen en kosten helder te alloceren, is er op het niveau van de `WLCS-Root-MG` een strikt governance-beleid afgedwongen met Azure Policy (Deny effect op locaties en verplichte tagging voor `Environment`, `Project` en `Owner`). Daarnaast is het officiële **ISO 27001 Regulatory Compliance Initiative** (`WLCS - Europese ISO27001 Baseline`) toegewezen om beveiligings- en auditstandaarden continu te bewaken.

![WLCS Azure Policy Overzicht](docs/screenshots/04-fase1-policy-assignments.PNG)
![WLCS Compliance Dashboard](docs/screenshots/05-fase1-compliance-dashboard.PNG)

---

## 🌐 Fase 2: Core Netwerkinfrastructuur & State Management
In deze fase is de netwerkinfrastructuur volledig geautomatiseerd uitgerold met **Terraform** in een enterprise Hub-Spoke topologie, verspreid over meerdere subscriptions.

* **Centrale Platform Hub (`rg-wlcs-hub-prod-001`)**: Huisvest het transitnetwerk, `AzureFirewallSubnet` en `GatewaySubnet`.
* **Logistics Workload Spoke (`rg-wlcs-logistics-dev-001`)**: Gehost in de Dev subscription, opgedeeld in een Web-, App- en database-subnet.
* **Micro-segmentatie (NSG)**: Het database-subnet is via een NSG (`nsg-logistics-db-dev`) volledig geïsoleerd. Alleen SQL-verkeer (poort 1433) afkomstig van het applicatie-subnet wordt toegelaten.

### 🔒 Enterprise Remote State Backend
De Terraform state wordt centraal en veilig opgeslagen in een **Azure Blob Storage Container** (`tfstate`) binnen de Resource Group `rg-wlcs-tfstate-prod-001`, beveiligd met Microsoft Entra RBAC (`Storage Blob Data Owner`).

![Terraform Backend Initialisatie](docs/screenshots/13-fase2-terraform-init-backend.PNG)
![Azure Cloud State Container](docs/screenshots/14-fase2-azure-state-container.PNG)

---

## 🏗️ Fase 3: Secure Cloud-Native Storage, Database & Key Vault Layer

In deze fase is de complete data- en securitylaag voor de KMO gerealiseerd. Om strikt te voldoen aan de WAF-richtlijnen voor **Cost Optimization**, **Security**, en **Operational Excellence**, is de infrastructuur volledig modulair en ontkoppeld (decoupled) opgezet binnen de `01_base` stack via Terraform.

### 📂 Enterprise Multi-Stack Mappenstructuur
De Terraform-infrastructuur is opgedeeld in twee onafhankelijke staten (state isolation) om operationele risico's te verkleinen en dure resources onafhankelijk te kunnen beheren:
*   `01_base/` ➔ Bevat de permanente, goedkope fundering (VNets, Storage, Key Vault en Database modules).
*   `02_addons/` ➔ Huisvest kortstondige, dure services zoals **Azure Bastion** en de **Management Jumpbox VM (vm-wlcs-mgmt01)**.

```text
terraform/
├── 01_base/
│   ├── main.tf (Aansturing core modules)
│   └── modules/
│       ├── network/    (Hub-Spoke vnet, subnets en NSG's)
│       ├── keyvault/   (Geheimenbeheer & encryptiesleutels)
│       ├── storage/    (Blob/File Storage & Private Endpoints)
│       ├── database/   (Serverless SQL Database & AzAPI REST-koppelingen)
│       ├── webapp/     (Intern Logistiek Webportaal & VNet Integration)
│       └── monitoring/ (Centrale Log Analytics & FinOps Budget Alerts)
└── 02_addons/
    └── main.tf (On-demand Azure Bastion & Windows Jumpbox VM)
```

### 🔒 Modulaire Componenten & Zero-Trust Isolatie (WAF Security)

#### 1. Azure Key Vault Module (`modules/keyvault`)
Als centrale security-ankerpunt is een Enterprise Key Vault uitgerold voor het veilig opslaan van connection strings en database-wachtwoorden.
*   **Netwerkisolatie:** Publieke toegang is afgesloten. Toegang verloopt exclusief via een **Private Endpoint** (`pe-kv-logistics-dev-001`) in het applicatiesubnet, gekoppeld aan de private DNS-zone `privatelink.vaultcore.azure.net`.

#### 2. Cloud Storage Module (`modules/storage`)
*   **Beveiligde Fileshare:** Een redundant, TLS 1.2-afgedwongen opslagaccount met de SMB-fileshare `vrachtbrieven-en-pakbonnen`, specifiek ingericht voor de veilige verwerking van bedrijfskritische logistieke documenten.
*   **Netwerkisolatie:** Publieke netwerkaflevering staat hard op `Deny`. Communicatie verloopt via een **Private Endpoint** (`pe-st-logistics-file-dev-001`) gekoppeld aan `privatelink.file.core.windows.net`. Data verlaat hierdoor nooit de private Microsoft-backbone.

![Azure Storage Account Overzicht](docs/screenshots/19-fase3-azure-storage-account.PNG)
![Storage Private Endpoint Verbinding](docs/screenshots/21-fase3-storage-private-endpoint.PNG)
![Beveiligde Logistieke Fileshare](docs/screenshots/22-fase3-storage-file-share.PNG)
![Private DNS Zone Virtual Network Link](docs/screenshots/23-fase3-private-dns-zone-links.PNG)

#### 3. Serverless SQL Database Module (`modules/database`)
*   **WAF Cost Optimization:** Er is gekozen voor een **Azure SQL Serverless (General Purpose)** database. Deze schaalt automatisch terug naar 0 vCores wanneer er geen logistieke applicatie-aanvragen zijn, wat een enorme kostenbesparing oplevert voor een KMO buiten kantooruren.
*   **CAF & Policy Resilience:** Vanwege capaciteitstekorten in Noord- en West-Europa (Ierland/Amsterdam) is de database-architectuur via Terraform dynamisch uitgeweken naar de regio `belgiumcentral`.
*   **Geavanceerde AzAPI Provider:** Om geavanceerde SQL-instellingen te configureren die buiten de standaard AzureRM provider vallen, is de Microsoft REST-API (`azapi` provider) succesvol doorgelust naar de child module.
*   **Netwerkisolatie:** Volledig onttrokken aan het internet via een **Private Endpoint** (`pe-sql-logistics-dev-001`) in het dedicated DB-subnet, gekoppeld aan `privatelink.database.windows.net`.

![Azure SQL Serverless](docs/screenshots/25-fase3-azure-sql-serverless.PNG)
![SQL Private Endpoint](docs/screenshots/26-fase3-sql-private-endpoint.PNG)
![SQL Private DNS Zone](docs/screenshots/27-fase3-sql-private-dns.PNG)
![GitHub Actions AzAPI Success](docs/screenshots/28-fase3-github-actions-azapi-success.PNG)

### 🎛️ GitOps "On-Demand" Pipeline & Kostenbeheersing
De GitHub Actions-pipeline (`terraform-deploy.yml`) maakt gebruik van passwordless **OIDC-authenticatie** gekoppeld aan een stabiele `development` Azure-omgeving. 

* **Handmatige Add-on Trigger (FinOps Gate):** Bij een reguliere `git push` worden de basisservices (`01_base`) automatisch gepland en klaargezet voor uitrol via een handmatige goedkeuringspoort (*Environment Gate*). De dure add-on job (`02_addons` voor Azure Bastion) wordt dankzij een custom `workflow_dispatch` conditie standaard op **SKIP** gezet.
* **On-Demand Opschalen:** Wanneer actieve tests op de virtuele machines vereist zijn, kan de engineer via de GitHub Actions UI handmatig de workflow triggeren. Dit activeert de add-on job om Bastion tijdelijk uit te rollen.
* **Geautomatiseerde Nachtwacht:** Een parallelle destroy-pipeline (`terraform-destroy.yml`) start elke werkdag om 17:00 UTC via een **cron-job** om uitsluitend de add-on stack te vernietigen. Dit garandeert dat Azure Bastion nooit onnodig buiten kantooruren openstaat, wat resulteert in een **kostenbesparing van ruim 70%**!

![GitHub Actions Handmatige Run Workflow Knop](docs/screenshots/24-fase3-github-actions-run-workflow.PNG)

---

## 🤖 CI/CD Automatisering & Beveiligingsscans
Elke commit ondergaat een automatische kwetsbaarheidsscan op de IaC-code met **Trivy Security** (Shift-Left Security), waarna speculatieve plannen veilig als gecodeerde artifacts worden opgeslagen.

![GitHub Actions & Trivy Security Scan](docs/screenshots/12-fase2-trivy-security-scan.PNG)

*Opmerking: Gevoelige Azure Subscription ID's, Tenant ID's en object-parameters zijn op alle screenshots onleesbaar gemaakt conform cloud security best practices.*

---

## 🖥️ Fase 4: Compute, Azure Bastion & Intern Logistiek Webportaal
In deze fase is de applicatie- en beheerlaag gerealiseerd volgens het **Zero Trust**-principe (geen publieke IP-adressen op servers of webapplicaties):

* **On-Demand Azure Bastion & Windows Jumpbox (`02_addons`):** Een geïsoleerde beheerserver (`vm-wlcs-mgmt01`) zonder publiek IP-adres. Vanwege regionale VM-capaciteitsrestricties in `northeurope` is de Jumpbox dynamisch uitgeweken naar een beheersubnet in **`belgiumcentral` (Brussel)**, verbonden via **Cross-Region VNet Peering** met zowel de Centrale Hub (Azure Bastion) als de Workload Spoke.
* **Intern Logistiek Webportaal (`modules/webapp`):** Een Python/Flask webapplicatie op Azure App Service (`B1` in `belgiumcentral`) met **System-Assigned Managed Identity** en een **Private Endpoint** (`privatelink.azurewebsites.net`, IP `10.1.2.6`), zodat het portaal uitsluitend intern via het bedrijfsnetwerk bereikbaar is.

![Azure Bastion & Jumpbox VM](docs/screenshots/29-fase4-jumpbox-vm-overview.PNG)
![Bastion Remote Desktop Sessie](docs/screenshots/30-fase4-bastion-rdp-session.PNG)
![Logistiek Webportaal Private Endpoint](docs/screenshots/31-fase4-webapp-private-endpoint.PNG)
![Intern WLCS Portaal via Jumpbox](docs/screenshots/32-fase4-wlcs-portal-live.PNG)

---

## 📊 Fase 5: Centrale Monitoring, Security Auditing & FinOps (WAF)
Om volledig te voldoen aan de WAF-pijlers **Operational Excellence**, **Security** en **Cost Optimization**, is een centraal controlecentrum ingericht (`modules/monitoring`):

* **Centrale Log Analytics Workspace (`log-wlcs-platform-prod-001`):** Verzamelt diagnostische logs en audit-events vanuit Key Vault en App Service in de centrale Platform-subscription.
* **Geautomatiseerde FinOps Budget Alert:** Bewaakt maandelijks het verbruik op de Dev-subscription en stuurt proactieve waarschuwingen bij 80% drempelwaarde.

![Centrale Log Analytics Workspace](docs/screenshots/33-fase5-log-analytics-workspace.PNG)
![Diagnostic Settings Koppeling](docs/screenshots/34-fase5-diagnostic-settings.PNG)
![FinOps Maandelijks Budget Alert](docs/screenshots/35-fase5-finops-budget-alert.PNG)
