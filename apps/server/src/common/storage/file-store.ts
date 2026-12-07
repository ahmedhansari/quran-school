import { Global, Module } from '@nestjs/common';
import { mkdir, readFile, rm, writeFile } from 'node:fs/promises';
import { dirname, join, normalize, sep } from 'node:path';
import { tmpdir } from 'node:os';

export const FILE_STORE = Symbol('FILE_STORE');

/** Where generated files live. The S3/MinIO implementation arrives with the Excel import (T062). */
export interface FileStore {
  put(key: string, data: Uint8Array): Promise<void>;
  /** Returns null when the key does not exist. */
  get(key: string): Promise<Buffer | null>;
  /** Deleting a key that does not exist is not an error. */
  delete(key: string): Promise<void>;
}

export class LocalFileStore implements FileStore {
  constructor(private readonly root: string) {}

  private path(key: string) {
    const full = normalize(join(this.root, key));
    if (!full.startsWith(normalize(this.root) + sep)) throw new Error('Invalid storage key');
    return full;
  }
  async put(key: string, data: Uint8Array) {
    const p = this.path(key);
    await mkdir(dirname(p), { recursive: true });
    await writeFile(p, data);
  }
  async get(key: string) {
    return readFile(this.path(key)).catch(() => null);
  }
  async delete(key: string) {
    await rm(this.path(key), { force: true });
  }
}

@Global()
@Module({
  providers: [{ provide: FILE_STORE, useFactory: (): FileStore => new LocalFileStore(process.env.FILE_STORE_DIR ?? join(tmpdir(), 'quran-school-files')) }],
  exports: [FILE_STORE],
})
export class StorageModule {}
