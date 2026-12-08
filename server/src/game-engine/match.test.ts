// اختبارات المحرك 2.0: حركات، سحب، تمرير، إقفال، قرعة، أهداف، أمن. (GAMEPLAY_TEST_MATRIX)
import { describe, it, expect, vi } from 'vitest';
import { MatchEngine, type MatchResult, type EngineEvents, type MatchPlayerInfo } from './match.js';
import { makeRules, deal, legalMoves, hasLegalMove, drawEnabled } from '../../../shared/game-rules/index.js';
import { planBotAction } from '../bots/bot.js';
import type { Tile, MatchStateForPlayer, RuleSet } from '../../../shared/types/index.js';

const P = (n: number): MatchPlayerInfo[] => Array.from({ length: n }, (_, i) => ({ id: `u${i}`, username: `u${i}`, displayName: `P${i}`, avatarUrl: null }));
function harness(rules: RuleSet, opts: ConstructorParameters<typeof MatchEngine>[4] = {}) {
  const states = new Map<string, MatchStateForPlayer>(); const notices: string[] = []; let ended: MatchResult | null = null;
  const ev: EngineEvents = {
    onState: (id, s) => states.set(id, JSON.parse(JSON.stringify(s))), onNotice: t => notices.push(t),
    onEnd: r => { ended = r; }, onSnapshot: () => {},
  };
  const e = new MatchEngine('m1', P(rules.playerCount), rules, ev, { roundDelayMs: 5, ...opts });
  return { e, states, notices, ended: () => ended };
}
const seeded = (seed: number) => () => { seed = (seed * 1664525 + 1013904223) >>> 0; return seed; };
const randFrom = (g: () => number) => (n: number) => g() % n;
const fixedStarter = (starter: number, then?: (n: number) => number) => {
  // أول استدعاء للقرعة بعد التوزيع يعيد starter (التوزيع نفسه مُحقَن عبر dealOverride)
  return (n: number) => starter % n;
};
const R = (pc: 2 | 4, system: 'draw' | 'block' = 'block', target = 100, turnSeconds = 0) => makeRules({ playerCount: pc, system, targetScore: target, turnSeconds });
const T = (a: number, b: number): Tile => [a, b];

describe('GT-ST: قرعة البادئ', () => {
  it('تسجَّل في سجل الجولة: مقعد البادئ وترتيب الأدوار', () => {
    const h = harness(R(4), { rand: fixedStarter(2), dealOverride: () => ({ hands: [[T(0, 0)], [T(1, 1)], [T(2, 2)], [T(3, 3)]], stock: [], outOfPlay: [] }) });
    const s = h.states.get('u0')!; expect(s.starterSeat).toBe(2); expect(s.turnOrder).toEqual([2, 3, 0, 1]); expect(s.currentTurnSeat).toBe(2);
  });
  it('2000 جولة: توزيع البادئ ضمن المجال لاثنين وأربعة', () => {
    for (const pc of [2, 4] as const) {
      const cnt = new Array(pc).fill(0);
      for (let i = 0; i < 2000; i++) { const h = harness(R(pc)); cnt[h.states.get('u0')!.starterSeat]++; h.e.dispose(); }
      cnt.forEach(c => { expect(c / 2000).toBeGreaterThan(1 / pc - 0.06); expect(c / 2000).toBeLessThan(1 / pc + 0.06); });
    }
  });
  it('قرعة جديدة في كل جولة وتُسجَّل (D-14)', async () => {
    const starters = [1, 0, 1, 0]; let call = 0;
    // يعيد البادئ المطلوب لكل جولة، يُستدعى مرة واحدة لكل جولة من startRound (التوزيع مُحقَن)
    const rand = (n: number) => starters[call++] % n;
    let r = 0;
    const h = harness(R(2, 'block', 20), { rand, dealOverride: () => { r++; return { hands: [[T(1, 1)], [T(2, 2), T(3, 3)]], stock: [], outOfPlay: [] }; } });
    expect(h.states.get('u0')!.starterSeat).toBe(1);
    // البادئ المقعد 1: يلعب (2،2) ثم المقعد 0 معه (1،1) لا يطابق 2 => إقفال؟ المقعد 1 معه (3،3) لا يطابق: إقفال
    expect(h.e.play('u1', T(2, 2), 'left', 1)).toBeNull();
    await new Promise(res => setTimeout(res, 60));
    expect(r).toBeGreaterThanOrEqual(2);
    const log = h.e.getRoundLog(); expect(log[0].starterSeat).toBe(1);
    expect(h.states.get('u0')!.roundNo).toBeGreaterThanOrEqual(2);
    expect(h.states.get('u0')!.starterSeat).toBe(0); h.e.dispose();
  });
  it('لا يقبل العميل أي حقل بادئ: الواجهة لا تحمل حقلاً كهذا', () => {
    const h = harness(R(2));
    expect(h.e.play('u0', T(0, 0), 'left', 1)).toBeTypeOf('string'); // ليس دوره أو الحجر ليس معه، لا يغيّر البادئ
    expect(h.states.get('u0')!.starterSeat).toBe(h.states.get('u1')!.starterSeat); h.e.dispose();
  });
});

