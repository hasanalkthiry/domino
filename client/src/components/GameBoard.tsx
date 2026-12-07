import DominoTile from './DominoTile';
import type { BoardPlacedTile } from '@shared/types';

export default function GameBoard({ board, leftEnd, rightEnd, targetSide, onPickSide }: {
  board: BoardPlacedTile[]; leftEnd: number | null; rightEnd: number | null;
  targetSide: 'left' | 'right' | 'both' | null; onPickSide: (side: 'left' | 'right') => void;
}) {
  if (board.length === 0) return <p className="text-[#f5f0e7a6] text-lg">الطاولة فارغة — ضع أول حجر</p>;
  return (
    <div className="flex flex-wrap items-center justify-center gap-1 max-w-full">
      {board.map((p, i) => {
        const isLeft = i === 0, isRight = i === board.length - 1;
        const pickable = (isLeft && (targetSide === 'left' || targetSide === 'both')) || (isRight && (targetSide === 'right' || targetSide === 'both'));
        return (
          <div key={p.seq} className={`tile-place ${pickable ? 'ring-2 ring-dashed ring-gold-300 rounded-md cursor-pointer' : ''}`}
            onClick={() => pickable && onPickSide(isLeft ? 'left' : 'right')}>
            <DominoTile tile={p.tile} vertical={p.tile[0] === p.tile[1]} small />
          </div>
        );
      })}
    </div>
  );
}
