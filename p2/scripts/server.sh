#!/bin/bash

echo "Installing K3s in server mode..."
curl -sfL https://get.k3s.io |  INSTALL_K3S_EXEC="server --node-ip=192.168.56.110 --flannel-iface=eth1 --write-kubeconfig-mode=644" sh  -

echo "Waiting for the K3s node to be Ready..."
while ! kubectl get nodes | grep -q " Ready " ; do
  sleep 5
done

echo "Applying Kubernetes manifests..."
kubectl apply -f /vagrant/confs/