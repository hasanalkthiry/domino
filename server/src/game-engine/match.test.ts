import { describe, it, expect, vi } from 'vitest';
import { MatchEngine, type EngineEvents, type MatchResult } from './match';
import { CLASSIC_RULES, type MatchStateForPlayer, type Tile, type RuleSet } from '../../../shared/types/index';
import { legalMoves } from '../../../shared/game-rules/index';

const players = [
  { id: 'p1', username: 'a', displayName: 'أ', avatarUrl: null },
  { id: 'p2', username: 'b', displayName: 'ب', avatarUrl: null },
];

function setup(rules: Partial<RuleSet> = {}) {
  const states = new Map<string, MatchStateForPlayer>();
  const notices: string[] = [];
  let result: MatchResult | null = null;
  const snapshots: string[] = [];
  const events: EngineEvents = {
    onState: (pid, st) => states.set(pid, st),
    onNotice: (t) => notices.push(t),
    onEnd: (r) => { result = r; },
    onSnapshot: (j) => snapshots.push(j),
  };
  const eng = new MatchEngine('m1', players, { ...CLASSIC_RULES, turnSeconds: 0, ...rules }, events);
  return { eng, states, notices, snapshots, resultRef: () => result };
}

/** يلعب أول حركة صالحة لصاحب الدور الحالي، يرجع false إن لم توجد */
function playAny(eng: MatchEngine, states: Map<string, MatchStateForPlayer>): boolean {
  const st = [...states.values()][0];
  const seat = st.currentTurnSeat;
  const pid = st.players[seat].id;
  const hand = states.get(pid)!.yourHand;
  const moves = legalMoves(hand, st.leftEnd, st.rightEnd);
  if (!moves.length) return false;
  const t = moves[0];
  const side = st.board.length === 0 ? 'left' : (t[0] === st.rightEnd || t[1] === st.rightEnd ? 'right' : 'left');
  const err = eng.play(pid, t, side as any, seq++);
  expect(err).toBeNull();
  return true;
}
let seq = 1;

describe('MatchEngine', () => {
  it('يبدأ بتوزيع 7 لكل لاعب ويبث الحالة للطرفين', () => {
    const { states } = setup();
    expect(states.size).toBe(2);
    for (const st of states.values()) {
      expect(st.yourHand.length).toBe(7);
      expect(st.players.length).toBe(2);
      expect(st.status).toBe('playing');
      // لا يرى اللاعب أحجار خصمه
      const opp = st.players.find(p => p.seat !== st.yourSeat)!;
      expect((opp as any).hand).toBeUndefined();
      expect(opp.tileCount).toBe(7);
    }
  });
  it('يرفض الحركة من غير صاحب الدور', () => {
    const { eng, states } = setup();
    const st = [...states.values()][0];
    const notTurn = st.players.find(p => p.seat !== st.currentTurnSeat)!;
    const err = eng.play(notTurn.id, [0, 0], 'left', seq++);
    expect(err).toBe('ليس دورك');
  });
  it('يرفض حجراً ليس في اليد', () => {
    const { eng, states } = setup();
    const st = [...states.values()][0];
    const pid = st.players[st.currentTurnSeat].id;
    const hand = states.get(pid)!.yourHand;
    const foreign: Tile = hand.some(t => t[0] === 0 && t[1] === 0) ? [6, 5] : [0, 0];
    if (hand.some(t => t[0] === foreign[0] && t[1] === foreign[1])) return;
    expect(eng.play(pid, foreign, 'left', seq++)).toBe('الحجر ليس في يدك');
  });
  it('يرفض تكرار نفس seq (idempotency)', () => {
    const { eng, states } = setup();
    const st = [...states.values()][0];
    const pid = st.players[st.currentTurnSeat].id;
    const hand = states.get(pid)!.yourHand;
    const s = seq++;
    const err1 = eng.play(pid, hand[0], 'left', s);
    expect(err1).toBeNull();
    // نفس seq من نفس اللاعب يُتجاهل بصمت
    const err2 = eng.play(pid, hand[1] ?? hand[0], 'left', s);
    expect(err2).toBeNull();
  });
  it('السحب ممنوع عند وجود حركة صالحة', () => {
    const { eng, states } = setup();
    const st = [...states.values()][0];
    const pid = st.players[st.currentTurnSeat].id;
    const hand = states.get(pid)!.yourHand;
    if (hand.length) {
      // طاولة فارغة = كل حجر صالح
      expect(eng.draw(pid, seq++)).toBe('لديك حركة صالحة، لا يمكنك السحب');
    }
  });
  it('التمرير ممنوع عند وجود حركة', () => {
    const { eng, states } = setup();
    const st = [...states.values()][0];
    const pid = st.players[st.currentTurnSeat].id;
    expect(eng.pass(pid, seq++)).toBe('لديك حركة صالحة');
  });
  it('مباراة كاملة آلياً تنتهي بفائز ونتيجة مسجلة', () => {
    const { eng, states, resultRef } = setup({ targetScore: 10 });
    let guard = 0;
    while (!resultRef() && guard++ < 2000) {
      if (!playAny(eng, states)) {
        const st = [...states.values()][0];
        const pid = st.players[st.currentTurnSeat].id;
        if (st.boneyardCount > 0) eng.draw(pid, seq++);
        else eng.pass(pid, seq++);
      }
      // قد تنتهي جولة وتبدأ أخرى بعد 4 ثوان — نسرّع الزمن
      if (!resultRef() && eng.isFinished() === false && guard % 100 === 0) vi.advanceTimersByTime?.(5000);
    }
    const r = resultRef();
    expect(r).toBeTruthy();
    expect(r!.players.length).toBe(2);
    expect(r!.winnerId).toBeTruthy();
    expect(r!.players.some(p => p.result === 'WIN')).toBe(true);
  }, 20000);
  it('الانسحاب يحسم المباراة للخصم', () => {
    const { eng, resultRef } = setup();
    eng.quit('p1');
    const r = resultRef()!;
    expect(r.winnerId).toBe('p2');
    expect(r.players.find(p => p.id === 'p1')!.result).toBe('QUIT');
  });
  it('اللقطة والاستعادة تحفظان الحالة', () => {
    const { eng, states, snapshots } = setup();
    playAny(eng, states);
    const json = snapshots[snapshots.length - 1];
    const states2 = new Map<string, MatchStateForPlayer>();
    const restored = MatchEngine.restore('m1', json, {
      onState: (pid, st) => states2.set(pid, st),
      onNotice: () => {}, onEnd: () => {}, onSnapshot: () => {},
    });
    restored.broadcast();
    const a = [...states.values()][0], b = [...states2.values()][0];
    expect(b.board.length).toBe(a.board.length);
    expect(b.yourHand).toEqual(a.yourHand);
    expect(b.currentTurnSeat).toBe(a.currentTurnSeat);
  });
});

