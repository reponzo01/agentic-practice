// asl-validator 4.x ships no type definitions. This covers the part we use.
declare module 'asl-validator' {
  interface AslValidationError {
    readonly 'Error code': string;
    readonly Message: string;
  }

  interface AslValidationResult {
    readonly isValid: boolean;
    readonly errors: readonly AslValidationError[];
    errorsText(separator?: string): string;
  }

  interface AslValidatorOptions {
    readonly checkPaths?: boolean;
    readonly checkArn?: boolean;
  }

  function validator(definition: unknown, options?: AslValidatorOptions): AslValidationResult;

  export default validator;
}
