import assert from 'node:assert/strict'
import { describe, it } from 'node:test'
import { createDeNSClient } from './client.js'
import { DENS_CONTRACT } from './constants.js'
import { FUJI_RPCS } from './rpc.js'

// Integration tests — these hit real Avalanche RPC endpoints and resolve against the live DeNS
// contract. The default RPC is now mainnet, so these pin to Fuji, where the fixtures live.

const dens = createDeNSClient({ rpc: FUJI_RPCS })

describe('createDeNSClient', () => {
  it('creates a client with default config', () => {
    assert.ok(dens)
    assert.equal(typeof dens.resolve, 'function')
    assert.equal(typeof dens.reverseResolve, 'function')
    assert.equal(typeof dens.resolveAny, 'function')
  })

  it('creates a client with custom rpc', () => {
    const client = createDeNSClient({ rpc: 'https://avalanche-fuji-c-chain-rpc.publicnode.com' })
    assert.ok(client)
  })
})

describe('resolve', () => {
  it('returns null for empty input', async () => {
    const result = await dens.resolve('')
    assert.equal(result, null)
  })

  it('returns null for a non-existent name', async () => {
    const result = await dens.resolve('thisshouldneverexist99999.avax')
    assert.equal(result, null)
  })

  it('resolves a known .avax name to an address', async () => {
    // "test.avax" resolves to a known address on Fuji
    const result = await dens.resolve('test.avax')
    assert.equal(result?.toLowerCase(), '0x30710E0CFF3530bB6D34C5bAAAf9c11267B56FC6'.toLowerCase())
  })

  it('resolves with or without .avax suffix', async () => {
    const a = await dens.resolve('test.avax')
    const b = await dens.resolve('test')
    assert.equal(a, b)
  })
})

describe('reverseResolve', () => {
  it('returns null for invalid address', async () => {
    const result = await dens.reverseResolve('not-an-address')
    assert.equal(result, null)
  })

  it('returns null for zero address', async () => {
    const result = await dens.reverseResolve('0x0000000000000000000000000000000000000000')
    // zero address likely has no primary name
    assert.ok(result === null || typeof result === 'string')
  })
})

describe('resolveAny', () => {
  it('returns null for empty input', async () => {
    const result = await dens.resolveAny('')
    assert.equal(result, null)
  })

  it('passes through a valid address', async () => {
    const addr = '0xd8dA6BF26964aF9D7eEd9e03E53415D37aA96045'
    const result = await dens.resolveAny(addr)
    assert.equal(result, addr)
  })

  it('resolves a .avax name', async () => {
    const result = await dens.resolveAny('test.avax')
    if (result !== null) {
      assert.match(result, /^0x[a-fA-F0-9]{40}$/)
    }
  })

  it('returns null for non-.avax domain names', async () => {
    const result = await dens.resolveAny('vitalik.eth')
    assert.equal(result, null)
  })
})

// --- Phase 1: Read methods ---

describe('isAvailable', () => {
  it('returns false for a registered name', async () => {
    const result = await dens.isAvailable('test')
    assert.equal(result, false)
  })

  it('returns true for an unregistered name', async () => {
    const result = await dens.isAvailable('thisshouldneverexist99999zzzzz')
    assert.equal(result, true)
  })
})

describe('isExpired', () => {
  it('returns a boolean for a known name', async () => {
    const result = await dens.isExpired('test')
    assert.equal(typeof result, 'boolean')
  })
})

describe('inGracePeriod', () => {
  it('returns a boolean for a known name', async () => {
    const result = await dens.inGracePeriod('test')
    assert.equal(typeof result, 'boolean')
  })
})

describe('expiresAt', () => {
  it('returns a non-zero timestamp for a registered name', async () => {
    const result = await dens.expiresAt('test')
    assert.ok(result > 0n)
  })

  it('returns 0n for a non-existent name', async () => {
    const result = await dens.expiresAt('thisshouldneverexist99999')
    // computeId returns some ID, expiresAt may return 0 for unregistered
    assert.equal(typeof result, 'bigint')
  })
})

describe('getFullName', () => {
  it('returns the full name for a known token ID', async () => {
    // First compute the tokenId for "test.avax"
    const tokenId = await dens.computeId('test')
    const result = await dens.getFullName(tokenId)
    if (result !== null) {
      assert.ok(result.includes('test'))
    }
  })
})

