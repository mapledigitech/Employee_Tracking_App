-- ConstructTrack - Combined Database Migrations for Supabase Cloud
-- Run this entire file in Supabase SQL Editor

--------------------------------------------------------------------------------
-- Migration 1: Extensions and Enums
--------------------------------------------------------------------------------

-- Enable PostGIS extension for geospatial queries
CREATE EXTENSION IF NOT EXISTS postgis;

-- Create custom enum types
CREATE TYPE user_role AS ENUM ('admin', 'worker');
CREATE TYPE device_platform AS ENUM ('ios', 'android');
CREATE TYPE session_status AS ENUM ('active', 'completed', 'auto_closed', 'admin_edited');
CREATE TYPE location_source AS ENUM ('foreground', 'background', 'significant_change');
CREATE TYPE geofence_event_type AS ENUM ('enter', 'exit', 'dwell_confirmed');

-- Comment documentation
COMMENT ON TYPE user_role IS 'User roles: admin (full access) or worker (restricted access)';
COMMENT ON TYPE device_platform IS 'Mobile device platform for push notifications';
COMMENT ON TYPE session_status IS 'Work session lifecycle status';
COMMENT ON TYPE location_source IS 'Source of location data collection';
COMMENT ON TYPE geofence_event_type IS 'Type of geofence boundary crossing event';

--------------------------------------------------------------------------------
-- Migration 2: Users Table
--------------------------------------------------------------------------------

