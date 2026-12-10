import type { z } from 'zod';

/** A validation problem. Holds the field path and message only, never the rejected value. */
export interface ValidationIssue {
  readonly path: string;
  readonly message: string;
}

export function toIssues(error: z.ZodError): ValidationIssue[] {
  return error.issues.map((issue) => ({
    path: issue.path.length > 0 ? issue.path.map(String).join('.') : '<root>',
    message: issue.message,
  }));
}

function describe(issues: readonly ValidationIssue[]): string {
  return issues.map((issue) => `${issue.path}: ${issue.message}`).join('; ');
}

/** The event payload is invalid. Step Functions can Catch on this name. */
export class InvalidGreetingInputError extends Error {
  override readonly name = 'InvalidGreetingInputError';

  constructor(readonly issues: readonly ValidationIssue[]) {
    super(`Invalid greeting input: ${describe(issues)}`);
  }
}

/** A GREETER_DEFAULT_* environment variable is invalid (a deployment problem). */
export class InvalidGreeterConfigError extends Error {
  override readonly name = 'InvalidGreeterConfigError';

  constructor(readonly issues: readonly ValidationIssue[]) {
    super(`Invalid greeter environment config: ${describe(issues)}`);
  }
}
