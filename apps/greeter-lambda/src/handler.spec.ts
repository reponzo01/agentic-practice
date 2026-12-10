import { afterEach, beforeEach, describe, expect, it, vi, type MockInstance } from 'vitest';
import { handler } from './handler.js';

describe('greeter handler', () => {
  let info: MockInstance;
  let warn: MockInstance;
  let error: MockInstance;

  beforeEach(() => {
    for (const key of [
      'GREETER_DEFAULT_NAME',
      'GREETER_DEFAULT_GREETING',
      'GREETER_DEFAULT_REPEAT',
      'GREETER_DEFAULT_UPPERCASE',
    ]) {
      vi.stubEnv(key, '');
    }
    info = vi.spyOn(console, 'info').mockImplementation(() => undefined);
    warn = vi.spyOn(console, 'warn').mockImplementation(() => undefined);
    error = vi.spyOn(console, 'error').mockImplementation(() => undefined);
  });

  afterEach(() => {
    vi.unstubAllEnvs();
    vi.restoreAllMocks();
  });

  const loggedText = () =>
    JSON.stringify([...info.mock.calls, ...warn.mock.calls, ...error.mock.calls]);

  it('returns a typed greeting for a valid event', async () => {
    const result = await handler({ name: 'Ada', repeat: 2, uppercase: true });
    expect(result).toEqual({
      message: 'HELLO, ADA!\nHELLO, ADA!',
      greetings: ['HELLO, ADA!', 'HELLO, ADA!'],
      config: { name: 'Ada', greeting: 'Hello', repeat: 2, uppercase: true },
    });
  });

  it('falls back to GREETER_DEFAULT_* env values', async () => {
    vi.stubEnv('GREETER_DEFAULT_NAME', 'Grace');
    vi.stubEnv('GREETER_DEFAULT_GREETING', 'Hi');
    const result = await handler({});
    expect(result.message).toBe('Hi, Grace!');
  });

  it('rethrows InvalidGreetingInputError for a bad event and logs a warning', async () => {
    await expect(handler({ repeat: 0 })).rejects.toMatchObject({
      name: 'InvalidGreetingInputError',
    });
    expect(warn).toHaveBeenCalledWith(expect.objectContaining({ msg: 'greeting.invalid_input' }));
  });

  it('rethrows InvalidGreeterConfigError for a bad env value and logs an error', async () => {
    vi.stubEnv('GREETER_DEFAULT_REPEAT', 'abc');
    await expect(handler({})).rejects.toMatchObject({ name: 'InvalidGreeterConfigError' });
    expect(error).toHaveBeenCalledWith(expect.objectContaining({ msg: 'greeting.invalid_config' }));
  });

  it('never logs the name', async () => {
    const name = 'Zebediah-Secret';
    await handler({ name });
    await expect(handler({ name, repeat: 0 })).rejects.toThrow();
    expect(loggedText()).not.toContain(name);
  });
});
