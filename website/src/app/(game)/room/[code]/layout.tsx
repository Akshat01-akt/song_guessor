import type { Metadata } from "next";

export const metadata: Metadata = { title: "Live room" };

export default function Layout({ children }: { children: React.ReactNode }) {
  return children;
}
