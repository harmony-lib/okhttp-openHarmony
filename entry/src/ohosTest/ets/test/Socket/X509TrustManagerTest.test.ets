
import { describe, it, expect } from '@ohos/hypium'
import { X509TrustManagerSystem } from '@harmony-lib/okhttp/src/main/ets/Socket/X509TrustManager'

/**
 * X509TrustManager 单元测试
 * 测试证书信任管理器的基本功能
 */
export default function X509TrustManagerTest() {
  describe('X509TrustManagerTest', () => {

    // ========== X509TrustManagerSystem 测试 ==========

    it('testSystemInstanceNotNull', 0, async (done: Function) => {
      expect(X509TrustManagerSystem.SYSTEM !== null).assertTrue()
      done()
    })

    it('testSystemInstanceIsSingleton', 0, async (done: Function) => {
      const instance1 = X509TrustManagerSystem.SYSTEM
      const instance2 = X509TrustManagerSystem.SYSTEM
      expect(instance1 === instance2).assertTrue()
      done()
    })

    it('testSystemDefaultSkipRemoteValidation', 0, async (done: Function) => {
      const tm = new X509TrustManagerSystem()
      expect(tm.skipRemoteValidation).assertFalse()
      done()
    })

    it('testSystemSetSkipRemoteValidation', 0, async (done: Function) => {
      const tm = new X509TrustManagerSystem()
      tm.skipRemoteValidation = true
      expect(tm.skipRemoteValidation).assertTrue()
      done()
    })

    it('testSystemStaticInstanceDefaultValue', 0, async (done: Function) => {
      expect(X509TrustManagerSystem.SYSTEM.skipRemoteValidation).assertFalse()
      done()
    })
  })
}
