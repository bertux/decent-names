forge script script/Deploy.s.sol:Deploy \
   --rpc-url fuji \
   --sender $OWNER \
   -vvvv

forge script script/DeployDeNSUniversalResolver.s.sol:DeployDeNSUniversalResolver \
   --rpc-url fuji \
   --sender $OWNER \
   -vvvv

# forge script script/DeployDeNSIntegrationVoting.s.sol:DeployDeNSIntegrationVoting \
#   --rpc-url fuji \
#   --sender $OWNER \
#   -vvvv

# forge script script/DeployDeNSPosts.s.sol:DeployDeNSPosts \
#   --rpc-url fuji \
#   --sender $OWNER \
#   -vvvv

# forge script script/DeployHumanRegistrar.s.sol:DeployHumanRegistrar \
#   --rpc-url fuji \
#   --sender $OWNER \
#   -vvvv
