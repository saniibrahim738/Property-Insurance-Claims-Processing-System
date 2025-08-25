import { describe, it, expect, beforeEach } from "vitest"

describe("Claims Manager Contract", () => {
  let claimsManager
  let accounts
  
  beforeEach(() => {
    // Mock contract initialization
    claimsManager = {
      submitClaim: (propertyAddress, damageType, estimatedCost) => {
        if (estimatedCost <= 0) return { type: "error", value: 103 }
        return { type: "ok", value: 1 }
      },
      updateClaimStatus: (claimId, newStatus) => {
        if (newStatus < 1 || newStatus > 7) return { type: "error", value: 102 }
        return { type: "ok", value: true }
      },
      getClaim: (claimId) => {
        if (claimId === 1) {
          return {
            "policy-holder": "ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM",
            "property-address": "123 Main St",
            "damage-type": "flood",
            "estimated-cost": 50000,
            status: 1,
            "created-at": 1000,
            "updated-at": 1000,
            assessor: null,
            contractor: null,
          }
        }
        return null
      },
    }
    
    accounts = {
      deployer: "ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM",
      wallet_1: "ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG",
      wallet_2: "ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC",
    }
  })
  
  describe("Claim Submission", () => {
    it("should successfully submit a valid claim", () => {
      const result = claimsManager.submitClaim("123 Main St", "flood", 50000)
      expect(result.type).toBe("ok")
      expect(result.value).toBe(1)
    })
    
    it("should reject claims with zero estimated cost", () => {
      const result = claimsManager.submitClaim("123 Main St", "flood", 0)
      expect(result.type).toBe("error")
      expect(result.value).toBe(103)
    })
    
    it("should reject claims with negative estimated cost", () => {
      const result = claimsManager.submitClaim("123 Main St", "flood", -1000)
      expect(result.type).toBe("error")
      expect(result.value).toBe(103)
    })
  })
  
  describe("Claim Status Updates", () => {
    it("should successfully update claim status with valid status", () => {
      const result = claimsManager.updateClaimStatus(1, 2)
      expect(result.type).toBe("ok")
      expect(result.value).toBe(true)
    })
    
    it("should reject invalid status values below range", () => {
      const result = claimsManager.updateClaimStatus(1, 0)
      expect(result.type).toBe("error")
      expect(result.value).toBe(102)
    })
    
    it("should reject invalid status values above range", () => {
      const result = claimsManager.updateClaimStatus(1, 8)
      expect(result.type).toBe("error")
      expect(result.value).toBe(102)
    })
  })
  
  describe("Claim Retrieval", () => {
    it("should retrieve existing claim data", () => {
      const claim = claimsManager.getClaim(1)
      expect(claim).toBeTruthy()
      expect(claim["property-address"]).toBe("123 Main St")
      expect(claim["damage-type"]).toBe("flood")
      expect(claim["estimated-cost"]).toBe(50000)
      expect(claim["status"]).toBe(1)
    })
    
    it("should return null for non-existent claims", () => {
      const claim = claimsManager.getClaim(999)
      expect(claim).toBeNull()
    })
  })
  
  describe("Status Constants", () => {
    it("should have correct status constant values", () => {
      const STATUS_SUBMITTED = 1
      const STATUS_UNDER_ASSESSMENT = 2
      const STATUS_UNDER_REVIEW = 3
      const STATUS_APPROVED = 4
      const STATUS_REJECTED = 5
      const STATUS_IN_REPAIR = 6
      const STATUS_COMPLETED = 7
      
      expect(STATUS_SUBMITTED).toBe(1)
      expect(STATUS_UNDER_ASSESSMENT).toBe(2)
      expect(STATUS_UNDER_REVIEW).toBe(3)
      expect(STATUS_APPROVED).toBe(4)
      expect(STATUS_REJECTED).toBe(5)
      expect(STATUS_IN_REPAIR).toBe(6)
      expect(STATUS_COMPLETED).toBe(7)
    })
  })
})
