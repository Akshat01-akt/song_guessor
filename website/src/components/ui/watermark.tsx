import clsx from "clsx";
import {
  AudioLines,
  Award,
  CalendarDays,
  ChartNoAxesColumnIncreasing,
  CircleCheck,
  Clapperboard,
  Crown,
  Disc3,
  FileText,
  Flame,
  Gem,
  Guitar,
  Heart,
  Link,
  Medal,
  Mic,
  MicVocal,
  Piano,
  Radio,
  Rewind,
  Shuffle,
  Star,
  Swords,
  Target,
  Trophy,
  Zap,
  type LucideIcon,
} from "lucide-react";

export type WatermarkMotion = "pulse" | "bob" | "spin" | "flicker" | "beat" | "shine" | "rise" | "swing";

// Each icon moves the way the thing it shows would: mics send out sound
// rings, records spin, flames flicker, hearts beat, trophies shine.
// Anything unlisted floats gently.
const MOTIONS = new Map<LucideIcon, WatermarkMotion>([
  [Mic, "pulse"],
  [MicVocal, "pulse"],
  [Radio, "pulse"],
  [Target, "pulse"],
  [Disc3, "spin"],
  [Rewind, "spin"],
  [Flame, "flicker"],
  [Zap, "flicker"],
  [Heart, "beat"],
  [CircleCheck, "beat"],
  [Trophy, "shine"],
  [Crown, "shine"],
  [Medal, "shine"],
  [Award, "shine"],
  [Gem, "shine"],
  [Star, "shine"],
  [ChartNoAxesColumnIncreasing, "rise"],
  [AudioLines, "rise"],
  [Piano, "rise"],
  [CalendarDays, "swing"],
  [Link, "swing"],
  [Guitar, "swing"],
  [Clapperboard, "swing"],
  [FileText, "swing"],
  [Swords, "swing"],
  [Shuffle, "swing"],
]);

export const motionFor = (icon: LucideIcon): WatermarkMotion => MOTIONS.get(icon) ?? "bob";

/**
 * Large faint icon in a container's corner, animated to match what it shows.
 * Place inside a `relative isolate overflow-hidden` box; it sits behind the
 * content. Brightens when its `.hover-card` is hovered.
 */
export function Watermark({ icon: Icon, color, className }: { icon: LucideIcon; color: string; className?: string }) {
  const motion = motionFor(Icon);
  return (
    <span
      aria-hidden
      className={clsx("wm pointer-events-none absolute -z-10", `wm-${motion}`, className ?? "-bottom-5 -right-5 size-28")}
      style={{ color }}
    >
      {motion === "pulse" ? (
        <>
          <span className="wm-ring" />
          <span className="wm-ring" style={{ animationDelay: "1.3s" }} />
        </>
      ) : null}
      {motion === "shine"
        ? [
            { top: "8%", left: "18%", d: "0s" },
            { top: "22%", left: "82%", d: "0.9s" },
            { top: "70%", left: "10%", d: "1.7s" },
          ].map((p, i) => <span key={i} className="wm-sparkle" style={{ top: p.top, left: p.left, animationDelay: p.d }} />)
        : null}
      <Icon className="wm-icon size-full" strokeWidth={1.4} />
    </span>
  );
}
