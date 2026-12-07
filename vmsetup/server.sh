#!/bin/bash
set -e
export DEBIAN_FRONTEND=noninteractive

echo "Configuration de la VM IoT..."
apt-get update
apt-get install -y git curl ca-certificates gnupg

#libvirt/KVM (provider Vagrant) + virtiofs (dossier partage /vagrant)
apt-get install -y qemu-kvm libvirt-daemon-system virtiofsd \
    libvirt-dev build-essential ruby-dev pkg-config
usermod -aG libvirt,kvm -s /bin/bash vagrant

#vagrant (depot HashiCorp)
curl -fsSL https://apt.releases.hashicorp.com/gpg | gpg --dearmor --yes -o /usr/share/keyrings/hashicorp.gpg
echo "deb [signed-by=/usr/share/keyrings/hashicorp.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" \
    > /etc/apt/sources.list.d/hashicorp.list
apt-get update
apt-get install -y vagrant
sudo -u vagrant -i vagrant plugin install vagrant-libvirt
sudo -u vagrant -i vagrant plugin install fog-libvirt --plugin-version 0.12.2   # 0.16 -> warning libvirt_ip_command

if [ ! -d /home/vagrant/Kubernetes-GitOps_platform ]; then
    echo "Clonage du repo Kubernetes-GitOps_platform..."
    sudo -u vagrant git clone https://github.com/TuroTheReal/Kubernetes-GitOps_platform.git /home/vagrant/Kubernetes-GitOps_platform
fi

echo "VM IoT prete. Connexion : ssh IoT"
