// بوتات اللعب: تلعب بالواجهة العامة نفسها ولا تختار إلا حركات قانونية
import { canPlaceOn, drawEnabled, handPips, hasLegalMove, legalMoves } from '../../../shared/game-rules/index.js';
import type { Tile, RuleSet, MatchStateForPlayer } from '../../../shared/types/index.js';

export const isBotId = (id: string) => id.startsWith('bot-');
const BOT_NAMES = ['بوت سليم', 'بوت مبروك', 'بوت ناجي'];

export function makeBot(code: string, i: number) {
  return { id: `bot-${code}-${i}`, username: `bot${i + 1}`, displayName: BOT_NAMES[i % BOT_NAMES.length], connected: true, isBot: true };
}
export type BotAction =
  | { type: 'play'; tile: Tile; side: 'left' | 'right' }
  | { type: 'draw' }
  | { type: 'pass' };

/** أعلى حجر صالح نقاطاً، وإلا اسحب إن كان السحب ممكناً، وإلا مرّر */
export function planBotAction(state: MatchStateForPlayer, rules: RuleSet): BotAction {
  const hand = state.yourHand;
  const moves = legalMoves(hand, state.leftEnd, state.rightEnd);
  if (moves.length) {
    const tile = moves.slice().sort((a, b) => handPips([b]) - handPips([a]))[0];
    const side: 'left' | 'right' = state.board.length === 0 || canPlaceOn(tile, state.leftEnd) ? 'left' : 'right';
    return { type: 'play', tile, side };
  }
  if (!hasLegalMove(hand, state.leftEnd, state.rightEnd) && drawEnabled(rules) && state.boneyardCount > 0) return { type: 'draw' };
  return { type: 'pass' };
}
