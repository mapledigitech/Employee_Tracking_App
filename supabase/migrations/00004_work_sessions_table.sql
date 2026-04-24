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
COMMENT ON CONSTRAINT idx_work_sessions_one_active_per_worker ON work_sessions IS 'Enforces: worker can only have one active session (end_time IS NULL) at a time';
