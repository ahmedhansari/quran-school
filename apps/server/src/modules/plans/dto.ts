import { IsIn, IsInt, IsNumber, IsOptional, Max, Min } from 'class-validator';

/** The whole plan is sent each time: an amount left out is cleared. */
export class PutPlanDto {
  @IsIn(['forward', 'backward']) direction!: 'forward' | 'backward';
  @IsInt() @Min(1) @Max(114) start_surah!: number;
  @IsInt() @Min(1) @Max(286) start_ayah!: number;
  @IsOptional() @IsInt() @Min(1) @Max(286) daily_new_ayahs?: number | null;
  @IsOptional() @IsInt() @Min(1) @Max(150) daily_new_lines?: number | null;
  @IsOptional() @IsInt() @Min(1) @Max(16) daily_new_thumns?: number | null;
  @IsInt() @Min(0) @Max(604) minor_review_pages!: number;
  @IsNumber({ maxDecimalPlaces: 1 }) @Min(0) @Max(30) major_review_juz!: number;
  /** Set by the teacher: half a hizb (4 thumns) up to the whole mushaf. */
  @IsOptional() @IsInt() @Min(4) @Max(480) major_review_thumns?: number | null;
}