describe('GT-MV: الحركة على المحرك', () => {
  const setup = (hands: Tile[][], stock: Tile[] = [], system: 'draw' | 'block' = 'block', pc: 2 | 4 = 2, starter = 0) =>
    harness(R(pc, system), { rand: fixedStarter(starter), dealOverride: () => ({ hands, stock, outOfPlay: [] }) });
  it('خارج الدور مرفوض والحالة ثابتة', () => {
    const h = setup([[T(1, 2), T(3, 3)], [T(2, 4), T(5, 5)]]);
    const before = JSON.stringify(h.e.stateForPlayer('u1'));
    expect(h.e.play('u1', T(2, 4), 'left', 1)).toBe('ليس دورك');
    expect(JSON.stringify(h.e.stateForPlayer('u1'))).toBe(before); h.e.dispose();
  });
  it('حجر ليس في اليد مرفوض ولا يستهلك seq', () => {
    const h = setup([[T(1, 2), T(3, 3)], [T(2, 4), T(5, 5)]]);
    expect(h.e.play('u0', T(2, 4), 'left', 1)).toBe('الحجر ليس في يدك');
    expect(h.e.play('u0', T(1, 2), 'left', 1)).toBeNull(); h.e.dispose();
  });
  it('تكرار seq يُهمل بلا تنفيذ مزدوج', () => {
    const h = setup([[T(1, 2), T(3, 3)], [T(2, 4), T(5, 5)]]);
    expect(h.e.play('u0', T(1, 2), 'left', 1)).toBeNull();
    const n = h.e.stateForPlayer('u0')!.board.length;
    expect(h.e.play('u0', T(1, 2), 'left', 1)).toBeNull(); // مكرر: لا خطأ ولا أثر
    expect(h.e.stateForPlayer('u0')!.board.length).toBe(n); h.e.dispose();
  });
  it('عدم تطابق وجهة غير صالحة وصيغة غير صالحة', () => {
    const h = setup([[T(1, 2), T(2, 3)], [T(5, 6), T(5, 5)]]);
    expect(h.e.play('u0', T(1, 2), 'left', 1)).toBeNull(); // السلسلة 1-2 والطرفان 1 و2
    expect(h.e.play('u1', T(5, 6), 'left', 1)).toBe('الحجر لا يطابق هذا الطرف');
    expect(h.e.play('u1', T(5, 6), 'up' as any, 2)).toBe('حركة غير صالحة');
    expect(h.e.play('u1', 'x' as any, 'left', 3)).toBe('حركة غير صالحة'); h.e.dispose();
  });
  it('توجيه الحجر على الطرفين', () => {
    const h = setup([[T(1, 2), T(0, 0)], [T(2, 4), T(1, 6)]]);
    h.e.play('u0', T(1, 2), 'left', 1);
    h.e.play('u1', T(2, 4), 'right', 1);
    const s = h.e.stateForPlayer('u0')!; expect(s.leftEnd).toBe(1); expect(s.rightEnd).toBe(4);
    expect(s.board.map(b => b.tile)).toEqual([[1, 2], [2, 4]]); h.e.dispose();
  });
});

