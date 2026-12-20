import { Type } from 'class-transformer';
import {
  ArrayMaxSize, ArrayMinSize, ArrayUnique, IsArray, IsInt, IsOptional, IsString, IsUUID, Max, MaxLength, Min, MinLength, ValidateNested,
} from 'class-validator';

export class SchoolAdminDto {
  @IsString() @MaxLength(32) phone!: string;
  @IsString() @MinLength(2) @MaxLength(120) display_name!: string;
}
export class CreateSchoolDto {
  @IsString() @MinLength(2) @MaxLength(120) name!: string;
  @IsOptional() @IsUUID() organization_id?: string;
  /** Mushaf edition code; defaults to Qalun. Locked after the first recitation (T075). */
  @IsOptional() @IsString() @MaxLength(40) mushaf_edition?: string;
  @ValidateNested() @Type(() => SchoolAdminDto) admin!: SchoolAdminDto;
}
export class UpdateSchoolDto {
  @IsOptional() @IsString() @MinLength(2) @MaxLength(120) name?: string;
  @IsOptional() @IsString() @MaxLength(64) timezone?: string;
  @IsOptional() @IsArray() @ArrayMinSize(1) @ArrayMaxSize(7) @ArrayUnique() @IsInt({ each: true }) @Min(0, { each: true }) @Max(6, { each: true })
  study_days?: number[];
  @IsOptional() @IsInt() @Min(0) @Max(6) weekly_summary_day?: number;
}

export class SetMushafEditionDto {
  @IsString() @MaxLength(40) mushaf_edition!: string;
}
