#!/bin/bash
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

echo "Setting up the gitops-lab host VM..."
apt-get update
apt-get install -y git curl ca-certificates gnupg

#libvirt/KVM (Vagrant provider) + virtiofs (/vagrant shared folder)
apt-get install -y qemu-kvm libvirt-daemon-system virtiofsd \
    libvirt-dev build-essential ruby-dev pkg-config
usermod -aG libvirt,kvm -s /bin/bash vagrant

#vagrant (HashiCorp repository)
curl -fsSL https://apt.releases.hashicorp.com/gpg | gpg --dearmor --yes -o /usr/share/keyrings/hashicorp.gpg
echo "deb [signed-by=/usr/share/keyrings/hashicorp.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" \
    > /etc/apt/sources.list.d/hashicorp.list
apt-get update
apt-get install -y vagrant
sudo -u vagrant -i vagrant plugin install vagrant-libvirt
sudo -u vagrant -i vagrant plugin install fog-libvirt --plugin-version 0.12.2   # 0.16 -> warning libvirt_ip_command

#libvirt is the default provider in this VM -> no need for --provider=libvirt
grep -q VAGRANT_DEFAULT_PROVIDER /home/vagrant/.bashrc || \
    echo 'export VAGRANT_DEFAULT_PROVIDER=libvirt' >> /home/vagrant/.bashrc

if [ ! -d /home/vagrant/kubernetes-gitops-lab ]; then
    echo "Cloning the kubernetes-gitops-lab repo..."
    sudo -u vagrant git clone https://github.com/TuroTheReal/kubernetes-gitops-lab.git /home/vagrant/kubernetes-gitops-lab
fi

echo "Host VM ready. Connect with: ssh gitops-lab"
