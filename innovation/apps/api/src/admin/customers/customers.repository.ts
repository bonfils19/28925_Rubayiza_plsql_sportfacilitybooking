import { Injectable } from '@nestjs/common';
import { OracleService } from '../../database/oracle.service';

export interface CustomerCursorRow {
  CUSTOMER_ID: string;
  CUSTOMER_NAME: string;
  AGE_GROUP: string;
  CUSTOMER_TYPE: string;
}

@Injectable()
export class AdminCustomersRepository {
  constructor(private readonly db: OracleService) {}

  // pkg_secure_search binds the search text and whitelists the sort column (Phase VI).
  search(text: string): Promise<CustomerCursorRow[]> {
    return this.db.withConnection('ssfms-admin', (conn) =>
      this.db.queryCursor<CustomerCursorRow>(
        conn,
        `BEGIN :cursor := pkg_secure_search.find_customers(:nameText, 'customer_name'); END;`,
        { nameText: text },
        500,
      ),
    );
  }
}
