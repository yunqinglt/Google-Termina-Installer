#!/bin/bash
# ChromeOS Crostini container vhost installer
# Use this script you can install vhost tools in any custom debian-based distrobutions
# ChromeOS Crostini 虚拟机容器交互程序安装脚本,
# 适用于基于Debian的发行版.

# Written by SummericCloud, gifted for YunJinCU, and only for internal usage.
# 这是送给云瑾的礼物, 内部使用. 
# Non-License specified, but you cant use it for commericial usage, have it at your own risk.
# 本脚本没有任何许可证, 也没有任何担保, 但是您不能将此用于商业用途,
# 若使用此脚本后对您的计算机造成损害的, 后果自负 (该脚本只担保YunJinCU's Chromebook是绝对安全的)

if [ "$LANG" = "C" ] || [ "$LANG" = "C.UTF-8" ]; then
  echo "警告: 语言变量设置不正确, 因此脚本使用中英双语进行提示. "
  echo "Warning: Your LANG val is C/C.UTF-8, so I will display by two languages"
fi

declare -A _dependency=(["dbus"]="dbus-daemon" \
                        ["mailcap"]="run-mailcap" \
                        ["openssh-client"]="sftp" \
                        ["pulseaudio"]="pulseaudio" \
                        ["dconf"]="dconf" \
                        ["xorg-utils"]="xsetroot" \
                        ["xxd"]="xxd" \
                        ["git"]="git")
_count=0
for i in ${!_dependency[@]}; do
  if ! hash ${_dependency[$i]}; then
    echo "${i}没有安装, 请使用apt install $i 安装它!"
    echo "${i} hasnt been installed, please install it with apt install $i !"
    (( _count++ ))
  fi
done
[ $_count -ne 0 ] && exit 1

[ -n "$all_proxy" ] || \
{ echo "警告: 你可能还没有设置代理变量. ";
  echo "Warning: You may not set proxy val.";
  echo "设置方法: export all_proxy=ip地址:复合端口或者http/https端口";
  echo "Instruction: export all_proxy=ip_address:mixed_port_or_http/https_port";
  echo "Continue? [y/N]";
  read -erp "还要继续吗? [y/N]";
  [ "$REPLY" = "n" ] || [ "$REPLY" = "N" ] && exit 1 ; }

# Get vhost tools source!!!
_srcdir=cros-container-guest-tools-build
_install=cros-container-guest-tools.install

_extraurl=https://aur.archlinux.org/cros-container-guest-tools-git.git
_extra=cros-container-guest-tools-git
_extrafile=(cros-garcon-conditions.conf
            cros-locale.sh
            cros-garcon.hook
            cros-logind-override.conf
            cros-nopasswd.rules
            cros-resolved.conf
            mimeapps.list)

_url=https://chromium.googlesource.com/chromiumos/containers/cros-container-guest-tools
_pkgname=cros-container-guest-tools

# pre-install behavior
mkdir -v $_srcdir && cd $_srcdir

echo -e "\n说明: 1) 从不可描述的镜像站aur.archlinux.org下载额外文件..."
echo "Info: 1) Downloading extra files via aur.archlinux.org..."
if ! git clone $_extraurl; then
  exit 1
fi
echo -e "\n说明: 1.5) 检查那些额外的文件..."
echo "Info: 1.5) Checking extra files..."
for i in ${_extrafile[@]}; do
  [ ! -f "$_extra/$i" ] && { echo "缺少文件: $i"; exit 1; }
done

echo -e "\n说明: 2) 从Google Chromium SDK中拉取程序..."
echo "Info: 2) Clone tools from Google Chromium SDK"
if ! git clone $_url ; then
  exit 1
fi

_snapshot=
echo -e "\n说明: 3) 构建基本软件包的文件系统..."
echo "Info: 3) Building file system for basic package"
install -Dvm644 $_pkgname/LICENSE $_snapshot/usr/share/licenses/$_pkgname/LICENSE
install -Dvm755 $_extra/cros-locale.sh $_snapshot/etc/profile.d/cros-locale.sh

mkdir -pv $_snapshot/usr/lib/systemd/user/default.target.wants
mkdir -pv $_snapshot/usr/lib/systemd/system/multi-user.target.wants

