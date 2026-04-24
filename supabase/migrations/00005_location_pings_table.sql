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
