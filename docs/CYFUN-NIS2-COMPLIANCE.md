# Belgische Cybersecurity Governance: CCB CyFun Basic & NIS2 Compliance

Dit document beschrijft hoe de Azure Enterprise-architectuur van **Waasland Logistics & Cloud Services (WLCS)** aantoonbaar voldoet aan het **CyberFundamentals (CyFun) Basic** raamwerk van het **Centrum voor Cybersecurity België (CCB)** en de Belgische **NIS2-wetgeving** (*Wet van 26 april 2024 tot vaststelling van een kader voor de cyberbeveiliging van netwerk- en informatiesystemen van algemeen belang voor de openbare veiligheid*).

---

## 1. Regelgevende Context (Waarom NIS2 & CyFun voor WLCS?)
* **Sector Transport & Logistiek:** Onder de Europese NIS2-richtlijn en de Belgische omzettingswet valt de logistieke keten onder de kritieke sectoren. Dit verplicht de organisatie tot aantoonbare technische en organisatorische beveiligingsmaatregelen (zorgplicht) en een strikte meldplicht bij incidenten.
* **CCB CyberFundamentals (CyFun Basic):** Als Belgische KMO hanteert WLCS het officiële CCB CyFun-raamwerk (gebaseerd op NIST CSF), opgebouwd rond de 5 kernfuncties: **Identify, Protect, Detect, Respond en Recover**.
* **Data Residentie (AVG/GDPR & Soevereiniteit):** Bedrijfskritische workloads (Serverless SQL Database, Intern Logistiek Portaal en Management Jumpbox) worden gehost in de regio **`belgiumcentral` (Brussel)**, aangevuld met centrale platformdiensten binnen de EU (`northeurope`).

---

## 2. CyFun Basic Compliance Matrix (Technische Mapping)

Onderstaande matrix koppelt de vereisten uit het CCB CyFun Basic-raamwerk rechtstreeks aan de geautomatiseerde Infrastructure-as-Code (Terraform) implementatie en het bestaande auditbewijs in deze repository:

