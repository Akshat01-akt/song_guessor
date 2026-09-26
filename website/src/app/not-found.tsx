import { Disc3 } from "lucide-react";
import Link from "next/link";
import { MusicBackdrop } from "@/components/music-backdrop";

export default function NotFound() {
  return (
    <main className="isolate grid min-h-dvh place-items-center px-4 text-center">
      <MusicBackdrop variant="home" />
      <div>
        <Disc3 className="spin-slow mx-auto size-20 text-primary" strokeWidth={1.2} />
        <h1 className="mt-6 font-display text-4xl tracking-tight text-fg">This track skipped</h1>
        <p className="mt-2 text-muted">The page you&apos;re looking for doesn&apos;t exist.</p>
        <Link
          href="/"
          className="mt-8 inline-flex h-11 items-center rounded-xl bg-primary px-6 text-sm font-medium text-primary-fg shadow-soft transition-[filter] hover:brightness-110"
        >
          Back to home
        </Link>
      </div>
    </main>
  );
}
