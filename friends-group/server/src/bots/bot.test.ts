import { describe, it, expect } from 'vitest';
import { planBotAction, makeBot, isBotId } from './bot.js';
import { makeRules } from '../../../shared/game-rules/index.js';
import type { MatchStateForPlayer } from '../../../shared/types/index.js';

const baseState = (over: Partial<MatchStateForPlayer>): MatchStateForPlayer => ({
  matchId: 'm1', system: 'draw', rules: makeRules({ playerCount: 2, system: 'draw' }), starterSeat: 0, turnOrder: [0, 1], sideScores: [0, 0],
  board: [], leftEnd: null, rightEnd: null, players: [], yourHand: [],
  yourSeat: 1, currentTurnSeat: 1, turnDeadlineAt: null, boneyardCount: 0,
  roundNo: 1, status: 'playing', lastEvent: null, ...over,
});

describe('planBotAction', () => {
  it('يلعب أعلى حجر صالح عند البداية', () => {
    const a = planBotAction(baseState({ yourHand: [[6, 6], [2, 3], [0, 1]] }), makeRules({ playerCount: 2, system: 'draw' }));
    expect(a).toEqual({ type: 'play', tile: [6, 6], side: 'left' });
  });
  it('يختار الطرف المطابق', () => {
    const a = planBotAction(baseState({ board: [{ tile: [6, 6], by: 'x', seq: 1 }], leftEnd: 6, rightEnd: 6, yourHand: [[6, 1]] }), makeRules({ playerCount: 2, system: 'draw' }));
    expect(a.type).toBe('play');
  });
  it('يسحب عند غياب حركة صالحة والكومة غير فارغة', () => {
    const a = planBotAction(baseState({ leftEnd: 5, rightEnd: 5, yourHand: [[0, 1]], boneyardCount: 3 }), makeRules({ playerCount: 2, system: 'draw' }));
    expect(a).toEqual({ type: 'draw' });
  });
  it('يمرر عند غياب الحركة والكومة', () => {
    const a = planBotAction(baseState({ leftEnd: 5, rightEnd: 5, yourHand: [[0, 1]], boneyardCount: 0 }), makeRules({ playerCount: 2, system: 'draw' }));
    expect(a).toEqual({ type: 'pass' });
  });
});

describe('بوت: حالات التركيبات', () => {
  it('Block: لا يسحب أبداً حتى مع boneyardCount>0 مصطنع، يمرر', () => {
    const r = makeRules({ playerCount: 2, system: 'block' });
    expect(planBotAction(baseState({ leftEnd: 5, rightEnd: 5, yourHand: [[0, 1]], boneyardCount: 3 }), r)).toEqual({ type: 'pass' });
  });
  it('أربعة + Draw: يمرر ولا يسحب', () => {
    const r = makeRules({ playerCount: 4, system: 'draw' });
    expect(planBotAction(baseState({ leftEnd: 5, rightEnd: 5, yourHand: [[0, 1]], boneyardCount: 0 }), r)).toEqual({ type: 'pass' });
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
