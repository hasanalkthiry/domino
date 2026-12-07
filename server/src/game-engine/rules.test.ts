import { describe, it, expect } from 'vitest';
import { makeDeck, shuffle, deal, legalMoves, canPlaceOn, orient, newEnd, scoreRound, matchWinner, handPips, startingPlayer } from '../../../shared/game-rules/index';
import { CLASSIC_RULES, YEMENI_RULES, type Tile } from '../../../shared/types/index';

describe('game-rules', () => {
  it('المجموعة 28 حجراً فريداً', () => {
    const deck = makeDeck();
    expect(deck.length).toBe(28);
    expect(new Set(deck.map(t => t.join(','))).size).toBe(28);
    deck.forEach(([a, b]) => { expect(a).toBeLessThanOrEqual(b); expect(a).toBeGreaterThanOrEqual(0); expect(b).toBeLessThanOrEqual(6); });
  });
  it('الخلط يحافظ على الأحجار', () => {
    const s = shuffle(makeDeck(), () => 0);
    expect(s.length).toBe(28);
    expect(new Set(s.map(t => t.join(','))).size).toBe(28);
  });
  it('التوزيع: لكل لاعب handSize والباقي كومة', () => {
    const { hands, boneyard } = deal(CLASSIC_RULES);
    expect(hands.length).toBe(2);
    hands.forEach(h => expect(h.length).toBe(7));
    expect(boneyard.length).toBe(28 - 14);
    const y = deal(YEMENI_RULES);
    expect(y.hands.length).toBe(4);
    expect(y.boneyard.length).toBe(0);
  });
  it('canPlaceOn على طرف أو طاولة فارغة', () => {
    expect(canPlaceOn([3, 5], null)).toBe(true);
    expect(canPlaceOn([3, 5], 5)).toBe(true);
    expect(canPlaceOn([3, 5], 3)).toBe(true);
    expect(canPlaceOn([3, 5], 6)).toBe(false);
  });
  it('orient يوجّه الحجر نحو الطرف الصحيح', () => {
    expect(orient([3, 5], 'right', 0, 5)).toEqual([5, 3] as Tile);
    expect(orient([3, 5], 'left', 3, 0)).toEqual([5, 3] as Tile);
    expect(newEnd([5, 3], 'right')).toBe(3);
    expect(newEnd([5, 3], 'left')).toBe(5);
  });
  it('legalMoves ترشح الصالح فقط', () => {
    const hand: Tile[] = [[6, 6], [1, 2], [5, 0]];
    expect(legalMoves(hand, 6, 2)).toEqual([[6, 6], [1, 2]]);
    expect(legalMoves(hand, null, null).length).toBe(3);
  });
  it('احتساب الدومينو: الفائز يكسب مجموع أحجار الخصم', () => {
    const hands: Tile[][] = [[], [[6, 5]], [[4, 4]], [[0, 1]]];
    const r = scoreRound(hands, 0, YEMENI_RULES);
    expect(r.reason).toBe('domino');
    expect(r.winnerIndex).toBe(0);
    // اليمني فرق (teams: true): نقاط أيدي الفريق الخصم فقط
    expect(r.points).toBe(11 + 1);
  });
  it('احتساب الإقفال: الأقل نقاطاً يفوز بالفارق', () => {
    const hands: Tile[][] = [[[6, 6]], [[0, 1]]];
    const r = scoreRound(hands, null, CLASSIC_RULES);
    expect(r.reason).toBe('blocked');
    expect(r.winnerIndex).toBe(1);
    expect(r.points).toBe(12 - 1);
  });
  it('matchWinner عند بلوغ الهدف', () => {
    expect(matchWinner([99, 40], CLASSIC_RULES)).toBe(-1);
    expect(matchWinner([100, 40], CLASSIC_RULES)).toBe(0);
    expect(matchWinner([40, 151], YEMENI_RULES)).toBe(1);
  });
  it('startingPlayer يختار صاحب أعلى دبل', () => {
    const hands: Tile[][] = [[[1, 2], [3, 4]], [[5, 5], [0, 1]]];
    expect(startingPlayer(hands, CLASSIC_RULES)).toBe(1);
  });
  it('handPips', () => { expect(handPips([[6, 6], [0, 1]])).toBe(13); });
});

describe('team scoring (2v2)', () => {
  const TEAM_RULES = { ...CLASSIC_RULES, playerCount: 4 as const, teams: true };

  it('domino scores only the opposing team pips', () => {
    const h: Tile[][] = [
      [[6, 6]],                    // seat 0 (team A) dominoes
      [[5, 4], [3, 0]],            // seat 1 (team B): 12 pips
      [[1, 1]],                    // seat 2 (team A partner): 2 pips
      [[2, 2]],                    // seat 3 (team B): 4 pips
    ];
    const r = scoreRound(h, 0, TEAM_RULES);
    expect(r.winnerIndex).toBe(0);
    expect(r.points).toBe(16); // team B pips only (12 + 4), partner's 2 not counted
  });

  it('blocked: lower team total wins, scores the difference (classic)', () => {
    const h: Tile[][] = [
      [[1, 0]],   // team A: 1 + 1 = 2
      [[4, 4]],   // team B: 8 + 3 = 11
      [[0, 1]],   // team A partner
      [[3, 0]],   // team B partner
    ];
    const r = scoreRound(h, null, TEAM_RULES);
    expect(r.winnerIndex).toBe(0); // team A representative
    expect(r.points).toBe(9); // 11 - 2
  });

  it('blocked tie goes to team of seat 0', () => {
    const h: Tile[][] = [
      [[2, 1]],   // A: 3
      [[2, 1]],   // B: 3
      [[0, 0]],   // A
      [[0, 0]],   // B
    ];
    const r = scoreRound(h, null, TEAM_RULES);
    expect(r.winnerIndex).toBe(0);
  });

  it('matchWinner mirrors partner scores', () => {
    // partner scores mirrored by engine → both reach target together
    const scores = [100, 40, 100, 55];
    expect(matchWinner(scores, TEAM_RULES)).toBe(0);
  });
});
