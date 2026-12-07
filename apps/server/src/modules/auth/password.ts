import argon2 from 'argon2';
import { randomBytes } from 'node:crypto';

/**
 * A valid argon2id hash of a random secret nobody knows, for accounts that get their real password later
 * through a setup code. Cheap parameters on purpose: it is unguessable, so hardening adds nothing, and
 * bulk imports would otherwise spend ~100 ms per guardian.
 */
export const unusablePasswordHash = () =>
  argon2.hash(randomBytes(32).toString('hex'), { type: argon2.argon2id, memoryCost: 8, timeCost: 1, parallelism: 1 });
