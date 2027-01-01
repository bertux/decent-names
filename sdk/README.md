# dens-utils

Utilities for the [Decent Name Service](https://ethic.domains) (DeNS). Resolve `.avax` names to Avalanche addresses, reverse resolve addresses to names, and more.

Zero runtime dependencies. Works in Node.js, browsers, and edge runtimes.

> Decent Name Service is live on **Avalanche mainnet** (and Fuji, at the same address). The client defaults to mainnet; pass `rpc: FUJI_RPCS` — or any endpoint — via config to target Fuji.

## Install

```bash
npm install @babadev/dens-utils
```

## Usage

```ts
import { createDeNSClient } from '@babadev/dens-utils'

const dens = createDeNSClient()

// Resolve a .avax name to an address
const addr = await dens.resolve('name.avax')
// => '0x...' or null

// Reverse resolve an address to its primary .avax name
const name = await dens.reverseResolve('0xd8dA6BF26964aF9D7eEd9e03E53415D37aA96045')
// => 'name.avax' or null

// Smart resolve — passes addresses through, resolves .avax names
const result = await dens.resolveAny('name.avax')
const same = await dens.resolveAny('0xd8dA6BF26964aF9D7eEd9e03E53415D37aA96045')
```

The `.avax` suffix is optional — `dens.resolve('name')` and `dens.resolve('name.avax')` are equivalent.

## Custom RPC

By default, the client uses free public **mainnet** RPC endpoints with automatic fallback. Provide your own, or switch networks with the exported presets:

```ts
// Single RPC
const dens = createDeNSClient({ rpc: 'https://my-paid-rpc.com' })

// Multiple RPCs — tries in order, falls back on failure
const dens = createDeNSClient({
  rpc: ['https://primary-rpc.com', 'https://fallback-rpc.com']
})

// Target Fuji instead of mainnet (same contract address)
import { FUJI_RPCS } from '@babadev/dens-utils'
const fujiDeNS = createDeNSClient({ rpc: FUJI_RPCS })
```

## Helpers

Standalone utility functions that don't make any RPC calls:

```ts
import { isAvax, isAddress, normalizeName, parseLabel } from '@babadev/dens-utils'

isAvax('alice.avax')       // true
isAvax('alice.eth')        // false

isAddress('0xd8dA...')     // true

normalizeName('Alice')     // 'alice.avax'
normalizeName('ALICE.AVAX') // 'alice.avax'

parseLabel('alice.avax')   // 'alice'
```

## Contract-hosted websites (web3://)

A name can host its website in a smart contract rather than on IPFS or Swarm. That pointer isn't a
contenthash — there's no multicodec for EVM contracts — so [ERC-6821][6821] stores it in the
`contentcontract` text record as an [ERC-3770][3770] chain-specific address.

```ts
import { createDeNSClient, parseWeb3Url, formatWeb3Url } from '@babadev/dens-utils'

const dens = createDeNSClient()

// Read: null when the name has no contract-hosted site.
const pointer = await dens.getContentContract('ethereumrock.avax')
// { chainId: 43114, address: '0x6485b8b75a8ad382340abe333e1f6ee10e39f818' }
formatWeb3Url(pointer) // 'web3://0x6485b8b7…:43114/'

// Write: takes a web3:// URL or a pointer. Mainnet and Fuji are supported.
const tx = await dens.encodeSetContentContract('mysite.avax', 'web3://0x6485B8B7…:43114/')
const clear = await dens.encodeClearContentContract('mysite.avax')
```

`parseWeb3Url` returns `null` for input that isn't a `web3://` URL (so it composes with CID
handling) and throws a readable error for a `web3://` URL that can't be stored — an unsupported
chain, a malformed address, or a non-empty path, since the record holds only a chain and an address.

A non-empty `contenthash` takes precedence at the ethic.domains gateway, so a name that already has
one must clear it before its contract-hosted site is served.

[6821]: https://eips.ethereum.org/EIPS/eip-6821
[3770]: https://eips.ethereum.org/EIPS/eip-3770

## Constants

```ts
import { DENS_CONTRACT, DENS_NODE, MAX_SUBDOMAIN_DEPTH } from '@babadev/dens-utils'

DENS_CONTRACT // '0x9D51D507BC7264d4fE8Ad1cf7Fe191933A0a81d6' (same on mainnet + Fuji)
DENS_NODE // '0x2ba6dc9009f096e718259a7e6e8b474bb304f3ae4f690386b28475f07e63ca9b'
MAX_SUBDOMAIN_DEPTH // 10
```

The full contract ABI is exported as `densAbi` for use with viem, ethers, wagmi, or any other web3 library. It is generated from [`src/NameNFT.sol`](../src/NameNFT.sol); contributors can refresh it with `pnpm abi:generate`, and `pnpm check` rejects drift.

```ts
import { densAbi, DENS_CONTRACT } from '@babadev/dens-utils'
import { createPublicClient, http } from 'viem'
import { avalanche } from 'viem/chains'

const client = createPublicClient({ chain: avalanche, transport: http() })

const owner = await client.readContract({
  address: DENS_CONTRACT,
  abi: densAbi,
  functionName: 'ownerOf',
  args: [tokenId],
})
```

## API

### `createDeNSClient(config?)`

Creates a DeNS client instance.

| Option | Type | Description |
|--------|------|-------------|
| `rpc` | `string \| string[]` | Custom RPC endpoint(s). Defaults to free public mainnet endpoints with fallback; `FUJI_RPCS` / `MAINNET_RPCS` presets are exported. |
| `contract` | `` `0x${string}` `` | Override the DeNS contract address. Defaults to `DENS_CONTRACT`. |

Returns a `DeNSClient` with the following methods:

| Method | Returns | Description |
|--------|---------|-------------|
| `resolve(name)` | `Promise<\`0x${string}\` \| null>` | Resolve a `.avax` name to an address. |
| `reverseResolve(address)` | `Promise<string \| null>` | Reverse resolve an address to its primary `.avax` name. |
| `resolveAny(input)` | `Promise<\`0x${string}\` \| null>` | Smart resolve — addresses pass through, `.avax` names get resolved. |

## License

MIT
