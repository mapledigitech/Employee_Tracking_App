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
