
import { InterruptedIOException, SocketTimeoutException, IllegalArgumentException,
    IllegalStateException } from '../Error/error';

/**
 * Timeout 类用于管理 I/O 操作的超时
 * 支持两种超时模式：
 * 1. 相对超时（timeout）：每次操作的最大允许时间
 * 2. 绝对超时（deadline）：所有操作必须在某个绝对时间点前完成
 * 
 * 设计参考 Android OkHttp 的 Timeout 类
 */
export class Timeout {
    private _hasDeadline: boolean = false;
    private _deadlineMillis: number = 0;
    private _timeoutMillis: number = 0;
    
    /** 通知回调列表（用于立即唤醒等待者） */
    private _notifyCallbacks: Array<() => void> = [];

    /**
     * 空超时实例（永不超时）
     */
    static readonly NONE: Timeout = new class extends Timeout {
        override timeout(timeout: number): Timeout {
            return this;
        }

        override deadlineMillis(deadlineMillis: number): Timeout {
            return this;
        }

        override throwIfReached(): void {
            // 永不超时
        }
    };

    /**
     * 设置超时时间（毫秒）
     * @param timeout 超时时间（毫秒），0 表示无超时
     * @returns this（支持链式调用）
     */
    timeout(timeout: number): Timeout {
        if (timeout < 0) {
            throw new IllegalArgumentException(`timeout < 0: ${timeout}`);
        }
        this._timeoutMillis = timeout;
        return this;
    }

    /**
     * 获取超时时间（毫秒）
     */
    timeoutMillis(): number {
        return this._timeoutMillis;
    }

    /**
     * 是否有超时设置
     */
    hasTimeout(): boolean {
        return this._timeoutMillis !== 0;
    }

    /**
     * 设置绝对超时时间点（毫秒）
     * @param deadlineMillis 绝对时间点（毫秒）
     * @returns this（支持链式调用）
     */
    deadlineMillis(deadlineMillis: number): Timeout {
        this._hasDeadline = true;
        this._deadlineMillis = deadlineMillis;
        return this;
    }

    /**
     * 获取绝对超时时间点（毫秒）
     * @throws 如果未设置 deadline
     */
    deadlineMillis_get(): number {
        if (!this._hasDeadline) {
            throw new IllegalStateException('No deadline');
        }
        return this._deadlineMillis;
    }

    /**
     * 是否有 deadline 设置
     */
    hasDeadline(): boolean {
        return this._hasDeadline;
    }

    /**
     * 清除 deadline
     * @returns this（支持链式调用）
     */
    clearDeadline(): Timeout {
        this._hasDeadline = false;
        return this;
    }

    /**
     * 设置相对 deadline（从现在开始 duration 毫秒后）
     * @param duration 持续时间（毫秒）
     * @returns this（支持链式调用）
     */
    deadline(duration: number): Timeout {
        if (duration <= 0) {
            throw new IllegalArgumentException(`duration <= 0: ${duration}`);
        }
        return this.deadlineMillis(this.now() + duration);
    }

    /**
     * 获取当前时间（毫秒）
     */
    private now(): number {
        return Date.now();
    }

    /**
     * 检查是否已超时，如果超时则抛出异常
     * @throws InterruptedIOException 如果已超时
     */
    throwIfReached(): void {
        if (Thread.interrupted()) {
            // 如果线程被中断，抛出 InterruptedIOException
            // 注意：鸿蒙不支持线程中断，这里保留接口兼容性
            throw new InterruptedIOException('interrupted');
        }

        if (this._hasDeadline && this._deadlineMillis - this.now() <= 0) {
            throw new SocketTimeoutException('deadline reached');
        }
    }

