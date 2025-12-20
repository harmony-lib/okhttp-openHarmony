import { describe, it, expect } from '@ohos/hypium'
import { CertificatePinner } from '@harmony-lib/okhttp'

export default function CertificatePinnerTest() {
  describe('CertificatePinnerTest', () => {
    
    it('testBuilderWithNoPatterns', 0, (done: Function) => {
      const pinner = new CertificatePinner.Builder().build()
      expect(pinner.pins.size).assertEqual(0)
      done()
    })
    
    it('testBuilderWithSinglePin', 0, (done: Function) => {
      const pinner = new CertificatePinner.Builder()
        .add("example.com", ["sha256/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="])
        .build()
      expect(pinner.pins.size).assertEqual(1)
      done()
    })
    
    it('testBuilderWithMultiplePins', 0, (done: Function) => {
      const pinner = new CertificatePinner.Builder()
        .add("example.com", [
          "sha256/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=",
          "sha256/BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB="
        ])
        .build()
      expect(pinner.pins.size).assertEqual(2)
      done()
    })
    
    it('testBuilderWithMultipleHosts', 0, (done: Function) => {
      const pinner = new CertificatePinner.Builder()
        .add("example.com", ["sha256/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="])
        .add("example.org", ["sha256/BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB="])
        .build()
      expect(pinner.pins.size).assertEqual(2)
      done()
    })
    
    it('testFindMatchingPinsExactMatch', 0, (done: Function) => {
      const pinner = new CertificatePinner.Builder()
        .add("example.com", ["sha256/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="])
        .build()
      const pins = pinner.findMatchingPins("example.com")
      expect(pins.length).assertEqual(1)
      done()
    })
    
    it('testFindMatchingPinsNoMatch', 0, (done: Function) => {
      const pinner = new CertificatePinner.Builder()
        .add("example.com", ["sha256/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="])
        .build()
      const pins = pinner.findMatchingPins("other.com")
      expect(pins.isEmpty()).assertTrue()
      done()
    })
    
    it('testFindMatchingPinsWildcardSingleLevel', 0, (done: Function) => {
      const pinner = new CertificatePinner.Builder()
        .add("*.example.com", ["sha256/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="])
        .build()
      
      const pinsMatch = pinner.findMatchingPins("api.example.com")
      expect(pinsMatch.length).assertEqual(1)
      
      const pinsNoMatch = pinner.findMatchingPins("example.com")
      expect(pinsNoMatch.isEmpty()).assertTrue()
      
      const pinsMultiLevel = pinner.findMatchingPins("sub.api.example.com")
      expect(pinsMultiLevel.isEmpty()).assertTrue()
      done()
    })
    
    it('testFindMatchingPinsWildcardMultiLevel', 0, (done: Function) => {
      const pinner = new CertificatePinner.Builder()
        .add("**.example.com", ["sha256/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="])
        .build()
      
      const pinsRoot = pinner.findMatchingPins("example.com")
      expect(pinsRoot.length).assertEqual(1)
      
      const pinsSingle = pinner.findMatchingPins("api.example.com")
      expect(pinsSingle.length).assertEqual(1)
      
      const pinsMulti = pinner.findMatchingPins("sub.api.example.com")
      expect(pinsMulti.length).assertEqual(1)
      done()
    })
    
    it('testFindMatchingPinsMultipleMatches', 0, (done: Function) => {
      const pinner = new CertificatePinner.Builder()
        .add("*.example.com", ["sha256/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="])
        .add("api.example.com", ["sha256/BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB="])
        .build()
      
      const pins = pinner.findMatchingPins("api.example.com")
      expect(pins.length).assertEqual(2)
      done()
    })
    
    it('testInvalidPatternWithMultipleAsterisks', 0, (done: Function) => {
      try {
        new CertificatePinner.Builder()
          .add("*.*.example.com", ["sha256/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="])
          .build()
        expect(false).assertTrue() // Should not reach here
      } catch (e) {
        expect(e.message).assertContain("Unexpected pattern")
      }
      done()
    })
    
    it('testInvalidPinFormatNoPrefix', 0, (done: Function) => {
      try {
        new CertificatePinner.Builder()
          .add("example.com", ["AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="])
          .build()
        expect(false).assertTrue() // Should not reach here
      } catch (e) {
        expect(e.message).assertContain("pins must start with")
      }
      done()
    })
    
    it('testInvalidPinFormatBadBase64', 0, (done: Function) => {
      try {
        new CertificatePinner.Builder()
          .add("example.com", ["sha256/!!!invalid!!!"])
          .build()
        expect(false).assertTrue() // Should not reach here
      } catch (e) {
        expect(e.message).assertContain("Invalid pin")
      }
      done()
    })
    
    it('testSha1Pin', 0, (done: Function) => {
      const pinner = new CertificatePinner.Builder()
        .add("example.com", ["sha1/AAAAAAAAAAAAAAAAAAAAAAAAAAAA"])
        .build()
      expect(pinner.pins.size).assertEqual(1)
      done()
    })
    
    it('testEqualsTrue', 0, (done: Function) => {
      const pinner1 = new CertificatePinner.Builder()
        .add("example.com", ["sha256/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="])
        .build()
      
      const pinner2 = new CertificatePinner.Builder()
        .add("example.com", ["sha256/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="])
        .build()
      
      expect(pinner1.equals(pinner2)).assertTrue()
      done()
    })
    
    it('testEqualsFalseDifferentPins', 0, (done: Function) => {
      const pinner1 = new CertificatePinner.Builder()
        .add("example.com", ["sha256/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="])
        .build()
      
      const pinner2 = new CertificatePinner.Builder()
        .add("example.com", ["sha256/BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB="])
        .build()
      
      expect(pinner1.equals(pinner2)).assertFalse()
      done()
    })
    
    it('testEqualsFalseDifferentSize', 0, (done: Function) => {
      const pinner1 = new CertificatePinner.Builder()
        .add("example.com", ["sha256/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="])
        .build()
      
      const pinner2 = new CertificatePinner.Builder()
        .add("example.com", [
          "sha256/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=",
          "sha256/BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB="
        ])
        .build()
      
      expect(pinner1.equals(pinner2)).assertFalse()
      done()
    })
    
    it('testEqualsNull', 0, (done: Function) => {
      const pinner = new CertificatePinner.Builder()
        .add("example.com", ["sha256/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="])
        .build()
      
      expect(pinner.equals(null)).assertFalse()
      done()
    })
    
    it('testEqualsNonCertificatePinner', 0, (done: Function) => {
      const pinner = new CertificatePinner.Builder()
        .add("example.com", ["sha256/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="])
        .build()
      
      expect(pinner.equals("not a pinner")).assertFalse()
      done()
    })
    
    it('testPatternCanonicalization', 0, (done: Function) => {
      const pinner = new CertificatePinner.Builder()
        .add("EXAMPLE.COM", ["sha256/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="])
        .build()
      
      // Pattern should be canonicalized to lowercase
      const pins = pinner.findMatchingPins("example.com")
      expect(pins.length).assertEqual(1)
      done()
    })
    
    it('testMultiplePinsForSameHost', 0, (done: Function) => {
      const pinner = new CertificatePinner.Builder()
        .add("example.com", ["sha256/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="])
        .add("example.com", ["sha256/BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB="])
        .build()
      
      expect(pinner.pins.size).assertEqual(2)
      const pins = pinner.findMatchingPins("example.com")
      expect(pins.length).assertEqual(2)
      done()
    })
    
    it('testSha256AndSha1Mix', 0, (done: Function) => {
      const pinner = new CertificatePinner.Builder()
        .add("example.com", [
          "sha256/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=",
          "sha1/AAAAAAAAAAAAAAAAAAAAAAAAAAAA"
        ])
        .build()
      
      expect(pinner.pins.size).assertEqual(2)
      done()
    })
    
    it('testDefaultPinner', 0, (done: Function) => {
      const pinner = new CertificatePinner.Builder().build()
      expect(pinner.pins.size).assertEqual(0)
      
      // Should not throw for any hostname since there are no pins
      const pins = pinner.findMatchingPins("any.example.com")
      expect(pins.isEmpty()).assertTrue()
      done()
    })
    
    it('testWildcardDoesNotMatchEmpty', 0, (done: Function) => {
      const pinner = new CertificatePinner.Builder()
        .add("*.example.com", ["sha256/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="])
        .build()
      
      // *.example.com should not match example.com (no subdomain)
      const pins = pinner.findMatchingPins("example.com")
      expect(pins.isEmpty()).assertTrue()
      done()
    })
    
    it('testDoubleWildcardMatchesEmpty', 0, (done: Function) => {
      const pinner = new CertificatePinner.Builder()
        .add("**.example.com", ["sha256/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="])
        .build()
      
      // **.example.com should match example.com
      const pins = pinner.findMatchingPins("example.com")
      expect(pins.length).assertEqual(1)
      done()
    })
    
    it('testMixedWildcardPatterns', 0, (done: Function) => {
      const pinner = new CertificatePinner.Builder()
        .add("*.example.com", ["sha256/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="])
        .add("**.example.org", ["sha256/BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB="])
        .add("specific.example.net", ["sha256/CCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC="])
        .build()
      
      expect(pinner.pins.size).assertEqual(3)
      
      const pins1 = pinner.findMatchingPins("api.example.com")
      expect(pins1.length).assertEqual(1)
      
      const pins2 = pinner.findMatchingPins("example.org")
      expect(pins2.length).assertEqual(1)
      
      const pins3 = pinner.findMatchingPins("specific.example.net")
      expect(pins3.length).assertEqual(1)
      done()
    })
  })
}