describe('GT-DR: السحب والتمرير', () => {
  const setup = (system: 'draw' | 'block', pc: 2 | 4, hands: Tile[][], stock: Tile[]) =>
    harness(R(pc, system), { rand: fixedStarter(0), dealOverride: () => ({ hands, stock, outOfPlay: [] }) });
  it('Draw لاثنين: يسحب واحداً لكل طلب، ويمنع التمرير مع مخزون', () => {
    const h = setup('draw', 2, [[T(0, 0), T(1, 1)], [T(2, 2), T(3, 3)]], [T(5, 5), T(6, 6), T(4, 4)]);
    h.e.play('u0', T(0, 0), 'left', 1); // ليس معه حركة بعد؟ u1 لا يطابق 0 => عليه السحب
    const s = h.e.stateForPlayer('u1')!; expect(s.boneyardCount).toBe(3);
    expect(h.e.pass('u1', 1)).toBe('اسحب من المخزون أولاً');
    expect(h.e.draw('u1', 1)).toBeNull(); expect(h.e.stateForPlayer('u1')!.boneyardCount).toBe(2);
    expect(h.e.stateForPlayer('u1')!.yourHand.length).toBe(3); h.e.dispose();
  });
  it('سحب مع وجود حركة مرفوض، وتمرير مع وجود حركة مرفوض', () => {
    const h = setup('draw', 2, [[T(0, 0), T(1, 1)], [T(0, 3), T(3, 3)]], [T(5, 5)]);
    h.e.play('u0', T(0, 0), 'left', 1);
    expect(h.e.draw('u1', 1)).toBe('لديك حركة صالحة، لا يمكنك السحب');
    expect(h.e.pass('u1', 1)).toBe('لديك حركة صالحة، لا يمكنك التمرير'); h.e.dispose();
  });
  it('Block: السحب مرفوض والتمرير فقط عند عدم وجود حركة', () => {
    const h = setup('block', 2, [[T(0, 0), T(0, 4)], [T(2, 2), T(3, 3)]], []);
    h.e.play('u0', T(0, 0), 'left', 1);
    expect(h.e.draw('u1', 1)).toBe('السحب غير مسموح في Block');
    expect(h.e.pass('u1', 1)).toBeNull(); h.e.dispose();
  });
  it('أربعة + Draw: لا سحب فعلي، لا أحجار مصطنعة، تمرير عند عدم الحركة', () => {
    const h = setup('draw', 4, [[T(0, 0), T(1, 1)], [T(2, 2), T(3, 3)], [T(4, 4), T(0, 5)], [T(6, 6), T(6, 5)]], []);
    const s = h.e.stateForPlayer('u0')!; expect(s.boneyardCount).toBe(0);
    h.e.play('u0', T(0, 0), 'left', 1);
    expect(h.e.draw('u1', 1)).toBe('لا يوجد سحب فعلي في هذه التركيبة');
    expect(h.e.stateForPlayer('u1')!.yourHand.length).toBe(2);
    expect(h.e.pass('u1', 1)).toBeNull(); h.e.dispose();
  });
  it('سحب حتى المخزون وإقفال عند الفراغ وعدم وجود حركة لأحد', () => {
    const h = setup('draw', 2, [[T(0, 0), T(1, 1)], [T(2, 2), T(3, 3)]], [T(4, 4)]);
    h.e.play('u0', T(0, 0), 'left', 1);
    h.e.draw('u1', 1); // (4،4) لا يطابق 0 والمخزون فارغ الآن. u0 معه (1،1) لا يطابق 0 => إقفال
    expect(h.e.getRoundLog().length).toBe(1);
    expect(h.e.getRoundLog()[0].endReason).toBe('blocked'); h.e.dispose();
  });
});