    /**
     * 等待指定时间，如果超时则抛出异常
     * 支持两种唤醒机制：
     * 1. 定时检查（每 checkInterval 毫秒）
     * 2. 立即通知（通过 notify() 方法）
     * @param condition 等待条件（返回 true 时结束等待）
     * @param checkInterval 检查间隔（毫秒），默认 100ms
     * @returns Promise，条件满足时 resolve
     * @throws SocketTimeoutException 如果超时
     */
    async waitUntilNotified<T>(condition: () => T | null, checkInterval: number = 100): Promise<T> {
        const startTime = this.now();
        
        while (true) {
            // 检查是否超时
            this.throwIfReached();
            
            // 检查条件
            const result = condition();
            if (result !== null && result !== undefined) {
                return result;
            }
            
            // 计算剩余时间
            const remainingMillis = this.remainingMillis(startTime);
            if (remainingMillis <= 0) {
                throw new SocketTimeoutException('timeout');
            }
            
            // 等待通知或超时
            const waitMs = Math.min(checkInterval, remainingMillis);
            
            // 🔥 关键改进：使用原子化的注册和等待
            let timeoutId: number = -1;
            let notifyResolve: (() => void) | null = null;
            
            try {
                await new Promise<void>((resolve) => {
                    // 先注册回调（防止竞态条件）
                    notifyResolve = resolve;
                    this._notifyCallbacks.push(resolve);
                    
                    // 再设置定时器
                    timeoutId = setTimeout(() => {
                        // 定时器触发时，先移除回调
                        if (notifyResolve) {
                            const index = this._notifyCallbacks.indexOf(notifyResolve);
                            if (index !== -1) {
                                this._notifyCallbacks.splice(index, 1);
                            }
                        }
                        resolve();
                    }, waitMs);
                });
            } finally {
                // 清理定时器
                if (timeoutId !== -1) {
                    clearTimeout(timeoutId);
                }
                
                // 清理回调（双重保险）
                if (notifyResolve) {
                    const index = this._notifyCallbacks.indexOf(notifyResolve);
                    if (index !== -1) {
                        this._notifyCallbacks.splice(index, 1);
                    }
                }
            }
        }
    }
    
    /**
     * 立即通知所有等待者
     * 用于数据到达时唤醒 waitUntilNotified
     */
    notify(): void {
        // 复制回调列表，避免在迭代时修改
        const callbacks = [...this._notifyCallbacks];
        this._notifyCallbacks = [];
        
        // 触发所有等待的回调
        callbacks.forEach(cb => cb());
    }

    /**
     * 计算剩余时间（毫秒）
     * 返回 timeout 和 deadline 中较小的剩余时间
     */
    private remainingMillis(startTime: number): number {
        const now = this.now();
        
        // 计算 timeout 剩余时间
        let remaining = this._timeoutMillis > 0 
            ? this._timeoutMillis - (now - startTime) 
            : Number.MAX_SAFE_INTEGER;
        
        // 如果有 deadline，取较小值
        if (this._hasDeadline) {
            const deadlineRemaining = this._deadlineMillis - now;
            remaining = Math.min(remaining, deadlineRemaining);
        }
        
        return remaining;
    }

    /**
     * 睡眠指定毫秒数
     */
    private sleep(ms: number): Promise<void> {
        return new Promise(resolve => setTimeout(resolve, ms));
    }

    /**
     * 取消等待并清空所有超时设置
     */
    cancel(): void {
        this._timeoutMillis = 0;
        this._hasDeadline = false;
        this._deadlineMillis = 0;
    }

    /**
     * 退出超时检查
     * @returns true 如果发生了超时，false 如果正常退出
     */
    exit(): boolean {
        // 检查是否已超时
        const timedOut = this.hasDeadline() && this.deadlineMillis_get() - this.now() <= 0;
        
        // 清空超时设置
        this.cancel();
        
        // 返回是否发生了超时
        return timedOut;
    }

    /**
     * 获取等待超时时间（毫秒）
     * 考虑 deadline 和 timeout，返回较小值
     */
    getWaitTimeoutMillis(): number {
        if (!this._hasDeadline && this._timeoutMillis === 0) {
            return 0; // 无超时
        }

        const now = this.now();
        let timeoutMillis = this._timeoutMillis;

        if (this._hasDeadline) {
            const deadlineMillis = this._deadlineMillis - now;
            if (timeoutMillis === 0 || deadlineMillis < timeoutMillis) {
                timeoutMillis = deadlineMillis;
            }
        }

        return Math.max(0, timeoutMillis);
    }
}

/**
 * 模拟线程中断检查（鸿蒙不支持，保留接口兼容性）
 */
class Thread {
    static interrupted(): boolean {
        // 鸿蒙不支持线程中断，总是返回 false
        return false;
    }
}
