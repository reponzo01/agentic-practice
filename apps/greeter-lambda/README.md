# greeter-lambda

Thin Lambda handler around [`@agentic-practice/greeter-core`](../../libs/greeter-core).

## Contract

Event (all fields optional, unknown fields rejected):

| Field       | Type    | Rule                      |
| ----------- | ------- | ------------------------- |
| `name`      | string  | trimmed, 1–100 characters |
| `greeting`  | string  | trimmed, 1–100 characters |
| `repeat`    | integer | 1–10                      |
| `uppercase` | boolean |                           |

Precedence per field: event > env > built-in default.

| Env variable                | Built-in default |
| --------------------------- | ---------------- |
| `GREETER_DEFAULT_NAME`      | `World`          |
| `GREETER_DEFAULT_GREETING`  | `Hello`          |
| `GREETER_DEFAULT_REPEAT`    | `1`              |
| `GREETER_DEFAULT_UPPERCASE` | `false`          |

Result: `{ message, greetings, config }`.
Errors (thrown, match on `name`): `InvalidGreetingInputError` (bad event), `InvalidGreeterConfigError` (bad env).

## Build

`pnpm nx build @agentic-practice/greeter-lambda` writes `apps/greeter-lambda/dist/handler.mjs` (ESM, Node 24, minified, with source map). Lambda handler setting: `handler.handler`. Set `NODE_OPTIONS=--enable-source-maps` for readable stack traces.
