# Shared by the VM test scripts.
repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
home=${COMPUTER_SETUP_TESTS:-${XDG_DATA_HOME:-$HOME/.local/share}/computer-setup-tests}
base=$home/base.qcow2
cache=$home/cache    # shared into every VM at /mnt/cache
key=$home/id_ed25519
port=2222            # host port forwarded to the VM's ssh
user=usr
export LIBVIRT_DEFAULT_URI=qemu:///session   # the same VMs Boxes shows

vssh() { ssh -i "$key" -p "$port" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5 "$user@localhost" "$@"; }

wait_ssh() {
  for _ in $(seq 1 120); do vssh true 2>/dev/null && return 0; sleep 2; done
  echo "the VM didn't answer on ssh after 4 minutes" >&2; return 1
}

gone() { virsh destroy "$1" >/dev/null 2>&1 || true; virsh undefine --nvram "$1" >/dev/null 2>&1 || true; }

# define NAME DISK [ISO]: a UEFI VM with the cache shared in (virtiofs) and
# ssh forwarded to $port (passt, so it works without root).
define() {
  local cdrom=""
  [ -z "${3:-}" ] || cdrom="<disk type='file' device='cdrom'><driver name='qemu' type='raw'/><source file='$3'/><target dev='sda' bus='sata'/><readonly/></disk>"
  mkdir -p "$cache"
  cat > "$home/$1.xml" <<XML
<domain type='kvm'>
  <name>$1</name>
  <memory unit='GiB'>8</memory>
  <vcpu>4</vcpu>
  <memoryBacking><source type='memfd'/><access mode='shared'/></memoryBacking>
  <os firmware='efi'><type arch='x86_64' machine='q35'>hvm</type><boot dev='hd'/><boot dev='cdrom'/></os>
  <features><acpi/><apic/></features>
  <cpu mode='host-passthrough'/>
  <devices>
    <disk type='file' device='disk'><driver name='qemu' type='qcow2' discard='unmap'/><source file='$2'/><target dev='vda' bus='virtio'/></disk>
    $cdrom
    <filesystem type='mount' accessmode='passthrough'><driver type='virtiofs'/><binary path='/usr/libexec/virtiofsd'/><source dir='$cache'/><target dir='cache'/></filesystem>
    <interface type='user'><backend type='passt'/><model type='virtio'/><portForward proto='tcp'><range start='$port' to='22'/></portForward></interface>
    <graphics type='spice'><listen type='none'/></graphics>
    <video><model type='virtio'/></video>
    <channel type='spicevmc'><target type='virtio' name='com.redhat.spice.0'/></channel>
    <input type='tablet' bus='usb'/>
    <rng model='virtio'><backend model='random'>/dev/urandom</backend></rng>
  </devices>
</domain>
XML
  virsh define "$home/$1.xml" >/dev/null
}
