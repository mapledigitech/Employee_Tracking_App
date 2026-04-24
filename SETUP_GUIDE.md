# ConstructTrack - Complete Setup Guide

This guide will walk you through setting up and running the ConstructTrack application from scratch.

---

## Prerequisites

Before you begin, ensure you have the following installed on your system:

### Required Software

1. **Node.js** (version 18.0.0 or higher)
   - Download from: https://nodejs.org/
   - Verify installation: `node --version`

2. **npm** (version 9.0.0 or higher)
   - Comes with Node.js
   - Verify installation: `npm --version`

3. **Docker Desktop**
   - Download from: https://www.docker.com/products/docker-desktop
   - Required for running Supabase locally
   - Verify installation: `docker --version`
   - **Important**: Make sure Docker Desktop is running before proceeding

4. **Git**
   - Download from: https://git-scm.com/
   - Verify installation: `git --version`

5. **Expo Go App** (for testing mobile app)
   - iOS: Download from App Store
   - Android: Download from Google Play Store

6. **Mapbox Account** (free tier is sufficient)
   - Sign up at: https://account.mapbox.com/
   - You'll need an access token for the dashboard

---

## Step 1: Install Global Dependencies

Open your terminal and install the Supabase CLI globally:

```bash
npm install -g supabase
```

Verify installation:
```bash
supabase --version
```

You should see output like: `1.x.x` or `2.x.x`

---

## Step 2: Navigate to Project Directory

```bash
cd "C:\Users\amoussa\OneDrive - Southern Alberta Institute of Technology\Desktop\MapleDigiTech\Tracking_App"
```

Or navigate to wherever you cloned/downloaded the project.

---

## Step 3: Install Project Dependencies

Install dependencies for the monorepo root and all apps:

```bash
# Install root dependencies
npm install

# Install mobile app dependencies
cd apps/mobile
npm install
cd ../..

# Install dashboard dependencies
cd apps/dashboard
npm install
cd ../..

# Install shared package dependencies
cd packages/shared
npm install
cd ../..
```

**Note**: This may take several minutes depending on your internet connection.

---

## Step 4: Start Docker Desktop

1. Open **Docker Desktop** application
2. Wait for it to fully start (the Docker icon should show "running")
3. You can verify Docker is running with: `docker ps`

**Important**: Docker must be running before starting Supabase in the next step.

---

## Step 5: Start Supabase Local Development Server

From the project root directory:

```bash
npm run supabase:start
```

This command will:
- Pull Docker images (first time only - may take 5-10 minutes)
- Start PostgreSQL, Auth, Storage, and other Supabase services
- Run all database migrations automatically
- Output important credentials

**Expected Output**:
```
Started supabase local development setup.

         API URL: http://localhost:54321
     GraphQL URL: http://localhost:54321/graphql/v1
          DB URL: postgresql://postgres:postgres@localhost:54322/postgres
      Studio URL: http://localhost:54323
    Inbucket URL: http://localhost:54324
      JWT secret: super-secret-jwt-token-with-at-least-32-characters-long
        anon key: eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
service_role key: eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
```

**IMPORTANT**: Copy the `anon key` - you'll need it in Step 7.

---

## Step 6: Seed the Database with Test Data

In a new terminal (keep Supabase running), navigate to the project root and run:

```bash
npm run supabase:seed
```

This will create:
- **4 test users** (1 admin, 3 workers)
- **2 job sites** (in Calgary, AB)
- **4 sample work sessions** (various states: active, completed, edited)
- **25 location pings** (for testing)
- **6 geofence events**

**Expected Output**:
```
=================================================================
ConstructTrack seed data created successfully!
=================================================================

TEST CREDENTIALS:
  Admin:   admin@constructtrack.com / Admin123!
  Worker1: john.smith@constructtrack.com / Worker123!
  Worker2: maria.garcia@constructtrack.com / Worker123!
  Worker3: david.chen@constructtrack.com / Worker123!

CREATED DATA:
  - 4 users (1 admin, 3 workers)
  - 2 job sites (Downtown Office Tower, Residential Complex)
  - 4 work sessions (1 active, 2 completed, 1 admin-edited)
  - 25 location pings for active session
  - 6 geofence events (enter/exit/dwell)
=================================================================
```

