// محرك المباراة 2.0، أُعيد بناؤه من الصفر على القواعد الرسمية (GAMEPLAY_RULES.md). الخادم هو السلطة الوحيدة.
import {
  cryptoRandInt, deal, drawEnabled, handPips, hasLegalMove, isBlocked, matchWinnerSide,
  canPlaceOn, orient, scoreRound, sideCount, sideOf, type Rand,
} from '../../../shared/game-rules/index.js';
import type { BoardPlacedTile, MatchStateForPlayer, PlayerPublic, RoundLogEntry, RuleSet, Tile } from '../../../shared/types/index.js';

export interface MatchPlayerInfo { id: string; username: string; displayName: string; avatarUrl: string | null }
export interface EngineEvents {
  onState(playerId: string, state: MatchStateForPlayer): void;
  onNotice(text: string): void;
  onEnd(result: MatchResult): void;
  onSnapshot(json: string): void;
}
export interface MatchResult {
  winnerId: string | null; winReason: string;
  players: { id: string; seat: number; finalScore: number; pipsLeft: number; result: string }[];
  rounds: RoundLogEntry[];
}
export interface EngineOptions {
  rand?: Rand; roundDelayMs?: number;
  /** للاختبارات فقط: توزيع محدد لجولة معينة (يتخطى الخلط). لا يستعمله الإنتاج */
  dealOverride?: (roundNo: number) => import('../../../shared/game-rules/index.js').Deal | undefined;
}

interface SeatState { player: MatchPlayerInfo; hand: Tile[]; connected: boolean }
type Phase = 'playing' | 'round-end' | 'finished';

export class MatchEngine {
  readonly id: string;
  private rules: RuleSet;
  private seats: SeatState[];
  private board: BoardPlacedTile[] = [];
  private leftEnd: number | null = null;
  private rightEnd: number | null = null;
  private stock: Tile[] = [];
  private outOfPlay: Tile[] = []; // Block للاثنين: غير موزعة، لا تُرسل لأحد
  private turn = 0;
  private starterSeat = 0;
  private turnOrder: number[] = [];
  private sideScores: number[];
  private roundNo = 0;
  private tileSeq = 0;
  private phase: Phase = 'playing';
  private lastSeqHandled = new Map<string, number>();
  private roundLog: RoundLogEntry[] = [];
  private turnDeadline: number | null = null;
  private turnTimer: NodeJS.Timeout | null = null;
  private nextRoundTimer: NodeJS.Timeout | null = null;
  private events: EngineEvents;
  private rand: Rand;
  private roundDelayMs: number;
  private dealOverride?: EngineOptions['dealOverride'];

  constructor(id: string, players: MatchPlayerInfo[], rules: RuleSet, events: EngineEvents, opts: EngineOptions = {}) {
    if (players.length !== rules.playerCount) throw new Error('player count mismatch');
    this.id = id; this.rules = rules; this.events = events;
    this.rand = opts.rand ?? cryptoRandInt;
    this.roundDelayMs = opts.roundDelayMs ?? 4000;
    this.dealOverride = opts.dealOverride;
    this.seats = players.map(p => ({ player: p, hand: [], connected: true }));
    this.sideScores = new Array(sideCount(rules.playerCount)).fill(0);
    this.startRound();
  }

  // ───────── الجولة
  private startRound() {
    this.roundNo++;
    this.phase = 'playing';
    this.board = []; this.leftEnd = null; this.rightEnd = null; this.tileSeq = 0;
    const d = this.dealOverride?.(this.roundNo) ?? deal(this.rules, this.rand);
    this.seats.forEach((s, i) => { s.hand = d.hands[i]; });
    this.stock = d.stock; this.outOfPlay = d.outOfPlay;
    // قرعة جديدة في بداية كل جولة على الخادم فقط (D-07، D-14)، وتُسجَّل
    const n = this.seats.length;
    this.starterSeat = this.rand(n);
    this.turnOrder = Array.from({ length: n }, (_, k) => (this.starterSeat + k) % n);
    this.turn = this.starterSeat;
    this.armTurnTimer();
    this.broadcast();
  }

  private armTurnTimer() {
    if (this.turnTimer) clearTimeout(this.turnTimer);
    this.turnTimer = null; this.turnDeadline = null;
    if (this.phase !== 'playing') return;
    // مؤقت الدور العادي؛ وإن كان معطلاً (0) فمهلة الانقطاع تحمي الجولة من التجمد عند غياب صاحب الدور
    const grace = this.rules.disconnectGraceSeconds; const away = !this.seats[this.turn]?.connected && grace > 0;
    const secs = this.rules.turnSeconds > 0 ? (away ? Math.min(this.rules.turnSeconds, grace) : this.rules.turnSeconds) : (away ? grace : 0);
    if (secs > 0) {
      this.turnDeadline = Date.now() + secs * 1000;
      this.turnTimer = setTimeout(() => this.handleTimeout(), secs * 1000 + 250);
    }
  }

