import { useEffect, useMemo, useRef, useState } from 'react';
import { useParams, useNavigate } from 'react-router-dom';
import { getSocket } from '../services/socket';
import { useAuth } from '../store/auth';
import DominoTile from '../components/DominoTile';
import GameBoard from '../components/GameBoard';
import { canPlace, canPlaceOn } from '@shared/game-rules';
import type { MatchStateForPlayer, Tile } from '@shared/types';
import { useVoice } from '../hooks/useVoice';
import { sfx, isMuted, setMuted } from '../services/sounds';

const QUICK = ['السلام عليكم', 'أحسنت!', 'الحمد لله', 'سرعة!', 'غود لاك', '😂', '👏', '🔥'];

export default function GamePage() {
  const { code = '' } = useParams();
  const nav = useNavigate();
  const { user } = useAuth();
  const [state, setState] = useState<MatchStateForPlayer | null>(null);
  const [pending, setPending] = useState<Tile | null>(null);
  const [now, setNow] = useState(Date.now());
  const [notice, setNotice] = useState('');
  const [chat, setChat] = useState<{ from: string; body: string }[]>([]);
  const [showChat, setShowChat] = useState(false);
  const [msg, setMsg] = useState('');
  const voice = useVoice(code);
  const moveSeq = useRef(0);
  const [muted, setMutedState] = useState(isMuted());
  const prev = useRef<{ board: number; turn: number; status: string }>({ board: 0, turn: -1, status: '' });

  useEffect(() => {
    const s = getSocket();
    s.emit('match:rejoin', { code }, (res: any) => {
      if (res?.error) { nav('/rooms'); return; }
      setState(res.state);
    });
    const onState = (st: MatchStateForPlayer) => {
      const p = prev.current;
      if (st.board.length > p.board) sfx.place();
      if (st.status === 'playing' && st.currentTurnSeat === st.yourSeat && p.turn !== st.currentTurnSeat && p.status !== '') sfx.turn();
      if (st.status === 'finished' && p.status === 'playing') {
        const me = st.players.find(pl => pl.seat === st.yourSeat);
        const top = Math.max(...st.players.map(pl => pl.score));
        if (me && me.score >= top) sfx.win(); else sfx.lose();
      }
      prev.current = { board: st.board.length, turn: st.currentTurnSeat, status: st.status };
      setState(st); setPending(null);
    };
    const onNotice = (n: string) => setNotice(n);
    const onChat = (m: any) => { setChat(c => [...c.slice(-99), m]); if (m?.from !== user?.displayName) sfx.notify(); };
    const onEnd = () => {};
    s.on('match:state', onState); s.on('match:notice', onNotice); s.on('chat:message', onChat); s.on('match:ended', onEnd);
    const t = setInterval(() => setNow(Date.now()), 500);
    return () => { s.off('match:state', onState); s.off('match:notice', onNotice); s.off('chat:message', onChat); s.off('match:ended', onEnd); clearInterval(t); };
  }, [code]);

  const myTurn = state && state.status === 'playing' && state.currentTurnSeat === state.yourSeat;
  const legal = useMemo(() => state ? state.yourHand.filter(t => canPlace(t, state.leftEnd, state.rightEnd)) : [], [state]);
  const mustDraw = !!(myTurn && legal.length === 0);
  const secsLeft = state?.turnDeadlineAt ? Math.max(0, Math.ceil((state.turnDeadlineAt - now) / 1000)) : null;

  const pick = (t: Tile) => {
    if (!myTurn || !state) return;
    if (!canPlace(t, state.leftEnd, state.rightEnd)) { setNotice('هذا الحجر لا يطابق أي طرف'); return; }
    const onL = canPlaceOn(t, state.leftEnd), onR = canPlaceOn(t, state.rightEnd);
    if (state.board.length === 0 || (onL && !onR)) return play(t, 'left');
    if (onR && !onL) return play(t, 'right');
    setPending(pending === t ? null : t);
  };
  const play = (t: Tile, side: 'left' | 'right') => {
    getSocket().emit('match:play', { code, tile: t, side, seq: ++moveSeq.current }, (r: any) => r?.error && setNotice(r.error));
    setPending(null);
  };
  const draw = () => { sfx.draw(); getSocket().emit('match:draw', { code, seq: ++moveSeq.current }, (r: any) => r?.error && setNotice(r.error)); };
  const pass = () => getSocket().emit('match:pass', { code, seq: ++moveSeq.current }, (r: any) => r?.error && setNotice(r.error));
  const send = (e: React.FormEvent) => {
    e.preventDefault(); if (!msg.trim()) return;
    getSocket().emit('chat:send', { code, body: msg.trim() }); setMsg('');
  };

  if (!state) return <p className="text-center text-slate-400 mt-10">جاري تحميل المباراة…</p>;
  const ordered = [...state.players].sort((a, b) => a.seat - b.seat);

  return (
    <div className="space-y-3 fade-in">
      <div className="flex items-center justify-between flex-wrap gap-2">
        <div className="flex gap-2.5 flex-wrap">
          {ordered.map(p => (
            <div key={p.id} className={`flex items-center gap-2 px-3 py-1.5 rounded-xl border transition ${p.seat === state.currentTurnSeat ? 'border-gold-400 bg-navy-800 shadow-glow' : 'border-navy-700/60 bg-navy-800/70'} ${!p.connected ? 'opacity-60' : ''} ${voice.speaking.has(p.id) ? 'ring-2 ring-green-400' : ''}`}>
              <span className="relative w-8 h-8 rounded-full grid place-items-center font-bold text-navy-950 text-sm bg-gradient-to-b from-gold-300 to-gold-500 shrink-0">
                {p.avatarUrl ? <img src={p.avatarUrl} className="w-8 h-8 rounded-full object-cover" /> : p.displayName[0]}
                {p.seat === state.currentTurnSeat && <span className="absolute -bottom-0.5 -left-0.5 w-3 h-3 rounded-full bg-gold-400 border-2 border-navy-900 animate-pulse" />}
              </span>
              <span className="text-sm leading-tight">
                <b className="block">{!p.connected && '🔌 '}{p.displayName}</b>
                <span className="text-xs text-slate-400">{p.tileCount} حجر · {p.score} نقطة</span>
              </span>
            </div>
          ))}
        </div>
        <div className="flex gap-2 items-center">
          {secsLeft !== null && <span className={`font-mono text-lg ${secsLeft <= 5 ? 'text-red-400' : 'text-gold-400'}`}>{secsLeft}</span>}
          <button className={`btn-ghost !px-3 !py-1 text-sm ${voice.micOn ? 'text-green-400' : ''}`} onClick={voice.toggleMic} disabled={!voice.available}>
            {voice.available ? (voice.micOn ? '🎙️ كتم' : '🎙️ تكلم') : 'الصوت غير متاح'}
          </button>
          <button className="btn-ghost !px-3 !py-1 text-sm" onClick={() => setShowChat(!showChat)}>💬</button>
          <button className="btn-ghost !px-3 !py-1 text-sm" title="المؤثرات الصوتية" onClick={() => { const m = !muted; setMuted(m); setMutedState(m); }}>{muted ? '🔇' : '🔊'}</button>
        </div>
      </div>

      <div className="flex justify-center gap-3 text-xs text-slate-400">
        <span>الجولة {state.roundNo}</span><span className="text-navy-600">•</span>
        <span>الهدف {state.rules.targetScore}</span><span className="text-navy-600">•</span>
        <span>الكومة {state.boneyardCount}</span>
      </div>

      <div className="table-rail rounded-2xl min-h-[220px] p-4 grid place-items-center">
        <GameBoard board={state.board} leftEnd={state.leftEnd} rightEnd={state.rightEnd}
          targetSide={pending ? 'both' : null} onPickSide={side => pending && play(pending, side)} />
      </div>

      <div className="text-center text-sm min-h-[1.5rem]">
        {state.status === 'finished' ? <span className="text-gold-400 font-bold">انتهت المباراة!</span>
          : notice || (myTurn ? (mustDraw ? (state.boneyardCount > 0 ? 'لا حركة — اسحب من الكومة' : 'لا حركة ولا سحب — مرّر') : 'دورك — اختر حجراً') : 'بانتظار اللاعب الآخر…')}
        {pending && ' — اختر الطرف على الطاولة'}
      </div>

      {state.status === 'finished' && (
        <div className="card text-center win-flash">
          <h2 className="title-gold text-2xl mb-2">النتيجة النهائية</h2>
          {ordered.map(p => <p key={p.id}>{p.displayName}: <b>{p.score}</b></p>)}
          <div className="flex gap-2 justify-center mt-4">
            <button className="btn-gold" onClick={() => getSocket().emit('match:rematch', { code })}>إعادة المباراة</button>
            <button className="btn-ghost" onClick={() => nav('/rooms')}>خروج</button>
          </div>
        </div>
      )}

      <div className="tile-rack flex flex-wrap justify-center gap-1.5 mb-2">
        {state.yourHand.map((t, i) => (
          <DominoTile key={`${t[0]}-${t[1]}-${i}`} tile={t} vertical
            playable={!!myTurn && legal.includes(t)} selected={pending === t} onClick={() => pick(t)} />
        ))}
      </div>
      <div className="flex gap-2 justify-center">
        <button className="btn-gold" disabled={!mustDraw || state.boneyardCount === 0} onClick={draw}>اسحب</button>
        <button className="btn-ghost" disabled={!mustDraw || state.boneyardCount > 0 || !state.rules.drawAllowed && legal.length === 0 && !myTurn} onClick={pass}>مرّر</button>
      </div>

      {showChat && (
        <div className="card !p-3">
          <div className="flex flex-wrap gap-1.5 mb-2">
            {QUICK.map(q => <button key={q} className="btn-ghost !px-2 !py-0.5 text-xs" onClick={() => getSocket().emit('chat:send', { code, body: q, kind: 'quick' })}>{q}</button>)}
          </div>
          <div className="max-h-40 overflow-y-auto space-y-1 mb-2">
            {chat.map((m, i) => <div key={i} className="text-sm bg-navy-950/50 rounded-lg px-2 py-1"><b className="text-gold-400 ml-1">{m.from}</b>{m.body}</div>)}
          </div>
          <form onSubmit={send} className="flex gap-2">
            <input className="input !py-1.5" maxLength={300} value={msg} onChange={e => setMsg(e.target.value)} placeholder="رسالة…" />
            <button className="btn-gold !px-3 !py-1.5 text-sm">أرسل</button>
          </form>
        </div>
      )}
    </div>
  );
}
