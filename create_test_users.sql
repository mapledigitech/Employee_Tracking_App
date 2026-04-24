-- Create Test Users for Supabase Cloud
-- This script checks if users exist and creates them if needed

-- First, let's check what users already exist
SELECT id, email, role FROM users;

-- If the above shows users but you can't log in, the auth.users might be missing
-- You'll need to create users through the Supabase Dashboard instead:
-- 1. Go to Authentication → Users
-- 2. Click "Add user" → "Create new user"
-- 3. Create each user with these credentials:

-- Admin User:
--   Email: admin@constructtrack.com
--   Password: Admin123!
--   Auto Confirm: YES

-- Worker 1:
--   Email: john.smith@constructtrack.com
--   Password: Worker123!
--   Auto Confirm: YES

-- Worker 2:
--   Email: maria.garcia@constructtrack.com
--   Password: Worker123!
--   Auto Confirm: YES

-- Worker 3:
--   Email: david.chen@constructtrack.com
--   Password: Worker123!
--   Auto Confirm: YES

-- After creating each user in the dashboard, you'll see their User ID
-- Then run this to add them to the users table (replace the IDs):

-- Example (replace with actual IDs from dashboard):
-- INSERT INTO users (id, email, full_name, phone, role, active) VALUES
--   ('your-admin-user-id-here', 'admin@constructtrack.com', 'Admin User', '+1-555-0001', 'admin', true),
--   ('your-worker1-user-id-here', 'john.smith@constructtrack.com', 'John Smith', '+1-555-0002', 'worker', true),
--   ('your-worker2-user-id-here', 'maria.garcia@constructtrack.com', 'Maria Garcia', '+1-555-0003', 'worker', true),
--   ('your-worker3-user-id-here', 'david.chen@constructtrack.com', 'David Chen', '+1-555-0004', 'worker', true)
-- ON CONFLICT (id) DO NOTHING;
