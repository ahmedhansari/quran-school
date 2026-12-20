import { Type } from 'class-transformer';
import { IsBoolean, IsDateString, IsIn, IsInt, IsOptional, IsString, IsUUID, Max, MaxLength, Min, MinLength } from 'class-validator';

export class CreateStudentDto {
  @IsString() @MinLength(2) @MaxLength(160) full_name!: string;
  @IsIn(['m', 'f']) gender!: 'm' | 'f';
  @IsOptional() @IsDateString() birth_date?: string;
}
export class UpdateStudentDto {
  @IsOptional() @IsString() @MinLength(2) @MaxLength(160) full_name?: string;
  @IsOptional() @IsIn(['m', 'f']) gender?: 'm' | 'f';
  @IsOptional() @IsDateString() birth_date?: string;
  @IsOptional() @IsIn(['active', 'graduated', 'transferred', 'left']) status?: 'active' | 'graduated' | 'transferred' | 'left';
}
export class ListStudentsQuery {
  @IsOptional() @IsUUID() halaqa_id?: string;
  @IsOptional() @IsString() @MaxLength(100) q?: string;
  @IsOptional() @Type(() => Number) @IsInt() @Min(1) page?: number;
  @IsOptional() @Type(() => Number) @IsInt() @Min(1) @Max(100) page_size?: number;
}

export class CreateStaffDto {
  @IsString() @MaxLength(32) phone!: string;
  @IsString() @MinLength(2) @MaxLength(120) display_name!: string;
  @IsIn(['teacher', 'supervisor']) role!: 'teacher' | 'supervisor';
}
export class LinkGuardianDto {
  @IsString() @MaxLength(32) phone!: string;
  @IsString() @MinLength(2) @MaxLength(120) display_name!: string;
  @IsIn(['father', 'mother', 'other']) relation!: 'father' | 'mother' | 'other';
}
export class PhotoConsentDto {
  @IsBoolean() consent!: boolean;
}