| CyFun Functie | Domein & Vereiste | Technische Implementatie bij WLCS | Code & Audit Bewijs |
| :--- | :--- | :--- | :--- |
| **1. IDENTIFY**<br>*(Identificeren)* | **Asset Management & Governance:** Volledig inventaris van cloud-assets, eigenaarschap en omgevingen. | Scheiding via **Azure Management Groups** (`Platform` vs. `Workloads`) en verplichte **Azure Policy Tags** (`Environment`, `Project`, `Owner`). | `docs/screenshots/01` t/m `04` |
| **1. IDENTIFY**<br>*(Identificeren)* | **Identity Lifecycle:** Actueel overzicht van medewerkers en afdelingsrechten. | Geautomatiseerde classificatie van 150 Belgische medewerkers in afdelingsgroepen (`dept-wlcs-*`) via Microsoft Graph API. | `scripts/sync-entra-users.ps1`<br>`docs/screenshots/07` & `08` |
| **2. PROTECT**<br>*(Beschermen)* | **Access Control (Least Privilege):** Strikte scheiding van rechten zonder gedeelde accounts. | Groepsgebaseerde **RBAC-toewijzingen** en wachtwoordloze **GitHub OIDC-federatie** (geen opgeslagen client secrets). | `.github/workflows/`<br>`docs/screenshots/06` |
| **2. PROTECT**<br>*(Beschermen)* | **Network Segmentation & Zero Trust:** Afscherming van bedrijfskritische systemen tegen het publieke internet. | Hub-Spoke topologie, **NSG micro-segmentatie** (poort 1433 geïsoleerd), **Private Endpoints** voor Storage, Key Vault, SQL & Web App, en toegang uitsluitend via **Azure Bastion**. | `modules/network/`, `storage/`, `database/`, `webapp/`<br>`docs/screenshots/21`, `26`, `29`–`32` |
| **2. PROTECT**<br>*(Beschermen)* | **Data Security & Cryptografie:** Geheimenbeheer en versleutelde gegevensoverdracht. | Centrale **Azure Key Vault** zonder publieke toegang, **TLS 1.2** afgedwongen op opslag en **System-Assigned Managed Identity** voor database-authenticatie. | `modules/keyvault/`<br>`docs/screenshots/19`, `22` |
| **3. DETECT**<br>*(Detecteren)* | **Vulnerability & Compliance Scanning:** Vroegtijdige opsporing van configuratiefouten en afwijkingen. | **Trivy Shift-Left Security Scans** op elke Terraform commit in CI/CD én continue bewaking via het **ISO 27001 Regulatory Compliance Dashboard**. | `.github/workflows/terraform-deploy.yml`<br>`docs/screenshots/05`, `12` |
| **3. DETECT**<br>*(Detecteren)* | **Security Logging & Auditing:** Centrale verzameling van audit- en toegangslogs. | **Centrale Log Analytics Workspace** (`log-wlcs-platform-prod-001`) gekoppeld via **Diagnostic Settings** aan Key Vault en App Service. | `modules/monitoring/`<br>`docs/screenshots/33`, `34` |
| **4. RESPOND**<br>*(Reageren)* | **Containment & On-Demand Isolatie:** Snel kunnen afsluiten van beheertoegang bij een incident. | Beheerservers (`02_addons`: Bastion & Jumpbox) zijn **ephemeral** en worden zowel automatisch buiten kantooruren (cron) als handmatig met één druk op de knop vernietigd. | `.github/workflows/terraform-destroy-addons.yml`<br>`docs/screenshots/24` |
| **4. RESPOND**<br>*(Reageren)* | **Cost & Anomaly Alerting:** Detectie van ongebruikelijk resource-verbruik (zoals cryptojacking of DoS). | Geautomatiseerde **FinOps Budget Alerts** bij 80% drempelwaarde op de workload-subscription. | `modules/monitoring/`<br>`docs/screenshots/35` |
| **5. RECOVER**<br>*(Herstellen)* | **Infrastructure & Data Recovery:** Snel en betrouwbaar herstel na uitval of cyberincident. | **100% Declaratieve Terraform IaC** met beveiligde **Remote State** (`tfstate` met RBAC) en geautomatiseerde Azure SQL back-ups, waarmee de volledige omgeving binnen 10 minuten opnieuw uitgerold kan worden. | `terraform/01_base/` & `02_addons/`<br>`docs/screenshots/13`, `14`, `25` |

---

## 3. Incident Response & Belgische NIS2-Meldplicht (Art. 23)

Bij een vermoeden van een beveiligingsincident hanteert WLCS het volgende draaiboek conform de Belgische NIS2-vereisten:

1. **Containment (Onmiddellijke indamming):**
   * Uitvoeren van de workflow `WLCS - 2. Destroy Addons Only` om externe beheertoegang (Azure Bastion & Jumpbox) direct te verwijderen.
   * Intrekken van verdachte sessies en RBAC-rechten in Microsoft Entra ID en roteren van geheimen in Azure Key Vault.
2. **Forensische Analyse:**
   * Onderzoek van audit-events, aanmeldpogingen en netwerkverkeer in de centrale `Log Analytics Workspace` (`log-wlcs-platform-prod-001`).
3. **Wettelijke Meldplicht (CCB / CSIRT België):**
   * **Binnen 24 uur:** Indienen van een *vroegtijdige waarschuwing* bij het Centrum voor Cybersecurity België (CCB) via het nationale meldpunt.
   * **Binnen 72 uur:** Indienen van een gedetailleerde *incidentmelding* met eerste beoordeling van ernst, impact en indicatoren van compromittering (IoC's).
   * **Binnen 1 maand:** Opleveren van een volledig *eindverslag* inclusief root-cause analyse en structurele aanpassingen in de Terraform-code.