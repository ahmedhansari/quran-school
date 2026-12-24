import { Body, Controller, Get, Param, ParseUUIDPipe, Post, Put, Req, UseGuards } from '@nestjs/common';
import { IsOptional, IsString, IsUUID, Matches, MaxLength, MinLength } from 'class-validator';
import { Audited } from '../../common/audit/audited.decorator.js';
import { SchoolId } from '../../common/school-scope/school-id.decorator.js';
import { type AuthUser, SchoolScopeGuard } from '../../common/school-scope/school-scope.guard.js';
import { Roles } from '../auth/roles.decorator.js';
import { RolesGuard } from '../auth/roles.guard.js';
import { RequireFeature } from '../feature-flags/require-feature.decorator.js';
import { MessagingService } from './messaging.service.js';

export class OpenThreadDto {
  @IsUUID() student_id!: string;
  @IsOptional() @IsUUID() teacher_user_id?: string;
}
export class SendDto {
  @Matches(/^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i) id!: string;
  @IsString() @MinLength(1) @MaxLength(1000) body!: string;
}
export class HoursDto {
  @Matches(/^([01]\d|2[0-3]):[0-5]\d$/) hours_start!: string;
  @Matches(/^([01]\d|2[0-3]):[0-5]\d$/) hours_end!: string;
}
type Req_ = { user: AuthUser };

@Controller('messaging')
@RequireFeature('messaging')
@UseGuards(SchoolScopeGuard, RolesGuard)
export class MessagingController {
  constructor(private readonly service: MessagingService) {}

  @Get('contacts')
  @Roles('guardian')
  contacts(@SchoolId() schoolId: string, @Req() req: Req_) {
    return this.service.contacts(schoolId, req.user);
  }

  /** Only a guardian starts a conversation (FR-052b: no messages between guardians, none with students). */
  @Post('threads')
  @Roles('guardian')
  open(@SchoolId() schoolId: string, @Body() dto: OpenThreadDto, @Req() req: Req_) {
    return this.service.open(schoolId, req.user, dto);
  }

  @Get('threads')
  @Roles('guardian', 'teacher', 'school_admin')
  threads(@SchoolId() schoolId: string, @Req() req: Req_) {
    return this.service.threads(schoolId, req.user);
  }

  @Get('threads/:id/messages')
  @Roles('guardian', 'teacher', 'school_admin')
  messages(@SchoolId() schoolId: string, @Param('id', ParseUUIDPipe) id: string, @Req() req: Req_) {
    return this.service.messages(schoolId, req.user, id);
  }

  @Post('threads/:id/messages')
  @Roles('guardian', 'teacher', 'school_admin')
  send(@SchoolId() schoolId: string, @Param('id', ParseUUIDPipe) id: string, @Body() dto: SendDto, @Req() req: Req_) {
    return this.service.send(schoolId, req.user, id, dto);
  }

  @Post('threads/:id/read')
  @Roles('guardian', 'teacher', 'school_admin')
  read(@SchoolId() schoolId: string, @Param('id', ParseUUIDPipe) id: string, @Req() req: Req_) {
    return this.service.markRead(schoolId, req.user, id);
  }

  /** FR-052 scenario 3: the school may review any conversation; each look is recorded, and both sides are told beforehand. */
  @Get('admin/threads')
  @Roles('school_admin')
  adminThreads(@SchoolId() schoolId: string) {
    return this.service.adminThreads(schoolId);
  }

  @Get('admin/threads/:id/messages')
  @Roles('school_admin')
  @Audited('message.admin_read')
  adminMessages(@SchoolId() schoolId: string, @Param('id', ParseUUIDPipe) id: string) {
    return this.service.adminMessages(schoolId, id);
  }

  @Get('settings')
  @Roles('school_admin')
  settings(@SchoolId() schoolId: string) {
    return this.service.settings(schoolId);
  }

  @Put('settings')
  @Roles('school_admin')
  @Audited('messaging.settings')
  setSettings(@SchoolId() schoolId: string, @Body() dto: HoursDto) {
    return this.service.setSettings(schoolId, dto);
  }
}
