import type { Metadata } from "next";

export const metadata: Metadata = { title: "Daily Challenge" };

export default function Layout({ children }: { children: React.ReactNode }) {
  return children;
}
