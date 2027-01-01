# forge script script/Deploy.s.sol:Deploy \
#   --rpc-url fuji \
#   --sender $OWNER \
#   -vvvv
# forge script script/Deploy.s.sol:Deploy \
#   --rpc-url fuji \
#   --private-key "$PRIVATE_KEY" \
#   --broadcast \
#   --verify \
#   --verifier-url "https://api.routescan.io/v2/network/testnet/evm/43113/etherscan" \
#   --etherscan-api-key "verifyContract"

# forge script script/DeployDeNSUniversalResolver.s.sol:DeployDeNSUniversalResolver \
#   --rpc-url fuji \
#   --sender $OWNER \
#   -vvvv
forge script script/DeployDeNSUniversalResolver.s.sol:DeployDeNSUniversalResolver \
  --rpc-url fuji \
  --private-key "$PRIVATE_KEY" \
  --broadcast \
  --verify \
  --verifier-url "https://api.routescan.io/v2/network/testnet/evm/43113/etherscan" \
  --etherscan-api-key "verifyContract"

# forge script script/DeployHumanRegistrar.s.sol:DeployHumanRegistrar \
#   --rpc-url fuji \
#   --sender $OWNER \
#   -vvvv
# forge script script/DeployHumanRegistrar.s.sol:DeployHumanRegistrar \
#   --rpc-url fuji \
#   --private-key "$PRIVATE_KEY" \
#   --broadcast \
#   --verify \
#   --verifier-url "https://api.routescan.io/v2/network/testnet/evm/43113/etherscan" \
#   --etherscan-api-key "verifyContract"

# forge script script/DeployDeNSIntegrationVoting.s.sol:DeployDeNSIntegrationVoting \
#   --rpc-url fuji \
#   --sender $OWNER \
#   -vvvv
# forge script script/DeployDeNSIntegrationVoting.s.sol:DeployDeNSIntegrationVoting \
#   --rpc-url fuji \
#   --private-key "$PRIVATE_KEY" \
#   --broadcast \
#   --verify \
#   --verifier-url "https://api.routescan.io/v2/network/testnet/evm/43113/etherscan" \
#   --etherscan-api-key "verifyContract"

# forge script script/DeployDeNSPosts.s.sol:DeployDeNSPosts \
#   --rpc-url fuji \
#   --sender $OWNER \
#   -vvvv
# forge script script/DeployDeNSPosts.s.sol:DeployDeNSPosts \
#   --rpc-url fuji \
#   --private-key "$PRIVATE_KEY" \
#   --broadcast \
#   --verify \
#   --verifier-url "https://api.routescan.io/v2/network/testnet/evm/43113/etherscan" \
#   --etherscan-api-key "verifyContract"
