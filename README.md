# ConstructTrack - Automated Construction Workforce Tracker

> **Phase 2 Complete** - Full stack application with mobile app and admin dashboard

An automated GPS-based workforce tracking system for construction companies. Workers are automatically tracked when at job sites using geofencing - no manual clock-in/out required.

## 🎉 Project Status

✅ **Phase 1**: Database foundation, migrations, RLS policies (COMPLETE)
✅ **Phase 2**: Mobile app + Admin dashboard (COMPLETE)

## 📖 Documentation

- **[SETUP_GUIDE.md](./SETUP_GUIDE.md)** - **⭐ START HERE** - Complete step-by-step setup instructions
- [`PHASE_1_SUMMARY.md`](./PHASE_1_SUMMARY.md) - Database schema and migration details
- [`PHASE_2_COMPLETE.md`](./PHASE_2_COMPLETE.md) - App features and testing guide
- [`PROJECT_SUMMARY.md`](./PROJECT_SUMMARY.md) - Complete project overview

---

## 📁 Project Structure

```
Tracking_App/
├── apps/
│   ├── mobile/                      # React Native + Expo worker app
│   │   ├── package.json
│   │   ├── app.json                 # Expo configuration
│   │   ├── tsconfig.json
│   │   └── README.md
│   │
│   └── dashboard/                   # Next.js 14 admin dashboard
│       ├── package.json
│       ├── next.config.js
│       ├── tsconfig.json
│       └── README.md
│
├── packages/
│   └── shared/                      # Shared TypeScript types & Zod schemas
│       ├── package.json
│       ├── tsconfig.json
│       └── src/
│           ├── index.ts
│           └── types.ts             # Database types + validation schemas
│
├── supabase/
│   ├── config.toml                  # Supabase local dev configuration
│   ├── seed.sql                     # Test data (3 workers, 2 sites, sample sessions)
│   └── migrations/
│       ├── 00001_extensions_and_enums.sql
│       ├── 00002_users_table.sql
│       ├── 00003_sites_table.sql
│       ├── 00004_work_sessions_table.sql
│       ├── 00005_location_pings_table.sql
│       ├── 00006_geofence_events_table.sql
│       ├── 00007_triggers_and_functions.sql
│       └── 00008_row_level_security.sql
│
├── package.json                     # Monorepo root package.json
├── tsconfig.base.json               # Base TypeScript configuration
├── .gitignore
├── .env.example
└── README.md (this file)
```

---

## 🗄️ Database Schema

### Tables

1. **`users`** - Application users (synced with Supabase Auth)
   - Stores worker and admin profiles
   - Includes device tokens for push notifications
   - Soft delete via `active` flag

2. **`sites`** - Job sites with GPS geofences
   - PostGIS `GEOGRAPHY` column for spatial queries
   - Configurable geofence radius (default: 100m)
   - Auto-updates geofence when lat/lng changes

3. **`work_sessions`** - Worker time tracking records
   - One active session per worker maximum (enforced by unique index)
   - Auto-computes `duration_seconds` via trigger
   - Auto-flags sessions under 5 minutes as `short_visit`
   - Preserves original times when admin edits

4. **`location_pings`** - GPS breadcrumb trail
   - High-volume table (BIGSERIAL ID)
   - Tracks foreground/background/significant_change sources
   - Linked to sessions for timeline reconstruction

5. **`geofence_events`** - Boundary crossing events
   - Enter/exit/dwell_confirmed events
   - Triggers work session creation/completion
   - Audit trail for geofence behavior

---

## 📋 Migration Summary

### **00001_extensions_and_enums.sql**
- Enables PostGIS extension for geospatial queries
- Creates enum types:
  - `user_role` (admin, worker)
  - `device_platform` (ios, android)
  - `session_status` (active, completed, auto_closed, admin_edited)
  - `location_source` (foreground, background, significant_change)
  - `geofence_event_type` (enter, exit, dwell_confirmed)

### **00002_users_table.sql**
- Creates `users` table with FK to `auth.users`
- Adds indexes on email, role, active
- Implements `updated_at` auto-update trigger

### **00003_sites_table.sql**
- Creates `sites` table with PostGIS geography column
- Auto-populates `geofence` point from lat/lng via trigger
- Adds GIST spatial index for efficient geofence queries
- Implements `updated_at` auto-update trigger

