// اختبارات القواعد النقية 2.0. قيم الاحتساب محسوبة يدوياً (لا تُشتق بدالة الإنتاج نفسها).
import { describe, it, expect } from 'vitest';
import {
  makeDeck, deal, makeRules, scoreRound, isBlocked, legalMoves, orient, shuffle, cryptoRandInt, drawEnabled, RulesError, handPips,
} from '../../../shared/game-rules/index.js';
import { TARGET_SCORES } from '../../../shared/types/index.js';
import type { Tile } from '../../../shared/types/index.js';

const key = (t: Tile) => `${t[0]}-${t[1]}`;
const combos: [1 | 2 | 4 | 3, 'draw' | 'block'][] = [[2, 'draw'], [2, 'block'], [4, 'draw'], [4, 'block']] as any;

describe('GT-DL: المجموعة والتوزيع', () => {
  it('28 حجراً فريدة، مجموع 168', () => {
    const d = makeDeck(); expect(d.length).toBe(28);
    expect(new Set(d.map(key)).size).toBe(28);
    expect(d.every(t => t[0] <= t[1] && t[0] >= 0 && t[1] <= 6)).toBe(true);
    expect(handPips(d)).toBe(168);
  });
  it('اثنان Draw: 7+7 ومخزون 14', () => {
    const r = makeRules({ playerCount: 2, system: 'draw' }); const x = deal(r);
    expect(x.hands.map(h => h.length)).toEqual([7, 7]); expect(x.stock.length).toBe(14); expect(x.outOfPlay.length).toBe(0);
  });
  it('اثنان Block: 7+7 والـ14 خارج اللعب لا مخزون', () => {
    const x = deal(makeRules({ playerCount: 2, system: 'block' }));
    expect(x.stock.length).toBe(0); expect(x.outOfPlay.length).toBe(14);
  });
  it('أربعة (Draw وBlock): 4×7 ولا مخزون ولا شيء خارج اللعب', () => {
    for (const system of ['draw', 'block'] as const) {
      const r = makeRules({ playerCount: 4, system }); const x = deal(r);
      expect(x.hands.map(h => h.length)).toEqual([7, 7, 7, 7]); expect(x.stock.length).toBe(0); expect(x.outOfPlay.length).toBe(0);
      expect(drawEnabled(r)).toBe(false);
    }
  });
  it('خاصية: 2000 توزيع لكل تركيبة: الاتحاد 28 بلا تكرار', () => {
    for (const pc of [2, 4] as const) for (const system of ['draw', 'block'] as const) {
      const r = makeRules({ playerCount: pc, system });
      for (let i = 0; i < 2000; i++) {
        const x = deal(r); const all = [...x.hands.flat(), ...x.stock, ...x.outOfPlay];
        expect(all.length).toBe(28); expect(new Set(all.map(key)).size).toBe(28);
      }
    }
  });
  it('الخلط غير متحيز ظاهرياً: موضع حجر معين موزع على كل الأيدي', () => {
    const r = makeRules({ playerCount: 4, system: 'block' }); const cnt = [0, 0, 0, 0];
    for (let i = 0; i < 4000; i++) { const x = deal(r); x.hands.forEach((h, s) => { if (h.some(t => key(t) === '6-6')) cnt[s]++; }); }
    cnt.forEach(c => { expect(c).toBeGreaterThan(800); expect(c).toBeLessThan(1200); });
  });
  it('cryptoRandInt ضمن المجال وبلا انحياز ظاهر', () => {
    const c = [0, 0, 0]; for (let i = 0; i < 30000; i++) { const v = cryptoRandInt(3); expect(v).toBeGreaterThanOrEqual(0); expect(v).toBeLessThan(3); c[v]++; }
    c.forEach(x => { expect(x).toBeGreaterThan(9000); expect(x).toBeLessThan(11000); });
    expect(() => cryptoRandInt(0)).toThrow();
  });
  it('shuffle يحفظ العناصر', () => { const a = [1, 2, 3, 4, 5]; expect(shuffle(a).sort()).toEqual(a); });
});

describe('GT-MT: الأهداف والإعدادات (D-10)', () => {
  it('القيم الإحدى عشرة كلها مقبولة', () => {
    expect([...TARGET_SCORES]).toEqual([20, 50, 100, 150, 200, 250, 300, 350, 400, 450, 500]);
    for (const t of TARGET_SCORES) expect(makeRules({ targetScore: t }).targetScore).toBe(t);
  });
  it('الافتراضي 100', () => expect(makeRules({}).targetScore).toBe(100));
  it('قيم أخرى مرفوضة', () => {
    for (const bad of [0, 10, 25, 75, 101, 501, -50, 100.5, 'abc', null, NaN, Infinity, '100', [], {}]) {
      expect(() => makeRules({ targetScore: bad as any })).toThrow(RulesError);
    }
  });
  it('عدد لاعبين ونظام غير صالحين مرفوضان (لا فردي رباعي ولا يمني)', () => {
    for (const bad of [0, 1, 3, 5, '4', null]) expect(() => makeRules({ playerCount: bad as any })).toThrow(RulesError);
    for (const bad of ['yemeni', 'classic', '1v3', 'ffa', 1]) expect(() => makeRules({ system: bad as any })).toThrow(RulesError);
  });
});

