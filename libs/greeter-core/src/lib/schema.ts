import { z } from 'zod';

export const MAX_TEXT_LENGTH = 100;
export const MAX_REPEAT = 10;

const text = z.string().trim().min(1).max(MAX_TEXT_LENGTH);
const repeat = z.number().int().min(1).max(MAX_REPEAT);

/** Event payload. Every field is optional; unknown fields are rejected. No type coercion. */
export const GreetingInputSchema = z.strictObject({
  name: text.optional(),
  greeting: text.optional(),
  repeat: repeat.optional(),
  uppercase: z.boolean().optional(),
});

/** Environment defaults. Values arrive as strings, so numbers and booleans are coerced. */
export const EnvDefaultsSchema = z.object({
  GREETER_DEFAULT_NAME: text.optional(),
  GREETER_DEFAULT_GREETING: text.optional(),
  GREETER_DEFAULT_REPEAT: z.coerce.number().int().min(1).max(MAX_REPEAT).optional(),
  GREETER_DEFAULT_UPPERCASE: z.stringbool().optional(),
});

export type GreetingInput = z.output<typeof GreetingInputSchema>;
export type EnvDefaults = z.output<typeof EnvDefaultsSchema>;
export type EnvDefaultKey = keyof EnvDefaults;

export const ENV_DEFAULT_KEYS = Object.keys(EnvDefaultsSchema.shape) as EnvDefaultKey[];

/** Fully resolved configuration used to build a greeting. */
export interface GreeterConfig {
  readonly name: string;
  readonly greeting: string;
  readonly repeat: number;
  readonly uppercase: boolean;
}

export const BUILT_IN_DEFAULTS: GreeterConfig = {
  name: 'World',
  greeting: 'Hello',
  repeat: 1,
  uppercase: false,
};
