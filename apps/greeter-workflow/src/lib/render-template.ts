/**
 * Test-side stand-in for Terraform's templatefile(), limited to what the ASL
 * templates may use: plain `${identifier}` interpolation. Anything else
 * (directives, escapes, expressions) is rejected, so a template that renders
 * here renders the same way in Terraform.
 */

const INTERPOLATION = /\$\{([^}]*)\}/g;
const IDENTIFIER = /^[A-Za-z_][A-Za-z0-9_]*$/;

export class UnsupportedTemplateError extends Error {
  override readonly name = 'UnsupportedTemplateError';
}

/** Names of the variables the template interpolates, sorted and unique. */
export function templateVariables(template: string): string[] {
  assertSupported(template);
  const names = new Set<string>();
  for (const match of template.matchAll(INTERPOLATION)) {
    names.add(identifierOf(match[1]));
  }
  return [...names].sort();
}

/** Replaces each `${name}` with `vars[name]`. Throws if a variable is missing. */
export function renderTemplate(template: string, vars: Readonly<Record<string, string>>): string {
  assertSupported(template);
  return template.replace(INTERPOLATION, (_match, inner: string) => {
    const name = identifierOf(inner);
    const value = vars[name];
    if (value === undefined) {
      throw new UnsupportedTemplateError(`Missing template variable: ${name}`);
    }
    return value;
  });
}

function assertSupported(template: string): void {
  if (template.includes('%{')) {
    throw new UnsupportedTemplateError('Template directives (%{...}) are not supported');
  }
  if (template.includes('$${')) {
    throw new UnsupportedTemplateError('Escaped interpolation ($${...}) is not supported');
  }
}

function identifierOf(inner: string | undefined): string {
  const name = (inner ?? '').trim();
  if (!IDENTIFIER.test(name)) {
    throw new UnsupportedTemplateError(
      `Only plain variable interpolation is supported, got: \${${name}}`,
    );
  }
  return name;
}
