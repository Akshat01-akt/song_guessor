import { RequireAuth } from "@/components/require-auth";

/** Full-focus screens (the quiz itself): signed in, but no navigation chrome. */
export default function GameLayout({ children }: { children: React.ReactNode }) {
  return <RequireAuth>{children}</RequireAuth>;
}