### **00004_work_sessions_table.sql**
- Creates `work_sessions` table with business constraints:
  - `end_time` must be after `start_time`
  - Completed sessions must have `end_time` set
  - Edit metadata must be consistent
  - Valid flag values only
- **CRITICAL**: Partial unique index ensures only one active session per worker
  ```sql
  CREATE UNIQUE INDEX idx_work_sessions_one_active_per_worker
    ON work_sessions(worker_id)
    WHERE end_time IS NULL;
  ```

### **00005_location_pings_table.sql**
- Creates high-volume `location_pings` table (BIGSERIAL)
- Indexes optimized for worker timeline and session queries
- Tracks GPS accuracy, altitude, speed, and source

### **00006_geofence_events_table.sql**
- Creates `geofence_events` table
- Indexes for worker/site timelines and event type filtering

### **00007_triggers_and_functions.sql**
- **`compute_work_session_metrics()`**:
  - Auto-calculates `duration_seconds` when `end_time` is set
  - Auto-adds `short_visit` flag for sessions < 5 minutes (300 seconds)
  - Auto-removes `short_visit` flag if duration becomes ≥ 5 minutes
- **`preserve_session_original_times()`**:
  - Preserves original `start_time` and `end_time` before admin edits
  - Auto-updates `edited_at` timestamp when `edited_by` is set

### **00008_row_level_security.sql**
- Enables RLS on all tables
- Creates helper functions:
  - `is_admin()`: Checks if current user is an active admin
  - `is_current_user(user_id)`: Checks if user_id matches authenticated user
- Implements granular policies (see RLS Policies section below)

---

## 🔒 Row-Level Security (RLS) Policies

### Philosophy
- **Admins**: Unrestricted access to all data
- **Workers**: Can only read/write their own records

---

### **Users Table**

| Policy | Applies To | Description |
|--------|-----------|-------------|
| Admins can view all users | SELECT | Admins see all users |
| Admins can insert users | INSERT | Admins create new users |
| Admins can update all users | UPDATE | Admins modify any user |
| Admins can delete users | DELETE | Admins remove users |
| Workers can view own profile | SELECT | Workers see only their own profile |
| Workers can update own profile | UPDATE | Workers can update their profile BUT cannot change `role` or `active` status |

---

### **Sites Table**

| Policy | Applies To | Description |
|--------|-----------|-------------|
| Admins can view all sites | SELECT | Admins see all sites (active + inactive) |
| Admins can create sites | INSERT | Admins create job sites |
| Admins can update sites | UPDATE | Admins modify sites |
| Admins can delete sites | DELETE | Admins remove sites |
| Workers can view active sites | SELECT | Workers see only **active** sites (read-only) |

---

### **Work Sessions Table**

| Policy | Applies To | Description |
|--------|-----------|-------------|
| Admins can view all work sessions | SELECT | Admins see all sessions for all workers |
| Admins can create work sessions | INSERT | Admins manually create sessions |
| Admins can update work sessions | UPDATE | Admins edit session times, add notes, etc. |
| Admins can delete work sessions | DELETE | Admins remove sessions |
| Workers can view own sessions | SELECT | Workers see only their own sessions |
| Workers can create own sessions | INSERT | Workers create sessions (auto-triggered by geofence enter). **Cannot set admin fields**: `edited_by`, `edited_at`, `original_start`, `original_end`, `admin_note` |
| Workers can update own sessions | UPDATE | Workers update their sessions (e.g., manual clock-out). **Cannot modify admin fields** |

---

### **Location Pings Table**

| Policy | Applies To | Description |
|--------|-----------|-------------|
| Admins can view all location pings | SELECT | Admins see all GPS breadcrumbs |
| Admins can delete location pings | DELETE | Admins can clean up old data |
| Workers can view own pings | SELECT | Workers see only their own location history |
| Workers can create own pings | INSERT | Workers upload GPS pings from mobile app |

---

### **Geofence Events Table**

| Policy | Applies To | Description |
|--------|-----------|-------------|
| Admins can view all geofence events | SELECT | Admins see all enter/exit/dwell events |
| Admins can delete geofence events | DELETE | Admins can clean up events |
| Workers can view own events | SELECT | Workers see only their own events |
| Workers can create own events | INSERT | Workers create events (auto-triggered by mobile app) |

---

## 🚀 Local Setup Instructions

