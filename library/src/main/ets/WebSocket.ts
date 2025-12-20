
import { WebSocketListener } from './WebSocketListener';
import { Request } from './Request';

export interface WebSocket {

    request(): Request

    queueSize(): number

    send(text: string | ArrayBuffer): Promise<boolean>

    close(code: number, reason?: string): Promise<boolean>

    cancel()

}

export interface Factory {

    newWebSocket(request: Request, listener: WebSocketListener): WebSocket
}
