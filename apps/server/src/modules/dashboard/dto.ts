import { IsIn, IsOptional, IsUUID } from 'class-validator';

export class DashboardQuery {
  @IsOptional() @IsIn(['7d', '30d']) range?: '7d' | '30d';
  @IsOptional() @IsUUID() halaqa_id?: string;
}