describe('GT-MV: الحركة', () => {
  it('تطابق وتوجيه', () => {
    expect(orient([3, 5], 'right', 1, 3)).toEqual([3, 5]);
    expect(orient([5, 3], 'right', 1, 3)).toEqual([3, 5]);
    expect(orient([3, 5], 'left', 3, 1)).toEqual([5, 3]);
    expect(orient([1, 2], 'right', 3, 4)).toBeNull();
    expect(orient([3, 3], 'right', 1, 3)).toEqual([3, 3]);
  });
  it('القائمة القانونية', () => {
    expect(legalMoves([[1, 2], [3, 4], [5, 6]], 2, 6)).toEqual([[1, 2], [5, 6]]);
    expect(legalMoves([[1, 2]], null, null)).toEqual([[1, 2]]);
  });
});

describe('GT-EN: الإقفال', () => {
  const stuckHands: Tile[][] = [[[1, 1]], [[2, 2]]];
  it('إقفال: لا حركة والمخزون فارغ', () => expect(isBlocked(stuckHands, 0, 3, 4)).toBe(true));
  it('لا إقفال مع مخزون', () => expect(isBlocked(stuckHands, 2, 3, 4)).toBe(false));
  it('لا إقفال مع وجود حركة لأحدهما', () => expect(isBlocked([[[1, 1]], [[3, 2]]], 0, 3, 4)).toBe(false));
  it('أربعة: لا حركة لأي من الأربعة', () => expect(isBlocked([[[1, 1]], [[2, 2]], [[0, 0]], [[5, 5]]], 0, 3, 4)).toBe(true));
  it('أربعة: حركة للاعب واحد تمنع الإقفال', () => expect(isBlocked([[[1, 1]], [[2, 2]], [[0, 3]], [[5, 5]]], 0, 3, 4)).toBe(false));
});

describe('GT-SC: الاحتساب (قيم يدوية)', () => {
  it('دومينو لاعبان: (6،5)+(2،1) = 14', () => {
    const r = scoreRound([[], [[6, 5], [2, 1]]], 2, 0);
    expect(r).toMatchObject({ reason: 'domino', winnerSide: 0, points: 14 });
  });
  it('دومينو لاعبان: (0،0) فقط = 0', () => expect(scoreRound([[], [[0, 0]]], 2, 0).points).toBe(0));
  it('دومينو لاعبان: (0،0)+(0،3) = 3', () => expect(scoreRound([[], [[0, 0], [0, 3]]], 2, 0).points).toBe(3));
  it('دومينو أربعة: خصم1 (3،3)+(0،1)=7 وخصم2 (6،6)=12 => 19، الشريك لا يحسب', () => {
    // المقعد 0 يفرغ. شريكه (2) معه (6،6)=12 ولا يُحسب. الخصمان: المقعد 1 (3،3)+(0،1)=7 والمقعد 3 (6،6)=12
    const r = scoreRound([[], [[3, 3], [0, 1]], [[6, 6]], [[6, 6]]], 4, 0);
    expect(r).toMatchObject({ winnerSide: 0, points: 19 });
  });
  it('إقفال لاعبان: 10 مقابل 14: الأقل يفوز بكامل 14 لا الفارق 4', () => {
    const r = scoreRound([[[6, 4]], [[6, 5], [2, 1]]], 2, null); // 10 و14
    expect(r).toMatchObject({ reason: 'blocked', winnerSide: 0, points: 14 });
  });
  it('إقفال لاعبان: تعادل 12/12 = صفر ولا فائز', () => {
    const r = scoreRound([[[6, 6]], [[5, 5], [1, 1]]], 2, null);
    expect(r).toMatchObject({ winnerSide: null, points: 0 });
  });
  it('إقفال أربعة: فريق ب 5+6=11 ضد فريق أ 9+8=17 => ب يفوز بـ17', () => {
    // المقاعد 0 و2 فريق أ: 9 و8. المقاعد 1 و3 فريق ب: 5 و6
    const r = scoreRound([[[5, 4]], [[3, 2]], [[4, 4]], [[5, 1]]], 4, null);
    expect(r.remaining).toEqual([17, 11]);
    expect(r).toMatchObject({ winnerSide: 1, points: 17 });
  });
  it('إقفال أربعة: التجميع بالفريق لا باللاعب الأدنى', () => {
    const r = scoreRound([[[6, 6], [4, 4]], [[5, 5], [5, 4], [1, 0]], [[0, 1]], [[5, 5]]], 4, null);
    // فريق أ (0+2): 12+8+1 = 21. فريق ب (1+3): 10+9+1+10 = 30. أ أقل
    expect(r.remaining).toEqual([21, 30]);
    expect(r).toMatchObject({ winnerSide: 0, points: 30 });
  });
  it('إقفال أربعة: تعادل = صفر', () => {
    const r = scoreRound([[[6, 3]], [[5, 4]], [[0, 0]], [[0, 0]]], 4, null);
    expect(r.remaining).toEqual([9, 9]); expect(r).toMatchObject({ winnerSide: null, points: 0 });
  });
  it('خاصية: جانب واحد فقط يسجل دائماً والنقاط ≥ 0', () => {
    for (let i = 0; i < 3000; i++) for (const pc of [2, 4] as const) {
      const x = deal(makeRules({ playerCount: pc }));
      const hands = x.hands.map(h => h.slice(0, 1 + (i % 6)));
      const r = scoreRound(hands, pc, i % 3 === 0 ? 0 : null);
      expect(r.points).toBeGreaterThanOrEqual(0);
      if (r.winnerSide === null) expect(r.points).toBe(0);
    }
  });
});
