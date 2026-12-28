<!-- SITHOND PROJECT README -->

<div align="center">

<sub>SITHOND / PROJECTS</sub>

<br>

<img src="assets/logo.svg" width="96" alt="WrenchCRM logo">

# WrenchCRM

**CRM for car repair shops: work orders, appointments, stock, finances and a shop website.**

[![Release](https://img.shields.io/github/v/release/SitHond/WrenchCrm?style=flat-square&color=A39AF5&label=release)](https://github.com/SitHond/WrenchCrm/releases)
[![License](https://img.shields.io/github/license/SitHond/WrenchCrm?style=flat-square&color=A39AF5)](LICENSE)
[![Stars](https://img.shields.io/github/stars/SitHond/WrenchCrm?style=flat-square&color=A39AF5)](https://github.com/SitHond/WrenchCrm/stargazers)
![Status](https://img.shields.io/badge/status-active-6FAE83?style=flat-square)

<br>

[![Website](https://img.shields.io/badge/Website-sithond.com-14151B?style=for-the-badge&logo=firefoxbrowser&logoColor=white)](https://sithond.com)
[![Discord](https://img.shields.io/badge/Join_Community-Discord-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/GdQ68QhWaB)
[![Download](https://img.shields.io/badge/Download-Releases-14151B?style=for-the-badge&logo=github&logoColor=white)](https://github.com/SitHond/WrenchCrm/releases/latest)

<br>

[Overview](#overview) ·
[Features](#features) ·
[Installation](#installation) ·
[Usage](#usage) ·
[Documentation](#documentation) ·
[Community](#community)

[English](README.md) · [Русский](README.ru.md)

</div>

---

## Overview

A CRM for car repair shops built with **Ruby on Rails 8.1** and **PostgreSQL 17**, running in containers (Docker or Podman).

The project grew out of porting [ChurchCRM](https://github.com/ChurchCRM/CRM) to Rails. It targets Russian repair shops: documents, taxes and personal-data handling follow Russian law.

<div align="center">

<img src="assets/screenshots/en/dashboard.png" width="900" alt="WrenchCRM — dashboard">

<sub>WrenchCRM — dashboard (demo data)</sub>

</div>

## Features

- **Work orders**: vehicle intake with mileage and the customer's complaint, assigned mechanic, due date, statuses “Received → In progress → Waiting for parts → Ready → Handed over”, cancellation that returns parts to stock, printable form with signatures
- **Labor and parts in an order**: from the catalog (price adjusted for complexity, e.g. “SUV”) or ad hoc and saved to the catalog, several mechanics per job with shares, customer-supplied parts without stock movement, separate discounts for labor and parts and a fixed ruble discount
- **Printable documents**: work order, vehicle intake report (fuel, damage, contents), completion certificate, invoice with bank details and the amount in words
- **Monthly calendar** and an **order board** with drag-and-drop between statuses
- **Payments**: cash, card, bank transfer, prepayment on an estimate, partial payment, refunds with a reason and history, a list of debtors and money to return, a warning when a car is handed over on credit
- **Photos and files** in a work order: damage at intake (printed on the intake form), defects, vehicle papers and other documents
- **Client page** by a secret link (needs a domain): repair status, approval of the estimate and extra work, photos, documents, vehicle history
- **Clients**: individuals and companies with a tax ID (INN), search by surname, phone, license plate or VIN, fixed or tiered loyalty discounts, marketing sources
- **Vehicles**: make, model, year, VIN, license plate, mileage (updated from work orders), service history
- **Appointments**: daily calendar by service bay, book by clicking a free slot, bay and mechanic availability checks, statuses “Booked → Confirmed → Arrived / No-show”, one click turns an appointment into a work order
- **Leads**: inquiry funnel (new → in progress → booked → arrived / declined with a reason), automatic client matching by phone, create a client and an appointment from a lead, conversion by source
- **Estimates**: an order in the “Estimate” status with no stock movement, printable preliminary estimate, after approval it goes to work and parts are written off
- **Service reminders**: time and mileage intervals per job, created automatically when an order is handed over, mileage estimated from visit history, a “Who to call” list with booking, call marks and snoozing
- **Tasks** for employees linked to a client, vehicle, work order or lead
- **Labor catalog** with codes, standard hours and prices
- **Stock**: markup by purchase-price ranges, categories, a “To order” report that creates a receipt, no negative stock, suppliers and purchase receipts with average cost, write-offs and stocktaking, a movement log per item, storage bins, OEM numbers and cross-references, automatic write-off in work orders
- **Counter sales** of parts without a work order
- **Finances**: cash desks and accounts with balances, a single money journal (payments, sales and payroll are posted automatically), income and expenses by category, transfers between accounts, supplier payments and debts
- **Payroll**: base salary, percentage of completed labor and of the service advisor's orders, bonuses and penalties, payouts from the cash desk
- **Reports**: income and expenses, average ticket, labor by type and mechanic, parts markup, marketing sources, stock value; any list or report exports to Excel (CSV)
- **Import and export**: clients with vehicles, parts with stock, labor and suppliers from CSV or Excel using a template, with automatic column matching, preview, a “skip or update duplicates” choice and an error file; history migration from S+ (splus.ru) via three reports, keeping work order numbers; full database export as one ZIP archive
- **Russian vehicle repair rules (Government Decree No. 290)**: required-fields check before printing, engine and body numbers, customer parts in the intake report, approval of additional work with the approval method recorded, warranty periods for labor and parts and warranty claims, what happens to replaced parts, price list
- **VAT**: no VAT, 5, 7, 10 or 22 %, included or added on top, remembered per document; per-line VAT with discounts in totals, invoices, certificates and the UPD printable form (status 1 with VAT, status 2 without)
- **Shop website**: home page with banners, promotions and reviews, services and prices from the catalog, contacts with a map, pages, privacy policy, SEO and Yandex Metrica; online booking with personal-data consent straight into the lead funnel; site admin inside the CRM. The site runs on `SITE_HOST` (the CRM on another address) or at `/site`
- **Personal data (Russian Federal Law 152-FZ)**: separate consent for data processing and for marketing with a printable form and history, client anonymization on request and automatically after the retention period, an audit log (sign-ins, views, exports), two-factor sign-in, automatic sign-out, a public privacy policy, encrypted backups
- **Shop settings** in the app: company details for documents, bank, work order terms, complexity levels, discount tiers, markups, categories
- **Dashboard**: vehicles in progress by status, ready for pickup, overdue, revenue, parts running low
- **Employees and users** with permissions: view clients, export data, clients and vehicles, work orders, catalogs and stock, payments, finances and payroll, reports, deletion
- Russian and English interface, dark theme that follows the system setting

## Installation

### Requirements

- Docker (Docker Desktop on Windows and macOS) or Podman.

### Download

1. Download the latest archive from the [Releases](https://github.com/SitHond/WrenchCrm/releases) page: `.zip` for Windows, `.tar.gz` for Linux and macOS.
2. Extract it and run `install.ps1` (Windows) or `install.sh` (Linux, macOS).
3. Open http://localhost:3000.

The script asks for the administrator account and, optionally, a domain: the CRM then runs on `crm.your-domain`, the shop website on `your-domain`, and HTTPS is set up automatically (built-in Caddy) or through your existing proxy. Passwords are generated automatically and the app runs from the prebuilt `ghcr.io/sithond/wrenchcrm` image. Updates, backups and network access are described in [deploy/README.md](deploy/README.md) (in Russian).

### Build from source

```bash
git clone https://github.com/SitHond/WrenchCrm.git
cd WrenchCrm
cp .env.example .env          # set passwords and SECRET_KEY_BASE (openssl rand -hex 64)
docker compose up -d --build  # or: podman compose up -d --build
```

On every start the container runs migrations and creates the administrator if there isn't one yet.

## Usage

<div align="center">

<img src="assets/screenshots/en/calendar.png" width="900" alt="Monthly calendar">

<sub>Monthly calendar: appointments and work order due dates</sub>

</div>

### Configuration

| Variable | Purpose | Default |
| :--- | :--- | :--- |
| `SHOP_NAME` | Shop name on printed documents | WrenchCRM |
| `SHOP_DETAILS` | Address and phone on printed documents | — |
| `CURRENCY_UNIT` | Currency sign | ₽ |
| `TIME_ZONE` | Time zone | Europe/Moscow |
| `WORKDAY_START`, `WORKDAY_END` | Working hours in the appointment calendar | 9, 20 |
| `SEED_DEMO` | `1` — load demo data in production | — |

### Development

```bash
docker compose -f compose.dev.yaml up --build
```

The code is mounted into the container and changes are picked up without a rebuild. Demo data is loaded; sign in with `admin@example.com` / `changeme123`.

```bash
docker compose -f compose.dev.yaml exec web bin/rails test
docker compose -f compose.dev.yaml exec web bin/rails console
```

Without a container you need Ruby 3.4 and PostgreSQL. The connection is configured with `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_PASSWORD` (default `localhost:5432`, `wrench_crm`/`wrench_crm`).

### Releasing

Tests run in GitHub Actions on every push to `main`. To release a version, push a tag:

```bash
git tag v1.2.0
git push origin v1.2.0
```

The [release.yml](.github/workflows/release.yml) workflow runs the tests, builds an amd64 and arm64 image, publishes it to `ghcr.io/sithond/wrenchcrm` tagged `1.2.0`, `1.2` and `latest`, and creates a release with the install archives and a changelog. A tag with a hyphen (`v1.3.0-beta.1`) is published as a pre-release and doesn't move `latest`.

## Documentation

The documents are in Russian.

| Resource | Description |
| :--- | :--- |
| [Installation](deploy/README.md) | Install, update, backups, network access |
| [Production with a domain](docs/production-domain.md) | CRM and shop website on your own domain, HTTPS |
| [Russian legal compliance](docs/legal-compliance.md) | 152-FZ, Decree No. 290, VAT, 54-FZ and other requirements |

## Roadmap

Compliance with Russian law — details and sources in [docs/legal-compliance.md](docs/legal-compliance.md).

High priority:

- [x] 152-FZ: separate client consent for data processing (printable form and a mark on the client card), anonymization on consent withdrawal while keeping documents, retention periods, a log of data views and exports, two-factor sign-in, encrypted backups, a public privacy policy
- [x] Vehicle repair rules (Decree No. 290): required-fields check when printing, engine and body numbers, customer parts in the intake report, approval of additional work, warranty periods in the certificate, what happens to replaced parts, price list printing
- [x] VAT: tax regime and rate settings (the simplified-tax exemption threshold is 20 million ₽ from 2026), VAT on invoices, certificates and receipts, VAT invoice or UPD for companies
- [ ] 54-FZ: online cash register integration — receipts for order payments and sales, prepayments, refunds

Production install with a domain and the shop website — details in [docs/production-domain.md](docs/production-domain.md):

- [x] Install with a domain: CRM on `crm.domain.com`, website on `domain.com` and `www.domain.com`, automatic HTTPS (Caddy and Let's Encrypt) or running behind an existing proxy, DNS check
- [x] Repair shop website: home page with banners and promotions, services and prices from the catalog, contacts and map, reviews, pages, privacy policy, SEO
- [x] Online booking from the website with data-processing consent: the request goes straight into the CRM lead funnel, optionally with free slots from the calendar
- [x] Website admin in the CRM: name, logo, banners, promotions, pages, reviews, which services to show, booking form settings

Next:

- [x] Client page by link: status, approval, documents, vehicle history
- [ ] Telegram notifications (taking cross-border data transfer into account)
- [ ] One-click opt-out from marketing and excluding those who opted out (38-FZ) — consent is already recorded, needed before launching SMS and mailings
- [ ] “Chestny Znak” labeling for oils and tires: codes on receipt, sale and in work orders
- [ ] Signatory positions and certificate numbering (402-FZ), 1C data exchange
- [ ] SMS, IP telephony, parts supplier APIs
- [ ] Waste log (89-FZ)

## Technologies

![Ruby](https://img.shields.io/badge/Ruby_3.4-14151B?style=flat-square&logo=ruby&logoColor=A39AF5)
![Rails](https://img.shields.io/badge/Rails_8.1-14151B?style=flat-square&logo=rubyonrails&logoColor=A39AF5)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL_17-14151B?style=flat-square&logo=postgresql&logoColor=A39AF5)
![Docker](https://img.shields.io/badge/Docker-14151B?style=flat-square&logo=docker&logoColor=A39AF5)
![Podman](https://img.shields.io/badge/Podman-14151B?style=flat-square&logo=podman&logoColor=A39AF5)

## Community

<div align="center">

### SitHond Community

**All projects. One community.**

The central community for all SitHond projects,
experiments, software, and games.

Discuss development, suggest new features,
get help, share feedback, and follow future releases.

[![Join Discord](https://img.shields.io/badge/Join_the_Community-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/GdQ68QhWaB)

[Website](https://sithond.com) ·
[GitHub](https://github.com/SitHond) ·
[Discord](https://discord.gg/GdQ68QhWaB)

</div>

## Contributing

Contributions, suggestions, and feedback are welcome.

- Report bugs through [GitHub Issues](https://github.com/SitHond/WrenchCrm/issues).
- Discuss ideas in the Discord community.
- Submit pull requests for improvements.

## License

MIT — see the [LICENSE](LICENSE) file. Parts of the code are based on ideas from [ChurchCRM](https://github.com/ChurchCRM/CRM) (MIT).

---

<div align="center">

<sub>PART OF THE SITHOND ECOSYSTEM</sub>

### sithond.

**Simple by design. Built with curiosity.**

[Website](https://sithond.com) ·
[GitHub](https://github.com/SitHond) ·
[Discord](https://discord.gg/GdQ68QhWaB)

<sub>Made with curiosity by SitHond.</sub>

</div>
