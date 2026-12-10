import { InvalidGreeterConfigError, InvalidGreetingInputError, toIssues } from './errors.js';
import {
  BUILT_IN_DEFAULTS,
  ENV_DEFAULT_KEYS,
  EnvDefaultsSchema,
  GreetingInputSchema,
  type GreeterConfig,
} from './schema.js';

export type Env = Readonly<Record<string, string | undefined>>;

/** Picks the GREETER_DEFAULT_* variables; blank values count as unset. */
function pickEnvDefaults(env: Env): Record<string, string | undefined> {
  const picked: Record<string, string | undefined> = {};
  for (const key of ENV_DEFAULT_KEYS) {
    const value = env[key];
    picked[key] = value === undefined || value.trim() === '' ? undefined : value;
  }
  return picked;
}

/**
 * Resolves the greeter config. Precedence per field: event > env > built-in default.
 * Throws InvalidGreeterConfigError for bad env values and InvalidGreetingInputError for a bad event.
 */
export function resolveConfig(event: unknown, env: Env): GreeterConfig {
  const envResult = EnvDefaultsSchema.safeParse(pickEnvDefaults(env));
  if (!envResult.success) {
    throw new InvalidGreeterConfigError(toIssues(envResult.error));
  }

  const inputResult = GreetingInputSchema.safeParse(event);
  if (!inputResult.success) {
    throw new InvalidGreetingInputError(toIssues(inputResult.error));
  }

  const fromEnv = envResult.data;
  const fromEvent = inputResult.data;
  return {
    name: fromEvent.name ?? fromEnv.GREETER_DEFAULT_NAME ?? BUILT_IN_DEFAULTS.name,
    greeting: fromEvent.greeting ?? fromEnv.GREETER_DEFAULT_GREETING ?? BUILT_IN_DEFAULTS.greeting,
    repeat: fromEvent.repeat ?? fromEnv.GREETER_DEFAULT_REPEAT ?? BUILT_IN_DEFAULTS.repeat,
    uppercase:
      fromEvent.uppercase ?? fromEnv.GREETER_DEFAULT_UPPERCASE ?? BUILT_IN_DEFAULTS.uppercase,
  };
}
