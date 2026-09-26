import { Equalizer } from "./ui/dialog";

export function Brand() {
  return (
    <div className="flex items-center gap-2.5">
      <span className="grid size-9 place-items-center rounded-xl bg-primary text-primary-fg">
        <Equalizer playing={false} bars={3} color="currentColor" />
      </span>
      <span className="font-display text-xl text-fg">SongGuessor</span>
    </div>
  );
}
