import { IsOptional, IsString, MaxLength } from 'class-validator';

export class CustomerSearchQueryDto {
  @IsOptional()
  @IsString()
  @MaxLength(50)
  q?: string;
}
