import type { ApiErrorResponse } from "@ssfms/shared";

const API_URL = import.meta.env.VITE_API_URL ?? "http://127.0.0.1:3000/api";

export class ApiError extends Error {
  readonly status: number;
  readonly code: string | undefined;

  constructor(status: number, code: string | undefined, message: string) {
    super(message);
    this.status = status;
    this.code = code;
  }
}

export async function api<T>(path: string, body?: unknown): Promise<T> {
  const res = await fetch(API_URL + path, {
    method: body === undefined ? "GET" : "POST",
    headers: body === undefined ? undefined : { "Content-Type": "application/json" },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  const data: unknown = await res.json().catch(() => ({}));
  if (!res.ok) {
    const err = data as Partial<ApiErrorResponse>;
    const message = Array.isArray(err.message) ? err.message.join(". ") : (err.message ?? "The request failed.");
    throw new ApiError(res.status, err.code, message);
  }
  return data as T;
}
