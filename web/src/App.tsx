import { Appearance } from "./components/Appearance";
import { Faq } from "./components/Faq";
import { Features } from "./components/Features";
import { Footer } from "./components/Footer";
import { Hero } from "./components/Hero";
import { Idea } from "./components/Idea";
import { Install } from "./components/Install";
import { Local } from "./components/Local";
import { Modes } from "./components/Modes";
import { Nav } from "./components/Nav";
import { Privacy } from "./components/Privacy";
import { PhaseProvider } from "./lib/phase";

export default function App() {
  return (
    <PhaseProvider>
      <a
        href="#what"
        className="fixed left-4 top-3 z-[60] -translate-y-24 rounded-full bg-ink px-4 py-2 text-sm font-semibold text-paper transition-transform duration-300 focus:translate-y-0"
      >
        Skip to the content
      </a>
      <Nav />
      <main>
        <Hero />
        <Idea />
        <Features />
        <Modes />
        <Local />
        <Privacy />
        <Appearance />
        <Faq />
        <Install />
      </main>
      <Footer />
    </PhaseProvider>
  );
}
