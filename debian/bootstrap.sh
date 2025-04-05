#!/bin/bash

BUILDROOT_ARCH=$1
RELEASE=$2
SIZE=$3
COMPONENTS=$4
PACKAGES=$5
HOSTNAME=$6
USERNAME=$7
PASSWORD=$8
LOCALE=$9
TIMEZONE=${10}
DIR_IMAGES=${11}

IMAGE_DEBIAN=$DIR_IMAGES/debian.ext4
IMAGE_BUILDROOT=$DIR_IMAGES/rootfs.ext2

if [[ $BUILDROOT_ARCH == "aarch64" ]]; then
    ARCH=arm64
else
    ARCH=$BUILDROOT_ARCH
fi

echo ARCH=$ARCH
echo RELEASE=$RELEASE
echo SIZE=$SIZE
echo COMPONENTS=$COMPONENTS
echo PACKAGES=$PACKAGES
echo HOSTNAME=$HOSTNAME
echo USERNAME=$USERNAME
echo PASSWORD=$PASSWORD
echo LOCALE=$LOCALE
echo TIMEZONE=$TIMEZONE
echo IMAGE_DEBIAN=$IMAGE_DEBIAN
echo IMAGE_BUILDROOT=$IMAGE_BUILDROOT

DIR_ROOTFS_TEMP=$(mktemp -d)
DIR_ROOTFS_BUILDROOT_TEMP=$(mktemp -d)

if [ ! -f $IMAGE_DEBIAN ]; then
    sudo dd if=/dev/null of=$IMAGE_DEBIAN bs=1M seek=$SIZE
    (echo n; echo ""; echo ""; echo ""; echo ""; echo w) | sudo fdisk $IMAGE_DEBIAN
    sudo mkfs.ext4 -F $IMAGE_DEBIAN
    sudo mount -t ext4 $IMAGE_DEBIAN $DIR_ROOTFS_TEMP
    sudo mmdebstrap --architectures=$ARCH $RELEASE $DIR_ROOTFS_TEMP "deb http://deb.debian.org/debian $RELEASE $COMPONENTS" --include=$PACKAGES
    sudo cp /usr/bin/qemu-$BUILDROOT_ARCH-static $DIR_ROOTFS_TEMP/usr/bin/
    sudo chroot $DIR_ROOTFS_TEMP update-locale LANG=$LOCALE
    sudo chroot $DIR_ROOTFS_TEMP adduser --disabled-password --gecos "" $USERNAME
    sudo chroot $DIR_ROOTFS_TEMP usermod -aG video $USERNAME
    sudo chroot $DIR_ROOTFS_TEMP usermod -aG render $USERNAME
    echo "$USERNAME:$PASSWORD" | sudo chroot $DIR_ROOTFS_TEMP /usr/sbin/chpasswd
    echo "$USERNAME ALL=(ALL) NOPASSWD:ALL" | sudo tee -a $DIR_ROOTFS_TEMP/etc/sudoers
    echo -e "[Match]\nName=en*\n\n[Network]\nDHCP=yes" | sudo tee $DIR_ROOTFS_TEMP/etc/systemd/network/20-wired.network
    sudo ln -s /lib/systemd/system/systemd-networkd.service $DIR_ROOTFS_TEMP/etc/systemd/system/multi-user.target.wants/systemd-networkd.service
    sudo rm $DIR_ROOTFS_TEMP/etc/localtime
    sudo ln -s /usr/share/zoneinfo/$TIMEZONE $DIR_ROOTFS_TEMP/etc/localtime
    echo $HOSTNAME | sudo tee $DIR_ROOTFS_TEMP/etc/hostname
    echo "nameserver 192.168.1.1" | sudo tee $DIR_ROOTFS_TEMP/etc/resolv.conf
    echo "127.0.0.1       localhost\n127.0.1.1       $HOSTNAME" | sudo tee $DIR_ROOTFS_TEMP/etc/hosts
else
    sudo mount -t ext4 $IMAGE_DEBIAN $DIR_ROOTFS_TEMP
fi

sudo mount $IMAGE_BUILDROOT $DIR_ROOTFS_BUILDROOT_TEMP
sudo mkdir -p $DIR_ROOTFS_TEMP/lib/modules/
sudo cp -r $DIR_ROOTFS_BUILDROOT_TEMP/lib/modules/* $DIR_ROOTFS_TEMP/lib/modules/
sudo mkdir -p $DIR_ROOTFS_TEMP/boot
sudo cp -r $DIR_ROOTFS_BUILDROOT_TEMP/boot/* $DIR_ROOTFS_TEMP/boot
sudo umount $DIR_ROOTFS_BUILDROOT_TEMP
sudo umount $DIR_ROOTFS_TEMP
sudo chmod 777 $IMAGE_DEBIAN
