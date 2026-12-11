import { IsString, Length, Matches } from 'class-validator';

export class AvailabilityQueryDto {
  @IsString()
  @Length(1, 10)
  courtId!: string;

  @Matches(/^\d{4}-\d{2}-\d{2}$/, { message: 'date must be YYYY-MM-DD' })
  date!: string;
}
