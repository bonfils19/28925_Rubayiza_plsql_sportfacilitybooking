import { Injectable, OnModuleDestroy, OnModuleInit } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import oracledb from 'oracledb';

// Module names recorded by Oracle for each call (V$SESSION.MODULE and the audit log).
export type DbModule = 'ssfms-api' | 'ssfms-web' | 'ssfms-admin';

@Injectable()
export class OracleService implements OnModuleInit, OnModuleDestroy {
  private pool?: oracledb.Pool;

  constructor(private readonly config: ConfigService) {}

  async onModuleInit(): Promise<void> {
    // The schema name cannot be a bind variable, so it must match a strict pattern.
    const schema = this.config.getOrThrow<string>('ORACLE_SCHEMA').toUpperCase();
    if (!/^[A-Z][A-Z0-9_]{0,29}$/.test(schema)) {
      throw new Error('ORACLE_SCHEMA is not a valid schema name');
    }

    this.pool = await oracledb.createPool({
      user: this.config.getOrThrow<string>('ORACLE_USER'),
      password: this.config.getOrThrow<string>('ORACLE_PASSWORD'),
      connectString: this.config.getOrThrow<string>('ORACLE_CONNECT_STRING'),
      poolMin: 1,
      poolMax: 5,
      poolIncrement: 1,
      // Runs once per new session: unqualified names resolve to the owner's objects.
      sessionCallback: (conn: oracledb.Connection, _tag: string, done: (error?: oracledb.DBError) => void) => {
        conn.execute(`ALTER SESSION SET CURRENT_SCHEMA = ${schema}`).then(
          () => done(),
          (error: oracledb.DBError) => done(error),
        );
      },
    });
  }

  async onModuleDestroy(): Promise<void> {
    await this.pool?.close(10);
  }

  isPoolOpen(): boolean {
    return this.pool?.status === oracledb.POOL_STATUS_OPEN;
  }

  // Gets a connection, tags it with the module name, runs fn and always releases it.
  // Closing a connection rolls back anything that was not committed.
  async withConnection<T>(module: DbModule, fn: (conn: oracledb.Connection) => Promise<T>): Promise<T> {
    if (!this.pool) throw new Error('Database pool is not ready');
    const conn = await this.pool.getConnection();
    try {
      conn.module = module;
      return await fn(conn);
    } finally {
      await conn.close();
    }
  }

  async query<T>(conn: oracledb.Connection, sql: string, binds: oracledb.BindParameters = {}): Promise<T[]> {
    const result = await conn.execute<T>(sql, binds, { outFormat: oracledb.OUT_FORMAT_OBJECT });
    return result.rows ?? [];
  }

  async queryOne<T>(conn: oracledb.Connection, sql: string, binds: oracledb.BindParameters = {}): Promise<T | undefined> {
    const rows = await this.query<T>(conn, sql, binds);
    return rows[0];
  }

  async execute<T = unknown>(
    conn: oracledb.Connection,
    sql: string,
    binds: oracledb.BindParameters = {},
  ): Promise<oracledb.Result<T>> {
    return conn.execute<T>(sql, binds, { outFormat: oracledb.OUT_FORMAT_OBJECT });
  }

  // Runs a PL/SQL block whose :cursor bind is a SYS_REFCURSOR and returns up to maxRows rows.
  // Cursor columns cannot be aliased in the caller, so keys come back in upper case.
  async queryCursor<T>(
    conn: oracledb.Connection,
    plsql: string,
    binds: Record<string, oracledb.BindParameter | string | number | null> = {},
    maxRows = 500,
  ): Promise<T[]> {
    const result = await conn.execute<unknown>(
      plsql,
      { ...binds, cursor: { dir: oracledb.BIND_OUT, type: oracledb.CURSOR } },
      { outFormat: oracledb.OUT_FORMAT_OBJECT },
    );
    const cursor = (result.outBinds as { cursor: oracledb.ResultSet<T> }).cursor;
    try {
      return await cursor.getRows(maxRows);
    } finally {
      await cursor.close();
    }
  }

  async commit(conn: oracledb.Connection): Promise<void> {
    await conn.commit();
  }
}
