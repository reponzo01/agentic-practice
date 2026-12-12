# greeter-workflow

Step Functions definition (ASL, JSONata) for the greeter state machine. It has no build output: Terraform loads `src/greeter.asl.json` with `templatefile()` in `infra/envs/dev`, passing `greeter_function_arn`.

- Execution input is the greeter event (`{ name?, greeting?, repeat?, uppercase? }`), passed to the Lambda unchanged.
- Lambda service errors are retried (3 attempts, exponential backoff with jitter).
- `InvalidGreetingInputError` goes to the `InvalidInput` Fail state; any other error goes to `GreetingFailed`.

Tests (`pnpm nx test @agentic-practice/greeter-workflow`) render the template like `templatefile()`, validate it with `asl-validator`, and check the Retry/Catch wiring against the error names exported by `@agentic-practice/greeter-core`.

The template may use only plain `${name}` interpolation; `src/lib/render-template.ts` rejects anything else so the test render matches Terraform's.
