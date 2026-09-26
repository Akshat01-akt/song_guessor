import Image from "next/image";

export function Brand() {
  return (
    <div className="flex items-center gap-2.5">
      <Image src="/logo.png" alt="" width={36} height={36} className="size-9 rounded-xl" fetchPriority="high" />
      <span className="font-display text-xl text-fg">Songzy</span>
    </div>
  );
}
