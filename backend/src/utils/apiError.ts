export class ApiError extends Error {
  constructor(
    message: string,
    public readonly statusCode: number,
    public readonly code: string,
  ) {
    super(message);
    this.name = "ApiError";
  }
}

export interface ApiErrorPayload {
  error: {
    code: string;
    message: string;
  };
  message: string;
  requestId?: string;
}

export function createApiErrorPayload(
  code: string,
  message: string,
  requestId?: string,
): ApiErrorPayload {
  return {
    error: {
      code,
      message,
    },
    message,
    requestId,
  };
}
