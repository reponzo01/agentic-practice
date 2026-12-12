import { describe, expect, it } from 'vitest';
import { renderTemplate, templateVariables, UnsupportedTemplateError } from './render-template.js';

describe('templateVariables', () => {
  it('returns unique, sorted variable names', () => {
    expect(templateVariables('${b} ${a} ${ b }')).toEqual(['a', 'b']);
  });

  it('returns an empty list when there are no placeholders', () => {
    expect(templateVariables('{"a": "{% $states.input %}"}')).toEqual([]);
  });

  it('rejects expressions', () => {
    expect(() => templateVariables('${upper(a)}')).toThrow(UnsupportedTemplateError);
  });
});

describe('renderTemplate', () => {
  it('replaces placeholders', () => {
    expect(renderTemplate('x=${a}, y=${ a }', { a: '1' })).toBe('x=1, y=1');
  });

  it('leaves JSONata expressions and bare $ alone', () => {
    const template = '"{% $states.input %}" $a';
    expect(renderTemplate(template, {})).toBe(template);
  });

  it('throws on a missing variable', () => {
    expect(() => renderTemplate('${a}', {})).toThrow('Missing template variable: a');
  });

  it('rejects directives', () => {
    expect(() => renderTemplate('%{ if a }x%{ endif }', { a: '1' })).toThrow(
      UnsupportedTemplateError,
    );
  });

  it('rejects escaped interpolation', () => {
    expect(() => renderTemplate('$${a}', { a: '1' })).toThrow(UnsupportedTemplateError);
  });
});
