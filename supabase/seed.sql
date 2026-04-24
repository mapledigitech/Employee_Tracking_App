-- ConstructTrack Seed Data
-- IMPORTANT: This seed file creates test users in the auth.users table
-- In production, users would be created via Supabase Auth signup flow

-- Disable RLS temporarily for seeding
SET session_replication_role = replica;

--------------------------------------------------------------------------------
-- 1. Create test users in auth.users (Supabase Auth table)
--------------------------------------------------------------------------------

-- Admin user
INSERT INTO auth.users (
  id,
  instance_id,
  email,
  encrypted_password,
  email_confirmed_at,
  created_at,
  updated_at,
  raw_app_meta_data,
  raw_user_meta_data,
  is_super_admin,
  role,
  aud,
  confirmation_token,
  recovery_token,
  email_change_token_new,
  email_change
) VALUES (
  '00000000-0000-0000-0000-000000000001',
  '00000000-0000-0000-0000-000000000000',
  'admin@constructtrack.com',
  crypt('Admin123!', gen_salt('bf')),
  NOW(),
  NOW(),
  NOW(),
  '{"provider":"email","providers":["email"]}',
  '{"full_name":"Admin User"}',
  false,
  'authenticated',
  'authenticated',
  '',
  '',
  '',
  ''
);

-- Worker 1: John Smith
INSERT INTO auth.users (
  id,
  instance_id,
  email,
  encrypted_password,
  email_confirmed_at,
  created_at,
  updated_at,
  raw_app_meta_data,
  raw_user_meta_data,
  is_super_admin,
  role,
  aud,
  confirmation_token,
  recovery_token,
  email_change_token_new,
  email_change
) VALUES (
  '00000000-0000-0000-0000-000000000002',
  '00000000-0000-0000-0000-000000000000',
  'john.smith@constructtrack.com',
  crypt('Worker123!', gen_salt('bf')),
  NOW(),
  NOW(),
  NOW(),
  '{"provider":"email","providers":["email"]}',
  '{"full_name":"John Smith"}',
  false,
  'authenticated',
  'authenticated',
  '',
  '',
  '',
  ''
);

-- Worker 2: Maria Garcia
INSERT INTO auth.users (
  id,
  instance_id,
  email,
  encrypted_password,
  email_confirmed_at,
  created_at,
  updated_at,
  raw_app_meta_data,
  raw_user_meta_data,
  is_super_admin,
  role,
  aud,
  confirmation_token,
  recovery_token,
  email_change_token_new,
  email_change
) VALUES (
  '00000000-0000-0000-0000-000000000003',
  '00000000-0000-0000-0000-000000000000',
  'maria.garcia@constructtrack.com',
  crypt('Worker123!', gen_salt('bf')),
  NOW(),
  NOW(),
  NOW(),
  '{"provider":"email","providers":["email"]}',
  '{"full_name":"Maria Garcia"}',
  false,
  'authenticated',
  'authenticated',
  '',
  '',
  '',
  ''
);

-- Worker 3: David Chen
INSERT INTO auth.users (
  id,
  instance_id,
  email,
  encrypted_password,
  email_confirmed_at,
  created_at,
  updated_at,
  raw_app_meta_data,
  raw_user_meta_data,
  is_super_admin,
  role,
  aud,
  confirmation_token,
  recovery_token,
  email_change_token_new,
  email_change
) VALUES (
  '00000000-0000-0000-0000-000000000004',
  '00000000-0000-0000-0000-000000000000',
  'david.chen@constructtrack.com',
  crypt('Worker123!', gen_salt('bf')),
  NOW(),
  NOW(),
  NOW(),
  '{"provider":"email","providers":["email"]}',
  '{"full_name":"David Chen"}',
  false,
  'authenticated',
  'authenticated',
  '',
  '',
  '',
  ''
);

--------------------------------------------------------------------------------
-- 2. Create application users (synced with auth.users)
--------------------------------------------------------------------------------

INSERT INTO users (id, email, full_name, phone, role, active, device_token, device_platform) VALUES
  ('00000000-0000-0000-0000-000000000001', 'admin@constructtrack.com', 'Admin User', '+1-555-0001', 'admin', true, NULL, NULL),
  ('00000000-0000-0000-0000-000000000002', 'john.smith@constructtrack.com', 'John Smith', '+1-555-0002', 'worker', true, 'fake_fcm_token_john', 'android'),
  ('00000000-0000-0000-0000-000000000003', 'maria.garcia@constructtrack.com', 'Maria Garcia', '+1-555-0003', 'worker', true, 'fake_apns_token_maria', 'ios'),
  ('00000000-0000-0000-0000-000000000004', 'david.chen@constructtrack.com', 'David Chen', '+1-555-0004', 'worker', true, 'fake_fcm_token_david', 'android');

