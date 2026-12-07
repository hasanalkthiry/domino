// محرك المباراة الموثوق — يملك الحالة كاملة، النقل (Socket.IO) مجرد بث
import {
  teamOf, deal, legalMoves, canPlaceOn, orient, newEnd, scoreRound, matchWinner, handPips,
} from '../../../shared/game-rules/index.js';
import type { Tile, RuleSet } from '../../../shared/types/index.js';
import type { BoardPlacedTile, MatchStateForPlayer, PlayerPublic } from '../../../shared/types/index.js';

export interface MatchPlayerInfo { id: string; username: string; displayName: string; avatarUrl: string | null }

export interface EngineEvents {
  onState(playerId: string, state: MatchStateForPlayer): void;
  onNotice(text: string): void;
  onEnd(result: MatchResult): void;
  onSnapshot(json: string): void;
}
export interface RoundRecord { roundNo: number; winnerId: string | null; scores: Record<string, number>; endReason: string }
export interface MatchResult {
  winnerId: string | null; winReason: string;
  players: { id: string; seat: number; finalScore: number; pipsLeft: number; result: string }[];
  rounds: RoundRecord[];
}

interface SeatState { player: MatchPlayerInfo; hand: Tile[]; connected: boolean }

export class MatchEngine {
  readonly id: string;
  private rules: RuleSet;
  private seats: SeatState[];
  private board: BoardPlacedTile[] = [];
  private leftEnd: number | null = null;
  private rightEnd: number | null = null;
  private boneyard: Tile[] = [];
  private turn = 0;
  private scores: number[];
  private roundNo = 0;
  private tileSeq = 0;
  private finished = false;
  private lastSeqHandled = new Map<string, number>();
  private passedSeats = new Set<number>();
  private rounds: RoundRecord[] = [];
  private turnDeadline: number | null = null;
  private turnTimer: NodeJS.Timeout | null = null;
  private events: EngineEvents;
  private roundStarter = 0;

  constructor(id: string, players: MatchPlayerInfo[], rules: RuleSet, events: EngineEvents) {
    this.id = id;
    this.rules = rules;
    this.events = events;
    if (players.length !== rules.playerCount) throw new Error('player count mismatch');
    this.seats = players.map(p => ({ player: p, hand: [], connected: true }));
    this.scores = players.map(() => 0);
    this.startRound();
  }

  private startRound() {
    this.roundNo++;
    this.board = []; this.leftEnd = null; this.rightEnd = null;
    this.passedSeats.clear(); this.tileSeq = 0;
    const { hands, boneyard } = deal(this.rules);
    this.seats.forEach((s, i) => { s.hand = hands[i]; });
    this.boneyard = boneyard;
    // البادئ: حسب القواعد في الجولة الأولى، ثم بالتناوب
    if (this.roundNo === 1) {
      const { startingPlayer } = require_shared();
      this.turn = startingPlayer(hands, this.rules);
    } else {
      this.turn = (this.roundStarter + 1) % this.seats.length;
    }
    this.roundStarter = this.turn;
    this.armTurnTimer();
    this.broadcast();
  }

  private armTurnTimer() {
    if (this.turnTimer) clearTimeout(this.turnTimer);
    this.turnDeadline = null;
    if (this.rules.turnSeconds > 0) {
      this.turnDeadline = Date.now() + this.rules.turnSeconds * 1000;
      this.turnTimer = setTimeout(() => this.handleTimeout(), this.rules.turnSeconds * 1000 + 250);
    }
  }

  private handleTimeout() {
    if (this.finished) return;
    const seat = this.seats[this.turn];
    if (this.rules.onTimeout === 'auto-play') {
      const moves = legalMoves(seat.hand, this.leftEnd, this.rightEnd);
      if (moves.length) return this.applyPlay(this.turn, moves[0], this.pickSide(moves[0]), true);
    }
    if (this.rules.drawAllowed && this.boneyard.length) return this.applyDraw(this.turn, true);
    this.applyPass(this.turn, true);
  }

  private pickSide(t: Tile): 'left' | 'right' {
    if (this.board.length === 0) return 'left';
    if (canPlaceOn(t, this.rightEnd)) return 'right';
    return 'left';
  }

  private seatOf(playerId: string): number {
    return this.seats.findIndex(s => s.player.id === playerId);
  }

  play(playerId: string, tile: Tile, side: 'left' | 'right', seq: number): string | null {
    const seat = this.seatOf(playerId);
    if (seat < 0) return 'لست في هذه المباراة';
    if (this.isDup(playerId, seq)) return null;
    if (this.finished) return 'المباراة انتهت';
    if (seat !== this.turn) return 'ليس دورك';
    const err = this.applyPlay(seat, tile, side);
    if (!err) this.lastSeqHandled.set(playerId, seq);
    return err;
  }

