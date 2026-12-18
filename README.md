# AgriMove

Run the same local AgriMove web app on macOS or Windows. The launcher starts the Flutter web release, Node API, PostgreSQL database and local email inbox using Docker Compose.

## Before starting

Install and open [Docker Desktop](https://www.docker.com/products/docker-desktop/). Complete its first-run setup. On Windows, use Linux containers. Docker Desktop includes Compose v2. Internet access is needed for the first image build.

## macOS

From Terminal, run

```bash
git clone https://github.com/chiruu-git/dynamic_agri.git
cd dynamic_agri
./start-mac.command
```

## Windows

From PowerShell, run

```powershell
git clone https://github.com/chiruu-git/dynamic_agri.git
cd dynamic_agri
.\start-windows.bat
```

After cloning, run only the launcher from the repository directory. It creates a local `.env` on first run, builds the containers, waits for the API and web app, and opens the browser. The first build may take several minutes.

- App — http://localhost:5173
- API health — http://localhost:15000/health
- Local email inbox — http://localhost:8025

Each computer has its own database. Data persists in the Docker volume across restarts. To stop the app, run `docker compose down` from the repository directory. To start it again, run the same launcher.

## Optional integrations

Email messages are delivered to the local inbox. File uploads require your own Cloudinary values. Add `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY`, and `CLOUDINARY_API_SECRET` to the local `.env` if needed, then rerun the launcher. Keep this file local.

## Development

The Flutter source is in `agrimove_frontend`. The checked-in `web-release` lets both platforms run without installing Flutter. After changing Flutter source, use Flutter 3.50.3 to regenerate the release from the repository root

```text
cd agrimove_frontend
flutter pub get
flutter build web --release --no-web-resources-cdn --no-wasm-dry-run --dart-define=BASE_URL=http://localhost:15000/api/v1 -o ../web-release
cd ..
```

Commit the updated `web-release` alongside the source. The launchers rebuild the containers using the checked-in release. Backend source is in `agrimove-backend`.

## Troubleshooting

If Docker is unavailable, open Docker Desktop and finish its setup. If a port is already in use, stop the other local app using that port and rerun the launcher. For container logs, run `docker compose logs --tail 100`.

This setup runs the browser version on both operating systems. Native Flutter desktop builds require their respective platform toolchains.
