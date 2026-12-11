import { ArgumentsHost, Catch, ExceptionFilter, HttpException, Logger } from '@nestjs/common';
import type { ApiErrorResponse } from '@ssfms/shared';
import type { Response } from 'express';

// ORA-20000..20999 are the PL/SQL rule errors (for example ORA-20100 on a weekday):
// the user sees their message. Privilege errors become 403. Anything else is a generic 500.
@Catch()
export class OracleExceptionFilter implements ExceptionFilter {
  private readonly logger = new Logger(OracleExceptionFilter.name);

  catch(exception: unknown, host: ArgumentsHost): void {
    const res = host.switchToHttp().getResponse<Response>();

    if (exception instanceof HttpException) {
      res.status(exception.getStatus()).json(exception.getResponse());
      return;
    }

    const errorNum = (exception as { errorNum?: number }).errorNum;
    const code = errorNum ? `ORA-${String(errorNum).padStart(5, '0')}` : undefined;

    if (errorNum && errorNum >= 20000 && errorNum <= 20999) {
      const firstLine = (exception as Error).message.split('\n')[0];
      const body: ApiErrorResponse = { code, message: firstLine.replace(/^ORA-\d+:\s*/, '') };
      res.status(409).json(body);
      return;
    }

    if (errorNum === 942 || errorNum === 1031) {
      const body: ApiErrorResponse = { code, message: 'The API account is not allowed to do this.' };
      res.status(403).json(body);
      return;
    }

    this.logger.error(exception);
    const body: ApiErrorResponse = { message: 'Internal server error' };
    res.status(500).json(body);
  }
}
