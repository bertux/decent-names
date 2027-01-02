import assert from 'node:assert/strict'
import { describe, it } from 'node:test'
import { isAddress, isAvax, normalizeName, parseLabel } from './utils.js'

describe('isAvax', () => {
  it('returns true for .avax names', () => {
    assert.equal(isAvax('alice.avax'), true)
    assert.equal(isAvax('ALICE.AVAX'), true)
    assert.equal(isAvax('test.Avax'), true)
  })

  it('returns false for non-.avax strings', () => {
    assert.equal(isAvax('alice.eth'), false)
    assert.equal(isAvax('alice'), false)
    assert.equal(isAvax(''), false)
  })
})

describe('isAddress', () => {
  it('returns true for valid addresses', () => {
    assert.equal(isAddress('0xd8dA6BF26964aF9D7eEd9e03E53415D37aA96045'), true)
    assert.equal(isAddress('0x0000000000000000000000000000000000000000'), true)
  })

  it('returns false for invalid addresses', () => {
    assert.equal(isAddress('0x123'), false)
    assert.equal(isAddress('not-an-address'), false)
    assert.equal(isAddress(''), false)
    assert.equal(isAddress('0xGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGG'), false)
  })
})

describe('normalizeName', () => {
  it('adds .avax suffix if missing', () => {
    assert.equal(normalizeName('alice'), 'alice.avax')
  })

  it('lowercases and trims', () => {
    assert.equal(normalizeName('  ALICE.AVAX  '), 'alice.avax')
  })

  it('keeps .avax suffix if present', () => {
    assert.equal(normalizeName('alice.avax'), 'alice.avax')
  })
})

describe('parseLabel', () => {
  it('strips .avax suffix', () => {
    assert.equal(parseLabel('alice.avax'), 'alice')
  })

  it('returns input if no .avax suffix', () => {
    assert.equal(parseLabel('alice'), 'alice')
  })

  it('lowercases and trims', () => {
    assert.equal(parseLabel('  ALICE.AVAX  '), 'alice')
  })
})