---

## Step 7: Configure Environment Variables

### Step 7a: Get Your Supabase Credentials

Run this command to view your Supabase credentials:

```bash
npm run supabase:status
```

Copy the **anon key** from the output.

### Step 7b: Get Your Mapbox Access Token

1. Go to https://account.mapbox.com/access-tokens/
2. Sign in (or create a free account)
3. Click **"Create a token"** or use the default public token
4. Copy your access token (starts with `pk.`)

### Step 7c: Configure Admin Dashboard Environment

Navigate to the dashboard folder:
```bash
cd apps/dashboard
```

Copy the example environment file:
```bash
cp .env.local.example .env.local
```

Open `apps/dashboard/.env.local` in your text editor and fill in the values:

```env
# Supabase Configuration
NEXT_PUBLIC_SUPABASE_URL=http://localhost:54321
NEXT_PUBLIC_SUPABASE_ANON_KEY=<paste-your-anon-key-here>

# Mapbox Configuration
NEXT_PUBLIC_MAPBOX_ACCESS_TOKEN=<paste-your-mapbox-token-here>
```

**Example**:
```env
NEXT_PUBLIC_SUPABASE_URL=http://localhost:54321
NEXT_PUBLIC_SUPABASE_ANON_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZS1kZW1vIiwicm9sZSI6ImFub24iLCJleHAiOjE5ODM4MTI5OTZ9.CRXP1A7WOeoJeXxjNni43kdQwgnWNReilDMblYTn_I0
NEXT_PUBLIC_MAPBOX_ACCESS_TOKEN=pk.eyJ1IjoieW91cnVzZXJuYW1lIiwiYSI6ImNrYWJjZGVmMDEyMzQzZW1sMjN4bTR5Y2QifQ.1234567890abcdefghijklmnop
```

Save the file and navigate back to project root:
```bash
cd ../..
```

### Step 7d: Configure Mobile App Environment

Navigate to the mobile folder:
```bash
cd apps/mobile
```

Copy the example environment file:
```bash
cp .env.example .env
```

Open `apps/mobile/.env` in your text editor and fill in the values:

```env
# Supabase Configuration
EXPO_PUBLIC_SUPABASE_URL=http://localhost:54321
EXPO_PUBLIC_SUPABASE_ANON_KEY=<paste-your-anon-key-here>
```

**Example**:
```env
EXPO_PUBLIC_SUPABASE_URL=http://localhost:54321
EXPO_PUBLIC_SUPABASE_ANON_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZS1kZW1vIiwicm9sZSI6ImFub24iLCJleHAiOjE5ODM4MTI5OTZ9.CRXP1A7WOeoJeXxjNni43kdQwgnWNReilDMblYTn_I0
```

Save the file and navigate back to project root:
```bash
cd ../..
```

---

## Step 8: Verify Database Setup (Optional but Recommended)

Open Supabase Studio in your browser:

```
http://localhost:54323
```

You should see the Supabase Studio interface.

### Verify Tables

1. Click **"Table Editor"** in the left sidebar
2. You should see 5 tables:
   - `users` (4 rows)
   - `sites` (2 rows)
   - `work_sessions` (4 rows)
   - `location_pings` (25 rows)
   - `geofence_events` (6 rows)

### Verify Test Data

Click on the `users` table. You should see:
- 1 admin user (admin@constructtrack.com)
- 3 worker users (john.smith, maria.garcia, david.chen)

Click on the `sites` table. You should see:
- Downtown Office Tower (Calgary)
- Residential Complex East (Calgary)

---

## Step 9: Start the Admin Dashboard

Open a new terminal window (keep Supabase running in the background).

Navigate to the project root and run:

```bash
npm run dev:dashboard
```

**Expected Output**:
```
> next dev

  ▲ Next.js 14.1.0
  - Local:        http://localhost:3000
  - Ready in 2.5s
```

### Access the Dashboard

1. Open your browser and go to: **http://localhost:3000**
2. You should see the ConstructTrack login page

### Login as Admin

