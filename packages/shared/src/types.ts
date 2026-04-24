import { z } from 'zod';

// Enums
export const UserRole = {
  ADMIN: 'admin',
  WORKER: 'worker',
} as const;

export const DevicePlatform = {
  IOS: 'ios',
  ANDROID: 'android',
} as const;

export const SessionStatus = {
  ACTIVE: 'active',
  COMPLETED: 'completed',
  AUTO_CLOSED: 'auto_closed',
  ADMIN_EDITED: 'admin_edited',
} as const;

export const LocationSource = {
  FOREGROUND: 'foreground',
  BACKGROUND: 'background',
  SIGNIFICANT_CHANGE: 'significant_change',
} as const;

export const GeofenceEventType = {
  ENTER: 'enter',
  EXIT: 'exit',
  DWELL_CONFIRMED: 'dwell_confirmed',
} as const;

export const SessionFlag = {
  SHORT_VISIT: 'short_visit',
  LOW_ACCURACY: 'low_accuracy',
  MISSING_EXIT: 'missing_exit',
  OVERLAPPING: 'overlapping',
  AUTO_CLOSED: 'auto_closed',
} as const;

// Type aliases from const objects
export type UserRole = typeof UserRole[keyof typeof UserRole];
export type DevicePlatform = typeof DevicePlatform[keyof typeof DevicePlatform];
export type SessionStatus = typeof SessionStatus[keyof typeof SessionStatus];
export type LocationSource = typeof LocationSource[keyof typeof LocationSource];
export type GeofenceEventType = typeof GeofenceEventType[keyof typeof GeofenceEventType];
export type SessionFlag = typeof SessionFlag[keyof typeof SessionFlag];

// Database table types
export interface User {
  id: string; // uuid, from Supabase Auth
  email: string;
  full_name: string;
  phone: string | null;
  role: UserRole;
  active: boolean;
  device_token: string | null;
  device_platform: DevicePlatform | null;
  created_at: string;
  updated_at: string;
}

export interface Site {
  id: string; // uuid
  name: string;
  address: string;
  latitude: number;
  longitude: number;
  radius_meters: number;
  active: boolean;
  created_by: string; // FK -> users.id
  created_at: string;
  updated_at: string;
}

export interface WorkSession {
  id: string; // uuid
  worker_id: string; // FK -> users.id
  site_id: string; // FK -> sites.id
  start_time: string; // timestamptz
  end_time: string | null; // timestamptz
  start_lat: number;
  start_lng: number;
  end_lat: number | null;
  end_lng: number | null;
  start_accuracy_m: number;
  end_accuracy_m: number | null;
  duration_seconds: number | null;
  status: SessionStatus;
  flags: SessionFlag[];
  admin_note: string | null;
  edited_by: string | null; // FK -> users.id
  edited_at: string | null; // timestamptz
  original_start: string | null; // timestamptz
  original_end: string | null; // timestamptz
  created_at: string;
}

export interface LocationPing {
  id: number; // bigint
  worker_id: string; // FK -> users.id
  session_id: string | null; // FK -> work_sessions.id
  latitude: number;
  longitude: number;
  accuracy_m: number;
  altitude_m: number | null;
  speed_mps: number | null;
  recorded_at: string; // timestamptz
  uploaded_at: string; // timestamptz
  source: LocationSource;
}

export interface GeofenceEvent {
  id: string; // uuid
  worker_id: string; // FK -> users.id
  site_id: string; // FK -> sites.id
  event_type: GeofenceEventType;
  triggered_at: string; // timestamptz
  lat: number;
  lng: number;
  accuracy_m: number;
  session_id: string | null; // FK -> work_sessions.id
}

// Zod validation schemas
export const userSchema = z.object({
  id: z.string().uuid(),
  email: z.string().email(),
  full_name: z.string().min(1),
  phone: z.string().nullable(),
  role: z.enum([UserRole.ADMIN, UserRole.WORKER]),
  active: z.boolean(),
  device_token: z.string().nullable(),
  device_platform: z.enum([DevicePlatform.IOS, DevicePlatform.ANDROID]).nullable(),
  created_at: z.string(),
  updated_at: z.string(),
});

export const siteSchema = z.object({
  id: z.string().uuid(),
  name: z.string().min(1),
  address: z.string().min(1),
  latitude: z.number().min(-90).max(90),
  longitude: z.number().min(-180).max(180),
  radius_meters: z.number().int().positive(),
  active: z.boolean(),
  created_by: z.string().uuid(),
  created_at: z.string(),
  updated_at: z.string(),
});

export const workSessionSchema = z.object({
  id: z.string().uuid(),
  worker_id: z.string().uuid(),
  site_id: z.string().uuid(),
  start_time: z.string(),
  end_time: z.string().nullable(),
  start_lat: z.number().min(-90).max(90),
  start_lng: z.number().min(-180).max(180),
  end_lat: z.number().min(-90).max(90).nullable(),
  end_lng: z.number().min(-180).max(180).nullable(),
  start_accuracy_m: z.number().positive(),
  end_accuracy_m: z.number().positive().nullable(),
  duration_seconds: z.number().int().nullable(),
  status: z.enum([
    SessionStatus.ACTIVE,
    SessionStatus.COMPLETED,
    SessionStatus.AUTO_CLOSED,
    SessionStatus.ADMIN_EDITED,
  ]),
  flags: z.array(z.enum([
    SessionFlag.SHORT_VISIT,
    SessionFlag.LOW_ACCURACY,
    SessionFlag.MISSING_EXIT,
    SessionFlag.OVERLAPPING,
    SessionFlag.AUTO_CLOSED,
  ])),
  admin_note: z.string().nullable(),
  edited_by: z.string().uuid().nullable(),
  edited_at: z.string().nullable(),
  original_start: z.string().nullable(),
  original_end: z.string().nullable(),
  created_at: z.string(),
});

export const locationPingSchema = z.object({
  id: z.number(),
  worker_id: z.string().uuid(),
  session_id: z.string().uuid().nullable(),
  latitude: z.number().min(-90).max(90),
  longitude: z.number().min(-180).max(180),
  accuracy_m: z.number().positive(),
  altitude_m: z.number().nullable(),
  speed_mps: z.number().nullable(),
  recorded_at: z.string(),
  uploaded_at: z.string(),
  source: z.enum([
    LocationSource.FOREGROUND,
    LocationSource.BACKGROUND,
    LocationSource.SIGNIFICANT_CHANGE,
  ]),
});

export const geofenceEventSchema = z.object({
  id: z.string().uuid(),
  worker_id: z.string().uuid(),
  site_id: z.string().uuid(),
  event_type: z.enum([
    GeofenceEventType.ENTER,
    GeofenceEventType.EXIT,
    GeofenceEventType.DWELL_CONFIRMED,
  ]),
  triggered_at: z.string(),
  lat: z.number().min(-90).max(90),
  lng: z.number().min(-180).max(180),
  accuracy_m: z.number().positive(),
  session_id: z.string().uuid().nullable(),
});
