import { DENS_CONTRACT } from './constants.js'

// DeNS is live at the same address on Avalanche mainnet and Fuji. The default targets mainnet
// (canonical); pass `rpc: FUJI_RPCS` — or any endpoint — via config to target Fuji instead.
export const MAINNET_RPCS = [
  'https://api.avax.network/ext/bc/C/rpc',
  'https://avalanche-c-chain-rpc.publicnode.com',
  'https://avax.drpc.org',
]
export const FUJI_RPCS = [
  'https://api.avax-test.network/ext/bc/C/rpc',
  'https://avalanche-fuji-c-chain-rpc.publicnode.com',
  'https://avax-fuji.drpc.org',
]
const DEFAULT_RPCS = MAINNET_RPCS

const RPC_TIMEOUT = 5_000

export interface RpcConfig {
  rpc?: string | string[]
  contract?: `0x${string}`
}

export async function ethCall(data: string, config?: RpcConfig): Promise<string> {
  const contract = config?.contract ?? DENS_CONTRACT
  const endpoints = config?.rpc
    ? Array.isArray(config.rpc)
      ? config.rpc
      : [config.rpc]
    : DEFAULT_RPCS

  const body = JSON.stringify({
    jsonrpc: '2.0',
    id: 1,
    method: 'eth_call',
    params: [{ to: contract, data }, 'latest'],
  })

  for (const url of endpoints) {
    try {
      const controller = new AbortController()
      const timeout = setTimeout(() => controller.abort(), RPC_TIMEOUT)
      const res = await fetch(url, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body,
        signal: controller.signal,
      })
      clearTimeout(timeout)
      const json = (await res.json()) as { result?: string; error?: unknown }
      if (json.error) continue
      return json.result ?? '0x'
    } catch {}
  }

  throw new Error('All RPC endpoints failed')
}