Use these credentials:
- **Email**: `admin@constructtrack.com`
- **Password**: `Admin123!`

After successful login, you should see:
- **Home page**: Real-time map with 2 job sites displayed as circles
- **Navigation bar**: Live Map, Sites, Sessions, Workers
- **Stats bar**: Shows active sessions, active sites, tracked workers

### Explore the Dashboard

**Live Map Page** (`/`):
- See job sites as orange circles (geofences)
- See worker locations (if any are tracking)
- Click markers for popups

**Sites Page** (`/sites`):
- List of all job sites
- Click **"+ New Site"** to create a new site
- Try the geocoding feature (enter an address and click "Find Coordinates")

**Sessions Page** (`/sessions`):
- View all work sessions
- Filter by: All / Active / Completed
- Try closing an active session (if David Chen's session is still active)

**Workers Page** (`/workers`):
- List of all workers
- Activate/deactivate workers

---

## Step 10: Start the Mobile App

Open **another** new terminal window (keep dashboard and Supabase running).

Navigate to the project root and run:

```bash
npm run dev:mobile
```

**Expected Output**:
```
› Metro waiting on exp://192.168.x.x:8081
› Scan the QR code above with Expo Go (Android) or the Camera app (iOS)

› Using Expo Go
› Press s │ switch to development build
› Press a │ open Android
› Press i │ open iOS simulator
› Press w │ open web

› Press j │ open React Native DevTools
› Press m │ toggle menu
› Press o │ open project code in your editor

› Press ? │ show all commands

Logs for your project will appear below.
```

### Test on Physical Device (Recommended)

1. **Install Expo Go** on your phone:
   - iOS: App Store → Search "Expo Go"
   - Android: Google Play → Search "Expo Go"

2. **Scan the QR Code**:
   - iOS: Open Camera app → Point at QR code → Tap notification
   - Android: Open Expo Go app → Tap "Scan QR Code"

3. The app will load on your phone

### Test on Emulator/Simulator (Alternative)

**iOS Simulator** (Mac only):
```bash
# Press 'i' in the terminal
```

**Android Emulator**:
```bash
# Press 'a' in the terminal
# (Requires Android Studio with emulator set up)
```

### Login as Worker

Use these credentials:
- **Email**: `john.smith@constructtrack.com`
- **Password**: `Worker123!`

After successful login, you should see:
- **Dashboard tab**: Shows "No Active Session" and "Start Tracking" button
- **History tab**: Shows John's past work sessions
- **Profile tab**: Shows John's profile information

---

## Step 11: Test the Geofencing System

### Option A: Simulate Location (For Testing Without Moving)

Since the seed data uses Calgary coordinates, we'll modify a test site to match your location.

1. **Get Your Current Location**:
   - Go to https://www.latlong.net/
   - Allow location access
   - Copy your latitude and longitude

2. **Update a Site in Dashboard**:
   - In the admin dashboard, go to **Sites**
   - Click **"+ New Site"**
   - Fill in:
     - Name: "Test Site Near Me"
     - Address: Your current address
     - Latitude: Your latitude (e.g., 51.0447)
     - Longitude: Your longitude (e.g., -114.0719)
     - Radius: 100 (meters)
   - Click **"Create Site"**

3. **Test on Mobile**:
   - In the mobile app, go to **Dashboard** tab
   - Tap **"Start Tracking"**
   - Grant location permissions:
     - iOS: Tap "Allow While Using App" → Then "Change to Always Allow"
     - Android: Tap "Allow all the time"
   - Wait 10-30 seconds
   - If you're within 100m of the site, you should see **"Active Session"** appear!

### Option B: Use Expo Location Simulator (Development Only)

1. In the Expo Dev Tools, press **`Shift + M`** to open the menu
2. Select "Shake gesture" to open dev menu on device
3. Go to "Debug" → "Location"
4. Enter Calgary coordinates:
   - Latitude: `51.0447`
   - Longitude: `-114.0719`
5. The app should detect you're at the Downtown Office Tower site

### Verify Geofencing Works

**Expected Behavior**:

1. **When you ENTER a geofence**:
   - Mobile app shows: "Active Session" card with site name and start time
   - Dashboard map shows: Your location with a GREEN marker
   - Dashboard Sessions page shows: New active session

2. **While INSIDE the geofence**:
   - Location pings sent every 5 minutes
   - Session duration updates in real-time
   - Dashboard shows your location on the map

3. **When you EXIT the geofence**:
   - Mobile app shows: "No Active Session"
   - Dashboard map shows: Your location with a GRAY marker (or disappears)
   - Dashboard Sessions page shows: Completed session with total duration
   - Session is automatically flagged if < 5 minutes

---

## Step 12: Verify Real-Time Features

### Test Real-Time Dashboard Updates

1. **Keep Dashboard Open** in one browser tab/window
2. **In Supabase Studio** (http://localhost:54323):
   - Go to Table Editor → `work_sessions`
   - Find David Chen's active session (if exists)
   - Click the row and set `end_time` to current time
   - Click Save

3. **Watch Dashboard**:
   - The map should update within 30 seconds
   - The active sessions count should decrease
   - The Sessions page should show the session as completed

### Test Real-Time Mobile Updates

1. **Keep Mobile App Open** on Dashboard tab
2. **In Dashboard**:
   - Go to Sessions page
   - Find John's active session (if he has one)
   - Click "Close" button
   - Confirm

3. **Watch Mobile App**:
   - The "Active Session" card should disappear
   - Pull down to refresh to see immediate update

---

## Step 13: Test Site Creation with Geocoding

1. **In Admin Dashboard**, go to **Sites** → **"+ New Site"**

2. **Enter an Address**:
   - Name: "Head Office"
   - Address: "1600 Pennsylvania Avenue NW, Washington, DC 20500"
   - Click **"Find Coordinates"** button

3. **Verify**:
   - Latitude and Longitude fields auto-populate
   - Set Radius: 150
   - Click **"Create Site"**

4. **Check Map**:
   - Go to Home (Live Map)
   - You should see the new site appear as an orange circle
   - Click it to see the popup

---

## Step 14: Test Admin Session Management

1. **In Dashboard**, go to **Sessions** page

2. **Filter Sessions**:
   - Click "Active" button → See only active sessions
   - Click "Completed" button → See only completed sessions
   - Click "All" button → See all sessions

3. **Manually Close a Session**:
   - Filter by "Active"
   - Find an active session
   - Click **"Close"** button
   - Verify:
     - Status changes to "admin_edited"
     - End time is set to current time
     - Duration is calculated
     - Session appears in "Completed" filter

4. **Check Database Audit Trail**:
   - Go to Supabase Studio → Table Editor → `work_sessions`
   - Find the session you just closed
   - Verify:
     - `status` = 'admin_edited'
     - `edited_by` = admin user ID
     - `edited_at` = timestamp
     - `original_start` and `original_end` preserve original times

---

## Troubleshooting

### Issue: "Docker is not running"

**Solution**:
1. Open Docker Desktop application
2. Wait for it to start completely
3. Run `docker ps` to verify
4. Try `npm run supabase:start` again

### Issue: "Port 54321 is already in use"

**Solution**:
1. Another Supabase instance is running
2. Run `npm run supabase:stop` to stop it
3. Run `npm run supabase:start` again

### Issue: "Cannot find module '@supabase/supabase-js'"

**Solution**:
```bash
cd apps/mobile  # or apps/dashboard
npm install
cd ../..
```

### Issue: Mobile app shows "Network request failed"

**Solution**:
1. Make sure Supabase is running: `npm run supabase:status`
2. Check `.env` file has correct `EXPO_PUBLIC_SUPABASE_URL`
3. If on physical device, use your computer's IP instead of `localhost`:
   ```env
   EXPO_PUBLIC_SUPABASE_URL=http://192.168.x.x:54321
   ```
   (Replace with your computer's local IP - find with `ipconfig` on Windows or `ifconfig` on Mac/Linux)

### Issue: Dashboard shows "Unauthorized" error

**Solution**:
1. Make sure you're logged in as admin
2. Check browser console for errors
3. Verify `.env.local` has correct Supabase credentials
4. Try logging out and logging back in

### Issue: Mapbox map doesn't load

**Solution**:
1. Check `.env.local` has valid `NEXT_PUBLIC_MAPBOX_ACCESS_TOKEN`
2. Verify token is active at https://account.mapbox.com/access-tokens/
3. Check browser console for Mapbox errors
4. Token should start with `pk.`

### Issue: Location tracking doesn't work on mobile

**Solution**:
1. Make sure you granted **"Always Allow"** location permission
2. iOS: Settings → ConstructTrack → Location → "Always"
3. Android: Settings → Apps → ConstructTrack → Permissions → Location → "Allow all the time"
4. Try restarting the app

### Issue: Geofence not detecting entry/exit

**Solution**:
1. Make sure location tracking is started ("Start Tracking" button pressed)
2. Check you're within the geofence radius (default 100m)
3. Wait 5-10 minutes for location update (pings every 5 minutes)
4. Check `location_pings` table in Supabase Studio to verify pings are being sent
5. Try using a larger radius (e.g., 500m) for testing

---

## Useful Commands Reference

### Supabase Commands
```bash
npm run supabase:start    # Start Supabase local server
npm run supabase:stop     # Stop Supabase
npm run supabase:status   # View connection details and credentials
npm run supabase:reset    # Reset database (re-run migrations + seed)
npm run supabase:seed     # Run seed file only
npm run supabase:migrate  # Run migrations manually
```

### Application Commands
```bash
npm run dev:dashboard     # Start Next.js dashboard (port 3000)
npm run dev:mobile        # Start Expo mobile app
```

### Development URLs
- **Admin Dashboard**: http://localhost:3000
- **Supabase Studio**: http://localhost:54323
- **Supabase API**: http://localhost:54321
- **Database**: postgresql://postgres:postgres@localhost:54322/postgres

### Test Credentials
**Admin**:
- Email: `admin@constructtrack.com`
- Password: `Admin123!`

**Workers**:
- Email: `john.smith@constructtrack.com` / Password: `Worker123!`
- Email: `maria.garcia@constructtrack.com` / Password: `Worker123!`
- Email: `david.chen@constructtrack.com` / Password: `Worker123!`

---

## Next Steps

Now that everything is set up and running:

1. **Explore the Dashboard**:
   - Create new job sites
   - View worker locations on the map
   - Manage work sessions
   - Activate/deactivate workers

2. **Test on Mobile**:
   - Start location tracking
   - Enter/exit geofences
   - View work history
   - Check profile information

3. **Monitor Real-Time Updates**:
   - Keep dashboard open while using mobile app
   - Watch sessions update in real-time
   - See location pings appear on the map

4. **Check Database**:
   - Open Supabase Studio (http://localhost:54323)
   - Explore tables and data
   - Run SQL queries
   - View Row-Level Security policies

5. **Read Documentation**:
   - [`PHASE_1_SUMMARY.md`](./PHASE_1_SUMMARY.md) - Database schema details
   - [`PHASE_2_COMPLETE.md`](./PHASE_2_COMPLETE.md) - App features and testing
   - [`PROJECT_SUMMARY.md`](./PROJECT_SUMMARY.md) - Complete overview

---

## Production Deployment (Future)

This setup guide is for **local development only**. For production deployment:

1. **Supabase**: Create a project at https://supabase.com/
2. **Mapbox**: Use production token
3. **Mobile App**: Build with `eas build` (Expo Application Services)
4. **Dashboard**: Deploy to Vercel, Netlify, or your preferred host
5. **Environment Variables**: Update all URLs to production values

Refer to official documentation:
- Supabase: https://supabase.com/docs
- Expo: https://docs.expo.dev/
- Next.js: https://nextjs.org/docs/deployment

---

## Support

If you encounter any issues:

1. Check this guide's **Troubleshooting** section
2. Review the documentation files in the project root
3. Check the browser console (F12) for errors
4. Check the terminal output for error messages
5. Verify all environment variables are set correctly
6. Make sure Docker Desktop is running
7. Ensure all dependencies are installed (`npm install`)

---

**Setup Complete!** 🎉

You now have a fully functional ConstructTrack system running locally with automatic GPS-based time tracking, real-time admin monitoring, and geofence-based session management.