install -Dvm644 $_extra/cros-resolved.conf $_snapshot/etc/systemd/resolved.conf/cros-resolved.conf
install -Dvm644 $_extra/mimeapps.list $_snapshot/etc/xdg/mimeapps.list

mkdir -pv $_snapshot/usr/share/themes

install -Dvm755 $_pkgname/cros-garcon/garcon-url-handler $_snapshot/usr/bin/garcon-url-handler
install -Dvm755 $_pkgname/cros-garcon/garcon-terminal-handler $_snapshot/usr/bin/garcon-terminal-handler
install -Dvm644 $_pkgname/cros-garcon/garcon_host_browser.desktop $_snapshot/usr/share/applications/garcon_host_browser.desktop
install -Dvm644 $_pkgname/cros-garcon/skel.cros-garcon.conf $_snapshot/etc/skel/.config/cros-garcon.conf
install -Dvm644 $_pkgname/cros-garcon/cros-garcon.service $_snapshot/usr/lib/systemd/user/cros-garcon.service
install -Dvm644 $_pkgname/cros-garcon/cros-garcon-override.conf $_snapshot/usr/lib/systemd/user/cros-garcon.service.d/cros-garcon-override.conf
install -Dvm644 $_extra/cros-garcon-conditions.conf $_snapshot/usr/lib/systemd/user/cros-garcon.service.d/cros-garcon-conditions.conf
install -Dvm644 $_extra/cros-garcon.hook $_snapshot/usr/share/libalpm/hook/cros-garcon.hook

ln -svf ../cros-garcon.service $_snapshot/usr/lib/systemd/user/default.target.wants/cros-garcon.service
mkdir -pv $_snapshot/usr/lib/openssh/
ln -sv /usr/lib/ssh/sftp-server $_snapshot/usr/lib/openssh/
install -Dvm644 $_pkgname/cros-host-fonts/usr-share-fonts-chromeos.mount $_snapshot/usr/lib/systemd/system/usr-share-fonts-chromeos.mount
install -Dvm644 $_pkgname/cros-notificationd/org.freedesktop.Notifications.service \
  $_snapshot/usr/share/dbus-1/services/org.freedesktop.Notifications.servie
install -Dvm644 $_pkgname/cros-notificationd/cros-notificationd.service \
  $_snapshot/usr/lib/systemd/user/cros-notificationd.service

### cros-pulse-config
install -Dvm644 $_pkgname/cros-pulse-config/daemon.conf $_snapshot/etc/skel/.config/pulse/daemon.conf
install -Dvm644 $_pkgname/cros-pulse-config/default.pa $_snapshot/etc/skel/.config/pulse/default.pa

### cros-sommelier
install -Dvm644 $_pkgname/cros-sommelier/sommelierrc $_snapshot/etc/sommelierrc
install -Dvm644 $_pkgname/cros-sommelier/skel.sommelierrc $_snapshot/etc/skel/.sommelierrc
install -Dvm644 $_pkgname/cros-sommelier/sommelier.sh $_snapshot/etc/profile.d/sommelier.sh
install -Dvm644 $_pkgname/cros-sommelier/sommelier@.service $_snapshot/usr/lib/systemd/user/sommelier@.service

echo "+ sed -i 's|=/usr|=/opt/google/cros-containers|g' $_snapshot/usr/lib/systemd/user/sommelier@.service"
sed -i 's|=/usr|=/opt/google/cros-containers|g' $_snapshot/usr/lib/systemd/user/sommelier@.service
install -Dvm644 $_pkgname/cros-sommelier/sommelier-x@.service $_snapshot/usr/lib/systemd/user/sommelier-x@.service

echo "+ sed -i -e 's|=/usr|=/opt/google/cros-containers|g' -e 's|/usr/share/fonts/X11|/usr/share/fonts|g' $_snapshot/usr/lib/systemd/user/sommelier-x@.service"
sed -i -e 's|=/usr|=/opt/google/cros-containers|g' -e 's|/usr/share/fonts/X11|/usr/share/fonts|g' $_snapshot/usr/lib/systemd/user/sommelier-x@.service
ln -svf ../sommelier@.service $_snapshot/usr/lib/systemd/user/default.target.wants/sommelier@0.service
ln -svf ../sommelier@.service $_snapshot/usr/lib/systemd/user/default.target.wants/sommelier@1.service
ln -svf ../sommelier-x@.service $_snapshot/usr/lib/systemd/user/default.target.wants/sommelier-x@0.service
ln -svf ../sommelier-x@.service $_snapshot/usr/lib/systemd/user/default.target.wants/sommelier-x@1.service

