import { useEffect, useRef, useState } from "react";
import { icon } from "../assets";
import { downloadUrl, PRIMARY_BUILD } from "../data/content";
import { ThemeToggle } from "./ThemeToggle";

const LINKS = [
  { href: "#what", label: "What it does" },
  { href: "#modes", label: "When it stops" },
  { href: "#privacy", label: "Privacy" },
  { href: "#questions", label: "Questions" },
  { href: "#install", label: "Install" },
];

export function Nav() {
  const [scrolled, setScrolled] = useState(false);
  const bar = useRef<HTMLDivElement>(null);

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

  return (
    <header
      className={`fixed inset-x-0 top-0 z-50 border-b transition-[background-color,border-color,backdrop-filter] duration-500 ${
        scrolled
          ? "border-rule bg-paper/80 backdrop-blur-xl"
          : "border-transparent bg-transparent"
      }`}
    >
      <div className="wrap flex h-16 items-center justify-between gap-4">
        <a href="#top" className="flex items-center gap-2.5" aria-label="Elara, back to top">
          <img
            src={icon}
            alt=""
            width="30"
            height="30"
            className="size-[30px] rounded-[9px]"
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

        <div className="flex items-center gap-2.5">
          <ThemeToggle />
          <a
            href={downloadUrl(PRIMARY_BUILD.file)}
            className="btn btn-primary btn-sm"
            aria-label="Download Elara for Android"
          >
            Download
          </a>
        </div>
      </div>
      <div
        ref={bar}
        aria-hidden="true"
        className="absolute inset-x-0 bottom-[-1px] h-px origin-left bg-accent"
        style={{ transform: "scaleX(0)" }}
      />
    </header>
  );
}
