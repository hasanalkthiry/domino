import { useEffect, useRef, useState } from 'react';
import { Room, RoomEvent, Track } from 'livekit-client';
import { api } from '../services/api';

/** محادثة صوتية LiveKit — اللعبة تستمر بدونها إن تعطلت */
export function useVoice(roomCode: string) {
  const [available, setAvailable] = useState(false);
  const [micOn, setMicOn] = useState(false);
  const [speaking, setSpeaking] = useState<Set<string>>(new Set());
  const roomRef = useRef<Room | null>(null);

  useEffect(() => {
    let cancelled = false;
    let room: Room | null = null;
    (async () => {
      try {
        const { token, url } = await api.post<{ token: string; url: string }>('/voice/token', { roomCode });
        if (cancelled) return;
        room = new Room();
        roomRef.current = room;
        room.on(RoomEvent.ActiveSpeakersChanged, (speakers) => {
          setSpeaking(new Set(speakers.map(s => s.identity)));
        });
        room.on(RoomEvent.TrackSubscribed, (track) => {
          if (track.kind === Track.Kind.Audio) {
            const el = track.attach();
            el.play().catch(() => {});
          }
        });
        await room.connect(url, token);
        if (!cancelled) setAvailable(true);
      } catch { setAvailable(false); }
    })();
    return () => { cancelled = true; room?.disconnect(); roomRef.current = null; };
  }, [roomCode]);

  const toggleMic = async () => {
    const room = roomRef.current;
    if (!room) return;
    try {
      await room.localParticipant.setMicrophoneEnabled(!micOn);
      setMicOn(!micOn);
    } catch {}
  };
  return { available, micOn, toggleMic, speaking };
}
