import { Inject, Injectable } from '@nestjs/common';
import { randomUUID } from 'node:crypto';
import { AppError } from '../../common/errors/app-error.js';
import { PrismaService } from '../../common/prisma/prisma.service.js';
import { FILE_STORE, type FileStore } from '../../common/storage/file-store.js';

export const MAX_LOGO_BYTES = 512 * 1024;

/** The type comes from the file's own bytes, never from its name or declared type. SVG is refused on purpose (it can carry scripts). */
function sniff(b: Buffer): { type: string; ext: string } | null {
  if (b.length > 8 && b.subarray(0, 8).equals(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]))) return { type: 'image/png', ext: 'png' };
  if (b.length > 3 && b[0] === 0xff && b[1] === 0xd8 && b[2] === 0xff) return { type: 'image/jpeg', ext: 'jpg' };
  return null;
}
const TYPES: Record<string, string> = { png: 'image/png', jpg: 'image/jpeg' };

@Injectable()
export class SchoolLogoService {
  constructor(
    private readonly prisma: PrismaService,
    @Inject(FILE_STORE) private readonly files: FileStore,
  ) {}

  async get(schoolId: string) {
    const school = await this.prisma.withSchool(schoolId, (tx) => tx.school.findUnique({ where: { id: schoolId }, select: { logo_key: true } }));
    const key = school?.logo_key;
    const data = key ? await this.files.get(key) : null;
    if (!key || !data) throw new AppError(404, 'NOT_FOUND', 'This school has no logo');
    return { data, type: TYPES[key.split('.').pop() ?? ''] ?? 'application/octet-stream' };
  }

  async set(schoolId: string, file: { buffer: Buffer } | undefined) {
    if (!file?.buffer?.length) throw new AppError(422, 'VALIDATION_FAILED', 'A logo file is required', [{ field: 'file', issue: 'missing' }]);
    const kind = sniff(file.buffer);
    if (!kind) throw new AppError(422, 'VALIDATION_FAILED', 'The logo must be a PNG or JPEG image', [{ field: 'file', issue: 'unsupported_type' }]);
    // A new key per upload: a replaced logo is never served from a stale cache entry. Old files are cleaned by the storage cleanup job (known gap).
    const key = `schools/${schoolId}/logo-${randomUUID()}.${kind.ext}`;
    await this.files.put(key, file.buffer);
    await this.prisma.withSchool(schoolId, (tx) => tx.school.update({ where: { id: schoolId }, data: { logo_key: key } }));
  }

  async remove(schoolId: string) {
    await this.prisma.withSchool(schoolId, (tx) => tx.school.update({ where: { id: schoolId }, data: { logo_key: null } }));
  }
}
