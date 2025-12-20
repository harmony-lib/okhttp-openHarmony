import { TaskQueue } from "./TaskQueue"

export class TaskRunner{
  static INSTANCE: TaskRunner = new TaskRunner()
  newQueue(){
    return new TaskQueue()
  }
}
