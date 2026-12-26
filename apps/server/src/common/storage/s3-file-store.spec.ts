import { describe, expect, it } from 'vitest';
import { DeleteObjectCommand, GetObjectCommand, NoSuchKey, PutObjectCommand } from '@aws-sdk/client-s3';
import { S3FileStore, fileStoreFromEnv } from './s3-file-store.js';
import { LocalFileStore } from './file-store.js';

/** A bucket held in memory, answering the three commands the store uses. */
function fakeClient() {
  const objects = new Map<string, Buffer>();
  const sent: unknown[] = [];
  return {
    objects,
    sent,
    async send(cmd: unknown) {
      sent.push(cmd);
      if (cmd instanceof PutObjectCommand) {
        objects.set(cmd.input.Key!, Buffer.from(cmd.input.Body as Uint8Array));
        return {};
      }
      if (cmd instanceof GetObjectCommand) {
        const v = objects.get(cmd.input.Key!);
        if (!v) throw new NoSuchKey({ message: 'no', $metadata: {} });
        return { Body: { transformToByteArray: async () => new Uint8Array(v) } };
      }
      if (cmd instanceof DeleteObjectCommand) {
        objects.delete(cmd.input.Key!);
        return {};
      }
      throw new Error('unexpected command');
    },
  };
}

describe('S3FileStore (voice notes and exports must survive a restart of a server with no disk)', () => {
  it('stores, reads back and deletes, under the bucket and an optional prefix', async () => {
    const c = fakeClient();
    const store = new S3FileStore(c as never, 'bkt', 'files/');
    await store.put('notes/a.m4a', new Uint8Array([1, 2, 3]));
    expect([...c.objects.keys()]).toEqual(['files/notes/a.m4a']);
    expect((c.sent[0] as PutObjectCommand).input.Bucket).toBe('bkt');
    expect([...(await store.get('notes/a.m4a'))!]).toEqual([1, 2, 3]);
    await store.delete('notes/a.m4a');
    expect(await store.get('notes/a.m4a')).toBeNull();
  });

  it('answers null for a missing key, deleting a missing key is not an error, and a key cannot climb out of the prefix', async () => {
    const store = new S3FileStore(fakeClient() as never, 'bkt', '');
    expect(await store.get('nothing')).toBeNull();
    await expect(store.delete('nothing')).resolves.toBeUndefined();
    await expect(store.put('../x', new Uint8Array([1]))).rejects.toThrow('Invalid storage key');
  });

  it('is chosen only when a bucket is configured; otherwise the local folder is used', () => {
    expect(fileStoreFromEnv({})).toBeInstanceOf(LocalFileStore);
    expect(fileStoreFromEnv({ S3_BUCKET: 'b', S3_ACCESS_KEY_ID: 'k', S3_SECRET_ACCESS_KEY: 's', S3_ENDPOINT: 'https://s3.example' })).toBeInstanceOf(S3FileStore);
  });

  it('refuses a half-configured bucket instead of silently falling back to a disk that is wiped on restart', () => {
    expect(() => fileStoreFromEnv({ S3_BUCKET: 'b' })).toThrow('S3_ACCESS_KEY_ID');
  });
});
