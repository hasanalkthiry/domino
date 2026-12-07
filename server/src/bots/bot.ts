// بوتات اللعب الفردي — تلعب بقواعد المحرك نفسها عبر واجهة الحركات العامة
import { legalMoves, canPlaceOn, handPips } from '../../../shared/game-rules/index.js';
import type { Tile, RuleSet, MatchStateForPlayer } from '../../../shared/types/index.js';

export const isBotId = (id: string) => id.startsWith('bot-');

const BOT_NAMES = ['بوت سليم', 'بوت مبروك', 'بوت ناجي'];

export function makeBot(code: string, i: number) {
  return {
    id: `bot-${code}-${i}`,
    username: `bot${i + 1}`,
    displayName: BOT_NAMES[i % BOT_NAMES.length],
    connected: true,
    isBot: true,
  };
}

export type BotAction =
  | { type: 'play'; tile: Tile; side: 'left' | 'right' }
  | { type: 'draw' }
  | { type: 'pass' };

// اختيار حركة البوت من الحالة المرئية له: أعلى حجر صالح نقاطاً، وإلا اسحب، وإلا مرّر
export function planBotAction(state: MatchStateForPlayer, rules: RuleSet): BotAction {
  const hand = state.yourHand;
  const moves = legalMoves(hand, state.leftEnd, state.rightEnd);
  if (moves.length) {
    const tile = moves.slice().sort((a, b) => handPips([b]) - handPips([a]))[0];
    let side: 'left' | 'right' = 'left';
    if (state.board.length === 0) side = 'left';
    else if (canPlaceOn(tile, state.rightEnd)) side = 'right';
    return { type: 'play', tile, side };
  }
  if (rules.drawAllowed && state.boneyardCount > 0) return { type: 'draw' };
  return { type: 'pass' };
}
