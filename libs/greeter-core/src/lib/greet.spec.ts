import { describe, expect, it } from 'vitest';
import { greet } from './greet.js';
import { BUILT_IN_DEFAULTS } from './schema.js';

describe('greet', () => {
  it('builds a single greeting from the defaults', () => {
    expect(greet(BUILT_IN_DEFAULTS)).toEqual({
      message: 'Hello, World!',
      greetings: ['Hello, World!'],
      config: BUILT_IN_DEFAULTS,
    });
  });

  it('repeats the greeting and joins the message with newlines', () => {
    const result = greet({ name: 'Ada', greeting: 'Hi', repeat: 3, uppercase: false });
    expect(result.greetings).toEqual(['Hi, Ada!', 'Hi, Ada!', 'Hi, Ada!']);
    expect(result.message).toBe(result.greetings.join('\n'));
  });

  it('upper-cases the whole greeting when requested', () => {
    const result = greet({ ...BUILT_IN_DEFAULTS, uppercase: true });
    expect(result.message).toBe('HELLO, WORLD!');
  });

  it('echoes the config it used', () => {
    const config = { name: 'Ada', greeting: 'Hi', repeat: 2, uppercase: true };
    expect(greet(config).config).toEqual(config);
  });
});
