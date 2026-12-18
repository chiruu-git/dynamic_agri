<div align="center">
  <img src="docs/media/agrimove-mark.svg" width="76" alt="AgriMove mark" />
  <h1>AgriMove</h1>
  <p><strong>Smart agricultural transport &amp; supply chain management</strong></p>
  <p>Coordinate farm produce, transport requests, fleets, trips and invoices in one local application.</p>
  <p>
    <a href="https://github.com/chiruu-git/dynamic_agri/actions/workflows/compose.yml"><img src="https://github.com/chiruu-git/dynamic_agri/actions/workflows/compose.yml/badge.svg" alt="Compose smoke test" /></a>
    <img src="https://img.shields.io/badge/Frontend-Flutter-02569B?style=flat-square" alt="Flutter" />
    <img src="https://img.shields.io/badge/API-Node.js-339933?style=flat-square" alt="Node.js" />
    <img src="https://img.shields.io/badge/Database-PostgreSQL-4169E1?style=flat-square" alt="PostgreSQL" />
    <img src="https://img.shields.io/badge/Runtime-Docker-2496ED?style=flat-square" alt="Docker" />
  </p>
</div>

---

## Overview

AgriMove connects farmers, buyers, agents, logistics providers and drivers throughout the agricultural transport lifecycle. Role-based dashboards provide a focused view of requests, fleet operations and delivery progress.

| Area | Capabilities |
| --- | --- |
| **Farmers & buyers** | Produce and transport requests, booking details and delivery history |
| **Agents** | Coordination across agricultural transport requests |
| **Logistics providers** | Fleet, driver, quotation and trip management |
| **Drivers** | Assigned trips, trip details and location updates |
| **Administration** | Users, providers, vehicles, requests and operational records |
| **Operations** | PostgreSQL-backed bookings, tracking events and invoices |

## Product preview

The following screens were captured from the local app using fictional demo records.

### Farmer dashboard

![Farmer dashboard showing an open tomato transport request](docs/media/farmer-dashboard.png)

### Logistics and delivery

| Provider requests | Driver dashboard |
| --- | --- |
| ![Provider request list and pending quotation](docs/media/provider-requests.png) | ![Driver dashboard showing an in-progress trip](docs/media/driver-dashboard.png) |

<details>
  <summary>Transport request details</summary>

  ![Crop, route and schedule for a tomato request](docs/media/request-details.png)
</details>

## Run locally

Install [Docker Desktop](https://www.docker.com/products/docker-desktop/) and complete its first-run setup. Windows users should use Linux containers. The first build requires internet access.

### macOS

```bash
git clone https://github.com/chiruu-git/dynamic_agri.git
cd dynamic_agri
./start-mac.command
```

### Windows

```powershell
git clone https://github.com/chiruu-git/dynamic_agri.git
cd dynamic_agri
.\start-windows.bat
```

The launcher creates the local environment file on first run, builds the containers, applies database migrations and opens the app when the services are ready.

| Service | Local address |
| --- | --- |
| **AgriMove** | [localhost:5173](http://localhost:5173) |
| **API health** | [localhost:15000/health](http://localhost:15000/health) |
| **Email inbox** | [localhost:8025](http://localhost:8025) |

To stop the containers, run `docker compose down` from the repository directory. The database volume persists across restarts.

## Application architecture

```mermaid
flowchart LR
    U[Browser] --> W[Flutter web]
    W --> A[Node.js API]
    A --> P[(PostgreSQL)]
    A --> M[Local email inbox]
```

Docker Compose runs the web release, API, database and local email inbox. The Flutter source is in `agrimove_frontend` and the API source is in `agrimove-backend`.

## Exploring the app

1. Start the launcher and open the local app.
2. Create an account and view verification messages in the local email inbox.
3. Explore the dashboard for the selected role.
4. Follow a transport request through quotations, booking, trips and delivery where the role permits.

The preview uses the project’s fictional demo dataset. A fresh Compose database starts without those demo records. The demo includes an open tomato request with a pending quotation and an in-progress onion trip.

During the local walkthrough, the driver dashboard displayed the active trip. Opening its detail page returned an access-denied message, so that detail view is currently unavailable in the demo.

Each computer has its own local database. Optional file uploads require Cloudinary values. Add `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY` and `CLOUDINARY_API_SECRET` to the local `.env` and rerun the launcher if needed. Keep that file local.

## Development

The checked-in `web-release` allows the app to run without a Flutter installation. After changing Flutter source, use Flutter 3.50.3 to refresh the release.

```text
cd agrimove_frontend
flutter pub get
flutter build web --release --no-web-resources-cdn --no-wasm-dry-run --dart-define=BASE_URL=http://localhost:15000/api/v1 -o ../web-release
cd ..
```

Commit the refreshed `web-release` with the source. The launchers build containers from this release.

## Troubleshooting

- **Docker unavailable** — Open Docker Desktop and finish its setup.
- **Port already in use** — Stop the other local application using the port and rerun the launcher.
- **Startup failed** — Run `docker compose logs --tail 100` from the repository directory.
- **Native desktop builds** — These require the platform-specific Flutter toolchains. The launchers run the browser version.
