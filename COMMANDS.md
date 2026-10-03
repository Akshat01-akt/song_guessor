# SongGuessor — Commands

How to set up and run each part. Run everything from the repo root
(`song_guessor/`) unless a step says otherwise.

| Part | Folder | Runs on |
|---|---|---|
| Backend (FastAPI + Postgres + Redis) | `backend/` | http://localhost:8000 · API docs http://localhost:8000/docs |
| Website (Next.js) | `website/` | http://localhost:3000 |
| Mobile app (Flutter) | repo root (`lib/`) | Android phone / emulator |

> **Start the backend first.** Both the website and the app need it. If
> either shows a connection error, check that Docker is running (step 1).

---

## 1. Backend

**One-time setup**

```bash
cp backend/.env.example backend/.env      # then set JWT_SECRET_KEY (see the comment in the file)
```

**Run**

```bash
open -a Docker                            # Docker Desktop must be running
cd backend && docker compose up -d        # starts postgres, redis and the API
```

**Migrations (first run / after new migrations)**

> ⚠️ Check which database `DATABASE_URL` in `backend/.env` points at before
> migrating. If it's the Supabase URL (`…pooler.supabase.com…`), the API
> and a plain `alembic upgrade head` both use the **production** database.
> To migrate only the local Docker database, override the URL:

```bash
cd backend && docker compose exec -e DATABASE_URL=postgresql+asyncpg://songguessor:songguessor@postgres:5432/songguessor backend alembic upgrade head
```

To develop against the local database instead of production, set
`DATABASE_URL=postgresql+asyncpg://songguessor:songguessor@postgres:5432/songguessor`
in `backend/.env` and run `cd backend && docker compose up -d` again.

**Check / stop**

```bash
curl http://localhost:8000/api/v1/health  # → {"status":"ok","database":"up","redis":"up"}
cd backend && docker compose logs -f backend
cd backend && docker compose exec backend pip install -r requirements-dev.txt   # once per container build
cd backend && docker compose exec backend pytest                                 # backend tests (own DB + Redis db 15)
cd backend && docker compose down         # stop (data is kept in a volume)
```

Tip: in Docker Desktop → Settings → General, turn on "Start Docker Desktop
when you sign in". The containers restart on their own once Docker is up.

---

## 2. Website

**One-time setup** (needs Node.js 20+)

```bash
cd website && npm install
```

Optional: the site calls `http://localhost:8000/api/v1` by default. To use a
different backend, create `website/.env.local`:

```bash
NEXT_PUBLIC_API_URL=http://localhost:8000/api/v1
```

**Run (development)**

```bash
cd website && npm run dev                 # → http://localhost:3000
```

**Checks**

```bash
cd website && npm test                    # unit tests (scoring, game engine, API client)
cd website && npm run lint
cd website && npm run build               # production build + type-check
cd website && npm start                   # serve the production build
```

---

## 3. Mobile app

**One-time setup**

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # after changing freezed/json models
```

**Run on a USB-connected Android phone**

```bash
adb reverse tcp:8000 tcp:8000             # phone's localhost:8000 → this Mac's backend
flutter run
```

`tool/adb_reverse_watch.sh` re-applies the port forward when the phone is
re-plugged (it's installed as a LaunchAgent on the dev Mac).

**Checks**

```bash
flutter analyze
flutter test
```

---

## Troubleshooting

| Symptom | Fix |
|---|---|
| App or website: "Can't reach the server" / "You're offline" | `curl localhost:8000/api/v1/health`. If that fails, start Docker (step 1). If it works, run `adb reverse tcp:8000 tcp:8000` for the phone. |
| Register/login returns 429 (too many requests) | All local clients share one IP for rate limits. Wait, or clear the limits: `cd backend && docker compose exec redis redis-cli --scan --pattern 'LIMITS:*' \| xargs docker compose exec -T redis redis-cli del` |
| Forgot password returns 500 | The SMTP settings in `backend/.env` aren't set (see `.env.example`). |
