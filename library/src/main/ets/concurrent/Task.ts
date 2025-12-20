export interface Task {
  name: string;
  /**
   * 执行任务，返回值表示延迟（毫秒）
   * @returns > 0: 延迟该毫秒数后重新执行; -1: 不再执行
   */
  runOnce(): number;
}