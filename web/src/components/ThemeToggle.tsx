import { useTheme } from "../lib/theme";

/** One button, two states. Follows the system until it is pressed. */
export function ThemeToggle() {
  const { theme, toggle } = useTheme();
  const dark = theme === "dark";

  const icon =
    "absolute inset-0 m-auto transition-[opacity,transform] duration-500 ease-out-soft";

  return (
    <button
      type="button"
      onClick={toggle}
      aria-label={dark ? "Switch to light mode" : "Switch to dark mode"}
      title={dark ? "Light mode" : "Dark mode"}
      className="relative grid size-10 shrink-0 place-items-center rounded-full border border-rule text-ink transition-colors duration-300 hover:border-ink-2 active:scale-95"
    >
      {/* sun */}
      <svg
        className={icon}
        width="18"
        height="18"
        viewBox="0 0 24 24"
        fill="none"
        stroke="currentColor"
        strokeWidth="1.9"
        strokeLinecap="round"
        style={{
          opacity: dark ? 0 : 1,
          transform: dark ? "rotate(90deg) scale(0.4)" : "rotate(0) scale(1)",
        }}
        aria-hidden="true"
      >
        <circle cx="12" cy="12" r="4" />
        <path d="M12 2.5v2.2M12 19.3v2.2M2.5 12h2.2M19.3 12h2.2M5.3 5.3l1.6 1.6M17.1 17.1l1.6 1.6M18.7 5.3l-1.6 1.6M6.9 17.1l-1.6 1.6" />
      </svg>
      {/* moon */}
      <svg
        className={icon}
        width="18"
        height="18"
        viewBox="0 0 24 24"
        fill="none"
        stroke="currentColor"
        strokeWidth="1.9"
        strokeLinecap="round"
        strokeLinejoin="round"
        style={{
          opacity: dark ? 1 : 0,
          transform: dark ? "rotate(0) scale(1)" : "rotate(-90deg) scale(0.4)",
        }}
        aria-hidden="true"
      >
        <path d="M20.5 14.2A8.6 8.6 0 1 1 9.8 3.5a7 7 0 0 0 10.7 10.7Z" />
      </svg>
    </button>
  );
}
