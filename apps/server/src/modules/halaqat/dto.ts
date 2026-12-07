import { IsBoolean, IsIn, IsInt, IsOptional, IsString, IsUUID, Max, MaxLength, Min, MinLength } from 'class-validator';

export class CreateSectionDto {
  @IsString() @MinLength(2) @MaxLength(80) name!: string;
  @IsIn(['m', 'f']) gender!: 'm' | 'f';
  @IsOptional() @IsString() @MaxLength(120) location?: string;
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
}
export class AddTeacherDto {
  @IsUUID() user_id!: string;
  @IsOptional() @IsBoolean() is_primary?: boolean;
}
export class EnrollDto {
  @IsUUID() student_id!: string;
}
