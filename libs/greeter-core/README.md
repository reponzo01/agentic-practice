# greeter-core

Pure greeting logic with no AWS dependencies.

- `resolveConfig(event, env)` validates the event and the `GREETER_DEFAULT_*` env values with zod and merges them (event > env > built-in). It throws `InvalidGreetingInputError` or `InvalidGreeterConfigError`.
- `greet(config)` returns `{ message, greetings, config }`.

Test: `pnpm nx test @agentic-practice/greeter-core`