### Prerequisites
- **Node.js** ≥ 18.0.0
- **npm** ≥ 9.0.0
- **Docker Desktop** (for Supabase local dev)
- **Supabase CLI** - Install via:
  ```bash
  npm install -g supabase
  ```

---

### Step 1: Install Dependencies

```bash
# Install all packages (monorepo + apps + shared)
npm install

# Install mobile dependencies
cd apps/mobile && npm install && cd ../..

# Install dashboard dependencies
cd apps/dashboard && npm install && cd ../..

# Install shared package dependencies
cd packages/shared && npm install && cd ../..
```

---

### Step 2: Start Supabase Local Development

```bash
# Start Supabase (Docker containers for Postgres, Auth, Storage, etc.)
npm run supabase:start
```

This will:
- Pull and start Docker containers
- Run all migrations in `supabase/migrations/`
- Output credentials including `anon key`, `service_role key`, and `API URL`

**Save these credentials** - you'll need them for `.env` files.

---

### Step 3: Seed Test Data

```bash
# Load seed data (3 workers, 2 sites, sample sessions)
npm run supabase:seed
```

This creates test users:
- **Admin**: `admin@constructtrack.com` / `Admin123!`
- **Worker 1**: `john.smith@constructtrack.com` / `Worker123!`
- **Worker 2**: `maria.garcia@constructtrack.com` / `Worker123!`
- **Worker 3**: `david.chen@constructtrack.com` / `Worker123!`

---

### Step 4: Configure Environment Variables

Copy `.env.example` to `.env` and fill in values from `supabase status`:

```bash
cp .env.example .env
```

Edit `.env`:
```env
SUPABASE_URL=http://localhost:54321
SUPABASE_ANON_KEY=<anon key from supabase status>
SUPABASE_SERVICE_ROLE_KEY=<service_role key from supabase status>
NEXT_PUBLIC_MAPBOX_ACCESS_TOKEN=<your mapbox token>
NODE_ENV=development
```

**Get a Mapbox token**: https://account.mapbox.com/access-tokens/

---

### Step 5: Verify Database

Access Supabase Studio (local web UI):
```
http://localhost:54323
```

Check:
- **Table Editor**: Verify all 5 tables exist
- **SQL Editor**: Run test queries
- **Auth**: Verify 4 test users exist

Test query:
```sql
-- Should return 4 rows (1 active session, 3 completed)
SELECT * FROM work_sessions;

-- Should return 2 rows
SELECT * FROM sites;
```

---

### Useful Commands

```bash
# View Supabase status
npm run supabase:status

# Stop Supabase
npm run supabase:stop

# Reset database (re-run migrations + seed)
npm run supabase:reset

# Manually apply migrations
npm run supabase:migrate
```

---

## 🧪 Testing Database Business Rules

### 1. Test: Only one active session per worker

```sql
-- This should FAIL (worker 4 already has an active session)
INSERT INTO work_sessions (worker_id, site_id, start_time, start_lat, start_lng, start_accuracy_m)
VALUES (
  '00000000-0000-0000-0000-000000000004',
  '10000000-0000-0000-0000-000000000001',
  NOW(),
  51.0448, -114.0720, 10.0
);
-- ERROR: duplicate key value violates unique constraint "idx_work_sessions_one_active_per_worker"

-- Close the existing session first
UPDATE work_sessions
SET end_time = NOW(), end_lat = 51.0448, end_lng = -114.0720, end_accuracy_m = 10.0
WHERE id = '20000000-0000-0000-0000-000000000003';

-- Now this should SUCCEED
INSERT INTO work_sessions (worker_id, site_id, start_time, start_lat, start_lng, start_accuracy_m)
VALUES (
  '00000000-0000-0000-0000-000000000004',
  '10000000-0000-0000-0000-000000000001',
  NOW(),
  51.0448, -114.0720, 10.0
);
```

---

### 2. Test: Auto-compute duration_seconds

```sql
-- Create a session with start and end times
INSERT INTO work_sessions (
  worker_id, site_id, start_time, end_time,
  start_lat, start_lng, end_lat, end_lng,
  start_accuracy_m, end_accuracy_m, status
) VALUES (
  '00000000-0000-0000-0000-000000000002',
  '10000000-0000-0000-0000-000000000001',
  '2024-01-15 08:00:00',
  '2024-01-15 16:30:00',
  51.0447, -114.0719, 51.0449, -114.0721,
  10.0, 12.0, 'completed'
) RETURNING duration_seconds;

-- Should return: 30600 (8.5 hours * 3600 seconds)
```

