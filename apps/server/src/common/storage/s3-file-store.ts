import { tmpdir } from 'node:os';
import { join, posix } from 'node:path';
import { DeleteObjectCommand, GetObjectCommand, NoSuchKey, PutObjectCommand, S3Client } from '@aws-sdk/client-s3';
import { type FileStore, LocalFileStore } from './file-store.js';

type Sender = Pick<S3Client, 'send'>;

/**
 * Files in any S3-compatible bucket (Cloudflare R2, Backblaze B2, MinIO, AWS). Needed where the server has no disk
 * that survives a restart, such as the free hosting tiers: a voice note would otherwise vanish at the next deploy.
 */
export class S3FileStore implements FileStore {
  constructor(
    private readonly client: Sender,
    private readonly bucket: string,
    private readonly prefix = '',
  ) {}

  private key(key: string) {
    const clean = posix.normalize(key);
    if (clean.startsWith('..') || clean.startsWith('/') || clean === '.') throw new Error('Invalid storage key');
    return this.prefix + clean;
  }
  async put(key: string, data: Uint8Array) {
    await this.client.send(new PutObjectCommand({ Bucket: this.bucket, Key: this.key(key), Body: data }));
  }
  async get(key: string) {
    try {
      const r = await this.client.send(new GetObjectCommand({ Bucket: this.bucket, Key: this.key(key) }));
      return Buffer.from(await r.Body!.transformToByteArray());
    } catch (e) {
      if (e instanceof NoSuchKey || (e as { name?: string }).name === 'NoSuchKey') return null;
      throw e;
    }
  }
  async delete(key: string) {
    // S3 answers 204 for a key that is not there, so there is nothing to swallow.
    await this.client.send(new DeleteObjectCommand({ Bucket: this.bucket, Key: this.key(key) }));
  }
}

/** The bucket when S3_BUCKET is set (all of its credentials are then required), else the local folder. */
export function fileStoreFromEnv(env: Record<string, string | undefined>): FileStore {
  if (!env.S3_BUCKET) return new LocalFileStore(env.FILE_STORE_DIR ?? join(tmpdir(), 'quran-school-files'));
  for (const name of ['S3_ACCESS_KEY_ID', 'S3_SECRET_ACCESS_KEY']) {
    if (!env[name]) throw new Error(`${name} is required when S3_BUCKET is set`);
  }
  const client = new S3Client({
    region: env.S3_REGION ?? 'auto',
    endpoint: env.S3_ENDPOINT || undefined,
    // R2, B2 and MinIO address the bucket in the path.
    forcePathStyle: true,
    credentials: { accessKeyId: env.S3_ACCESS_KEY_ID!, secretAccessKey: env.S3_SECRET_ACCESS_KEY! },
  });
  return new S3FileStore(client, env.S3_BUCKET, env.S3_PREFIX ?? '');
}
