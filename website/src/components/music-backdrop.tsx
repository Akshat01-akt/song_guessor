import { Disc3, Headphones, Music, Music2, Music3, Music4, type LucideIcon } from "lucide-react";

export type BackdropVariant = "home" | "play" | "ranks" | "profile" | "game" | "auth";

// Fixed layouts (no Math.random) so every visit looks the same and nothing
// shifts between renders. x = left %, s = size px, d = seconds per rise.
const NOTES: { icon: LucideIcon; x: number; s: number; d: number; delay: number; dx: number }[] = [
  { icon: Music, x: 6, s: 26, d: 26, delay: -3, dx: 40 },
  { icon: Music2, x: 18, s: 18, d: 21, delay: -14, dx: -30 },
  { icon: Music3, x: 31, s: 30, d: 30, delay: -8, dx: 50 },
  { icon: Music4, x: 47, s: 20, d: 24, delay: -19, dx: -40 },
  { icon: Music, x: 62, s: 24, d: 28, delay: -1, dx: 30 },
  { icon: Music2, x: 74, s: 32, d: 33, delay: -22, dx: -50 },
  { icon: Music3, x: 86, s: 18, d: 22, delay: -11, dx: 36 },
  { icon: Music4, x: 94, s: 26, d: 27, delay: -17, dx: -24 },
];

// Which layers each screen gets — same family, different mood per screen.
const LAYERS: Record<BackdropVariant, { notes: number; wave: boolean; disc: boolean; bars: boolean; headphones: boolean }> = {
  home: { notes: 8, wave: true, disc: false, bars: false, headphones: false },
  play: { notes: 5, wave: false, disc: true, bars: false, headphones: false },
  ranks: { notes: 4, wave: false, disc: false, bars: true, headphones: false },
  profile: { notes: 4, wave: true, disc: false, bars: false, headphones: true },
  game: { notes: 0, wave: true, disc: true, bars: false, headphones: false },
  auth: { notes: 8, wave: true, disc: false, bars: false, headphones: false },
};

/** Two periods of a sine wave; sliding it by half its width loops seamlessly. */
function wavePath(amplitude: number, y: number) {
  let d = `M0 ${y}`;
  for (let i = 0; i < 4; i++) {
    const x = i * 300;
    d += ` Q${x + 75} ${y - amplitude} ${x + 150} ${y} T${x + 300} ${y}`;
  }
  return d;
}

/**
 * Slow, low-contrast music motifs behind a screen: rising notes, a sliding
 * sound wave, a spinning record or equalizer bars. Purely decorative —
 * pointer-events off, hidden from screen readers, frozen under reduced motion.
 */
// Aurora colours per screen: [top-left, right, bottom].
const AURORA: Record<BackdropVariant, [string, string, string]> = {
  home: ["var(--primary)", "var(--accent)", "#a38bad"],
  play: ["var(--primary)", "#7e93ad", "var(--accent)"],
  ranks: ["#c2a261", "var(--primary)", "#b08868"],
  profile: ["#a38bad", "var(--accent)", "var(--primary)"],
  game: ["var(--primary)", "#7e93ad", "#a38bad"],
  auth: ["var(--primary)", "var(--accent)", "#a38bad"],
};

// Twinkling specks: [left %, top %, delay s].
const SPECKS: [number, number, number][] = [
  [8, 14, 0], [22, 38, 1.4], [36, 9, 2.6], [51, 27, 0.7], [64, 12, 3.1], [79, 33, 1.9],
  [91, 18, 0.3], [14, 62, 2.2], [43, 71, 1.1], [70, 58, 2.9], [86, 76, 0.9], [30, 86, 3.4],
];

export function MusicBackdrop({ variant }: { variant: BackdropVariant }) {
  const layers = LAYERS[variant];
  const [a, b, c] = AURORA[variant];
  const blob = (color: string) => `color-mix(in srgb, ${color} var(--aurora), transparent)`;

  return (
    <div aria-hidden className="music-backdrop pointer-events-none fixed inset-0 -z-10 overflow-hidden">
      <span className="aurora-blob -left-[10vw] -top-[15vh] size-[55vmax]" style={{ background: blob(a) }} />
      <span className="aurora-blob -right-[15vw] top-[20vh] size-[45vmax]" style={{ background: blob(b), animationDelay: "-9s", animationDuration: "32s" }} />
      <span className="aurora-blob -bottom-[25vh] left-[25vw] size-[50vmax]" style={{ background: blob(c), animationDelay: "-17s", animationDuration: "38s" }} />
      {SPECKS.map(([x, y, d], i) => (
        <span
          key={i}
          className="speck"
          style={{ left: `${x}%`, top: `${y}%`, animationDelay: `${d}s`, color: i % 3 === 0 ? "var(--accent)" : "var(--primary)" }}
        />
      ))}
      {NOTES.slice(0, layers.notes).map(({ icon: Icon, x, s, d, delay, dx }, i) => (
        <span
          key={i}
          className="note-float absolute top-full"
          style={
            {
              left: `${x}%`,
              color: i % 3 === 1 ? "var(--accent)" : "var(--primary)",
              animationDuration: `${d}s`,
              animationDelay: `${delay}s`,
              "--dx": `${dx}px`,
            } as React.CSSProperties
          }
        >
          <Icon style={{ width: s, height: s }} strokeWidth={1.6} />
        </span>
      ))}

      {layers.wave ? (
        <div className="absolute inset-x-0 bottom-0 h-40 opacity-[0.18] md:h-52">
          <svg className="wave-slide absolute bottom-0 left-0 h-full w-[200%]" viewBox="0 0 1200 200" preserveAspectRatio="none">
            <path d={wavePath(38, 110)} fill="none" stroke="var(--primary)" strokeWidth="2" />
          </svg>
          <svg
            className="wave-slide absolute bottom-0 left-0 h-full w-[200%]"
            style={{ animationDuration: "26s", animationDirection: "reverse" }}
            viewBox="0 0 1200 200"
            preserveAspectRatio="none"
          >
            <path d={wavePath(24, 130)} fill="none" stroke="var(--accent)" strokeWidth="1.5" />
          </svg>
        </div>
      ) : null}

      {layers.disc ? (
        <Disc3
          className="spin-slow absolute -right-28 -top-28 size-[22rem] text-primary opacity-[0.07] md:-right-20 md:-top-20 md:size-[28rem]"
          strokeWidth={0.6}
        />
      ) : null}

      {layers.headphones ? (
        <Headphones
          className="bob-slow absolute -right-16 top-24 size-72 text-accent opacity-[0.06] md:right-6 md:size-96"
          strokeWidth={0.7}
        />
      ) : null}

      {layers.bars ? (
        <div className="absolute inset-x-0 bottom-0 flex h-40 items-end justify-between px-3 opacity-[0.08] md:h-56">
          {Array.from({ length: 32 }, (_, i) => (
            <span
              key={i}
              className="eq-bar w-1.5 rounded-t-full md:w-2.5"
              style={{
                height: `${40 + ((i * 37) % 60)}%`,
                background: i % 4 === 0 ? "var(--accent)" : "var(--primary)",
                animationDuration: `${1.6 + (i % 5) * 0.35}s`,
                animationDelay: `${-(i % 7) * 0.3}s`,
              }}
            />
          ))}
        </div>
      ) : null}
    </div>
  );
}
