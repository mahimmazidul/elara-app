import { useEffect, useRef, useState } from "react";
import { icon } from "../assets";
import { downloadUrl, PRIMARY_BUILD } from "../data/content";
import { ThemeToggle } from "./ThemeToggle";
import { IconDownload } from "./ui";

const LINKS = [
  { href: "#what", label: "What it does" },
  { href: "#modes", label: "When it stops" },
  { href: "#privacy", label: "Privacy" },
  { href: "#questions", label: "Questions" },
  { href: "#install", label: "Install" },
];

export function Nav() {
  const [scrolled, setScrolled] = useState(false);
  const [menuOpen, setMenuOpen] = useState(false);
  const bar = useRef<HTMLDivElement>(null);
  const menuButton = useRef<HTMLButtonElement>(null);
  const menu = useRef<HTMLDivElement>(null);

  useEffect(() => {
    let raf = 0;
    const update = () => {
      cancelAnimationFrame(raf);
      raf = requestAnimationFrame(() => {
        const y = window.scrollY;
        setScrolled(y > 12);
        const max = document.documentElement.scrollHeight - window.innerHeight;
        if (bar.current) {
          bar.current.style.transform = `scaleX(${max > 0 ? Math.min(1, y / max) : 0})`;
        }
      });
    };
    update();
    window.addEventListener("scroll", update, { passive: true });
    window.addEventListener("resize", update);
    return () => {
      cancelAnimationFrame(raf);
      window.removeEventListener("scroll", update);
      window.removeEventListener("resize", update);
    };
  }, []);

  useEffect(() => {
    if (!menuOpen) return;
    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key === "Escape") {
        setMenuOpen(false);
        menuButton.current?.focus();
      }
    };
    const onPointerDown = (event: PointerEvent) => {
      const target = event.target as Node;
      if (
        menu.current &&
        !menu.current.contains(target) &&
        menuButton.current &&
        !menuButton.current.contains(target)
      ) {
        setMenuOpen(false);
      }
    };
    document.addEventListener("keydown", onKeyDown);
    document.addEventListener("pointerdown", onPointerDown);
    return () => {
      document.removeEventListener("keydown", onKeyDown);
      document.removeEventListener("pointerdown", onPointerDown);
    };
  }, [menuOpen]);

  const closeMenu = () => setMenuOpen(false);

  return (
    <header
      className={`fixed inset-x-0 top-0 z-50 border-b transition-[background-color,border-color,backdrop-filter] duration-500 ${
        scrolled || menuOpen
          ? "border-rule bg-paper/80 backdrop-blur-xl"
          : "border-transparent bg-transparent"
      }`}
    >
      <div className="wrap flex h-16 items-center justify-between gap-2 sm:gap-4">
        <a
          href="#top"
          onClick={closeMenu}
          className="flex min-w-0 items-center gap-2.5"
          aria-label="Elara, back to top"
        >
          <img
            src={icon}
            alt=""
            width="30"
            height="30"
            className="size-[30px] shrink-0 rounded-[9px]"
          />
          <span className="display text-[1.4rem] leading-none">Elara</span>
        </a>

        <nav aria-label="Sections" className="hidden items-center gap-1 lg:flex">
          {LINKS.map((l) => (
            <a
              key={l.href}
              href={l.href}
              className="rounded-full px-3.5 py-2 text-[0.92rem] font-medium text-ink-2 transition-colors duration-300 hover:text-ink"
            >
              {l.label}
            </a>
          ))}
        </nav>

        <div className="flex shrink-0 items-center gap-2 sm:gap-2.5">
          <button
            ref={menuButton}
            type="button"
            aria-label={menuOpen ? "Close section menu" : "Open section menu"}
            aria-expanded={menuOpen}
            aria-controls="mobile-section-menu"
            onClick={() => setMenuOpen((open) => !open)}
            className="grid size-10 shrink-0 place-items-center rounded-full border border-rule text-ink transition-colors duration-300 hover:border-ink-2 lg:hidden"
          >
            <svg
              width="19"
              height="19"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              strokeWidth="1.9"
              strokeLinecap="round"
              aria-hidden="true"
            >
              {menuOpen ? (
                <path d="m6 6 12 12M18 6 6 18" />
              ) : (
                <path d="M4 7h16M4 12h16M4 17h16" />
              )}
            </svg>
          </button>
          <ThemeToggle />
          <a
            href={downloadUrl(PRIMARY_BUILD.file)}
            className="btn btn-primary btn-sm nav-download"
            aria-label="Download Elara for Android"
          >
            <IconDownload className="nav-download-icon" />
            <span className="nav-download-label">Download</span>
          </a>
        </div>
      </div>

      {menuOpen && (
        <div
          ref={menu}
          id="mobile-section-menu"
          className="absolute inset-x-0 top-full border-b border-rule bg-paper shadow-xl lg:hidden"
        >
          <nav aria-label="Sections" className="wrap flex flex-col py-2">
            {LINKS.map((l) => (
              <a
                key={l.href}
                href={l.href}
                onClick={closeMenu}
                className="rounded-lg px-3 py-3 text-[0.98rem] font-medium text-ink-2 transition-colors duration-300 hover:bg-accent-soft hover:text-ink"
              >
                {l.label}
              </a>
            ))}
          </nav>
        </div>
      )}
      <div
        ref={bar}
        aria-hidden="true"
        className="absolute inset-x-0 bottom-[-1px] h-px origin-left bg-accent"
        style={{ transform: "scaleX(0)" }}
      />
    </header>
  );
}
