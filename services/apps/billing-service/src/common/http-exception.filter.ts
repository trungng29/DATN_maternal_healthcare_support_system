import {
  ArgumentsHost,
  Catch,
  ExceptionFilter,
  HttpException,
  HttpStatus,
  Logger,
} from '@nestjs/common';
import type { Response } from 'express';
import { randomUUID } from 'node:crypto';
import { BillingDomainException } from './domain.exception';
@Catch()
export class BillingExceptionFilter implements ExceptionFilter {
  private readonly logger = new Logger(BillingExceptionFilter.name);

  catch(error: unknown, host: ArgumentsHost): void {
    const response = host.switchToHttp().getResponse<Response>();
    const request = host.switchToHttp().getRequest<{
      method?: string;
      originalUrl?: string;
      url?: string;
    }>();
    const requestId = randomUUID();
    const status =
      error instanceof HttpException
        ? error.getStatus()
        : HttpStatus.INTERNAL_SERVER_ERROR;
    if (status >= HttpStatus.INTERNAL_SERVER_ERROR) {
      const err = error instanceof Error ? error : new Error(String(error));
      this.logger.error(
        `${request.method ?? 'HTTP'} ${request.originalUrl ?? request.url ?? ''} failed (${requestId}): ${err.message}`,
        err.stack,
      );
    }
    const code =
      error instanceof BillingDomainException
        ? error.code
        : status === 400
          ? 'VALIDATION_FAILED'
          : status === 401
            ? 'UNAUTHENTICATED'
            : status === 403
              ? 'FORBIDDEN'
              : status === 404
                ? 'RESOURCE_NOT_FOUND'
                : status === 409
                  ? 'RESOURCE_CONFLICT'
                  : status === 422
                    ? 'BUSINESS_RULE_VIOLATION'
                    : status === 503
                      ? 'DEPENDENCY_UNAVAILABLE'
                      : 'INTERNAL_ERROR';
    const message =
      error instanceof Error ? error.message : 'Internal server error';
    response.status(status).json({
      error: {
        code,
        message: status === 500 ? 'Internal server error' : message,
        requestId,
        ...(error instanceof BillingDomainException && error.details
          ? { details: error.details }
          : {}),
      },
    });
  }
}
