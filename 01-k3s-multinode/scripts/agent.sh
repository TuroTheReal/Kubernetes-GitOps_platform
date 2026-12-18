#!/bin/bash
set -euo pipefail

echo "Waiting for the server's join token..."
while [ ! -f /vagrant/secrets/node-token ]; do
  sleep 5
done

echo "Installing K3s in agent mode..."
curl -sfL https://get.k3s.io | K3S_URL=https://192.168.56.110:6443 K3S_TOKEN="$(cat /vagrant/secrets/node-token)" INSTALL_K3S_EXEC="agent --node-ip=192.168.56.111 --flannel-iface=eth1" sh -
