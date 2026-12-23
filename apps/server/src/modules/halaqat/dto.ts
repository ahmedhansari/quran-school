import { Type } from 'class-transformer';
import {
  ArrayMaxSize, ArrayUnique, IsArray, IsBoolean, IsIn, IsInt, IsOptional, IsString, IsUUID, Matches, Max, MaxLength, Min, MinLength, ValidateNested,
} from 'class-validator';

export class CreateSectionDto {
  @IsString() @MinLength(2) @MaxLength(80) name!: string;
  @IsIn(['m', 'f']) gender!: 'm' | 'f';
  @IsOptional() @IsString() @MaxLength(120) location?: string;
}
export class SessionDto {
  /** 1 = Monday. */
  @IsInt() @Min(1) @Max(7) day!: number;
  @IsInt() @Min(1) @Max(2) slot!: number;
  @Matches(/^([01]\d|2[0-3]):[0-5]\d$/) start_time!: string;
}
export class CreateHalaqaDto {
  @IsString() @MinLength(2) @MaxLength(120) name!: string;
  @IsOptional() @IsUUID() section_id?: string;
  @IsOptional() @IsString() @MaxLength(60) level?: string;
  @IsOptional() @IsInt() @Min(1) @Max(20) max_students?: number;
}
export class UpdateHalaqaDto {
  @IsOptional() @IsString() @MinLength(2) @MaxLength(120) name?: string;
  @IsOptional() @IsUUID() section_id?: string;
  @IsOptional() @IsString() @MaxLength(60) level?: string;
  @IsOptional() @IsInt() @Min(1) @Max(20) max_students?: number;
  @IsOptional() @IsIn(['active', 'suspended']) status?: 'active' | 'suspended';
  @IsOptional() @IsArray() @ArrayMaxSize(14) @ArrayUnique((s: SessionDto) => `${s.day}-${s.slot}`) @ValidateNested({ each: true }) @Type(() => SessionDto)
  schedule?: SessionDto[];
}
export class AddTeacherDto {
  @IsUUID() user_id!: string;
  @IsOptional() @IsBoolean() is_primary?: boolean;
}
export class EnrollDto {
  @IsUUID() student_id!: string;
}
