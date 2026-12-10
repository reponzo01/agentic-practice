import {
  greet,
  InvalidGreeterConfigError,
  InvalidGreetingInputError,
  resolveConfig,
  type GreetingResult,
} from '@agentic-practice/greeter-core';

/**
 * Greeter Lambda. Event fields override GREETER_DEFAULT_* env values, which override
 * built-in defaults. Validation errors are rethrown unchanged so callers (e.g. Step
 * Functions) can match on the error name.
 *
 * Logs are plain objects; Lambda's JSON log format adds the timestamp, level and requestId.
 * Never log the event or the name: they are user input.
 */
export const handler = async (event: unknown): Promise<GreetingResult> => {
  try {
    const config = resolveConfig(event, process.env);
    const result = greet(config);
    console.info({
      msg: 'greeting.created',
      repeat: config.repeat,
      uppercase: config.uppercase,
      nameLength: config.name.length,
    });
    return result;
  } catch (error) {
    if (error instanceof InvalidGreetingInputError) {
      console.warn({ msg: 'greeting.invalid_input', issues: error.issues });
    } else if (error instanceof InvalidGreeterConfigError) {
      console.error({ msg: 'greeting.invalid_config', issues: error.issues });
    } else {
      console.error({
        msg: 'greeting.failed',
        errorName: error instanceof Error ? error.name : typeof error,
      });
    }
    throw error;
  }
};