  /** انتهاء مؤقت الدور (U-04، افتراض معلق): يلعب الخادم عن اللاعب بقرار حتمي ضمن القواعد نفسها */
  private handleTimeout() {
    if (this.phase !== 'playing') return;
    const seat = this.turn; const h = this.seats[seat].hand;
    const moves = h.filter(t => canPlaceOn(t, this.leftEnd) || canPlaceOn(t, this.rightEnd));
    if (moves.length) {
      const t = moves[0];
      const side: 'left' | 'right' = this.board.length === 0 || canPlaceOn(t, this.leftEnd) ? 'left' : 'right';
      this.applyPlay(seat, t, side); return;
    }
    if (this.canDraw()) { this.applyDraw(seat); return; }
    this.applyPass(seat);
  }

  private canDraw() { return drawEnabled(this.rules) && this.stock.length > 0; }

  private seatOf(playerId: string) { return this.seats.findIndex(s => s.player.id === playerId); }
  private guard(playerId: string, seq: number): { seat: number } | { err: string | null } {
    const seat = this.seatOf(playerId);
    if (seat < 0) return { err: 'لست في هذه المباراة' };
    if (this.phase === 'finished') return { err: 'المباراة انتهت' };
    if (this.isDup(playerId, seq)) return { err: null };
    if (this.phase !== 'playing') return { err: 'الجولة منتهية' };
    if (seat !== this.turn) return { err: 'ليس دورك' };
    return { seat };
  }

  // ───────── الأوامر العامة (نوايا من العميل)
  play(playerId: string, tile: Tile, side: 'left' | 'right', seq: number): string | null {
    const g = this.guard(playerId, seq); if ('err' in g) return g.err;
    if (!Array.isArray(tile) || tile.length !== 2 || (side !== 'left' && side !== 'right')) return 'حركة غير صالحة';
    const err = this.applyPlay(g.seat, tile, side);
    if (!err) this.lastSeqHandled.set(playerId, seq);
    return err;
  }
  draw(playerId: string, seq: number): string | null {
    const g = this.guard(playerId, seq); if ('err' in g) return g.err;
    const err = this.applyDraw(g.seat);
    if (!err) this.lastSeqHandled.set(playerId, seq);
    return err;
  }
  pass(playerId: string, seq: number): string | null {
    const g = this.guard(playerId, seq); if ('err' in g) return g.err;
    const err = this.applyPass(g.seat);
    if (!err) this.lastSeqHandled.set(playerId, seq);
    return err;
  }

  // ───────── التنفيذ
  private applyPlay(seat: number, tile: Tile, side: 'left' | 'right'): string | null {
    const s = this.seats[seat];
    const idx = s.hand.findIndex(h => h[0] === tile[0] && h[1] === tile[1]);
    if (idx < 0) return 'الحجر ليس في يدك';
    let placed: Tile;
    if (this.board.length === 0) {
      placed = [s.hand[idx][0], s.hand[idx][1]]; // أول حجر: أي حجر (U-02)
    } else {
      const o = orient(s.hand[idx], side, this.leftEnd!, this.rightEnd!);
      if (!o) return 'الحجر لا يطابق هذا الطرف';
      placed = o;
    }
    const entry: BoardPlacedTile = { tile: placed, by: s.player.id, seq: ++this.tileSeq };
    if (this.board.length === 0) { this.board.push(entry); this.leftEnd = placed[0]; this.rightEnd = placed[1]; }
    else if (side === 'left') { this.board.unshift(entry); this.leftEnd = placed[0]; }
    else { this.board.push(entry); this.rightEnd = placed[1]; }
    s.hand.splice(idx, 1);
    if (s.hand.length === 0) { this.endRound(seat); return null; }
    if (isBlocked(this.seats.map(x => x.hand), this.stock.length, this.leftEnd, this.rightEnd)) { this.endRound(null); return null; }
    this.nextTurn();
    return null;
  }

  private applyDraw(seat: number): string | null {
    if (!drawEnabled(this.rules)) return this.rules.system === 'block' ? 'السحب غير مسموح في Block' : 'لا يوجد سحب فعلي في هذه التركيبة';
    if (!this.stock.length) return 'المخزون فارغ';
    const s = this.seats[seat];
    if (hasLegalMove(s.hand, this.leftEnd, this.rightEnd)) return 'لديك حركة صالحة، لا يمكنك السحب';
    s.hand.push(this.stock.pop()!);
    if (isBlocked(this.seats.map(x => x.hand), this.stock.length, this.leftEnd, this.rightEnd)) { this.endRound(null); return null; }
    this.armTurnTimer(); this.broadcast();
    return null;
  }

