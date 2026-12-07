import type { Tile } from '@shared/types';

const PIP_POS: Record<number, number[]> = {
  1: [4], 2: [2, 6], 3: [2, 4, 6], 4: [0, 2, 6, 8], 5: [0, 2, 4, 6, 8], 6: [0, 2, 3, 5, 6, 8],
};
function Half({ v }: { v: number }) {
  const pos = PIP_POS[v] || [];
  return (
    <div className="flex-1 grid grid-cols-3 grid-rows-3 p-[2px]">
      {Array.from({ length: 9 }).map((_, i) => <span key={i}>{pos.includes(i) && <span className="pip-dot block" />}</span>)}
    </div>
  );
}
export default function DominoTile({ tile, vertical, onClick, playable, selected, small }: {
  tile: Tile; vertical?: boolean; onClick?: () => void; playable?: boolean; selected?: boolean; small?: boolean;
}) {
  const w = small ? 40 : 56;
  const cls = `tile-domino rounded-md flex relative ${vertical ? 'flex-col' : 'flex-row'} ${onClick ? 'cursor-pointer transition hover:-translate-y-1' : ''} ${playable ? 'ring-2 ring-gold-400' : ''} ${selected ? 'ring-4 ring-gold-300 -translate-y-2' : ''}`;
  return (
    <div className={cls} style={{ width: vertical ? w / 2 : w, height: vertical ? w : w / 2 }} onClick={onClick}>
      <Half v={tile[0]} />
      <div className={vertical ? 'h-px bg-[#b8a77e] mx-1' : 'w-px bg-[#b8a77e] my-1'} />
      <Half v={tile[1]} />
    </div>
  );
}
