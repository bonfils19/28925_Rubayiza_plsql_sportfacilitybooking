import { IsInt, IsOptional, IsString, Length, Matches } from 'class-validator';

// Basic shape checks only. PL/SQL decides the rest (free slot, opening hours, players, promo
// codes, customer values, and the weekday/holiday rule).
export class CreateBookingDto {
  @IsOptional()
  @IsString()
  @Length(1, 10)
  customerId?: string;

  @IsOptional()
  @IsString()
  @Length(1, 100)
  customerName?: string;

  @IsOptional()
  @IsString()
  @Length(1, 10)
  ageGroup?: string;

  @IsOptional()
  @IsString()
  @Length(1, 20)
  customerType?: string;

  @IsString()
  @Length(1, 10)
  courtId!: string;

  @Matches(/^\d{4}-\d{2}-\d{2}$/, { message: 'date must be YYYY-MM-DD' })
  date!: string;

  @IsInt()
  startHour!: number;

  @IsInt()
  hours!: number;

  @IsInt()
  players!: number;

  @IsString()
  @Length(1, 15)
  paymentMethod!: string;

  @IsOptional()
  @IsString()
  @Length(1, 20)
  promoCode?: string;
}

export class FindCustomerBookingsQueryDto {
  @IsString()
  @Length(1, 10)
  customerId!: string;

  @IsString()
  @Length(1, 100)
  name!: string;
}

export class CancelBookingDto {
  @IsString()
  @Length(1, 100)
  name!: string;

  @IsString()
  @Length(1, 40)
  reason!: string;
}