--------------------------------------------------------------------------------
-- 3. Create test job sites
--------------------------------------------------------------------------------

-- Site 1: Downtown Office Tower (Calgary, AB - example coordinates)
INSERT INTO sites (id, name, address, latitude, longitude, radius_meters, active, created_by) VALUES
  ('10000000-0000-0000-0000-000000000001', 'Downtown Office Tower', '123 Main St SW, Calgary, AB T2P 1A1', 51.0447, -114.0719, 100, true, '00000000-0000-0000-0000-000000000001');

-- Site 2: Residential Complex East (Calgary, AB - example coordinates)
INSERT INTO sites (id, name, address, latitude, longitude, radius_meters, active, created_by) VALUES
  ('10000000-0000-0000-0000-000000000002', 'Residential Complex East', '456 17 Ave SE, Calgary, AB T2G 1H8', 51.0372, -114.0518, 150, true, '00000000-0000-0000-0000-000000000001');

--------------------------------------------------------------------------------
-- 4. Create sample work sessions
--------------------------------------------------------------------------------

-- John's completed session from yesterday (8 hours)
INSERT INTO work_sessions (
  id, worker_id, site_id, start_time, end_time,
  start_lat, start_lng, end_lat, end_lng,
  start_accuracy_m, end_accuracy_m, status
) VALUES (
  '20000000-0000-0000-0000-000000000001',
  '00000000-0000-0000-0000-000000000002',
  '10000000-0000-0000-0000-000000000001',
  NOW() - INTERVAL '1 day' + INTERVAL '8 hours',
  NOW() - INTERVAL '1 day' + INTERVAL '16 hours',
  51.0447, -114.0719, 51.0449, -114.0721,
  12.5, 15.2, 'completed'
);

-- Maria's short visit session (flagged as short_visit - only 3 minutes)
INSERT INTO work_sessions (
  id, worker_id, site_id, start_time, end_time,
  start_lat, start_lng, end_lat, end_lng,
  start_accuracy_m, end_accuracy_m, status
) VALUES (
  '20000000-0000-0000-0000-000000000002',
  '00000000-0000-0000-0000-000000000003',
  '10000000-0000-0000-0000-000000000002',
  NOW() - INTERVAL '2 days' + INTERVAL '10 hours',
  NOW() - INTERVAL '2 days' + INTERVAL '10 hours 3 minutes',
  51.0372, -114.0518, 51.0372, -114.0518,
  8.0, 9.5, 'completed'
);

-- David's active session (currently at site)
INSERT INTO work_sessions (
  id, worker_id, site_id, start_time, end_time,
  start_lat, start_lng, end_lat, end_lng,
  start_accuracy_m, end_accuracy_m, status
) VALUES (
  '20000000-0000-0000-0000-000000000003',
  '00000000-0000-0000-0000-000000000004',
  '10000000-0000-0000-0000-000000000001',
  NOW() - INTERVAL '2 hours',
  NULL,
  51.0448, -114.0720, NULL, NULL,
  10.0, NULL, 'active'
);

-- John's admin-edited session (original was 7.5 hours, edited to 8 hours)
INSERT INTO work_sessions (
  id, worker_id, site_id, start_time, end_time,
  start_lat, start_lng, end_lat, end_lng,
  start_accuracy_m, end_accuracy_m, status,
  edited_by, edited_at, original_start, original_end, admin_note
) VALUES (
  '20000000-0000-0000-0000-000000000004',
  '00000000-0000-0000-0000-000000000002',
  '10000000-0000-0000-0000-000000000002',
  NOW() - INTERVAL '3 days' + INTERVAL '8 hours',
  NOW() - INTERVAL '3 days' + INTERVAL '16 hours',
  51.0372, -114.0518, 51.0374, -114.0520,
  11.0, 13.5, 'admin_edited',
  '00000000-0000-0000-0000-000000000001',
  NOW() - INTERVAL '2 days',
  NOW() - INTERVAL '3 days' + INTERVAL '8 hours 15 minutes',
  NOW() - INTERVAL '3 days' + INTERVAL '15 hours 45 minutes',
  'Adjusted end time - worker forgot to clock out properly'
);