  private applyPass(seat: number): string | null {
    const s = this.seats[seat];
    if (hasLegalMove(s.hand, this.leftEnd, this.rightEnd)) return 'لديك حركة صالحة، لا يمكنك التمرير';
    if (this.canDraw()) return 'اسحب من المخزون أولاً';
    if (isBlocked(this.seats.map(x => x.hand), this.stock.length, this.leftEnd, this.rightEnd)) { this.endRound(null); return null; }
    this.nextTurn();
    return null;
  }

  private nextTurn() {
    this.turn = (this.turn + 1) % this.seats.length; // ترتيب المقاعد (U-03، افتراض)
    this.armTurnTimer(); this.broadcast();
  }

  private endRound(dominoSeat: number | null) {
    if (this.turnTimer) { clearTimeout(this.turnTimer); this.turnTimer = null; }
    this.turnDeadline = null;
    const res = scoreRound(this.seats.map(s => s.hand), this.rules.playerCount as 2 | 4, dominoSeat);
    if (res.winnerSide !== null) this.sideScores[res.winnerSide] += res.points;
    this.roundLog.push({
      roundNo: this.roundNo, starterSeat: this.starterSeat, turnOrder: this.turnOrder.slice(),
      endReason: res.reason, winnerSide: res.winnerSide, points: res.points,
      remainingPips: res.remaining, scoresAfter: this.sideScores.slice(),
    });
    const mw = matchWinnerSide(this.sideScores, this.rules.targetScore);
    if (mw >= 0) { this.finishBySide(mw, res.reason === 'domino' ? 'وصل لنقاط الهدف بدومينو' : 'وصل لنقاط الهدف بإقفال'); return; }
    this.phase = 'round-end';
    const who = res.winnerSide === null ? null : this.sideName(res.winnerSide);
    this.events.onNotice(who === null ? `انتهت الجولة ${this.roundNo} بالإقفال وتعادل المجموعان: صفر نقاط` : `انتهت الجولة ${this.roundNo}! فاز ${who} بـ ${res.points} نقطة`);
    this.broadcast();
    this.nextRoundTimer = setTimeout(() => { if (this.phase === 'round-end') this.startRound(); }, this.roundDelayMs);
  }

  private sideName(side: number) {
    const names = this.seats.filter((_, i) => sideOf(i, this.rules.playerCount) === side).map(s => s.player.displayName);
    return this.rules.playerCount === 4 ? `فريق ${names.join(' و')}` : names[0];
  }

  // ───────── الانسحاب والاتصال
  /** انسحاب: لاعبان: الخارج يخسر. أربعة: يفوز الفريق الآخر (افتراض معلق U-13) */
  quit(playerId: string) {
    if (this.phase === 'finished') return;
    const seat = this.seatOf(playerId); if (seat < 0) return;
    const mySide = sideOf(seat, this.rules.playerCount);
    const winSide = (mySide + 1) % sideCount(this.rules.playerCount);
    this.finishBySide(winSide, `انسحاب ${this.seats[seat].player.displayName}`, seat);
  }
  setConnected(playerId: string, connected: boolean) {
    const seat = this.seatOf(playerId);
    if (seat >= 0) {
      this.seats[seat].connected = connected;
      // مهلة الانقطاع (60 ثانية) إلزامية حتى بلا مؤقت دور. بلا مؤقت: عودة صاحب الدور تلغيها فيستعيد دوره.
      // بمؤقت: الانقطاع يقصّر المتبقي إلى المهلة إن كان أطول منها، والعودة لا تعيد التمديد (لا تلاعب بالانقطاع المتكرر)
      if (seat === this.turn && this.phase === 'playing') {
        const grace = this.rules.disconnectGraceSeconds;
        if (!connected) {
          if (this.rules.turnSeconds === 0 || (this.turnDeadline !== null && grace > 0 && this.turnDeadline - Date.now() > grace * 1000)) this.armTurnTimer();
        } else if (this.rules.turnSeconds === 0) this.armTurnTimer();
      }
      this.broadcast();
    }
  }
  playerIds(): string[] { return this.seats.map(s => s.player.id); }
  /** بث الحالة للجميع (بعد الاستعادة) */
  kick() { this.broadcast(); }

