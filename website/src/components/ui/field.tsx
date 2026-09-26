import clsx from "clsx";

type Props = React.InputHTMLAttributes<HTMLInputElement> & { label: string; error?: string | null };

export function Field({ label, error, className, id, ...rest }: Props) {
  const inputId = id ?? rest.name;
  return (
    <label htmlFor={inputId} className="block">
      <span className="mb-1.5 block text-sm font-medium text-fg">{label}</span>
      <input
        id={inputId}
        className={clsx(
          "h-11 w-full rounded-xl border bg-surface px-3.5 text-sm text-fg outline-none transition-[border-color,box-shadow] placeholder:text-muted/70",
          "focus:border-primary focus:shadow-[0_0_0_3px_color-mix(in_srgb,var(--primary)_18%,transparent)]",
          error ? "border-danger" : "border-line",
          className,
        )}
        aria-invalid={error ? true : undefined}
        {...rest}
      />
      {error ? <span className="mt-1 block text-xs text-danger">{error}</span> : null}
    </label>
  );
}