  private applyPlay(seat: number, tile: Tile, side: 'left' | 'right', auto = false): string | null {
    const s = this.seats[seat];
    const idx = s.hand.findIndex(h => h[0] === tile[0] && h[1] === tile[1]);
    if (idx < 0) return 'الحجر ليس في يدك';
    if (this.board.length > 0) {
      const end = side === 'left' ? this.leftEnd : this.rightEnd;
      if (!canPlaceOn(tile, end)) return 'الحجر لا يطابق هذا الطرف';
      const placed = orient(tile, side, this.leftEnd!, this.rightEnd!);
      if (side === 'left') { this.board.unshift({ tile: placed, by: s.player.id, seq: ++this.tileSeq }); this.leftEnd = newEnd(placed, 'left'); }
      else { this.board.push({ tile: placed, by: s.player.id, seq: ++this.tileSeq }); this.rightEnd = newEnd(placed, 'right'); }
    } else {
      this.board.push({ tile, by: s.player.id, seq: ++this.tileSeq });
      this.leftEnd = tile[0]; this.rightEnd = tile[1];
    }
    s.hand.splice(idx, 1);
    this.passedSeats.delete(seat);
    if (s.hand.length === 0) return this.endRound(seat, 'domino'), null;
    this.nextTurn();
    return null;
  }

  draw(playerId: string, seq: number): string | null {
    const seat = this.seatOf(playerId);
    if (seat < 0) return 'لست في هذه المباراة';
    if (this.isDup(playerId, seq)) return null;
    if (this.finished) return 'المباراة انتهت';
    if (seat !== this.turn) return 'ليس دورك';
    const err = this.applyDraw(seat);
    if (!err) this.lastSeqHandled.set(playerId, seq);
    return err;
  }

  private applyDraw(seat: number, auto = false): string | null {
    if (!this.rules.drawAllowed) return 'السحب غير مسموح في هذا النمط';
    if (!this.boneyard.length) return 'الكومة فارغة';
    const s = this.seats[seat];
    if (legalMoves(s.hand, this.leftEnd, this.rightEnd).length) return 'لديك حركة صالحة، لا يمكنك السحب';
    if (this.rules.drawUntilPlayable) {
      let drawn: Tile | null = null;
      while (this.boneyard.length && !legalMoves(s.hand, this.leftEnd, this.rightEnd).length) {
        drawn = this.boneyard.pop()!; s.hand.push(drawn);
      }
    } else {
      s.hand.push(this.boneyard.pop()!);
    }
    this.broadcast();
    if (!legalMoves(s.hand, this.leftEnd, this.rightEnd).length && !this.boneyard.length) this.applyPass(seat);
    else this.armTurnTimer();
    return null;
  }

  pass(playerId: string, seq: number): string | null {
    const seat = this.seatOf(playerId);
    if (seat < 0) return 'لست في هذه المباراة';
    if (this.isDup(playerId, seq)) return null;
    if (this.finished) return 'المباراة انتهت';
    if (seat !== this.turn) return 'ليس دورك';
    const err = this.applyPass(seat);
    if (!err) this.lastSeqHandled.set(playerId, seq);
    return err;
  }

  private applyPass(seat: number, auto = false): string | null {
    const s = this.seats[seat];
    if (legalMoves(s.hand, this.leftEnd, this.rightEnd).length) return 'لديك حركة صالحة';
    if (this.rules.drawAllowed && this.boneyard.length) return 'اسحب أولاً من الكومة';
    this.passedSeats.add(seat);
    if (this.passedSeats.size === this.seats.length) return this.endRound(null, 'blocked'), null;
    this.nextTurn();
    return null;
  }

  private nextTurn() {
    this.turn = (this.turn + 1) % this.seats.length;
    this.armTurnTimer();
    this.broadcast();
  }

  private isTeamMode() { return this.rules.teams && this.seats.length === 4; }

  private endRound(dominoBy: number | null, reason: 'domino' | 'blocked') {
    const res = scoreRound(this.seats.map(s => s.hand), dominoBy, this.rules);
    this.scores[res.winnerIndex] += res.points;
    // في وضع الفرق: نقاط الفريق مشتركة بين الشريكين (مقعد 0+2 / 1+3)
    if (this.isTeamMode()) this.seats.forEach((_, i) => { if (teamOf(i, this.rules) === teamOf(res.winnerIndex, this.rules)) this.scores[i] = this.scores[res.winnerIndex]; });
    const roundRec: RoundRecord = {
      roundNo: this.roundNo,
      winnerId: this.seats[res.winnerIndex].player.id,
      scores: Object.fromEntries(this.seats.map((s, i) => [s.player.id, this.scores[i]])),
      endReason: reason,
    };
    this.rounds.push(roundRec);
    const mw = matchWinner(this.scores, this.rules);
    if (mw >= 0) return this.finish(this.seats[mw].player.id, reason === 'domino' ? 'وصل لنقاط الهدف بدومينو' : 'وصل لنقاط الهدف');
    const roundWinner = this.isTeamMode()
      ? `فريق ${this.seats[res.winnerIndex].player.displayName}`
      : this.seats[res.winnerIndex].player.displayName;
    this.events.onNotice(`انتهت الجولة ${this.roundNo}! فاز ${roundWinner} بـ ${res.points} نقطة`);
    this.events.onSnapshot(this.serialize());
    setTimeout(() => { if (!this.finished) this.startRound(); }, 4000);
    this.broadcast();
  }

