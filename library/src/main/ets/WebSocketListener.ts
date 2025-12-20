
import { Response } from './Response';
import { WebSocket } from './WebSocket';

export abstract class WebSocketListener {
    abstract onOpen(webSocket: WebSocket, response: Response): void;

    abstract onMessage(webSocket: WebSocket, text: string | ArrayBuffer): void;

    abstract onClosing(webSocket: WebSocket, code: number, reason?: string): void;

    abstract onClosed(webSocket: WebSocket, code: number, reason: string): void;

    abstract onFailure(webSocket: WebSocket, e: Error, response?: Response): void;
}