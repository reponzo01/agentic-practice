import { describe, expect, it } from 'vitest';
import { resolveConfig, type Env } from './config.js';
import { InvalidGreeterConfigError, InvalidGreetingInputError } from './errors.js';
import { BUILT_IN_DEFAULTS, type GreeterConfig } from './schema.js';

const noEnv: Env = {};

function captureError(fn: () => unknown): unknown {
  try {
    fn();
  } catch (error) {
    return error;
  }
  throw new Error('expected function to throw');
}

describe('resolveConfig: defaults', () => {
  it('uses built-in defaults for an empty event and no env', () => {
    expect(resolveConfig({}, noEnv)).toEqual({
      name: 'World',
      greeting: 'Hello',
      repeat: 1,
      uppercase: false,
    });
  });

  it('uses GREETER_DEFAULT_* env values when the event omits fields', () => {
    const env: Env = {
      GREETER_DEFAULT_NAME: 'Grace',
      GREETER_DEFAULT_GREETING: 'Hi',
      GREETER_DEFAULT_REPEAT: '3',
      GREETER_DEFAULT_UPPERCASE: 'true',
    };
    expect(resolveConfig({}, env)).toEqual({
      name: 'Grace',
      greeting: 'Hi',
      repeat: 3,
      uppercase: true,
    });
  });

  it.each([
    ['true', true],
    ['false', false],
    ['1', true],
    ['0', false],
  ])('parses GREETER_DEFAULT_UPPERCASE=%s as %s', (value, expected) => {
    expect(resolveConfig({}, { GREETER_DEFAULT_UPPERCASE: value }).uppercase).toBe(expected);
  });

  it.each(['', '   '])('treats a blank env value (%j) as unset', (blank) => {
    const env: Env = {
      GREETER_DEFAULT_NAME: blank,
      GREETER_DEFAULT_GREETING: blank,
      GREETER_DEFAULT_REPEAT: blank,
      GREETER_DEFAULT_UPPERCASE: blank,
    };
    expect(resolveConfig({}, env)).toEqual(BUILT_IN_DEFAULTS);
  });

  it('ignores unrelated env variables', () => {
    expect(resolveConfig({}, { PATH: '/usr/bin', AWS_REGION: 'us-east-1' })).toEqual(
      BUILT_IN_DEFAULTS,
    );
  });
});

describe('resolveConfig: overrides', () => {
  const env: Env = {
    GREETER_DEFAULT_NAME: 'Grace',
    GREETER_DEFAULT_GREETING: 'Hi',
    GREETER_DEFAULT_REPEAT: '2',
    GREETER_DEFAULT_UPPERCASE: 'false',
  };

  it.each<[string, Record<string, unknown>, Partial<GreeterConfig>]>([
    ['name', { name: 'Ada' }, { name: 'Ada' }],
    ['greeting', { greeting: 'Howdy' }, { greeting: 'Howdy' }],
    ['repeat', { repeat: 5 }, { repeat: 5 }],
    ['uppercase', { uppercase: true }, { uppercase: true }],
  ])('event %s overrides the env default', (_field, event, expected) => {
    const fromEnvOnly = resolveConfig({}, env);
    expect(resolveConfig(event, env)).toEqual({ ...fromEnvOnly, ...expected });
  });

  it('event overrides both env and built-in defaults for all fields at once', () => {
    const event = { name: 'Ada', greeting: 'Howdy', repeat: 10, uppercase: true };
    expect(resolveConfig(event, env)).toEqual(event);
  });

  it('event uppercase=false overrides env uppercase=true', () => {
    expect(
      resolveConfig({ uppercase: false }, { GREETER_DEFAULT_UPPERCASE: 'true' }).uppercase,
    ).toBe(false);
  });

  it('trims name and greeting', () => {
    const config = resolveConfig({ name: '  Ada  ', greeting: ' Hey ' }, noEnv);
    expect(config.name).toBe('Ada');
    expect(config.greeting).toBe('Hey');
  });

  it('accepts the boundary values', () => {
    expect(resolveConfig({ repeat: 1 }, noEnv).repeat).toBe(1);
    expect(resolveConfig({ repeat: 10 }, noEnv).repeat).toBe(10);
    expect(resolveConfig({ name: 'a'.repeat(100) }, noEnv).name).toHaveLength(100);
  });
});

describe('resolveConfig: invalid event', () => {
  it.each<[string, unknown, string]>([
    ['repeat 0', { repeat: 0 }, 'repeat'],
    ['repeat 11', { repeat: 11 }, 'repeat'],
    ['repeat 1.5', { repeat: 1.5 }, 'repeat'],
    ['repeat as string', { repeat: '3' }, 'repeat'],
    ['empty name', { name: '' }, 'name'],
    ['whitespace name', { name: '   ' }, 'name'],
    ['101-character name', { name: 'a'.repeat(101) }, 'name'],
    ['numeric name', { name: 42 }, 'name'],
    ['empty greeting', { greeting: '' }, 'greeting'],
    ['uppercase as string', { uppercase: 'yes' }, 'uppercase'],
    ['unknown field', { nmae: 'Ada' }, '<root>'],
    ['null event', null, '<root>'],
    ['array event', [], '<root>'],
    ['string event', 'Ada', '<root>'],
  ])('rejects %s', (_case, event, path) => {
    const error = captureError(() => resolveConfig(event, noEnv));
    expect(error).toBeInstanceOf(InvalidGreetingInputError);
    const typed = error as InvalidGreetingInputError;
    expect(typed.name).toBe('InvalidGreetingInputError');
    expect(typed.issues.map((issue) => issue.path)).toContain(path);
  });

  it('does not include the rejected value in the error', () => {
    const secret = 'x'.repeat(101);
    const error = captureError(() => resolveConfig({ name: secret }, noEnv)) as Error;
    expect(error.message).not.toContain(secret);
    expect(JSON.stringify(error)).not.toContain(secret);
  });
});

describe('resolveConfig: invalid env', () => {
  it.each<[string, Env]>([
    ['non-numeric repeat', { GREETER_DEFAULT_REPEAT: 'abc' }],
    ['repeat 0', { GREETER_DEFAULT_REPEAT: '0' }],
    ['repeat 11', { GREETER_DEFAULT_REPEAT: '11' }],
    ['fractional repeat', { GREETER_DEFAULT_REPEAT: '2.5' }],
    ['non-boolean uppercase', { GREETER_DEFAULT_UPPERCASE: 'maybe' }],
    ['101-character name', { GREETER_DEFAULT_NAME: 'a'.repeat(101) }],
  ])('rejects %s', (_case, env) => {
    const error = captureError(() => resolveConfig({}, env));
    expect(error).toBeInstanceOf(InvalidGreeterConfigError);
    expect((error as InvalidGreeterConfigError).name).toBe('InvalidGreeterConfigError');
  });

  it('reports a bad env before looking at the event', () => {
    const error = captureError(() =>
      resolveConfig({ repeat: 0 }, { GREETER_DEFAULT_REPEAT: 'abc' }),
    );
    expect(error).toBeInstanceOf(InvalidGreeterConfigError);
  });
});
