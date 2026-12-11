import { IsString, Length, Matches } from 'class-validator';

export class BookingIdParamDto {
  @Matches(/^[A-Za-z0-9]{1,10}$/, { message: 'id must be a booking ID such as BK00505' })
  id!: string;
}

export class AdminCancelBookingDto {
  @IsString()
  @Length(1, 40)
  reason!: string;
}
