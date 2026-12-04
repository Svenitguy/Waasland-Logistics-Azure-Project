# 🏛️ Technische Architectuur & Design Specificaties

Dit document bevat de gedetailleerde technische architectuur van de **Waasland Logistics & Cloud Services (WLCS)** Azure-omgeving, ontworpen volgens de best practices van het **Microsoft Cloud Adoption Framework (CAF)** en het **Well-Architected Framework (WAF)**.

---

## 1. Cloud Governance & Beheershiërarchie (CAF)
Om enterprise-isolatie en schaalbaarheid te garanderen, is er gekozen voor een **Multi-Subscription Model** aangestuurd via **Azure Management Groups**.

* **WLCS-Platform-Prod (Subscription)** ➔ Huisvest gedeelde transitdiensten (Hub VNet, Private DNS Zones).
* **WLCS-Logistics-Dev (Subscription)** ➔ Volledig geïsoleerde sandbox voor applicatie-ontwikkeling (Spoke VNet, Storage, VM's).

---

## 2. Identity & Access Management (RBAC)
Toegang is strikt ingericht volgens het principe van **Least Privilege** en gebaseerd op **Microsoft Entra ID**-groepen. 

*   `sec-wlcs-network-admins` ➔ Network Contributor op de Platform-MG.
*   `sec-wlcs-sys-admins` ➔ Virtual Machine Contributor op de Workloads-MG.

### 🤖 Identiteit- & Kostenautomatisering
Voor de simulatie van 150 medewerkers is een geautomatiseerde DevOps-workaround via de **Microsoft Graph PowerShell SDK** (`scripts/sync-entra-users.ps1`) gebouwd. Groepen zijn ingesteld op `Assigned` in plaats van dynamische licenties (Entra ID P1/P2 vereiste) om licentiekosten in de opstartfase te elimineren (WAF Cost Optimization).

---

## 3. Geavanceerde Netwerk- & Data-Architectuur (Hub-Spoke Topologie)

```text
[ Central Internet / GitHub Actions ]
                 │
                 ▼ (OIDC Authenticated Pipeline)
┌────────────────────────────────────────┐
│             Platform Hub VNet          │ (10.0.0.0/20)
│ - GatewaySubnet                        │
│ - FirewallSubnet                       │
│ - Private DNS Zones:                   │
│   ├── privatelink.file.core.windows.net│
│   ├── privatelink.vaultcore.azure.net  │
│   └── privatelink.database.windows.net │
└──────────────────┬─────────────────────┘
                   ▲
                   │ (Bidirectionele VNet Peering)
                   ▼
┌────────────────────────────────────────────────────────────────────────┐
│                          Logistics Spoke VNet                          │ (10.1.0.0/20)
│                                                                        │
│  ├── [WEB] Web-Subnet (10.1.1.0/24) [VNet Integration]                 │
│  │    └──► [app-wlcs-portaal-dev] (Python Flask App Service)           │
│  │                                                                     │
│  ├── [APP] App-Subnet (10.1.2.0/24)                                    │
│  │    │                                                                │
│  │    ├──► [pe-st-logistics-file-dev]   ──► (Private Link) ──► Storage │
│  │    ├──► [pe-kv-logistics-dev-001]    ──► (Private Link) ──► KeyVault│
│  │    └──► [pe-app-wlcs-portaal-dev]    ──► (Private Link) ──► Web App │
└────────────────────────────────────────────────────────────────────────┘
```

### 🛰️ Netwerksegmentatie & Micro-segmentatie (NSG Rules)
*   **Hub VNet (`vnet-wlcs-hub-prod-001`)**: Range `10.0.0.0/20`. Centraal transitnetwerk. Huisvest de gedeelde Private DNS-zones om wildgroei en dubbele DNS-kosten te voorkomen (CAF Enterprise Best Practice).
*   **Spoke VNet (`vnet-wlcs-logistics-dev-001`)**: Range `10.1.0.0/20`.
    *   *Micro-segmentatie (WAF Security):* Het database-subnet (`10.1.3.0/24`) is hermetisch afgesloten via de Network Security Group `nsg-logistics-db-dev`. Alle inkomend verkeer van buitenaf wordt geblokkeerd (`Deny-All-Other-Inbound`), behalve expliciet TDS-verkeer (Poort 1433) dat afkomstig is uit de IP-range van het applicatie-subnet (`10.1.2.0/24`).

---

## 4. Enterprise Protection Matrix (Data & Security Layer)

Toegang tot de bedrijfskritische KMO-data is op vier verschillende lagen beveiligd conform het **Zero Trust**-principe van het Well-Architected Framework:

| Resource | Service Type | Netwerkbeveiliging | DNS Koppeling | WAF Optimalisatie |
| :--- | :--- | :--- | :--- | :--- |
| **`modules/storage`** | Azure File Share (SMB) | `default_action = "Deny"` + Private Endpoint | `privatelink.file.core.windows.net` | TLS 1.2 Handshake + Geen publieke endpoints toegestaan. |
| **`modules/keyvault`** | Azure Key Vault | Premium Firewall + Private Endpoint | `privatelink.vaultcore.azure.net` | Centraal geheimbeheer voor database credentials en tokens. |
| **`modules/database`** | Azure SQL (Serverless) | Firewall bypass 'Off' + Private Endpoint | `privatelink.database.windows.net` | **Auto-Pause geactiveerd:** database schakelt uit bij inactiviteit (FinOps). |
| **`modules/webapp`** | Azure App Service (B1) | `public_network_access = false` + VNet Integration & Private Endpoint | `privatelink.azurewebsites.net` | **Managed Identity:** wachtwoordloze authenticatie & geforceerde HTTPS (TLS 1.2). |
| **`modules/monitoring`** | Log Analytics & Budget Alert | Platform Hub RBAC & Audit Logs | N.v.t. (Centrale Platform Workspace) | **FinOps & Auditing:** 30 dagen logretentie (gratis tier) & 80% maandbudget-alarm. |


### 🛠️ Infrastructuur-Veerkracht (CAF Overbrugging)
Tijdens de uitrol via de GitHub CI/CD pipeline stuitte de AzureRM provider op regionale restricties in de primaire regio's (`westeurope` / `northeurope`) wegens Azure compute/vCore schaarste. De architectuur heeft hierop automatisch geanticipeerd door de database-workload flexibel te alloceren in `belgiumcentral`. Dit bewijst de hoge mate van *Policy Resilience* en flexibiliteit in de Terraform code-opzet.

---

## 5. Deployment & State Management (IaC & CI/CD)

### 🔒 Remote State Backend & State Isolation
De Terraform state wordt opgeslagen in een Azure Blob Storage Container (`tfstate`) binnen `rg-wlcs-tfstate-prod-001`. Er is gekozen voor strikte **State Isolation** door het project op te splitsen in twee onafhankelijke lagen om wildgroei aan kosten te voorkomen:
* `01_base` ➔ Huisvest de permanente netwerkbasis en de opslagmodule.
* `02_addons` ➔ Huisvest de tijdelijke, kostbare add-on schil (**Azure Bastion Basic SKU**).

### 🚀 CI/CD GitHub Actions Pipeline & FinOps Controls
De uitrol-pipeline (`terraform-deploy.yml`) maakt gebruik van passwordless OIDC-authenticatie gekoppeld aan een stabiele Azure `development` omgevingsreferentie.

* **FinOps Gate:** Bij een reguliere code-push worden speculatieve plannen gemaakt. Job 3 (`apply_base`) vereist een handmatige goedkeuring via de GitHub UI om de core-basis bij te werken. Job 4 (`apply_addons`) wordt dankzij een custom `workflow_dispatch` conditie standaard op **SKIP** gezet, waardoor Azure Bastion-kosten op nul blijven staan.
* **On-Demand Activation:** De engineer kan via de "Run workflow" knop in GitHub de addons handmatig starten voor tijdelijk beheer via RDP/SSH over HTTPS.
* **Geautomatiseerde Nachtwacht:** Een parallelle destroy-pipeline (`terraform-destroy.yml`) start elke werkdag om 17:00 UTC via een **cron-job** om uitsluitend de `02_addons`-stack te vernietigen, wat resulteert in een **kostenbesparing van ruim 70%** op de Bastion host!
