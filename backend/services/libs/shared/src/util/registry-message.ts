import { I18nContext } from "nestjs-i18n";

/**
 * Translate a message of ORDA's registry features (i18n/<lang>/registry.json)
 * into the language of the current request (Accept-Language / ?lang=).
 *
 * `english` is the exact English text and is returned unchanged outside a
 * request (no I18nContext) or if the key is missing, so English behaviour is
 * identical to the hard-coded messages this replaces. Placeholders use
 * nestjs-i18n's `{name}` syntax and are filled from `args`.
 */
export const registryMessage = (
  key: string,
  english: string,
  args?: Record<string, string | number>
): string => {
  const fill = (text: string) =>
    text.replace(/\{(\w+)\}/g, (m, name) =>
      args && args[name] !== undefined ? String(args[name]) : m
    );
  const ctx = I18nContext.current();
  if (!ctx) {
    return fill(english);
  }
  const translated = ctx.t(`registry.${key}`, {
    args,
    defaultValue: english,
  }) as unknown;
  return typeof translated === "string" && translated !== `registry.${key}`
    ? fill(translated)
    : fill(english);
};
