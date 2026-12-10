import type { GreeterConfig } from './schema.js';

export interface GreetingResult {
  /** All greetings joined with newlines. */
  readonly message: string;
  readonly greetings: readonly string[];
  readonly config: GreeterConfig;
}

export function greet(config: GreeterConfig): GreetingResult {
  const base = `${config.greeting}, ${config.name}!`;
  const line = config.uppercase ? base.toUpperCase() : base;
  const greetings = Array.from({ length: config.repeat }, () => line);
  return { message: greetings.join('\n'), greetings, config };
}