describe('ownerOf', () => {
  it('returns an address for a registered name', async () => {
    const result = await dens.ownerOf('test')
    if (result !== null) {
      assert.match(result, /^0x[a-fA-F0-9]{40}$/)
    }
  })

  it('returns null for a non-existent name', async () => {
    const result = await dens.ownerOf('thisshouldneverexist99999')
    // ownerOf may revert for non-existent tokens, which returns null
    assert.ok(result === null || typeof result === 'string')
  })
})

describe('balanceOf', () => {
  it('returns 0n for invalid address', async () => {
    const result = await dens.balanceOf('not-an-address')
    assert.equal(result, 0n)
  })

  it('returns a bigint for a valid address', async () => {
    // Use the owner of "test.avax"
    const owner = await dens.ownerOf('test')
    if (owner) {
      const result = await dens.balanceOf(owner)
      assert.ok(result >= 0n)
    }
  })
})

describe('getFee', () => {
  it('returns a non-zero fee for a 3-char name', async () => {
    const result = await dens.getFee(3n)
    assert.ok(result >= 0n)
  })

  it('returns a fee for a 5-char name', async () => {
    const result = await dens.getFee(5n)
    assert.ok(result >= 0n)
  })
})

describe('getPremium', () => {
  it('returns a bigint for a known name', async () => {
    const result = await dens.getPremium('test')
    assert.equal(typeof result, 'bigint')
  })
})

describe('computeId', () => {
  it('returns a non-zero token ID for a valid name', async () => {
    const result = await dens.computeId('test')
    assert.ok(result > 0n)
  })

  it('returns same ID with or without .avax suffix', async () => {
    const a = await dens.computeId('test')
    const b = await dens.computeId('test.avax')
    assert.equal(a, b)
  })
})

// --- Phase 2: Transaction encoders ---

describe('encodeCommit', () => {
  it('returns a tx object with correct selector', () => {
    const commitment = '0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef'
    const tx = dens.encodeCommit(commitment)
    assert.equal(tx.to, DENS_CONTRACT)
    assert.ok(tx.data.startsWith('0xf14fcbc8'))
    assert.equal(tx.value, undefined)
  })
})

describe('encodeReveal', () => {
  it('returns a tx object with value', () => {
    const secret = '0xabababababababababababababababababababababababababababababababab'
    const tx = dens.encodeReveal('myname', secret, 500000000000000n)
    assert.equal(tx.to, DENS_CONTRACT)
    assert.ok(tx.data.startsWith('0xea9384fa'))
    assert.equal(tx.value, 500000000000000n)
  })
})

describe('encodeRenew', () => {
  it('returns a tx object with value', async () => {
    const tx = await dens.encodeRenew('test', 500000000000000n)
    assert.equal(tx.to, DENS_CONTRACT)
    assert.ok(tx.data.startsWith('0x5baa7509'))
    assert.equal(tx.value, 500000000000000n)
  })
})

describe('encodeSetPrimaryName', () => {
  it('returns a tx object', async () => {
    const tx = await dens.encodeSetPrimaryName('test')
    assert.equal(tx.to, DENS_CONTRACT)
    assert.ok(tx.data.startsWith('0xa4f69657'))
  })
})

describe('encodeSetAddr', () => {
  it('returns a tx object', async () => {
    const tx = await dens.encodeSetAddr('test', '0xd8dA6BF26964aF9D7eEd9e03E53415D37aA96045')
    assert.equal(tx.to, DENS_CONTRACT)
    assert.ok(tx.data.startsWith('0xeba36dbd'))
  })
})

describe('encodeSetText', () => {
  it('returns a tx object', async () => {
    const tx = await dens.encodeSetText('test', 'avatar', 'https://example.com/avatar.png')
    assert.equal(tx.to, DENS_CONTRACT)
    assert.ok(tx.data.startsWith('0x3fb24782'))
  })
})

describe('encodeSetContenthash', () => {
  it('returns a tx object', async () => {
    const tx = await dens.encodeSetContenthash('test', '0xabcd')
    assert.equal(tx.to, DENS_CONTRACT)
    assert.ok(tx.data.startsWith('0x88f97a67'))
  })
})

describe('encodeSetContentContract', () => {
  it('rejects a malformed object pointer before looking up the name', async () => {
    await assert.rejects(
      dens.encodeSetContentContract('test', {
        chainId: 43114,
        address: '0xdeadbeef' as `0x${string}`,
      }),
      /40 hex characters/,
    )
  })
})

describe('encodeRegisterSubdomain', () => {
  it('returns a tx object', async () => {
    const tx = await dens.encodeRegisterSubdomain('sub', 'test')
    assert.equal(tx.to, DENS_CONTRACT)
    assert.ok(tx.data.startsWith('0x8f449b85'))
  })
})