-- Users table (extends Supabase Auth)
-- Note: id must match the Supabase Auth UID
CREATE TABLE users (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  email TEXT NOT NULL UNIQUE,
  full_name TEXT NOT NULL,
  phone TEXT,
  role user_role NOT NULL DEFAULT 'worker',
  active BOOLEAN NOT NULL DEFAULT true,
  device_token TEXT,
  device_platform device_platform,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Indexes for common queries
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_role ON users(role);
CREATE INDEX idx_users_active ON users(active);

-- Trigger to auto-update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER users_updated_at
  BEFORE UPDATE ON users
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- Comments for documentation
COMMENT ON TABLE users IS 'Application users (workers and admins) - synced with Supabase Auth';
COMMENT ON COLUMN users.id IS 'Must match Supabase Auth UID';
COMMENT ON COLUMN users.device_token IS 'FCM/APNS token for push notifications';
COMMENT ON COLUMN users.active IS 'Soft delete flag - inactive users cannot log in';

--------------------------------------------------------------------------------
-- Migration 3: Sites Table
--------------------------------------------------------------------------------

-- Job sites table with geofencing
CREATE TABLE sites (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  address TEXT NOT NULL,
  latitude FLOAT8 NOT NULL CHECK (latitude >= -90 AND latitude <= 90),
  longitude FLOAT8 NOT NULL CHECK (longitude >= -180 AND longitude <= 180),
  radius_meters INTEGER NOT NULL DEFAULT 100 CHECK (radius_meters > 0),
  active BOOLEAN NOT NULL DEFAULT true,
  created_by UUID NOT NULL REFERENCES users(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- PostGIS geography column for efficient spatial queries
-- GEOGRAPHY type uses real-world coordinates (lat/lng) and meters
ALTER TABLE sites ADD COLUMN geofence GEOGRAPHY(POINT, 4326);

-- Populate geofence from latitude/longitude
CREATE OR REPLACE FUNCTION update_site_geofence()
RETURNS TRIGGER AS $$
BEGIN
  NEW.geofence = ST_SetSRID(ST_MakePoint(NEW.longitude, NEW.latitude), 4326)::geography;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER sites_update_geofence
  BEFORE INSERT OR UPDATE OF latitude, longitude ON sites
  FOR EACH ROW
  EXECUTE FUNCTION update_site_geofence();

-- Trigger for updated_at
CREATE TRIGGER sites_updated_at
  BEFORE UPDATE ON sites
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- Indexes for performance
CREATE INDEX idx_sites_active ON sites(active);
CREATE INDEX idx_sites_created_by ON sites(created_by);
CREATE INDEX idx_sites_geofence ON sites USING GIST(geofence);

-- Comments
COMMENT ON TABLE sites IS 'Construction job sites with GPS geofences';
COMMENT ON COLUMN sites.radius_meters IS 'Geofence radius in meters (default: 100m)';
COMMENT ON COLUMN sites.geofence IS 'PostGIS geography point for spatial queries';
COMMENT ON COLUMN sites.active IS 'Inactive sites are hidden from workers but preserved in history';

--------------------------------------------------------------------------------
-- Migration 4: Work Sessions Table
--------------------------------------------------------------------------------

-- Work sessions table - tracks worker time at job sites
CREATE TABLE work_sessions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  worker_id UUID NOT NULL REFERENCES users(id),
  site_id UUID NOT NULL REFERENCES sites(id),
  start_time TIMESTAMPTZ NOT NULL,
  end_time TIMESTAMPTZ,
  start_lat FLOAT8 NOT NULL CHECK (start_lat >= -90 AND start_lat <= 90),
  start_lng FLOAT8 NOT NULL CHECK (start_lng >= -180 AND start_lng <= 180),
  end_lat FLOAT8 CHECK (end_lat >= -90 AND end_lat <= 90),
  end_lng FLOAT8 CHECK (end_lng >= -180 AND end_lng <= 180),
  start_accuracy_m FLOAT4 NOT NULL CHECK (start_accuracy_m > 0),
  end_accuracy_m FLOAT4 CHECK (end_accuracy_m > 0),
  duration_seconds INTEGER CHECK (duration_seconds >= 0),
  status session_status NOT NULL DEFAULT 'active',
  flags TEXT[] NOT NULL DEFAULT '{}',
  admin_note TEXT,
  edited_by UUID REFERENCES users(id),
  edited_at TIMESTAMPTZ,
  original_start TIMESTAMPTZ,
  original_end TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

  -- Constraint: end_time must be after start_time
  CONSTRAINT end_after_start CHECK (end_time IS NULL OR end_time > start_time),

  -- Constraint: if session is completed, end_time must be set
  CONSTRAINT completed_has_end_time CHECK (
    (status IN ('completed', 'auto_closed', 'admin_edited') AND end_time IS NOT NULL)
    OR status = 'active'
  ),

  -- Constraint: if edited, must have editor and timestamp
  CONSTRAINT edit_metadata_consistency CHECK (
    (edited_by IS NOT NULL AND edited_at IS NOT NULL AND original_start IS NOT NULL)
    OR (edited_by IS NULL AND edited_at IS NULL AND original_start IS NULL)
  ),

  -- Constraint: valid flag values
  CONSTRAINT valid_flags CHECK (
    flags <@ ARRAY['short_visit', 'low_accuracy', 'missing_exit', 'overlapping', 'auto_closed']::TEXT[]
  )
);

-- CRITICAL BUSINESS RULE: Only one active session per worker at a time
-- Partial unique index only on rows where end_time IS NULL
CREATE UNIQUE INDEX idx_work_sessions_one_active_per_worker
  ON work_sessions(worker_id)
  WHERE end_time IS NULL;

-- Indexes for common queries
CREATE INDEX idx_work_sessions_worker_id ON work_sessions(worker_id);
CREATE INDEX idx_work_sessions_site_id ON work_sessions(site_id);
CREATE INDEX idx_work_sessions_start_time ON work_sessions(start_time DESC);
CREATE INDEX idx_work_sessions_status ON work_sessions(status);
CREATE INDEX idx_work_sessions_flags ON work_sessions USING GIN(flags);

-- Index for finding sessions in a date range
CREATE INDEX idx_work_sessions_date_range ON work_sessions(worker_id, start_time DESC);

-- Comments
COMMENT ON TABLE work_sessions IS 'Worker attendance sessions at job sites';
COMMENT ON COLUMN work_sessions.duration_seconds IS 'Auto-calculated by trigger when end_time is set';
COMMENT ON COLUMN work_sessions.flags IS 'Array of issue flags: short_visit, low_accuracy, missing_exit, overlapping, auto_closed';
COMMENT ON COLUMN work_sessions.original_start IS 'Original start_time before admin edit (for audit trail)';
COMMENT ON COLUMN work_sessions.original_end IS 'Original end_time before admin edit (for audit trail)';

--------------------------------------------------------------------------------
-- Migration 5: Location Pings Table
--------------------------------------------------------------------------------

-- Location pings - breadcrumb trail of worker GPS positions
CREATE TABLE location_pings (
  id BIGSERIAL PRIMARY KEY,
  worker_id UUID NOT NULL REFERENCES users(id),
  session_id UUID REFERENCES work_sessions(id) ON DELETE SET NULL,
  latitude FLOAT8 NOT NULL CHECK (latitude >= -90 AND latitude <= 90),
  longitude FLOAT8 NOT NULL CHECK (longitude >= -180 AND longitude <= 180),
  accuracy_m FLOAT4 NOT NULL CHECK (accuracy_m > 0),
  altitude_m FLOAT4,
  speed_mps FLOAT4 CHECK (speed_mps >= 0),
  recorded_at TIMESTAMPTZ NOT NULL,
  uploaded_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  source location_source NOT NULL
);

-- Indexes for efficient querying
CREATE INDEX idx_location_pings_worker_id ON location_pings(worker_id);
CREATE INDEX idx_location_pings_session_id ON location_pings(session_id);
CREATE INDEX idx_location_pings_recorded_at ON location_pings(recorded_at DESC);
CREATE INDEX idx_location_pings_worker_time ON location_pings(worker_id, recorded_at DESC);

-- Composite index for session timeline queries
CREATE INDEX idx_location_pings_session_timeline ON location_pings(session_id, recorded_at)
  WHERE session_id IS NOT NULL;

-- Comments
COMMENT ON TABLE location_pings IS 'GPS breadcrumb trail of worker locations';
COMMENT ON COLUMN location_pings.session_id IS 'Associated work session (null if ping occurred outside any session)';
COMMENT ON COLUMN location_pings.recorded_at IS 'Timestamp when location was captured by device';
COMMENT ON COLUMN location_pings.uploaded_at IS 'Timestamp when location was received by server';
COMMENT ON COLUMN location_pings.source IS 'How the location was obtained: foreground, background, or significant_change';
COMMENT ON COLUMN location_pings.accuracy_m IS 'GPS accuracy in meters (lower is better)';
COMMENT ON COLUMN location_pings.speed_mps IS 'Speed in meters per second (null if unavailable)';

--------------------------------------------------------------------------------
-- Migration 6: Geofence Events Table
--------------------------------------------------------------------------------

-- Geofence events - entry/exit/dwell events for job sites
CREATE TABLE geofence_events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  worker_id UUID NOT NULL REFERENCES users(id),
  site_id UUID NOT NULL REFERENCES sites(id),
  event_type geofence_event_type NOT NULL,
  triggered_at TIMESTAMPTZ NOT NULL,
  lat FLOAT8 NOT NULL CHECK (lat >= -90 AND lat <= 90),
  lng FLOAT8 NOT NULL CHECK (lng >= -180 AND lng <= 180),
  accuracy_m FLOAT4 NOT NULL CHECK (accuracy_m > 0),
  session_id UUID REFERENCES work_sessions(id) ON DELETE SET NULL
);

-- Indexes for querying event history
CREATE INDEX idx_geofence_events_worker_id ON geofence_events(worker_id);
CREATE INDEX idx_geofence_events_site_id ON geofence_events(site_id);
CREATE INDEX idx_geofence_events_triggered_at ON geofence_events(triggered_at DESC);
CREATE INDEX idx_geofence_events_session_id ON geofence_events(session_id);
CREATE INDEX idx_geofence_events_event_type ON geofence_events(event_type);

-- Composite index for worker event timeline
CREATE INDEX idx_geofence_events_worker_timeline ON geofence_events(worker_id, triggered_at DESC);

-- Composite index for site activity
CREATE INDEX idx_geofence_events_site_timeline ON geofence_events(site_id, triggered_at DESC);

-- Comments
COMMENT ON TABLE geofence_events IS 'Geofence boundary crossing events (enter/exit/dwell)';
COMMENT ON COLUMN geofence_events.event_type IS 'enter: crossed into geofence, exit: crossed out, dwell_confirmed: stayed inside long enough';
COMMENT ON COLUMN geofence_events.session_id IS 'Associated work session (linked when enter event creates session)';
COMMENT ON COLUMN geofence_events.accuracy_m IS 'GPS accuracy when event was triggered';

--------------------------------------------------------------------------------
-- Migration 7: Triggers and Functions
--------------------------------------------------------------------------------

-- Auto-compute duration_seconds and manage flags when end_time is set
CREATE OR REPLACE FUNCTION compute_work_session_metrics()
RETURNS TRIGGER AS $$
BEGIN
  -- Only compute if end_time is being set
  IF NEW.end_time IS NOT NULL THEN
    -- Compute duration in seconds
    NEW.duration_seconds = EXTRACT(EPOCH FROM (NEW.end_time - NEW.start_time))::INTEGER;

    -- Auto-flag sessions under 5 minutes (300 seconds) as 'short_visit'
    IF NEW.duration_seconds < 300 THEN
      -- Add 'short_visit' flag if not already present
      IF NOT 'short_visit' = ANY(NEW.flags) THEN
        NEW.flags = array_append(NEW.flags, 'short_visit');
      END IF;
    ELSE
      -- Remove 'short_visit' flag if duration is now >= 5 minutes (in case of admin edit)
      NEW.flags = array_remove(NEW.flags, 'short_visit');
    END IF;
  ELSE
    -- If end_time is NULL (active session), clear duration
    NEW.duration_seconds = NULL;
  END IF;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER work_sessions_compute_metrics
  BEFORE INSERT OR UPDATE OF end_time, start_time ON work_sessions
  FOR EACH ROW
  EXECUTE FUNCTION compute_work_session_metrics();

-- Preserve original timestamps when admin edits a session
CREATE OR REPLACE FUNCTION preserve_session_original_times()
RETURNS TRIGGER AS $$
BEGIN
  -- If this is an update (not insert) and times are being changed
  IF TG_OP = 'UPDATE' THEN
    -- If start_time is being changed and we haven't preserved the original yet
    IF NEW.start_time != OLD.start_time AND OLD.original_start IS NULL THEN
      NEW.original_start = OLD.start_time;
    END IF;

    -- If end_time is being changed and we haven't preserved the original yet
    IF NEW.end_time IS DISTINCT FROM OLD.end_time AND OLD.original_end IS NULL AND OLD.end_time IS NOT NULL THEN
      NEW.original_end = OLD.end_time;
    END IF;

    -- If edited_by is set, update edited_at
    IF NEW.edited_by IS NOT NULL AND NEW.edited_by != OLD.edited_by THEN
      NEW.edited_at = NOW();
    END IF;
  END IF;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER work_sessions_preserve_originals
  BEFORE UPDATE ON work_sessions
  FOR EACH ROW
  EXECUTE FUNCTION preserve_session_original_times();

-- Comments
COMMENT ON FUNCTION compute_work_session_metrics() IS 'Auto-calculates duration_seconds and flags sessions under 5 minutes as short_visit';
COMMENT ON FUNCTION preserve_session_original_times() IS 'Preserves original start/end times before admin edits for audit trail';

--------------------------------------------------------------------------------
-- Migration 8: Row Level Security
--------------------------------------------------------------------------------

-- Enable Row-Level Security on all tables
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE sites ENABLE ROW LEVEL SECURITY;
ALTER TABLE work_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE location_pings ENABLE ROW LEVEL SECURITY;
ALTER TABLE geofence_events ENABLE ROW LEVEL SECURITY;

-- Helper function to check if current user is an admin
CREATE OR REPLACE FUNCTION is_admin()
RETURNS BOOLEAN AS $$
BEGIN
  RETURN EXISTS (
    SELECT 1 FROM users
    WHERE id = auth.uid()
    AND role = 'admin'
    AND active = true
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Helper function to check if current user is the worker
CREATE OR REPLACE FUNCTION is_current_user(user_id UUID)
RETURNS BOOLEAN AS $$
BEGIN
  RETURN auth.uid() = user_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

--------------------------------------------------------------------------------
-- USERS TABLE POLICIES
--------------------------------------------------------------------------------

-- Admins: full access to all users
CREATE POLICY "Admins can view all users"
  ON users FOR SELECT
  TO authenticated
  USING (is_admin());

CREATE POLICY "Admins can insert users"
  ON users FOR INSERT
  TO authenticated
  WITH CHECK (is_admin());

CREATE POLICY "Admins can update all users"
  ON users FOR UPDATE
  TO authenticated
  USING (is_admin());

CREATE POLICY "Admins can delete users"
  ON users FOR DELETE
  TO authenticated
  USING (is_admin());

-- Workers: can only view and update their own profile
CREATE POLICY "Workers can view own profile"
  ON users FOR SELECT
  TO authenticated
  USING (is_current_user(id));

CREATE POLICY "Workers can update own profile"
  ON users FOR UPDATE
  TO authenticated
  USING (is_current_user(id))
  WITH CHECK (
    is_current_user(id) AND
    -- Workers cannot change their own role or active status
    role = (SELECT role FROM users WHERE id = auth.uid()) AND
    active = (SELECT active FROM users WHERE id = auth.uid())
  );

--------------------------------------------------------------------------------
-- SITES TABLE POLICIES
--------------------------------------------------------------------------------

-- Admins: full access to all sites
CREATE POLICY "Admins can view all sites"
  ON sites FOR SELECT
  TO authenticated
  USING (is_admin());

CREATE POLICY "Admins can create sites"
  ON sites FOR INSERT
  TO authenticated
  WITH CHECK (is_admin());

CREATE POLICY "Admins can update sites"
  ON sites FOR UPDATE
  TO authenticated
  USING (is_admin());

CREATE POLICY "Admins can delete sites"
  ON sites FOR DELETE
  TO authenticated
  USING (is_admin());

-- Workers: can only view active sites (read-only)
CREATE POLICY "Workers can view active sites"
  ON sites FOR SELECT
  TO authenticated
  USING (active = true);

--------------------------------------------------------------------------------
-- WORK_SESSIONS TABLE POLICIES
--------------------------------------------------------------------------------

-- Admins: full access to all sessions
CREATE POLICY "Admins can view all work sessions"
  ON work_sessions FOR SELECT
  TO authenticated
  USING (is_admin());

CREATE POLICY "Admins can create work sessions"
  ON work_sessions FOR INSERT
  TO authenticated
  WITH CHECK (is_admin());

CREATE POLICY "Admins can update work sessions"
  ON work_sessions FOR UPDATE
  TO authenticated
  USING (is_admin());

CREATE POLICY "Admins can delete work sessions"
  ON work_sessions FOR DELETE
  TO authenticated
  USING (is_admin());

-- Workers: can only view and manage their own sessions
CREATE POLICY "Workers can view own sessions"
  ON work_sessions FOR SELECT
  TO authenticated
  USING (is_current_user(worker_id));

CREATE POLICY "Workers can create own sessions"
  ON work_sessions FOR INSERT
  TO authenticated
  WITH CHECK (
    is_current_user(worker_id) AND
    -- Workers cannot set admin-only fields
    edited_by IS NULL AND
    edited_at IS NULL AND
    original_start IS NULL AND
    original_end IS NULL AND
    admin_note IS NULL
  );

CREATE POLICY "Workers can update own sessions"
  ON work_sessions FOR UPDATE
  TO authenticated
  USING (is_current_user(worker_id))
  WITH CHECK (
    is_current_user(worker_id) AND
    -- Workers cannot modify admin-only fields
    edited_by IS NULL AND
    edited_at IS NULL AND
    original_start IS NULL AND
    original_end IS NULL AND
    admin_note IS NULL
  );

--------------------------------------------------------------------------------
-- LOCATION_PINGS TABLE POLICIES
--------------------------------------------------------------------------------

-- Admins: full access to all pings
CREATE POLICY "Admins can view all location pings"
  ON location_pings FOR SELECT
  TO authenticated
  USING (is_admin());

CREATE POLICY "Admins can delete location pings"
  ON location_pings FOR DELETE
  TO authenticated
  USING (is_admin());

-- Workers: can only view and create their own pings
CREATE POLICY "Workers can view own pings"
  ON location_pings FOR SELECT
  TO authenticated
  USING (is_current_user(worker_id));

CREATE POLICY "Workers can create own pings"
  ON location_pings FOR INSERT
  TO authenticated
  WITH CHECK (is_current_user(worker_id));

--------------------------------------------------------------------------------
-- GEOFENCE_EVENTS TABLE POLICIES
--------------------------------------------------------------------------------

-- Admins: full access to all events
CREATE POLICY "Admins can view all geofence events"
  ON geofence_events FOR SELECT
  TO authenticated
  USING (is_admin());

CREATE POLICY "Admins can delete geofence events"
  ON geofence_events FOR DELETE
  TO authenticated
  USING (is_admin());

-- Workers: can only view and create their own events
CREATE POLICY "Workers can view own events"
  ON geofence_events FOR SELECT
  TO authenticated
  USING (is_current_user(worker_id));

CREATE POLICY "Workers can create own events"
  ON geofence_events FOR INSERT
  TO authenticated
  WITH CHECK (is_current_user(worker_id));

-- Comments
COMMENT ON FUNCTION is_admin() IS 'Returns true if current authenticated user is an active admin';
COMMENT ON FUNCTION is_current_user(UUID) IS 'Returns true if provided user_id matches current authenticated user';
