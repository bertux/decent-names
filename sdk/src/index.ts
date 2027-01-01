export { createDeNSClient } from './client.js'
export type { DeNSClient, DeNSTx } from './client.js'
export type { RpcConfig } from './rpc.js'
export { MAINNET_RPCS, FUJI_RPCS } from './rpc.js'
export { densAbi } from './abi.js'
export {
  DENS_CONTRACT,
  DENS_NODE,
  BASE_PORTAL,
  ZERO_ADDRESS,
  REGISTRATION_PERIOD,
  GRACE_PERIOD,
  MAX_SUBDOMAIN_DEPTH,
  MIN_COMMITMENT_AGE,
  MAX_COMMITMENT_AGE,
  DEFAULT_FEE,
  getFee,
} from './constants.js'
export { isAvax, isAddress, normalizeName, parseLabel } from './utils.js'
export {
  encodeString,
  encodeAddress,
  encodeUint256,
  encodeBytes32,
  encodeBool,
  encodeBytes,
  encodeUint256String,
  encodeTwoUint256,
  encodeStringUint256,
  encodeStringAddressBytes32,
  encodeStringBytes32,
  encodeUint256Address,
  encodeUint256StringString,
  encodeUint256Bytes,
  decodeAddress,
  decodeUint256,
  decodeBool,
  decodeBytes,
  decodeString,
  parseWeb3Url,
  formatWeb3Url,
  parseContentContract,
  formatContentContract,
  WEB3_CHAINS,
} from './encoding.js'
export type { Web3Pointer } from './encoding.js'