### cros-sommelier-config

# reserve more hotkeys for ChromeOS to allow them work with/in Linux apps as well
echo "+ sed -i -e \
        's|<Alt>bracketleft,<Alt>bracketright|<Control>space,<Alt>bracketleft,<Alt>bracketright,<Alt>minus,<Alt>equal,<Alt>1,<Alt>2,<Alt>3,<Alt>4,<Alt>5,<Alt>6,<Alt>7,<Alt>8,<Alt>9|g' \
        $_pkgname/cros-sommelier-config/cros-sommelier-override.conf"
sed -i -e \
        's|<Alt>bracketleft,<Alt>bracketright|<Control>space,<Alt>bracketleft,<Alt>bracketright,<Alt>minus,<Alt>equal,<Alt>1,<Alt>2,<Alt>3,<Alt>4,<Alt>5,<Alt>6,<Alt>7,<Alt>8,<Alt>9|g' \
        $_pkgname/cros-sommelier-config/cros-sommelier-override.conf

echo "+ sed -i -e \
        's|<Alt>bracketleft,<Alt>bracketright|<Control>space,<Alt>bracketleft,<Alt>bracketright,<Alt>minus,<Alt>equal,<Alt>1,<Alt>2,<Alt>3,<Alt>4,<Alt>5,<Alt>6,<Alt>7,<Alt>8,<Alt>9|g' \
        $_pkgname/cros-sommelier-config/cros-sommelier-x-override.conf"
sed -i -e \
        's|<Alt>bracketleft,<Alt>bracketright|<Control>space,<Alt>bracketleft,<Alt>bracketright,<Alt>minus,<Alt>equal,<Alt>1,<Alt>2,<Alt>3,<Alt>4,<Alt>5,<Alt>6,<Alt>7,<Alt>8,<Alt>9|g' \
        $_pkgname/cros-sommelier-config/cros-sommelier-x-override.conf

# set LIBGL_DRIVERS_PATH for sommelier and sommelier-x to fix GPU acceleration on some devices
echo "+ sed -i '$ s|$|\nEnvironment="LIBGL_DRIVERS_PATH=/opt/google/cros-containers/lib"|' $_pkgname/cros-sommelier-config/cros-sommelier-override.conf"
sed -i '$ s|$|\nEnvironment="LIBGL_DRIVERS_PATH=/opt/google/cros-containers/lib"|' $_pkgname/cros-sommelier-config/cros-sommelier-override.conf

echo "+ sed -i '$ s|$|\nEnvironment="LIBGL_DRIVERS_PATH=/opt/google/cros-containers/lib"|' $_pkgname/cros-sommelier-config/cros-sommelier-x-override.conf"
sed -i '$ s|$|\nEnvironment="LIBGL_DRIVERS_PATH=/opt/google/cros-containers/lib"|' $_pkgname/cros-sommelier-config/cros-sommelier-x-override.conf

install -Dvm644 $_pkgname/cros-sommelier-config/cros-sommelier-override.conf \
        $_snapshot/usr/lib/systemd/user/sommelier@.service.d/cros-sommelier-override.conf
install -Dvm644 $_pkgname/cros-sommelier-config/cros-sommelier-x-override.conf \
        $_snapshot/usr/lib/systemd/user/sommelier-x@.service.d/cros-sommelier-x-override.conf
install -Dvm644 $_pkgname/cros-sommelier-config/cros-sommelier-low-density-override.conf \
        $_snapshot/usr/lib/systemd/user/sommelier@1.service.d/cros-sommelier-low-density-override.conf
install -Dvm644 $_pkgname/cros-sommelier-config/cros-sommelier-low-density-override.conf \
        $_snapshot/usr/lib/systemd/user/sommelier-x@1.service.d/cros-sommelier-low-density-override.conf

