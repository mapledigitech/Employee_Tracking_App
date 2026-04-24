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
