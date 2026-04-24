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
