-- Safe worker seed — skips anything that already exists
SET session_replication_role = replica;

-- Auth users (workers only — admin already exists)
INSERT INTO auth.users (
  id, instance_id, email, encrypted_password, email_confirmed_at,
  created_at, updated_at, raw_app_meta_data, raw_user_meta_data,
  is_super_admin, role, aud, confirmation_token, recovery_token,
  email_change_token_new, email_change
) VALUES
  (
    '00000000-0000-0000-0000-000000000002',
    '00000000-0000-0000-0000-000000000000',
    'john.smith@constructtrack.com',
    crypt('Worker123!', gen_salt('bf')),
    NOW(), NOW(), NOW(),
    '{"provider":"email","providers":["email"]}',
    '{"full_name":"John Smith"}',
    false, 'authenticated', 'authenticated', '', '', '', ''
  ),
  (
    '00000000-0000-0000-0000-000000000003',
    '00000000-0000-0000-0000-000000000000',
    'maria.garcia@constructtrack.com',
    crypt('Worker123!', gen_salt('bf')),
    NOW(), NOW(), NOW(),
    '{"provider":"email","providers":["email"]}',
    '{"full_name":"Maria Garcia"}',
    false, 'authenticated', 'authenticated', '', '', '', ''
  ),
  (
    '00000000-0000-0000-0000-000000000004',
    '00000000-0000-0000-0000-000000000000',
    'david.chen@constructtrack.com',
    crypt('Worker123!', gen_salt('bf')),
    NOW(), NOW(), NOW(),
    '{"provider":"email","providers":["email"]}',
    '{"full_name":"David Chen"}',
    false, 'authenticated', 'authenticated', '', '', '', ''
  )
ON CONFLICT (id) DO NOTHING;

-- Public users table
INSERT INTO users (id, email, full_name, phone, role, active, device_token, device_platform) VALUES
  ('00000000-0000-0000-0000-000000000002', 'john.smith@constructtrack.com',  'John Smith',   '+1-555-0002', 'worker', true, 'fake_fcm_token_john',  'android'),
  ('00000000-0000-0000-0000-000000000003', 'maria.garcia@constructtrack.com', 'Maria Garcia', '+1-555-0003', 'worker', true, 'fake_apns_token_maria', 'ios'),
  ('00000000-0000-0000-0000-000000000004', 'david.chen@constructtrack.com',   'David Chen',   '+1-555-0004', 'worker', true, 'fake_fcm_token_david', 'android')
ON CONFLICT (id) DO NOTHING;

-- Job sites
INSERT INTO sites (id, name, address, latitude, longitude, radius_meters, active, created_by) VALUES
  ('10000000-0000-0000-0000-000000000001', 'Downtown Office Tower',    '123 Main St SW, Calgary, AB T2P 1A1', 51.0447, -114.0719, 100, true, '00000000-0000-0000-0000-000000000001'),
  ('10000000-0000-0000-0000-000000000002', 'Residential Complex East', '456 17 Ave SE, Calgary, AB T2G 1H8',  51.0372, -114.0518, 150, true, '00000000-0000-0000-0000-000000000001')
ON CONFLICT (id) DO NOTHING;

SET session_replication_role = DEFAULT;
