// Decent Name Service is live at this same address on Avalanche mainnet and Fuji. The default RPC
// targets mainnet (canonical); pass a custom contract+rpc via config to target another network.
export const DENS_CONTRACT = '0x9D51D507BC7264d4fE8Ad1cf7Fe191933A0a81d6' as const

/** Namehash of the `.avax` TLD node. */
export const DENS_NODE =
  '0x2ba6dc9009f096e718259a7e6e8b474bb304f3ae4f690386b28475f07e63ca9b' as const

/**
 * @deprecated Legacy Base bridge address. It is not part of DeNS and is retained only so existing
 * imports do not break.
 */
export const BASE_PORTAL = '0x49048044D57e1C92A77f79988d21Fa8fAF74E97e' as const

export const ZERO_ADDRESS = '0x0000000000000000000000000000000000000000' as const

/** Registration period: 365 days in seconds. */
export const REGISTRATION_PERIOD = 365n * 24n * 60n * 60n

/** Grace period: 90 days in seconds. */
export const GRACE_PERIOD = 90n * 24n * 60n * 60n

/** Maximum subdomain depth. */
export const MAX_SUBDOMAIN_DEPTH = 10

/** Minimum commitment age in seconds before reveal. */
export const MIN_COMMITMENT_AGE = 60

/** Maximum commitment age in seconds before expiry. */
export const MAX_COMMITMENT_AGE = 86400

/** Default registration fee in wei. */
export const DEFAULT_FEE = 500000000000000n // 0.0005 ETH

/**
 * Compute the registration fee (in wei) for a label of the given byte length,
 * following the tiered schedule. Byte length is what the contract uses.
 */
export function getFee(length: number): bigint {
  switch (length) {
    case 1:
      return 500000000000000000n // 0.5 ETH
    case 2:
      return 100000000000000000n // 0.1 ETH
    case 3:
      return 50000000000000000n // 0.05 ETH
    case 4:
      return 10000000000000000n // 0.01 ETH
    default:
      return 500000000000000n // 0.0005 ETH (5+ chars)
  }
}