  quit(playerId: string) {
    if (this.finished) return;
    const seat = this.seatOf(playerId);
    if (seat < 0) return;
    // الانسحاب يحسم المباراة لصالح صاحب أعلى نقاط من الخصوم (الفريق الخصم في وضع الفرق)
    const teamMode = this.isTeamMode();
    let best = -1, bestScore = -1;
    this.seats.forEach((s, i) => {
      if (i === seat) return;
      if (teamMode && teamOf(i, this.rules) === teamOf(seat, this.rules)) return;
      if (this.scores[i] >= bestScore) { bestScore = this.scores[i]; best = i; }
    });
    this.finish(this.seats[best].player.id, `انسحاب ${this.seats[seat].player.displayName}`, seat);
  }

  setConnected(playerId: string, connected: boolean) {
    const seat = this.seatOf(playerId);
    if (seat >= 0) { this.seats[seat].connected = connected; this.broadcast(); }
  }

  private finish(winnerId: string, winReason: string, quitterSeat = -1) {
    this.finished = true;
    if (this.turnTimer) clearTimeout(this.turnTimer);
    const teamMode = this.isTeamMode();
    const winSeat = this.seats.findIndex(s => s.player.id === winnerId);
    const isWin = (i: number, id: string) => teamMode ? (winSeat >= 0 && teamOf(i, this.rules) === teamOf(winSeat, this.rules)) : id === winnerId;
    const result: MatchResult = {
      winnerId, winReason,
      players: this.seats.map((s, i) => ({
        id: s.player.id, seat: i, finalScore: this.scores[i], pipsLeft: handPips(s.hand),
        result: i === quitterSeat ? 'QUIT' : isWin(i, s.player.id) ? 'WIN' : 'LOSS',
      })),
      rounds: this.rounds,
    };
    this.events.onEnd(result);
    this.broadcast();
  }

  isFinished() { return this.finished; }
  /** حالة اللاعب الحالية (لإعادة الاتصال) أو null إن لم يكن لاعباً */
  stateForPlayer(playerId: string): MatchStateForPlayer | null {
    const seat = this.seats.findIndex(s => s.player.id === playerId);
    return seat < 0 ? null : this.stateFor(seat);
  }

  private isDup(playerId: string, seq: number): boolean {
    const last = this.lastSeqHandled.get(playerId) ?? -1;
    if (seq <= last) return true;
    return false;
  }

  private stateFor(seat: number): MatchStateForPlayer {
    const players: PlayerPublic[] = this.seats.map((s, i) => ({
      id: s.player.id, username: s.player.username, displayName: s.player.displayName,
      avatarUrl: s.player.avatarUrl, seat: i, tileCount: s.hand.length,
      connected: s.connected, score: this.scores[i],
    }));
    return {
      matchId: this.id, mode: this.rules.mode, rules: this.rules,
      board: this.board, leftEnd: this.leftEnd, rightEnd: this.rightEnd,
      players, yourHand: this.seats[seat].hand, yourSeat: seat,
      currentTurnSeat: this.turn, turnDeadlineAt: this.turnDeadline,
      boneyardCount: this.boneyard.length, roundNo: this.roundNo,
      status: this.finished ? 'finished' : 'playing', lastEvent: null,
    };
  }

  broadcast() {
    this.seats.forEach(s => this.events.onState(s.player.id, this.stateFor(this.seatOf(s.player.id))));
    this.events.onSnapshot(this.serialize());
  }

  serialize(): string {
    return JSON.stringify({
      rules: this.rules, board: this.board, leftEnd: this.leftEnd, rightEnd: this.rightEnd,
      boneyard: this.boneyard, turn: this.turn, scores: this.scores, roundNo: this.roundNo,
      tileSeq: this.tileSeq, rounds: this.rounds, finished: this.finished,
      hands: this.seats.map(s => s.hand),
      players: this.seats.map(s => s.player),
    });
  }

  static restore(id: string, json: string, events: EngineEvents): MatchEngine {
    const d = JSON.parse(json);
    const eng = Object.create(MatchEngine.prototype) as MatchEngine;
    (eng as any).id = id; eng.rules = d.rules; eng.events = events;
    eng.seats = d.players.map((p: any, i: number) => ({ player: p, hand: d.hands[i], connected: false }));
    eng.board = d.board; eng.leftEnd = d.leftEnd; eng.rightEnd = d.rightEnd;
    eng.boneyard = d.boneyard; eng.turn = d.turn; eng.scores = d.scores;
    eng.roundNo = d.roundNo; eng.tileSeq = d.tileSeq; eng.rounds = d.rounds;
    eng.finished = d.finished; eng.passedSeats = new Set(); eng.lastSeqHandled = new Map();
    eng.turnTimer = null; eng.turnDeadline = null; eng.roundStarter = d.turn;
    if (!eng.finished) eng.armTurnTimer();
    return eng;
  }
}

// مساعد كسر الاستيراد الدائري
import * as sharedRules from '../../../shared/game-rules/index.js';
function require_shared() { return sharedRules; }
