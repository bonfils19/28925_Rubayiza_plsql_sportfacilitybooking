import { Matches } from 'class-validator';

export class CheckInDto {
  @Matches(/^\s*RBG-TICKET:[A-Za-z0-9]{1,10}:[A-Za-z0-9]{1,10}\s*$/, {
    message: 'This is not an RBG Sports Booking ticket.',
  })
  code!: string;
}
