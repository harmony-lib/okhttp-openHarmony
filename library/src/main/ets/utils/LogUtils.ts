
import hilog from '@ohos.hilog';

export class LogUtil {
  static DOMAIN = 0x0001;
  static TAG = "[OKhttp]";

  static debug(message, ...args) {
    hilog.debug(LogUtil.DOMAIN, LogUtil.TAG, message, args)
  }

  static info(message, ...args) {
    hilog.info(LogUtil.DOMAIN, LogUtil.TAG, message, args)
  }

  static log(message, ...args) {
    hilog.debug(LogUtil.DOMAIN, LogUtil.TAG, message, args)
  }

  static warn(message, ...args) {
    hilog.warn(LogUtil.DOMAIN, LogUtil.TAG, message, args)
  }

  static error(message, ...args) {
    hilog.error(LogUtil.DOMAIN, LogUtil.TAG, message, args)
  }
}