describe('وضع الفرق 2 ضد 2', () => {
  const players4 = [
    { id: 'p1', username: 'a', displayName: 'أ', avatarUrl: null },
    { id: 'p2', username: 'b', displayName: 'ب', avatarUrl: null },
    { id: 'p3', username: 'c', displayName: 'ج', avatarUrl: null },
    { id: 'p4', username: 'd', displayName: 'د', avatarUrl: null },
  ];
  function setupTeams() {
    const states = new Map<string, MatchStateForPlayer>();
    let result: MatchResult | null = null;
    const events: EngineEvents = {
      onState: (pid, st) => states.set(pid, st),
      onNotice: () => {},
      onEnd: (r) => { result = r; },
      onSnapshot: () => {},
    };
    const eng = new MatchEngine('mT', players4,
      { ...CLASSIC_RULES, playerCount: 4 as const, teams: true, turnSeconds: 0, targetScore: 1 }, events);
    return { eng, states, resultRef: () => result };
  }

  it('نقاط الفريق مشتركة والفوز/الخسارة للشريكين معاً', () => {
    const { eng, states, resultRef } = setupTeams();
    let guard = 0;
    while (!resultRef() && guard++ < 2000) {
      if (!playAny(eng, states)) {
        const st = [...states.values()][0];
        const pid = st.players[st.currentTurnSeat].id;
        if (st.boneyardCount > 0) eng.draw(pid, seq++);
        else eng.pass(pid, seq++);
      }
    }
    const r = resultRef();
    expect(r).toBeTruthy();
    const bySeat = [...r!.players].sort((a, b) => a.seat - b.seat);
    // الفريقان: مقاعد 0+2 و1+3
    expect(bySeat[0].result).toBe(bySeat[2].result);
    expect(bySeat[1].result).toBe(bySeat[3].result);
    expect(bySeat[0].result).not.toBe(bySeat[1].result);
    expect(bySeat[0].finalScore).toBe(bySeat[2].finalScore);
    expect(bySeat[1].finalScore).toBe(bySeat[3].finalScore);
  }, 20000);

  it('انسحاب لاعب يحسم المباراة للفريق الخصم كاملاً', () => {
    const { eng, resultRef } = setupTeams();
    eng.quit('p1');
    const r = resultRef()!;
    expect(r.players.find(p => p.id === 'p1')!.result).toBe('QUIT');
    expect(r.players.find(p => p.id === 'p3')!.result).toBe('LOSS'); // شريك المنسحب
    expect(r.players.find(p => p.id === 'p2')!.result).toBe('WIN');
    expect(r.players.find(p => p.id === 'p4')!.result).toBe('WIN');
  });
});
