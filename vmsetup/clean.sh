#!/bin/bash
set -euo pipefail

for id in $(VBoxManage list vms | grep inaccessible | grep -oE '[0-9a-f-]{36}'); do
    echo "Removed ghost VM: $id"
    VBoxManage unregistervm "$id"
done

vagrant global-status --prune > /dev/null   # forget VMs that no longer exist
echo "OK"