---

### 3. Test: Auto-flag short visits

```sql
-- Create a 3-minute session (should auto-add 'short_visit' flag)
INSERT INTO work_sessions (
  worker_id, site_id, start_time, end_time,
  start_lat, start_lng, end_lat, end_lng,
  start_accuracy_m, end_accuracy_m, status
) VALUES (
  '00000000-0000-0000-0000-000000000003',
  '10000000-0000-0000-0000-000000000002',
  NOW() - INTERVAL '3 minutes',
  NOW(),
  51.0372, -114.0518, 51.0372, -114.0518,
  8.0, 9.0, 'completed'
) RETURNING flags;

-- Should return: {short_visit}
```

---

### 4. Test: RLS policies

```sql
-- Authenticate as worker (john.smith@constructtrack.com)
SET request.jwt.claims.sub = '00000000-0000-0000-0000-000000000002';

-- Should return only John's sessions
SELECT * FROM work_sessions;

-- Try to view Maria's sessions (should return empty)
SELECT * FROM work_sessions WHERE worker_id = '00000000-0000-0000-0000-000000000003';

-- Try to create session for Maria (should FAIL)
INSERT INTO work_sessions (worker_id, site_id, start_time, start_lat, start_lng, start_accuracy_m)
VALUES (
  '00000000-0000-0000-0000-000000000003', -- Maria's ID
  '10000000-0000-0000-0000-000000000001',
  NOW(),
  51.0447, -114.0719, 10.0
);
-- Should fail RLS policy check
```

---

## 🎯 Full Stack Application Complete

✅ **Phase 1 - Database Foundation:**
- Monorepo structure with TypeScript
- Supabase local development environment
- All database tables with proper constraints
- PostGIS geospatial queries support
- Business rule enforcement (one active session, auto-duration, auto-flags)
- Row-Level Security policies
- Seed data with realistic test scenarios

✅ **Phase 2 - Applications:**
- ✅ Mobile app (React Native + Expo)
  - Background location tracking with expo-location
  - Automatic geofence enter/exit detection
  - Worker dashboard with active session display
  - Work history and profile screens
- ✅ Admin dashboard (Next.js 14)
  - Real-time worker map with Mapbox GL JS
  - Session management (view, filter, close)
  - Site creation/editing with geocoding
  - Worker management (activate/deactivate)

---

## 🚀 Getting Started

For complete setup instructions, see **[SETUP_GUIDE.md](./SETUP_GUIDE.md)**.

**Quick overview**:
1. Install prerequisites (Node.js, Docker Desktop, Supabase CLI)
2. Start Supabase: `npm run supabase:start`
3. Seed database: `npm run supabase:seed`
4. Configure environment variables (get Mapbox token + Supabase anon key)
5. Run dashboard: `npm run dev:dashboard`
6. Run mobile app: `npm run dev:mobile`
7. Login with test credentials and start testing!

**Test Credentials**:
- Admin: `admin@constructtrack.com` / `Admin123!`
- Worker: `john.smith@constructtrack.com` / `Worker123!`

---

## 🔗 Tech Stack Reference

| Layer | Technology |
|-------|-----------|
| Mobile | React Native, Expo (managed workflow), Expo Router, expo-location, NativeWind |
| Dashboard | Next.js 14 (App Router), Tailwind CSS, Mapbox GL JS |
| Backend | Supabase (Postgres + Auth + Realtime) |
| Database | PostgreSQL 15 + PostGIS |
| Maps | Mapbox GL JS (dashboard geocoding + map), expo-location (mobile GPS) |
| Types | TypeScript (strict mode), Zod validation |
| Monorepo | npm workspaces |

---

## 📞 Support

For issues or questions:
1. Check [`SETUP_GUIDE.md`](./SETUP_GUIDE.md) for complete setup and troubleshooting
2. Verify Supabase is running: `npm run supabase:status`
3. Check environment variables are set correctly
4. Review migration files in `supabase/migrations/`
5. Test with seed data credentials (admin@constructtrack.com or john.smith@constructtrack.com)

---

**ConstructTrack - Full Stack Complete** ✅

The system is now fully operational with automatic GPS tracking, real-time admin monitoring, and geofence-based session management.
