import { IsIn } from 'class-validator';

export class PutPrefsDto {
  @IsIn(['daily', 'weekly', 'off']) frequency!: 'daily' | 'weekly' | 'off';
}
