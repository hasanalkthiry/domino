import type { RuleSet, Tile } from '../types/index.js';

/** محرك قواعد الدومينو النقي — بلا حالة خارجية، قابل للاختبار بالكامل */

export function makeDeck(): Tile[] {
  const d: Tile[] = [];
  for (let a = 0; a <= 6; a++) for (let b = a; b <= 6; b++) d.push([a, b]);
  return d;
}

/** خلط CSPRNG (Node أو المتصفح) */
export function shuffle<T>(arr: T[], rand: (n: number) => number = cryptoRandInt): T[] {
  const a = arr.slice();
  for (let i = a.length - 1; i > 0; i--) {
    const j = rand(i + 1);
    [a[i], a[j]] = [a[j], a[i]];
  }
  return a;
}
export function cryptoRandInt(n: number): number {
  const buf = new Uint32Array(1);
  (globalThis.crypto as Crypto).getRandomValues(buf);
  return buf[0] % n;
}

export const pips = (t: Tile) => t[0] + t[1];
export const isDouble = (t: Tile) => t[0] === t[1];

/** هل يمكن وضع الحجر على طرف؟ */
export function canPlaceOn(tile: Tile, end: number | null): boolean {
  if (end === null) return true;
  return tile[0] === end || tile[1] === end;
}
export function canPlace(tile: Tile, leftEnd: number | null, rightEnd: number | null): boolean {
  return canPlaceOn(tile, leftEnd) || canPlaceOn(tile, rightEnd);
}
/** توجيه الحجر بحيث يلاصق الطرف المطلوب؛ يعيد الحجر بالترتيب الصحيح */
export function orient(tile: Tile, side: 'left' | 'right', leftEnd: number, rightEnd: number): Tile {
  const end = side === 'left' ? leftEnd : rightEnd;
  if (side === 'left') return tile[1] === end ? tile : [tile[1], tile[0]];
  return tile[0] === end ? tile : [tile[1], tile[0]];
}
/** الطرف الجديد بعد وضع حجر موجّه */
export function newEnd(placed: Tile, side: 'left' | 'right'): number {
  return side === 'left' ? placed[0] : placed[1];
}

export function legalMoves(hand: Tile[], leftEnd: number | null, rightEnd: number | null): Tile[] {
  return hand.filter(t => canPlace(t, leftEnd, rightEnd));
}

/** من يبدأ الجولة حسب القواعد؛ يعيد فهرس اللاعب */
export function startingPlayer(hands: Tile[][], rules: RuleSet, rand: (n: number) => number = cryptoRandInt): number {
  if (rules.starter === 'random') return rand(hands.length);
  const wanted = rules.starter === 'double-six' ? 6 : null;
  for (let v = wanted ?? 6; v >= (wanted ?? 0); v--) {
    for (let i = 0; i < hands.length; i++) {
      if (hands[i].some(t => isDouble(t) && t[0] === v)) return i;
    }
    if (wanted !== null) break;
  }
  return 0;
}

/** توزيع الأحجار: يعيد الأيدي والكومة */
export function deal(rules: RuleSet, rand: (n: number) => number = cryptoRandInt): { hands: Tile[][]; boneyard: Tile[] } {
  const deck = shuffle(makeDeck(), rand);
  const hands: Tile[][] = [];
  for (let i = 0; i < rules.playerCount; i++) hands.push(deck.splice(0, rules.handSize));
  return { hands, boneyard: deck };
}

/** مجموع نقاط يد */
export function handPips(hand: Tile[]): number {
  return hand.reduce((s, t) => s + pips(t), 0);
}

export interface RoundEndResult {
  reason: 'domino' | 'blocked';
  /** فهرس الفائز بالجولة (أو فريق) */
  winnerIndex: number;
  /** النقاط المكتسبة */
  points: number;
}

/** فريق المقعد: افتراضياً 0+2 ضد 1+3؛ وضع 1 ضد 3: المقعد 0 وحده ضد البقية */
export function teamOf(seat: number, rules: RuleSet): number {
  return rules.layout === '1v3' ? (seat === 0 ? 0 : 1) : seat % 2;
}

/** احتساب نهاية الجولة حسب القواعد */
export function scoreRound(hands: Tile[][], dominoBy: number | null, rules: RuleSet): RoundEndResult {
  // فرق (2 ضد 2): المقاعد 0+2 ضد 1+3
  if (rules.teams && hands.length === 4) {
    const teamTotals = [0, 0];
    hands.forEach((h, i) => { teamTotals[teamOf(i, rules)] += handPips(h); });
    if (dominoBy !== null) {
      // دومينو: الفريق يسجل مجموع نقاط أيدي الفريق الخصم
      return { reason: 'domino', winnerIndex: dominoBy, points: teamTotals[1 - teamOf(dominoBy, rules)] };
    }
    // إقفال: الفريق صاحب أقل مجموع يفوز (عند التعادل فريق المقعد 0)
    const winTeam = teamTotals[0] <= teamTotals[1] ? 0 : 1; // فهرس الفريق؛ المقعد 0 أو 1 ينتمي لكل فريق في كل التخطيطات
    const points = rules.blockedScoring === 'all-pips'
      ? teamTotals[1 - winTeam]
      : teamTotals[1 - winTeam] - teamTotals[winTeam];
    return { reason: 'blocked', winnerIndex: winTeam, points: Math.max(points, 0) };
  }
  const totals = hands.map(handPips);
  if (dominoBy !== null) {
    const points = totals.reduce((s, t, i) => (i === dominoBy ? s : s + t), 0);
    return { reason: 'domino', winnerIndex: dominoBy, points };
  }
  // إقفال: الأقل نقاطاً متبقية يفوز (عند التعادل يفوز الأقرب للبادئ بترتيب الجلوس)
  let min = Infinity;
  totals.forEach(t => { if (t < min) min = t; });
  const winnerIndex = totals.indexOf(min);
  const othersSum = totals.reduce((s, t, i) => (i === winnerIndex ? s : s + t), 0);
  const points = rules.blockedScoring === 'all-pips'
    ? othersSum
    : othersSum - min; // difference: مجموع نقاط الخصوم ناقص نقاط الفائز
  return { reason: 'blocked', winnerIndex, points: Math.max(points, 0) };
}

/** هل انتهت المباراة؟ يعيد فهرس الفائز أو -1 */
export function matchWinner(scores: number[], rules: RuleSet): number {
  for (let i = 0; i < scores.length; i++) if (scores[i] >= rules.targetScore) return i;
  return -1;
}
