import { io, Socket } from 'socket.io-client';

let socket: Socket | null = null;

export function getSocket(): Socket {
  if (!socket) {
    const url = import.meta.env.VITE_API_URL || undefined;
    socket = io(url, { auth: { token: localStorage.getItem('session_token') }, transports: ['websocket', 'polling'] });
  }
  return socket;
}
export function resetSocket() { socket?.disconnect(); socket = null; }
