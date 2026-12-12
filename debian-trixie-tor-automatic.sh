#!/bin/bash
# Packages to install: mmdebstrap systemd-container mtools squashfs-tools rsync grub xorriso

set -euo pipefail

CHROOT="/tmp/fakeroot"
FILEROOT="./root"
RELEASE="trixie"
PRIMARY="http://deb.debian.org/debian/"
SECURITY="http://security.debian.org/debian-security/"
OUTDIR="./output"
COMPRESSION_SQUASHFS="22"

PACKAGES="linux-image-arm64 " # Linux kernel
PACKAGES="$PACKAGES polkitd pkexec" # PolicyKit needed by systemd-networkd to talk to systemd-hostnamed
PACKAGES="$PACKAGES task-ssh-server" # We obviously need an SSH server
PACKAGES="$PACKAGES libnss-resolve" # NSS module for talking to systemd-resolved
PACKAGES="$PACKAGES live-boot" # Enable live bootability for squashfs target
PACKAGES="$PACKAGES python3 python3-requests python-is-python3" # Python
PACKAGES="$PACKAGES conntrack ethtool ftp ipcalc sipcalc iperf iperf3 iptables ndisc6 netcat-openbsd nftables nmap sendip tcpdump telnet traceroute" # Core network utilities (excluding wifi)
PACKAGES="$PACKAGES bash-completion bc curl git htop ifstat less linuxptp lshw man psmisc rsync vim wget tmux tree screen zsh fish lsof plocate pciutils sudo fastfetch" # A basic set of tools
PACKAGES="$PACKAGES tor torsocks obfs4proxy nyx" # Tor tools
PACKAGES="$PACKAGES nginx" # Reverse proxy
#PACKAGES="$PACKAGES linux-headers-arm64" # Linux kernel headers
#PACKAGES="$PACKAGES libpcap-dev" # Additional dev packages

# Check if fakeroot already exists, if so, exit.
if [ -d "${CHROOT}" ]; then
	echo "Existing fakeroot directory: ${CHROOT}"
	exit 1
fi
# Create root path for the image
mkdir -p ${CHROOT}
mkdir -p ${OUTDIR}
# Bootstrap the base system with security repository as additional source
sudo mmdebstrap --components='main,contrib,non-free,non-free-firmware' ${RELEASE} ${CHROOT} ${PRIMARY} "deb ${SECURITY} ${RELEASE}-security main contrib non-free non-free-firmware"
sudo touch "${CHROOT}/.live-build" # Live boot tools checks this file to allow update-initramfs to run
# Enter systemd container environment
sudo systemctl enable --now systemd-nsresourced systemd-mountfsd
sudo systemd-nspawn --timezone=off --resolv-conf=bind-host -D "${CHROOT}" --pipe /bin/bash <<-SCRIPT-EOF
# Install updates and packages
	apt-get update
	apt-get dist-upgrade -yqq
	DEBIAN_FRONTEND=noninteractive apt-get install -yqq ${PACKAGES}
# Make the kernel start systemd after extracting the initramfs
	ln -sf 'lib/systemd/systemd' "/init"
# Remove /etc/hostname so that systemd-hostnamed can use the transient hostname received via DHCP (see also hostnamectl(1)).
	rm -f -- "/etc/hostname"
# Configure the system locale
	ln -sf '../locale.conf' "/etc/default/locale" # compatibility symlink for Debian historical behaviour
# Configure the time zone
	ln -sf '../usr/share/zoneinfo/Europe/Berlin' "/etc/localtime"
# Point /etc/resolv.conf to systemd-resolved's stub resolver
	#ln -sf '../lib/systemd/resolv.conf' "/etc/resolv.conf" # After executing this, the container will lose DNS resolve due to systemd service not running, use --resolv-conf=bind-host option for systemd-nspawn as a workaround
# Remove root's password so users can easily login locally or via iKVM
	passwd --delete 'root'
# Make / not world-writeable (avoid issues with MoonGen/DPDK)
	chmod 0755 "/"
# Enable systemd-networkd so it can manage the management interface
	#systemctl enable systemd-networkd
# Enable systemd-resolved so we have working DNS on the management interface
	#systemctl enable systemd-resolved
# Disable tor service by default, as it will be started by the user on demand
	systemctl disable tor
# Update initrd.img, note that the live-tools check will stop systemd-container form running update-initramfs or live-update-initramfs, 2 workarounds exist, either manually tell live-tools that the image is being built by temporarily creating /.live-build and removing afterwards, or simply call the underlying original update-initramfs.orig.initramfs-tools.
	live-update-initramfs -u -k "\$(linux-version list | tail -n 1)"
# Now is a good time to edit bashrc, vimrc and nanorc to your liking, as well as installing additional packages you might need through apt-get.
	apt-get clean
# Manually exit the nspawn container: Press ']' twice then 'p' while holding Ctrl, and then type 'exit' and press Enter
SCRIPT-EOF
# Remove resolv.conf which is managed by systemd-nspawn's --resolv-conf=bind-host option
sudo rm -f "${CHROOT}/etc/resolv.conf"
# Copy over the root filesystem from the FILEROOT directory to the chroot
sudo rsync -a --ignore-times --no-owner --no-group --exclude='.DS_Store' "${FILEROOT}/" "${CHROOT}/"
# Extract the Linux kernel without preserving file mode
cp -L --no-preserve=mode "${CHROOT}/vmlinuz" "${OUTDIR}/vmlinuz"
echo "Kernel extracted to ${OUTDIR}/vmlinuz"
# Extract initrd.img
cp -L --no-preserve=mode "${CHROOT}/initrd.img" "${OUTDIR}/initrd.img"
echo "Initrd extracted to ${OUTDIR}/initrd.img"
# Create a squashfs image of the root filesystem with zstd compression
sudo mksquashfs "${CHROOT}" "${OUTDIR}/fs.squashfs" -noappend -comp zstd -Xcompression-level "$COMPRESSION_SQUASHFS" -wildcards -e "var/log/*" "var/cache/*" "var/tmp/*" "tmp/*" "run/*" "dev/*" "proc/*" "sys/*" ".live-build" ".DS_Store" "lost+found"
echo "Squashfs image created at ${OUTDIR}/fs.squashfs"
tee "${OUTDIR}/README.txt" <<-README_EOF
Boot Image generated on $(date) by $(whoami) on $(hostname)
with CPU: $(lscpu | grep "Model name" | cut -d ':' -f 2 | xargs).
- vmlinuz: The Linux kernel
- initrd.img: The initial ramdisk image
- fs.squashfs: The root filesystem image compressed with squashfs and zstd
README_EOF