describe('GT-EN/SC: نهاية الجولة والنقاط على المحرك', () => {
  it('دومينو لاثنين: الفائز يأخذ مجموع المتبقي (14)', () => {
    const h = harness(R(2, 'block', 100), { rand: fixedStarter(0), dealOverride: () => ({ hands: [[T(0, 0)], [T(6, 5), T(2, 1)]], stock: [], outOfPlay: [] }) });
    h.e.play('u0', T(0, 0), 'left', 1);
    const log = h.e.getRoundLog()[0]; expect(log).toMatchObject({ endReason: 'domino', winnerSide: 0, points: 14, scoresAfter: [14, 0] });
    h.e.dispose();
  });
  it('إقفال لاثنين: 10 مقابل 14 => الفائز 14', () => {
    const h = harness(R(2, 'block', 100), { rand: fixedStarter(0), dealOverride: () => ({ hands: [[T(0, 0), T(6, 4)], [T(6, 5), T(2, 1)]], stock: [], outOfPlay: [] }) });
    h.e.play('u0', T(0, 0), 'left', 1); // الأطراف 0،0. u1: (6،5) و(2،1) لا يطابقان. u0: (6،4) لا يطابق => إقفال. المتبقي: u0 10، u1 14
    expect(h.e.getRoundLog()[0]).toMatchObject({ endReason: 'blocked', winnerSide: 0, points: 14, remainingPips: [10, 14] }); h.e.dispose();
  });
  it('إقفال متعادل: صفر نقاط ثم جولة جديدة بقرعة', async () => {
    let n = 0;
    const h = harness(R(2, 'block', 100), { rand: fixedStarter(0), dealOverride: () => (n++ === 0 ? { hands: [[T(0, 0), T(6, 6)], [T(5, 5), T(1, 1)]], stock: [], outOfPlay: [] } : undefined) });
    h.e.play('u0', T(0, 0), 'left', 1);
    expect(h.e.getRoundLog()[0]).toMatchObject({ endReason: 'blocked', winnerSide: null, points: 0, scoresAfter: [0, 0] });
    await new Promise(r => setTimeout(r, 40)); expect(h.states.get('u0')!.roundNo).toBe(2); h.e.dispose();
  });
  it('دومينو لأربعة: فريق 0+2 يسجل مجموع الخصمين (19) والنقاط مشتركة بين الشريكين', () => {
    const h = harness(R(4, 'block', 100), { rand: fixedStarter(0), dealOverride: () => ({ hands: [[T(0, 0)], [T(3, 3), T(0, 1)], [T(6, 6)], [T(6, 6 - 0)]].map((x, i) => i === 3 ? [T(6, 6)] : x) as Tile[][], stock: [], outOfPlay: [] }) });
    // ملاحظة: يد المقعد 3 تحوي (6،6) أيضاً في هذا الاختبار الاصطناعي لحساب القيمة فقط
    h.e.play('u0', T(0, 0), 'left', 1);
    const st = h.e.stateForPlayer('u2')!; expect(st.players[0].score).toBe(19); expect(st.players[2].score).toBe(19); expect(st.players[1].score).toBe(0);
    h.e.dispose();
  });
  it('نهاية المباراة عند بلوغ الهدف 20 وتسجيل النتيجة', () => {
    const h = harness(R(2, 'block', 20), { rand: fixedStarter(0), dealOverride: () => ({ hands: [[T(0, 0)], [T(6, 6), T(5, 5)]], stock: [], outOfPlay: [] }) });
    h.e.play('u0', T(0, 0), 'left', 1);
    const r = h.ended()!; expect(r.winnerId).toBe('u0'); expect(r.players[0]).toMatchObject({ finalScore: 22, result: 'WIN' }); expect(r.players[1].result).toBe('LOSS');
    expect(h.e.isFinished()).toBe(true);
    expect(h.e.play('u1', T(6, 6), 'left', 1)).toBe('المباراة انتهت'); h.e.dispose();
  });
  it('لا تنتهي المباراة قبل الهدف', () => {
    const h = harness(R(2, 'block', 50), { rand: fixedStarter(0), dealOverride: () => ({ hands: [[T(0, 0)], [T(6, 6), T(5, 5)]], stock: [], outOfPlay: [] }) });
    h.e.play('u0', T(0, 0), 'left', 1); expect(h.e.isFinished()).toBe(false); h.e.dispose();
  });
});

