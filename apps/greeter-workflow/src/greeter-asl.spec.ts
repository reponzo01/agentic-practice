import { readFileSync } from 'node:fs';
import { InvalidGreetingInputError } from '@agentic-practice/greeter-core';
import validator from 'asl-validator';
import { describe, expect, it } from 'vitest';
import { z } from 'zod';
import { renderTemplate, templateVariables } from './lib/render-template.js';

const TEMPLATE = readFileSync(new URL('./greeter.asl.json', import.meta.url), 'utf8');
const FAKE_ARN = 'arn:aws:lambda:us-east-2:123456789012:function:agentic-practice-test-greeter';

const LAMBDA_SERVICE_ERRORS = [
  'Lambda.ServiceException',
  'Lambda.AWSLambdaException',
  'Lambda.SdkClientException',
  'Lambda.TooManyRequestsException',
];

// Only the fields these tests assert on; asl-validator checks the full schema.
const RetrierSchema = z.object({
  ErrorEquals: z.array(z.string()).min(1),
  MaxAttempts: z.number().int(),
  IntervalSeconds: z.number().int(),
  BackoffRate: z.number(),
});
const CatcherSchema = z.object({ ErrorEquals: z.array(z.string()).min(1), Next: z.string() });
const StateSchema = z.object({
  Type: z.string(),
  Resource: z.string().optional(),
  Arguments: z.record(z.string(), z.unknown()).optional(),
  Next: z.string().optional(),
  End: z.boolean().optional(),
  TimeoutSeconds: z.number().int().optional(),
  Retry: z.array(RetrierSchema).optional(),
  Catch: z.array(CatcherSchema).optional(),
});
const DefinitionSchema = z.object({
  QueryLanguage: z.literal('JSONata'),
  StartAt: z.string(),
  States: z.record(z.string(), StateSchema),
});
type State = z.output<typeof StateSchema>;

function render(): unknown {
  return JSON.parse(renderTemplate(TEMPLATE, { greeter_function_arn: FAKE_ARN }));
}

const definition = DefinitionSchema.parse(render());

function state(name: string): State {
  const found = definition.States[name];
  if (found === undefined) throw new Error(`No state named ${name}`);
  return found;
}

const greet = state(definition.StartAt);

describe('greeter.asl.json', () => {
  it('uses greeter_function_arn as its only template variable', () => {
    expect(templateVariables(TEMPLATE)).toEqual(['greeter_function_arn']);
  });

  it('is a valid state machine definition', () => {
    const result = validator(render());
    expect(result.errorsText()).toBe('');
    expect(result.isValid).toBe(true);
  });

  it('only transitions to states that exist', () => {
    const targets = [
      definition.StartAt,
      ...Object.values(definition.States).flatMap((s) => [
        ...(s.Next === undefined ? [] : [s.Next]),
        ...(s.Catch ?? []).map((c) => c.Next),
      ]),
    ];
    for (const target of targets) {
      expect(Object.keys(definition.States)).toContain(target);
    }
  });

  it('invokes the greeter Lambda with the execution input and a timeout', () => {
    expect(greet.Type).toBe('Task');
    expect(greet.Resource).toBe('arn:aws:states:::lambda:invoke');
    expect(greet.Arguments).toEqual({ FunctionName: FAKE_ARN, Payload: '{% $states.input %}' });
    expect(greet.TimeoutSeconds).toBeGreaterThan(0);
    expect(greet.End).toBe(true);
  });

  it('retries only Lambda service errors, a bounded number of times', () => {
    const retry = greet.Retry ?? [];
    expect(retry).toHaveLength(1);
    const [retrier] = retry;
    expect(retrier?.ErrorEquals).toEqual(LAMBDA_SERVICE_ERRORS);
    expect(retrier?.MaxAttempts).toBeGreaterThan(0);
    expect(retrier?.MaxAttempts).toBeLessThanOrEqual(5);
  });

  it('catches invalid input first and everything else last, both into Fail states', () => {
    const inputErrorName = new InvalidGreetingInputError([]).name;
    const catchers = greet.Catch ?? [];
    expect(catchers.map((c) => c.ErrorEquals)).toEqual([[inputErrorName], ['States.ALL']]);
    for (const catcher of catchers) {
      expect(state(catcher.Next).Type).toBe('Fail');
    }
  });
});
