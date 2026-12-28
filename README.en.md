# Quran School · المدرسة القرآنية

[![CI](https://github.com/ahmedhansari/quran-school/actions/workflows/ci.yml/badge.svg)](https://github.com/ahmedhansari/quran-school/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

[العربية](README.md)

An open-source platform for running Quran memorization schools. Teachers record each student's recitation and attendance in a few taps, even offline. Guardians and school admins follow progress from that same record.

> **Status:** in development, with no stable release yet. Review it yourself before using it with real student data.

## What it does

- **Teachers:** record a recitation in at most 3 taps with a suggested next range, take attendance, and set memorization plans. Works offline and syncs later.
- **Guardians:** follow their children's attendance, progress and notifications.
- **Admins:** manage students and halaqat (study circles), import from Excel, see a dashboard, and export the school's data.
- **Many schools, one platform:** each school's data is isolated in the database with PostgreSQL Row-Level Security, covered by dedicated tests.
- **Optional modules, off by default:** exams, reports, staff attendance, notes, messaging, waiting list, transfers and supervising-body statistics.

The supported mushaf numbering is currently Qalun (602 pages). Hafs has not been added yet.

## Layout

| Path | Contents |
| --- | --- |
| `apps/app` | Flutter app (Android, iOS, Windows, web), Arabic first |
| `apps/server` | Server: NestJS, Prisma, PostgreSQL, Redis |
| `packages/quran-data` | Mushaf numbering data, without ayah text |
| `specs` | Specifications, plans and tasks (Arabic) |
| `docs` | Requirements and user guides (Arabic) |

## Run it locally

You need Docker, Node.js 22 and pnpm 10, plus Flutter (stable channel) for the app.

```bash
git clone https://github.com/ahmedhansari/quran-school.git
cd quran-school
docker compose -f infra/docker-compose.yml up -d

cd apps/server
cp .env.example .env
pnpm install
pnpm db:generate && pnpm db:deploy && pnpm db:rls
pnpm build && pnpm db:seed         # mushaf numbering data
node scripts/contract-seed.mjs     # a school and account for local use only; run once
pnpm start:dev
```

`contract-seed` prints the phone number and password of the trial account. **Never run it on a real server: its password is public in this code.** Check that the server is up at `http://localhost:3000/api/v1/health`.

In another terminal:

```bash
cd apps/app
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run -d windows             # or an Android device or emulator
```

On an Android emulator or phone, [set the server address](apps/app/README.md). The web build cannot reach the local server yet because CORS is not enabled on it.

Keep the database timezone on UTC, as in the Docker setup. Some time handling is currently wrong with any other timezone.

## Contributing

Developers, designers and Quran teachers are welcome. Start with [CONTRIBUTING.md](CONTRIBUTING.md) (Arabic, with an English summary). Report vulnerabilities as described in [SECURITY.md](SECURITY.md), not in a public issue.

## License

The code is under the [MIT license](LICENSE). The mushaf numbering data and the fonts are treated separately: see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