  private finishBySide(winSide: number, winReason: string, quitterSeat = -1) {
    this.phase = 'finished';
    if (this.turnTimer) clearTimeout(this.turnTimer);
    if (this.nextRoundTimer) clearTimeout(this.nextRoundTimer);
    const winSeat = this.seats.findIndex((_, i) => sideOf(i, this.rules.playerCount) === winSide);
    const result: MatchResult = {
      winnerId: this.seats[winSeat].player.id, winReason,
      players: this.seats.map((s, i) => ({
        id: s.player.id, seat: i, finalScore: this.sideScores[sideOf(i, this.rules.playerCount)], pipsLeft: handPips(s.hand),
        result: i === quitterSeat ? 'QUIT' : sideOf(i, this.rules.playerCount) === winSide ? 'WIN' : 'LOSS',
      })),
      rounds: this.roundLog,
    };
    this.events.onEnd(result);
    this.broadcast();
  }

  isFinished() { return this.phase === 'finished'; }
  getRoundLog(): RoundLogEntry[] { return this.roundLog.slice(); }
  dispose() { if (this.turnTimer) clearTimeout(this.turnTimer); if (this.nextRoundTimer) clearTimeout(this.nextRoundTimer); }

  stateForPlayer(playerId: string): MatchStateForPlayer | null {
    const seat = this.seatOf(playerId);
    return seat < 0 ? null : this.stateFor(seat);
  }
  private isDup(playerId: string, seq: number) { return seq <= (this.lastSeqHandled.get(playerId) ?? -1); }

  /** الحالة المفلترة: يد اللاعب فقط وعدّادات الباقين. لا مخزون ولا أحجار خارج اللعب */
  private stateFor(seat: number): MatchStateForPlayer {
    const players: PlayerPublic[] = this.seats.map((s, i) => ({
      id: s.player.id, username: s.player.username, displayName: s.player.displayName,
      avatarUrl: s.player.avatarUrl, seat: i, tileCount: s.hand.length,
      connected: s.connected, score: this.sideScores[sideOf(i, this.rules.playerCount)],
    }));
    return {
      matchId: this.id, system: this.rules.system, rules: this.rules,
      board: this.board, leftEnd: this.leftEnd, rightEnd: this.rightEnd,
      players, yourHand: this.seats[seat].hand, yourSeat: seat,
      currentTurnSeat: this.turn, turnDeadlineAt: this.turnDeadline,
      boneyardCount: drawEnabled(this.rules) ? this.stock.length : 0, roundNo: this.roundNo,
      status: this.phase, starterSeat: this.starterSeat, turnOrder: this.turnOrder,
      sideScores: this.sideScores, lastEvent: null,
    };
  }

  broadcast() {
    this.seats.forEach((s, i) => this.events.onState(s.player.id, this.stateFor(i)));
    this.events.onSnapshot(this.serialize());
  }

  serialize(): string {
    return JSON.stringify({
      v: 2, rules: this.rules, board: this.board, leftEnd: this.leftEnd, rightEnd: this.rightEnd,
      stock: this.stock, outOfPlay: this.outOfPlay, turn: this.turn, starterSeat: this.starterSeat, turnOrder: this.turnOrder,
      sideScores: this.sideScores, roundNo: this.roundNo, tileSeq: this.tileSeq, roundLog: this.roundLog, phase: this.phase,
      hands: this.seats.map(s => s.hand), players: this.seats.map(s => s.player),
    });
  }

  static restore(id: string, json: string, events: EngineEvents, opts: EngineOptions = {}): MatchEngine {
    const d = JSON.parse(json);
    if (d.v !== 2) throw new Error('لقطة قديمة غير متوافقة مع قواعد 2.0');
    const e = Object.create(MatchEngine.prototype) as any;
    Object.assign(e, {
      id, rules: d.rules, events, rand: opts.rand ?? cryptoRandInt, roundDelayMs: opts.roundDelayMs ?? 4000, dealOverride: opts.dealOverride,
      seats: d.players.map((p: MatchPlayerInfo, i: number) => ({ player: p, hand: d.hands[i], connected: String(p.id).startsWith('bot-') })),
      board: d.board, leftEnd: d.leftEnd, rightEnd: d.rightEnd, stock: d.stock, outOfPlay: d.outOfPlay,
      turn: d.turn, starterSeat: d.starterSeat, turnOrder: d.turnOrder, sideScores: d.sideScores, roundNo: d.roundNo,
      tileSeq: d.tileSeq, roundLog: d.roundLog, phase: d.phase, lastSeqHandled: new Map(),
      turnTimer: null, nextRoundTimer: null, turnDeadline: null,
    });
    if (e.phase === 'playing') e.armTurnTimer();
    else if (e.phase === 'round-end') e.nextRoundTimer = setTimeout(() => e.startRound(), e.roundDelayMs);
    return e as MatchEngine;
  }
}
