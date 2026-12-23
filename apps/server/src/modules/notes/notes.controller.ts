import { Body, Controller, Get, Param, ParseUUIDPipe, Post, Query, Req, Res, StreamableFile, UploadedFile, UseGuards, UseInterceptors } from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import { IsISO8601, IsOptional, IsString, IsUUID, Matches, MaxLength, MinLength } from 'class-validator';
import { Audited } from '../../common/audit/audited.decorator.js';
import { SchoolId } from '../../common/school-scope/school-id.decorator.js';
import { type AuthUser, SchoolScopeGuard } from '../../common/school-scope/school-scope.guard.js';
import { Roles } from '../auth/roles.decorator.js';
import { RolesGuard } from '../auth/roles.guard.js';
import { RequireFeature } from '../feature-flags/require-feature.decorator.js';
import { MAX_AUDIO_BYTES, NotesService } from './notes.service.js';

const UUIDV7 = /^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

export class TextNoteDto {
  @Matches(UUIDV7) id!: string;
  @IsUUID() student_id!: string;
  @IsOptional() @Matches(UUIDV7) recitation_event_id?: string;
  @IsString() @MinLength(1) @MaxLength(500) body!: string;
  @IsISO8601({ strict: true }) recorded_at!: string;
}

type Req_ = { user: AuthUser };
type Upload = { buffer: Buffer; mimetype: string };

@Controller('notes')
@RequireFeature('notes')
@UseGuards(SchoolScopeGuard, RolesGuard)
export class NotesController {
  constructor(private readonly service: NotesService) {}

  /** Idempotent on the id the device generates. */
  @Post()
  @Roles('school_admin', 'teacher')
  @Audited('note.create')
  text(@SchoolId() schoolId: string, @Body() dto: TextNoteDto, @Req() req: Req_) {
    return this.service.addText(schoolId, req.user, dto);
  }

  @Post('audio')
  @Roles('school_admin', 'teacher')
  @UseInterceptors(FileInterceptor('file', { limits: { fileSize: MAX_AUDIO_BYTES, files: 1 } }))
  @Audited('note.create')
  audio(@SchoolId() schoolId: string, @Body() fields: Record<string, string>, @UploadedFile() file: Upload | undefined, @Req() req: Req_) {
    return this.service.addAudio(schoolId, req.user, fields, file);
  }

  @Get()
  @Roles('school_admin', 'teacher', 'supervisor')
  @Audited('note.read')
  list(@SchoolId() schoolId: string, @Query('student_id', ParseUUIDPipe) studentId: string, @Req() req: Req_) {
    return this.service.list(schoolId, req.user, studentId);
  }

  /** The recording is streamed only after the caller's right to it is checked each time: there is no public link. */
  @Get(':id/audio')
  @Roles('school_admin', 'teacher', 'supervisor', 'guardian')
  @Audited('note.audio.read')
  async hear(@SchoolId() schoolId: string, @Param('id', ParseUUIDPipe) id: string, @Req() req: Req_, @Res({ passthrough: true }) res: { setHeader(k: string, v: string): void }) {
    const a = await this.service.audio(schoolId, req.user, id);
    res.setHeader('Content-Type', a.mime);
    res.setHeader('Cache-Control', 'private, no-store');
    res.setHeader('X-Content-Type-Options', 'nosniff');
    return new StreamableFile(a.data);
  }
}

@Controller('guardian')
@RequireFeature('notes')
@UseGuards(SchoolScopeGuard, RolesGuard)
@Roles('guardian')
export class GuardianNotesController {
  constructor(private readonly service: NotesService) {}

  @Get('children/:studentId/notes')
  @Audited('note.read')
  notes(@SchoolId() schoolId: string, @Param('studentId', ParseUUIDPipe) studentId: string, @Req() req: Req_) {
    return this.service.forGuardian(schoolId, req.user, studentId);
  }
}