describe('GT-SV: الأمن والسرّية', () => {
  it('الحالة المرسلة تحوي يد اللاعب فقط ولا مخزوناً ولا أحجاراً خارجية', () => {
    for (const [pc, system] of [[2, 'draw'], [2, 'block'], [4, 'draw'], [4, 'block']] as const) {
      const h = harness(R(pc, system)); const s = h.states.get('u0')!;
      const txt = JSON.stringify(s); expect(s.yourHand.length).toBe(7);
      expect(s.players.every(p => p.tileCount === 7)).toBe(true);
      expect(txt).not.toContain('stock'); expect(txt).not.toContain('outOfPlay');
      expect(s.boneyardCount).toBe(pc === 2 && system === 'draw' ? 14 : 0);
      const others = h.e.stateForPlayer('u1')!.yourHand.map(t => `${t}`);
      s.yourHand.forEach(t => expect(others).not.toContain(`${t}`)); h.e.dispose();
    }
  });
  it('لقطة قديمة غير متوافقة تُرفض', () => {
    expect(() => MatchEngine.restore('x', JSON.stringify({ rules: {} }), { onState() {}, onNotice() {}, onEnd() {}, onSnapshot() {} })).toThrow();
  });
  it('تسلسل وحفظ واستعادة', () => {
    const h = harness(R(2, 'draw')); const json = h.e.serialize();
    const r = MatchEngine.restore('m1', json, { onState() {}, onNotice() {}, onEnd() {}, onSnapshot() {} });
    expect(r.stateForPlayer('u0')!.yourHand).toEqual(h.e.stateForPlayer('u0')!.yourHand); r.dispose(); h.e.dispose();
  });
  it('انسحاب لاثنين: المنسحب يخسر. أربعة: الفريق الآخر يفوز', () => {
    const a = harness(R(2)); a.e.quit('u0'); expect(a.ended()!.winnerId).toBe('u1'); expect(a.ended()!.players[0].result).toBe('QUIT');
    const b = harness(R(4)); b.e.quit('u0'); const r = b.ended()!; expect(r.players.map(p => p.result)).toEqual(['QUIT', 'WIN', 'LOSS', 'WIN']);
  });
});

describe('محاكاة كاملة بالبوتات: كل التركيبات الأربع (property)', () => {
  for (const pc of [2, 4] as const) for (const system of ['draw', 'block'] as const) {
    it(`${pc} لاعبين + ${system}: 150 جولة، كل حركة قانونية، ثوابت 28، تنتهي المباراة`, () => {
      let rounds = 0;
      for (let g = 0; g < 30; g++) {
        const rules = R(pc, system, 50); let guard = 0; let total28 = true;
        const h = harness(rules, { roundDelayMs: 0 });
        const act = () => {
          const cur = [...h.states.values()][0].currentTurnSeat;
          const id = `u${cur}`; const st = h.e.stateForPlayer(id)!;
          // ثابت: مجموع الأحجار في اليد + السلسلة + المخزون + الخارج = 28
          const snap = JSON.parse(h.e.serialize());
          const count = snap.hands.flat().length + snap.board.length + snap.stock.length + snap.outOfPlay.length;
          if (count !== 28) total28 = false;
          const a = planBotAction(st, rules);
          const before = a.type;
          const err = a.type === 'play' ? h.e.play(id, a.tile, a.side, ++guard) : a.type === 'draw' ? h.e.draw(id, ++guard) : h.e.pass(id, ++guard);
          expect(err, `${before} رفضه المحرك`).toBeNull();
        };
        let steps = 0;
        while (!h.e.isFinished() && steps++ < 5000) {
          const s = h.e.stateForPlayer('u0')!;
          if (s.status === 'round-end') { (h.e as any).startRound(); rounds++; continue; }
          act();
        }
        expect(h.e.isFinished()).toBe(true); expect(total28).toBe(true);
        const log = h.e.getRoundLog(); rounds += log.length;
        log.forEach(l => { expect(l.turnOrder.length).toBe(pc); expect(l.starterSeat).toBeGreaterThanOrEqual(0); });
        // لا يسجل جانبان في الجولة نفسها
        log.forEach((l, i) => { const prev = i ? log[i - 1].scoresAfter : l.scoresAfter.map(() => 0); const d = l.scoresAfter.map((v, k) => v - prev[k]); expect(d.filter(x => x > 0).length).toBeLessThanOrEqual(1); });
        h.e.dispose();
      }
      expect(rounds).toBeGreaterThan(30);
    });
  }
});