--------------------------------------------------------------------------------
-- 5. Create sample location pings
--------------------------------------------------------------------------------

-- Pings for David's active session (last 2 hours)
INSERT INTO location_pings (
  worker_id, session_id, latitude, longitude, accuracy_m,
  altitude_m, speed_mps, recorded_at, source
)
SELECT
  '00000000-0000-0000-0000-000000000004',
  '20000000-0000-0000-0000-000000000003',
  51.0448 + (random() - 0.5) * 0.0001, -- small random offset within geofence
  -114.0720 + (random() - 0.5) * 0.0001,
  8 + random() * 5, -- accuracy between 8-13m
  1050 + random() * 5, -- altitude around 1050m (Calgary elevation)
  0, -- stationary
  NOW() - (interval '1 minute' * generate_series),
  CASE WHEN generate_series % 5 = 0 THEN 'foreground' ELSE 'background' END::location_source
FROM generate_series(0, 120, 5); -- ping every 5 minutes for 2 hours

--------------------------------------------------------------------------------
-- 6. Create sample geofence events
--------------------------------------------------------------------------------

-- Enter event for David's active session
INSERT INTO geofence_events (
  id, worker_id, site_id, event_type, triggered_at,
  lat, lng, accuracy_m, session_id
) VALUES (
  '30000000-0000-0000-0000-000000000001',
  '00000000-0000-0000-0000-000000000004',
  '10000000-0000-0000-0000-000000000001',
  'enter',
  NOW() - INTERVAL '2 hours',
  51.0448, -114.0720, 10.0,
  '20000000-0000-0000-0000-000000000003'
);

-- Dwell confirmed for David's session (15 minutes after enter)
INSERT INTO geofence_events (
  id, worker_id, site_id, event_type, triggered_at,
  lat, lng, accuracy_m, session_id
) VALUES (
  '30000000-0000-0000-0000-000000000002',
  '00000000-0000-0000-0000-000000000004',
  '10000000-0000-0000-0000-000000000001',
  'dwell_confirmed',
  NOW() - INTERVAL '1 hour 45 minutes',
  51.0448, -114.0720, 9.0,
  '20000000-0000-0000-0000-000000000003'
);

-- Enter and exit events for John's completed session
INSERT INTO geofence_events (
  id, worker_id, site_id, event_type, triggered_at,
  lat, lng, accuracy_m, session_id
) VALUES (
  '30000000-0000-0000-0000-000000000003',
  '00000000-0000-0000-0000-000000000002',
  '10000000-0000-0000-0000-000000000001',
  'enter',
  NOW() - INTERVAL '1 day' + INTERVAL '8 hours',
  51.0447, -114.0719, 12.5,
  '20000000-0000-0000-0000-000000000001'
),
(
  '30000000-0000-0000-0000-000000000004',
  '00000000-0000-0000-0000-000000000002',
  '10000000-0000-0000-0000-000000000001',
  'exit',
  NOW() - INTERVAL '1 day' + INTERVAL '16 hours',
  51.0449, -114.0721, 15.2,
  '20000000-0000-0000-0000-000000000001'
);

-- Re-enable RLS
SET session_replication_role = DEFAULT;

-- Print seed data summary
DO $$
BEGIN
  RAISE NOTICE '=================================================================';
  RAISE NOTICE 'ConstructTrack seed data created successfully!';
  RAISE NOTICE '=================================================================';
  RAISE NOTICE '';
  RAISE NOTICE 'TEST CREDENTIALS:';
  RAISE NOTICE '  Admin:   admin@constructtrack.com / Admin123!';
  RAISE NOTICE '  Worker1: john.smith@constructtrack.com / Worker123!';
  RAISE NOTICE '  Worker2: maria.garcia@constructtrack.com / Worker123!';
  RAISE NOTICE '  Worker3: david.chen@constructtrack.com / Worker123!';
  RAISE NOTICE '';
  RAISE NOTICE 'CREATED DATA:';
  RAISE NOTICE '  - 4 users (1 admin, 3 workers)';
  RAISE NOTICE '  - 2 job sites (Downtown Office Tower, Residential Complex)';
  RAISE NOTICE '  - 4 work sessions (1 active, 2 completed, 1 admin-edited)';
  RAISE NOTICE '  - 25 location pings for active session';
  RAISE NOTICE '  - 6 geofence events (enter/exit/dwell)';
  RAISE NOTICE '';
  RAISE NOTICE '=================================================================';
END $$;
