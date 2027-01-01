import type { OnNameLookupHandler } from '@metamask/snaps-sdk';

import { SUPPORTED_CHAINS } from './constants';
import {
  configureProvider,
  isEvmAddress,
  isAvaxDomain,
  resolveAddress,
  resolveDomain,
} from './resolver';

/**
 * Resolve .avax names and primary names inside MetaMask.
 *
 * The Snap only reads the DeNS contract through MetaMask's provider. It does not
 * use an external API, request accounts, or persist lookup data.
 *
 * @param request - MetaMask name-lookup request.
 * @returns A forward or reverse DeNS resolution, or null when unsupported or
 * not found.
 */
export const onNameLookup: OnNameLookupHandler = async (request) => {
  const { address, chainId, domain } = request;
  const chain = SUPPORTED_CHAINS[chainId];

  if (
    !chain ||
    (domain && !isAvaxDomain(domain)) ||
    (address && !isEvmAddress(address))
  ) {
    return null;
  }

  try {
    await configureProvider(chain);

    if (domain) {
      const resolution = await resolveDomain(domain);
      return resolution ? { resolvedAddresses: [resolution] } : null;
    }

    if (address) {
      const resolution = await resolveAddress(address);
      return resolution ? { resolvedDomains: [resolution] } : null;
    }
  } catch (error) {
    console.error('DeNS name lookup failed:', error);
  }

  return null;
};
