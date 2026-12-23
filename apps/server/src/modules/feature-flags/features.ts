/** Every switchable, non-core module. All default to OFF; add new modules here first. */
export const KNOWN_FEATURES = ['exams', 'fees', 'student_app', 'guardian_portal', 'daily_record_v1', 'reports', 'staff_attendance', 'notes', 'external_notifications', 'messaging', 'waiting_list', 'transfers', 'org_stats'] as const;
export type Feature = (typeof KNOWN_FEATURES)[number];
export const isKnownFeature = (f: string): f is Feature => (KNOWN_FEATURES as readonly string[]).includes(f);
