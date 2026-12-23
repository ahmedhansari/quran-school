import { IsInt, IsISO8601, IsOptional, IsString, IsUUID, Matches, Max, MaxLength, Min } from 'class-validator';

const UUIDV7 = /^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

export class AssignDto {
  @IsUUID() student_id!: string;
  @IsUUID() examiner_user_id!: string;
  @IsOptional() @IsISO8601({ strict: true }) scheduled_for?: string;
}

export class SettingsDto {
  @IsInt() @Min(1) @Max(5) unit_juz!: number;
  @IsInt() @Min(1) @Max(100) pass_mark!: number;
}

export class ResultDto {
  @Matches(UUIDV7) id!: string;
  @IsUUID() student_id!: string;
  @IsOptional() @IsUUID() assignment_id?: string;
  @IsOptional() @Matches(UUIDV7) corrects_result_id?: string;
  @IsInt() @Min(1) @Max(114) from_surah!: number;
  @IsInt() @Min(1) from_ayah!: number;
  @IsInt() @Min(1) @Max(114) to_surah!: number;
  @IsInt() @Min(1) to_ayah!: number;
  @IsInt() @Min(0) @Max(100) score!: number;
  @IsOptional() @IsString() @MaxLength(500) note?: string;
  @IsISO8601({ strict: true }) recorded_at!: string;
  @IsString() @MaxLength(100) device_id!: string;
  @IsString() @MaxLength(30) app_version!: string;
}
