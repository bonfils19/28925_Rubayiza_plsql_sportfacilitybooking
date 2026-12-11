type ClassValue = string | null|undefined;

export const cn = (...values: readonly ClassValue[]): string => {
  return values.filter(Boolean).join(" ");
};