### cros-sudo-config

install -Dvm440 $_pkgname/cros-sudo-config/10-cros-nopasswd $_snapshot/etc/sudoers.d/10-cros-nopasswd

# same rule as 10-cros-nopasswd.pkla but written using polkit rules syntax
install -Dvm644 $_extra/cros-nopasswd.rules $_snapshot/usr/share/polkit-1/rules.d/cros-nopasswd.rules

# replace sudo group with wheel group for no password sudo access
echo "+ sed -i 's/%sudo/%wheel/1' $_snapshot/etc/sudoers.d/10-cros-nopasswd"
sed -i 's/%sudo/%wheel/1' $_snapshot/etc/sudoers.d/10-cros-nopasswd

### cros-systemd-overrides -> included into cros-container-guest-tools.install
### cros-tast-tests -> not applicable

### cross-ui-config

install -Dvm644 $_pkgname/cros-ui-config/gtkrc $_snapshot/etc/gtk-2.0/gtkrc
install -Dvm644 $_pkgname/cros-ui-config/settings.ini $_snapshot/etc/gtk-3.0/settings.ini
install -Dvm644 $_pkgname/cros-ui-config/01-cros-ui $_snapshot/etc/dconf/db/local.d/01-cros-ui
install -Dvm644 $_pkgname/cros-ui-config/user $_snapshot/etc/dconf/profile/user
install -Dvm644 $_pkgname/cros-ui-config/Trolltech.conf $_snapshot/etc/xdg/Trolltech.conf

### cros-wayland

install -Dvm644 $_pkgname/cros-wayland/10-cros-virtwl.rules $_snapshot/usr/lib/udev/rules.d/10-cros-virtwl.rules
install -Dvm644 $_pkgname/cros-wayland/skel.weston.ini $_snapshot/etc/skel/.config/weston.ini


# post install behavior
echo -e "\n说明: 4) 执行安装后钩子函数..."
echo "Info: 4) Executing Post-Install hook..."
sleep 3

echo "+dconf update"
dconf update

echo "+ systemctl disable getty@tty1.service"
systemctl disable getty@tty1.service

echo "+ systemctl mask systemd-journald-audit.socket"
systemctl mask systemd-journald-audit.socket

echo "+ systemctl mask rtkit-daemon.service"
systemctl mask rtkit-daemon.service

echo "+ systemctl mask systemd-udev-trigger.service"
systemctl mask systemd-udev-trigger.service

ln -svf /opt/google/cros-containers/cros-adapta /usr/share/themes/CrosAdapta

echo "+ systemctl unmask usr-share-fonts-chromeos.mount"
systemctl unmask usr-share-fonts-chromeos.mount

echo "+ systemctl enable usr-share-fonts-chromeos.mount --now"
systemctl enable usr-share-fonts-chromeos.mount --now

echo "安装完成, 没有出现错误. "
echo -e "Done, no errors occurred. \n"

cat << EOF


        现在, 当Crostini启动时, 交互软件会常驻启动.
        但是, 由于其安装来源, 该软件并不稳定, 您可能会见到
        bug满天飞! 

        该软件已经从Google Pixelbook处得到考证, 但是
        我们仍然建议在其他已经启用了Crostini的Chromebooks或者Chromeboxes上运行!

        您不必向什么AUR提交bug了, 因为脚本是我写的 (

        (!) 此外，我们强烈建议您还需要进行手动操作!
        操作方法:

          1. 检查 ~/.config/pulse 目录是否存在, 如果不存在, 请执行: 
          cp -rv /etc/skel/.config/pulse ~/.config/

          然后重启Crostini!

EOF

cat << EOF

        This package is permanently work-in-progress while Crostini
        is in beta. Missing features, issues and bugs are possible!

        Developed and tested on Google Pixelbook, but should work
        fine on other Chromebooks/Chromeboxes with Crostini enabled.

        Please report any issues to the AUR page!

        (!) Manual actions required:

        1. Check if ~/.config/pulse directory is present. If not, execute
           cp -r /etc/skel/.config/pulse ~/.config

        Restart Crostini after package was installed/updated and manual actions were done!

EOF