describe('مهلة الانقطاع بدون مؤقت دور (لا تجمّد الجولة)', () => {
  const noTimer = (grace = 60) => makeRules({ playerCount: 2, system: 'block', targetScore: 100, turnSeconds: 0, disconnectGraceSeconds: grace });
  it('صاحب الدور المتصل: لا مؤقت (السلوك السابق)', () => {
    const h = harness(noTimer()); expect(h.states.get('u0')!.turnDeadlineAt).toBeNull(); h.e.dispose();
  });
  it('انقطاع صاحب الدور يبدأ المهلة ويلعب الخادم عنه بعد انتهائها ويمرّر الدور', () => {
    vi.useFakeTimers();
    try {
      const h = harness(noTimer(5)); const turn = h.states.get('u0')!.currentTurnSeat; const id = `u${turn}`;
      h.e.setConnected(id, false);
      const st = h.states.get(id === 'u0' ? 'u1' : 'u0')!; expect(st.turnDeadlineAt).not.toBeNull();
      const handBefore = h.e.stateForPlayer(id)!.yourHand.length;
      vi.advanceTimersByTime(5300);
      const after = h.e.stateForPlayer(id)!;
      expect(after.currentTurnSeat).not.toBe(turn); // الدور انتقل: لم تتجمد الجولة
      expect(after.yourHand.length).toBeLessThanOrEqual(handBefore);
      h.e.dispose();
    } finally { vi.useRealTimers(); }
  });
  it('عودة صاحب الدور قبل انتهاء المهلة تلغيها ويحتفظ بدوره ويده', () => {
    vi.useFakeTimers();
    try {
      const h = harness(noTimer(5)); const turn = h.states.get('u0')!.currentTurnSeat; const id = `u${turn}`;
      const hand = JSON.stringify(h.e.stateForPlayer(id)!.yourHand);
      h.e.setConnected(id, false); vi.advanceTimersByTime(3000); h.e.setConnected(id, true);
      expect(h.states.get(id)!.turnDeadlineAt).toBeNull();
      vi.advanceTimersByTime(20000);
      const s = h.e.stateForPlayer(id)!; expect(s.currentTurnSeat).toBe(turn); expect(JSON.stringify(s.yourHand)).toBe(hand);
      h.e.dispose();
    } finally { vi.useRealTimers(); }
  });
  it('مؤقت الدور العادي يعمل كما كان حتى مع متصل', () => {
    vi.useFakeTimers();
    try {
      const h = harness(makeRules({ playerCount: 2, system: 'block', targetScore: 100, turnSeconds: 5 })); const turn = h.states.get('u0')!.currentTurnSeat;
      vi.advanceTimersByTime(5300); expect(h.e.stateForPlayer('u0')!.currentTurnSeat).not.toBe(turn); h.e.dispose();
    } finally { vi.useRealTimers(); }
  });
  it('مؤقت 120 ثانية وانقطاع صاحب الدور: يُقصَّر إلى 60 ثانية (إلزامي)', () => {
    vi.useFakeTimers();
    try {
      const h = harness(makeRules({ playerCount: 2, system: 'block', targetScore: 100, turnSeconds: 120 })); const turn = h.states.get('u0')!.currentTurnSeat; const id = `u${turn}`;
      h.e.setConnected(id, false); vi.advanceTimersByTime(59000);
      expect(h.e.stateForPlayer(id)!.currentTurnSeat).toBe(turn);
      vi.advanceTimersByTime(1500); expect(h.e.stateForPlayer(id)!.currentTurnSeat).not.toBe(turn); h.e.dispose();
    } finally { vi.useRealTimers(); }
  });
  it('مهلة 60 افتراضية بلا مؤقت: لا لعب قبل 60 ثانية', () => {
    vi.useFakeTimers();
    try {
      const h = harness(noTimer()); const turn = h.states.get('u0')!.currentTurnSeat; const id = `u${turn}`;
      h.e.setConnected(id, false); vi.advanceTimersByTime(59000);
      expect(h.e.stateForPlayer(id)!.currentTurnSeat).toBe(turn);
      vi.advanceTimersByTime(1500); expect(h.e.stateForPlayer(id)!.currentTurnSeat).not.toBe(turn); h.e.dispose();
    } finally { vi.useRealTimers(); }
  });
});

