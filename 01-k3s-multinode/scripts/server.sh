#!/bin/bash
set -euo pipefail

echo "Installing K3s in server mode..."
curl -sfL https://get.k3s.io | INSTALL_K3S_EXEC="server --node-ip=192.168.56.110 --flannel-iface=eth1 --write-kubeconfig-mode=644" sh -

# The agent reads the join token from the shared folder (git-ignored).
echo "Sharing the node token..."
mkdir -p /vagrant/secrets
cp /var/lib/rancher/k3s/server/node-token /vagrant/secrets/node-token
