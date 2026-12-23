import { ArrayMaxSize, ArrayMinSize, IsArray, IsString, IsUUID, MaxLength, MinLength } from 'class-validator';

export class LoginDto {
  @IsString() @MaxLength(32) phone!: string;
  @IsString() @MaxLength(200) password!: string;
}
export class RefreshDto {
  @IsString() @MaxLength(200) refresh_token!: string;
}
export class RedeemDto {
  @IsString() @MaxLength(20) code!: string;
  @IsString() @MaxLength(32) phone!: string;
  @IsString() @MinLength(8) @MaxLength(200) password!: string;
  @IsString() @MinLength(2) @MaxLength(120) display_name!: string;
}
export class CreateLinkCodeDto {
  @IsString() @MaxLength(32) guardian_phone!: string;
  @IsArray() @ArrayMinSize(1) @ArrayMaxSize(20) @IsUUID('all', { each: true }) student_ids!: string[];
}
export class PushTokenDto {
  @IsString() @MinLength(1) @MaxLength(4096) token!: string;
  @IsString() @MinLength(1) @MaxLength(200) device_id!: string;
}
export class SetupCodeRedeemDto {
  @IsString() @MaxLength(20) code!: string;
  @IsString() @MaxLength(32) phone!: string;
  @IsString() @MinLength(8) @MaxLength(200) password!: string;
}
