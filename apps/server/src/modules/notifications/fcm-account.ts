import { readFileSync } from 'node:fs';

export type ServiceAccount = { project_id: string; client_email: string; private_key: string };

/** The Firebase service account, from a file kept outside the repository (or its JSON in one variable). */
export function loadServiceAccount(env: NodeJS.ProcessEnv = process.env): ServiceAccount | null {
  const raw = env.FCM_SERVICE_ACCOUNT ?? (env.FCM_SERVICE_ACCOUNT_FILE ? readFileSync(env.FCM_SERVICE_ACCOUNT_FILE, 'utf8') : '');
  if (!raw) return null;
  const account = JSON.parse(raw) as ServiceAccount;
  if (!account.project_id || !account.client_email || !account.private_key) throw new Error('The Firebase service account is incomplete');
  return account;
}
