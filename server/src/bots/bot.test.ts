import { describe, it, expect } from 'vitest';
import { planBotAction, makeBot, isBotId } from './bot.js';
import { CLASSIC_RULES } from '../../../shared/types/index.js';
import type { MatchStateForPlayer } from '../../../shared/types/index.js';

const baseState = (over: Partial<MatchStateForPlayer>): MatchStateForPlayer => ({
  matchId: 'm1', mode: 'classic', rules: { ...CLASSIC_RULES, playerCount: 2 },
  board: [], leftEnd: null, rightEnd: null, players: [], yourHand: [],
  yourSeat: 1, currentTurnSeat: 1, turnDeadlineAt: null, boneyardCount: 0,
  roundNo: 1, status: 'playing', lastEvent: null, ...over,
});

describe('planBotAction', () => {
  it('يلعب أعلى حجر صالح عند البداية', () => {
    const a = planBotAction(baseState({ yourHand: [[6, 6], [2, 3], [0, 1]] }), { ...CLASSIC_RULES, playerCount: 2 });
    expect(a).toEqual({ type: 'play', tile: [6, 6], side: 'left' });
  });
  it('يختار الطرف المطابق', () => {
    const a = planBotAction(baseState({ board: [{ tile: [6, 6], by: 'x', seq: 1 }], leftEnd: 6, rightEnd: 6, yourHand: [[6, 1]] }), { ...CLASSIC_RULES, playerCount: 2 });
    expect(a.type).toBe('play');
  });
  it('يسحب عند غياب حركة صالحة والكومة غير فارغة', () => {
    const a = planBotAction(baseState({ leftEnd: 5, rightEnd: 5, yourHand: [[0, 1]], boneyardCount: 3 }), { ...CLASSIC_RULES, playerCount: 2 });
    expect(a).toEqual({ type: 'draw' });
  });
  it('يمرر عند غياب الحركة والكومة', () => {
    const a = planBotAction(baseState({ leftEnd: 5, rightEnd: 5, yourHand: [[0, 1]], boneyardCount: 0 }), { ...CLASSIC_RULES, playerCount: 2 });
    expect(a).toEqual({ type: 'pass' });
  });
});

describe('makeBot/isBotId', () => {
  it('يولد بوتاً بمعرف مميز', () => {
    const b = makeBot('ABC123', 0);
    expect(isBotId(b.id)).toBe(true);
    expect(b.connected).toBe(true);
    expect(isBotId('user-1')).toBe(false);
  });
});
