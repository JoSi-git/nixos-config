#!/usr/bin/env bash
set -euo pipefail

export NIX_CONFIG="experimental-features = nix-command flakes"

NORMAL=$(tput sgr0 2>/dev/null || true)
RED=$(tput setaf 1 2>/dev/null || true)
GREEN=$(tput setaf 2 2>/dev/null || true)
YELLOW=$(tput setaf 3 2>/dev/null || true)
BLUE=$(tput setaf 4 2>/dev/null || true)

REFIND_VERSION="0.14.2"
REFIND_URL="https://downloads.sourceforge.net/project/refind/${REFIND_VERSION}/refind-bin-${REFIND_VERSION}.zip"
REFIND_SHA256="410c7828c4fec2f2179bd956073522415831d27c00416381b8f71153c190a311"

BUILT=false

ASSETS_DIR="./modules/home/quickshell/config/Bar/assets"
ASSETS=(
    "https://media.tenor.com/V4A7awXmANMAAAAj/frog-snail.gif|frog-snail.gif"
)
AUDIO_ASSETS=(
    "https://videos.phantasialand.de/videos/661538d8b1cc2409c558e52b/klugheim_02/klugheim_02-1080p.mp4|klugheim_01.mp3"
)

confirm() {
    echo -en "[${GREEN}y${NORMAL}/${RED}n${NORMAL}]: "
    read -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "${YELLOW}Aborted.${NORMAL}"
        exit 0
    fi
}

ask_yes() {
    echo -en "$1 [${GREEN}y${NORMAL}/${RED}n${NORMAL}]: "
    read -n 1 -r
    echo
    [[ $REPLY =~ ^[Yy]$ ]]
}

git_cmd() {
    if command -v git >/dev/null 2>&1; then
        git "$@"
    else
        nix shell nixpkgs#git --command git "$@"
    fi
}

print_header() {
    echo -E "$BLUE
                       ___  _______  _______  ___
                      |   ||       ||       ||   |
                      |   ||   _   || ______||   |
                      |   ||  | |  || |_____ |   |
                   ___|   ||  |_|  ||_____  ||   |
                  |       ||       | _____| ||   |
                  |_______||_______||_______||___|

                https://github.com/JoSi-git/nixos-config
        Inspired by https://github.com/Frost-Phoenix/nixos-config
$NORMAL"
}

check_env() {
    if [[ $EUID -eq 0 ]]; then
        echo "${RED}Do not run as root.${NORMAL}"
        exit 1
    fi
    if [[ "$(pwd)" != "$HOME/nixos-config" ]]; then
        echo "${RED}The repo must live in ~/nixos-config (paths in the config depend on it).${NORMAL}"
        exit 1
    fi
}

get_keyboard() {
    echo -en "Choose a ${GREEN}keyboard layout${NORMAL} - [${YELLOW}S${NORMAL}]wiss German, [${YELLOW}G${NORMAL}]erman, [${YELLOW}U${NORMAL}]S or [${YELLOW}O${NORMAL}]ther: "
    read -n 1 -r
    echo
    case $REPLY in
        [Ss]) KB_LAYOUT="ch"; KB_VARIANT="de"; KB_CONSOLE="de_CH-latin1" ;;
        [Gg]) KB_LAYOUT="de"; KB_VARIANT="";   KB_CONSOLE="de-latin1" ;;
        [Uu]) KB_LAYOUT="us"; KB_VARIANT="";   KB_CONSOLE="us" ;;
        [Oo])
            echo -en "XKB ${GREEN}layout${NORMAL} (e.g. fr): $YELLOW"
            read -r KB_LAYOUT
            echo -en "${NORMAL}XKB ${GREEN}variant${NORMAL} (empty for none): $YELLOW"
            read -r KB_VARIANT
            echo -en "$NORMAL"
            if [[ ! $KB_LAYOUT =~ ^[a-z]+$ || ! $KB_VARIANT =~ ^[a-z0-9_-]*$ ]]; then
                echo "${RED}Invalid layout or variant.${NORMAL}"
                exit 1
            fi
            KB_CONSOLE="$KB_LAYOUT"
            ;;
        *) echo "Invalid choice."; exit 1 ;;
    esac

    if [[ "$(tty)" == /dev/tty* ]]; then
        sudo loadkeys "$KB_CONSOLE" >/dev/null 2>&1 || true
    fi
}

get_timezone() {
    local current
    current=$(timedatectl show -p Timezone --value 2>/dev/null || true)
    current="${current:-Europe/Zurich}"
    echo -en "Enter the ${GREEN}time zone${NORMAL} [${YELLOW}${current}${NORMAL}]: $YELLOW"
    read -r TIMEZONE
    echo -en "$NORMAL"
    TIMEZONE="${TIMEZONE:-$current}"
    if [[ ! $TIMEZONE =~ ^[A-Za-z0-9_+-]+(/[A-Za-z0-9_+-]+)*$ ]]; then
        echo "${RED}Invalid time zone.${NORMAL}"
        exit 1
    fi
}

get_username() {
    echo -en "Enter your ${GREEN}username${NORMAL}: $YELLOW"
    read -r username
    echo -en "$NORMAL"
    if [[ ! $username =~ ^[a-z_][a-z0-9_-]*$ ]]; then
        echo "${RED}Invalid username (lowercase letters, digits, _ and - only).${NORMAL}"
        exit 1
    fi
    echo -en "Use ${YELLOW}${username}${NORMAL} as username? "
    confirm
}

get_host() {
    echo -en "Choose a ${GREEN}role${NORMAL} - [${YELLOW}D${NORMAL}]esktop, [${YELLOW}L${NORMAL}]aptop or [${YELLOW}V${NORMAL}]irtual machine: "
    read -n 1 -r
    echo
    case $REPLY in
        [Dd]) ROLE="desktop"; PREFIX="lc" ;;
        [Ll]) ROLE="laptop";  PREFIX="ln" ;;
        [Vv]) ROLE="vm";      PREFIX="srv" ;;
        *) echo "Invalid choice."; exit 1 ;;
    esac

    local n=1
    while [[ -d "./hosts/devices/${PREFIX}-${username}-$(printf %02d $n)" ]]; do n=$((n + 1)); done
    local suggestion
    suggestion="${PREFIX}-${username}-$(printf %02d $n)"

    echo -en "Enter the ${GREEN}hostname${NORMAL} [${YELLOW}${suggestion}${NORMAL}]: $YELLOW"
    read -r HOSTNAME
    echo -en "$NORMAL"
    HOSTNAME="${HOSTNAME:-$suggestion}"
    if [[ ! $HOSTNAME =~ ^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?$ ]]; then
        echo "${RED}Invalid hostname (letters, digits and - only, no dots).${NORMAL}"
        exit 1
    fi
    DEVICE_DIR="./hosts/devices/${HOSTNAME}"
    echo -en "Use ${YELLOW}${HOSTNAME}${NORMAL} (${ROLE})? "
    confirm
}

set_username() {
    sed -i "s/username = \"[^\"]*\";/username = \"${username}\";/" ./flake.nix
}

pci_bus_id() {
    local addr=$1
    local bus=$((16#${addr%%:*}))
    local rest=${addr#*:}
    local dev=$((16#${rest%%.*}))
    local fn=$((16#${rest#*.}))
    echo "PCI:${bus}:${dev}:${fn}"
}

first_gpu() {
    grep -E "$1" <<< "$2" | head -n1 | awk '{print $1}' | cut -d: -f2- || true
}

detect_hardware() {
    ASUS=false
    if [[ "$(cat /sys/class/dmi/id/sys_vendor 2>/dev/null)" == ASUSTeK* ]]; then
        ASUS=true
    fi

    local pci gpus nvidia amd intel
    pci=$(nix shell nixpkgs#pciutils --command lspci -D)
    gpus=$(grep -E "VGA|3D|Display" <<< "$pci" || true)

    INTEL_WIFI=false
    if grep -qE "Network controller: Intel Corporation" <<< "$pci"; then
        INTEL_WIFI=true
    fi
    nvidia=$(first_gpu "NVIDIA" "$gpus")
    amd=$(first_gpu "Advanced Micro Devices|AMD/ATI" "$gpus")
    intel=$(first_gpu "Intel Corporation" "$gpus")

    NVIDIA_MODE="none"
    if [[ -n "$nvidia" && -n "$amd" ]]; then
        NVIDIA_MODE="hybrid"
        NVIDIA_BUS=$(pci_bus_id "$nvidia")
        AMD_BUS=$(pci_bus_id "$amd")
    elif [[ -n "$nvidia" && -n "$intel" ]]; then
        echo "${YELLOW}Intel + NVIDIA hybrid graphics is not supported yet, NVIDIA stays disabled.${NORMAL}"
    elif [[ -n "$nvidia" ]]; then
        NVIDIA_MODE="desktop"
    fi

    PRIMARY=""
    for connector in /sys/class/drm/card*-eDP-*; do
        [[ -e "$connector" ]] || continue
        PRIMARY="eDP-${connector##*-eDP-}"
        break
    done

    BIOS=false
    GRUB_DEVICE=""
    if [[ ! -d /sys/firmware/efi ]]; then
        BIOS=true
        GRUB_DEVICE=$(lsblk -nspo NAME,TYPE "$(findmnt -nvo SOURCE /)" | awk '$2 == "disk" { print $1; exit }')
    fi

    echo -e "\n${BLUE}Detected hardware:${NORMAL}"
    echo "  ASUS:        ${YELLOW}${ASUS}${NORMAL}"
    echo "  Intel Wi-Fi: ${YELLOW}${INTEL_WIFI}${NORMAL}"
    echo "  NVIDIA:      ${YELLOW}${NVIDIA_MODE}${NORMAL}"
    echo "  Panel:       ${YELLOW}${PRIMARY:-none}${NORMAL}"
    if [[ "$BIOS" == true ]]; then
        echo "  Boot:        ${YELLOW}BIOS, GRUB on ${GRUB_DEVICE}${NORMAL}"
    else
        echo "  Boot:        ${YELLOW}UEFI${NORMAL}"
    fi
    if [[ "$NVIDIA_MODE" == "hybrid" ]]; then
        echo "  PRIME:       ${YELLOW}nvidia ${NVIDIA_BUS}, amdgpu ${AMD_BUS}${NORMAL}"
    fi
    echo -en "Use these values? "
    confirm

    SECUREBOOT=false
    if [[ "$ROLE" != "vm" && "$BIOS" == false ]] && ask_yes "Enable ${GREEN}Secure Boot${NORMAL} (lanzaboote)?"; then
        SECUREBOOT=true
    fi

    REFIND=false
    if [[ "$ROLE" != "vm" && "$BIOS" == false ]] && ask_yes "Use ${GREEN}rEFInd${NORMAL} as boot menu?"; then
        REFIND=true
    fi
}

write_device() {
    if [[ -e "$DEVICE_DIR" ]]; then
        echo "${RED}${DEVICE_DIR} already exists.${NORMAL}"
        exit 1
    fi
    mkdir -p "$DEVICE_DIR"

    echo -e "\n${BLUE}Generating hardware configuration...${NORMAL}"
    sudo nixos-generate-config --show-hardware-config | tee "${DEVICE_DIR}/hardware-configuration.nix" >/dev/null

    {
        echo "_:"
        echo "{"
        echo "  imports = ["
        echo "    ../../${ROLE}"
        echo "    ./hardware-configuration.nix"
        echo "  ];"
        echo
        echo "  my = {"
        echo "    keyboard = { layout = \"${KB_LAYOUT}\"; variant = \"${KB_VARIANT}\"; };"
        if [[ -n "$PRIMARY" ]]; then
            echo "    display.primary = \"${PRIMARY}\";"
        fi
        if [[ "$REFIND" == true ]]; then
            echo "    boot.refind.enable = true;"
        fi
        if [[ "$ASUS" == true || "$INTEL_WIFI" == true || "$NVIDIA_MODE" != "none" ]]; then
            echo "    hardware = {"
            if [[ "$ASUS" == true ]]; then
                echo "      asus.enable = true;"
            fi
            if [[ "$INTEL_WIFI" == true ]]; then
                echo "      intelWifi.enable = true;"
            fi
            if [[ "$NVIDIA_MODE" != "none" ]]; then
                echo "      nvidia.mode = \"${NVIDIA_MODE}\";"
            fi
            echo "    };"
        fi
        echo "  };"
        echo
        echo "  time.timeZone = \"${TIMEZONE}\";"
        if [[ "$NVIDIA_MODE" == "hybrid" ]]; then
            echo
            echo "  hardware.nvidia.prime = {"
            echo "    amdgpuBusId = \"${AMD_BUS}\";"
            echo "    nvidiaBusId = \"${NVIDIA_BUS}\";"
            echo "  };"
        fi
        if [[ "$SECUREBOOT" == true ]]; then
            echo
            echo "  boot.lanzaboote.enable = true;"
        fi
        if [[ "$BIOS" == true ]]; then
            echo
            echo "  boot.loader = {"
            echo "    systemd-boot.enable = false;"
            echo "    grub = {"
            echo "      enable = true;"
            echo "      device = \"${GRUB_DEVICE}\";"
            echo "    };"
            echo "  };"
        fi
        echo "}"
    } > "${DEVICE_DIR}/default.nix"

    echo
    echo "${YELLOW}Created ${DEVICE_DIR}${NORMAL} - add extra disks or swap there if needed."
    echo "Nix flakes only see files known to git, so the new folder has to be added."
    if ask_yes "Run ${YELLOW}git add -N ${DEVICE_DIR}${NORMAL} now?"; then
        git_cmd add -N "$DEVICE_DIR"
    else
        echo "${YELLOW}Skipped. Run 'git add -N ${DEVICE_DIR}' before building, or the build will not find the host.${NORMAL}"
    fi
}

setup_secureboot() {
    [[ "$SECUREBOOT" == true ]] || return 0
    if [[ -d /var/lib/sbctl/keys ]]; then
        return 0
    fi
    echo -e "\n${BLUE}Creating Secure Boot keys for lanzaboote...${NORMAL}"
    sudo NIX_CONFIG="$NIX_CONFIG" nix run nixpkgs#sbctl -- create-keys
}

refind_skip() {
    echo "${RED}$1 rEFInd skipped, the system still boots via systemd-boot.${NORMAL}"
}

efibootmgr_cmd() {
    sudo NIX_CONFIG="$NIX_CONFIG" nix shell nixpkgs#efibootmgr --command efibootmgr "$@"
}

setup_refind() {
    [[ "$REFIND" == true ]] || return 0
    if [[ "$BUILT" != true ]]; then
        echo "${YELLOW}Build skipped, so rEFInd was not installed. The system still boots via systemd-boot.${NORMAL}"
        return 0
    fi
    local dir=/boot/EFI/refind

    if ! sudo test -f "$dir/refind_x64.efi"; then
        echo -e "\n${BLUE}Installing rEFInd ${REFIND_VERSION}...${NORMAL}"
        local tmp
        tmp=$(mktemp -d)
        if ! nix shell nixpkgs#curl --command curl -fsSL "$REFIND_URL" -o "$tmp/refind.zip"; then
            rm -rf "$tmp"
            refind_skip "Download failed."
            return 0
        fi
        if ! echo "${REFIND_SHA256}  $tmp/refind.zip" | sha256sum -c --quiet; then
            rm -rf "$tmp"
            refind_skip "Checksum mismatch."
            return 0
        fi
        if ! nix shell nixpkgs#unzip --command unzip -q "$tmp/refind.zip" -d "$tmp"; then
            rm -rf "$tmp"
            refind_skip "Unzip failed."
            return 0
        fi
        local src="$tmp/refind-bin-${REFIND_VERSION}/refind"
        if ! sudo mkdir -p "$dir" \
            || ! sudo cp "$src/refind_x64.efi" "$dir/refind_x64.efi.tmp" \
            || ! sudo cp -r "$src/icons" "$dir/"; then
            sudo rm -f "$dir/refind_x64.efi.tmp"
            rm -rf "$tmp"
            refind_skip "Copy to the ESP failed."
            return 0
        fi
        rm -rf "$tmp"
        sudo mv "$dir/refind_x64.efi.tmp" "$dir/refind_x64.efi" || { refind_skip "Copy to the ESP failed."; return 0; }

        if [[ "$SECUREBOOT" == true ]] \
            && ! sudo NIX_CONFIG="$NIX_CONFIG" nix run nixpkgs#sbctl -- sign -s "$dir/refind_x64.efi"; then
            sudo rm -f "$dir/refind_x64.efi"
            refind_skip "Signing failed."
            return 0
        fi
    elif [[ "$SECUREBOOT" == true ]]; then
        sudo NIX_CONFIG="$NIX_CONFIG" nix run nixpkgs#sbctl -- sign -s "$dir/refind_x64.efi" \
            || echo "${YELLOW}Could not sign the existing rEFInd, check with: sudo sbctl verify${NORMAL}"
    fi

    local part partuuid disk num entries bootnum order
    part=$(findmnt -nvo SOURCE /boot)
    partuuid=$(lsblk -no PARTUUID "$part")
    disk="/dev/$(lsblk -no PKNAME "$part")"
    num=$(cat "/sys/class/block/$(basename "$part")/partition")
    [[ -n "$partuuid" && -n "$num" ]] || { refind_skip "Could not identify the ESP."; return 0; }

    entries=$(efibootmgr_cmd -v) || { refind_skip "Reading the UEFI entries failed."; return 0; }
    bootnum=$(grep -i "$partuuid" <<<"$entries" | grep -i 'refind_x64.efi' | head -n1 | sed -n 's/^Boot\([0-9A-Fa-f]\{4\}\).*/\1/p' || true)
    if [[ -z "$bootnum" ]]; then
        efibootmgr_cmd --create --disk "$disk" --part "$num" \
            --loader '\EFI\refind\refind_x64.efi' --label "rEFInd Boot Manager" >/dev/null \
            || { refind_skip "Creating the UEFI entry failed."; return 0; }
        entries=$(efibootmgr_cmd -v) || { refind_skip "Reading the UEFI entries failed."; return 0; }
        bootnum=$(grep -i "$partuuid" <<<"$entries" | grep -i 'refind_x64.efi' | head -n1 | sed -n 's/^Boot\([0-9A-Fa-f]\{4\}\).*/\1/p' || true)
    fi
    [[ -n "$bootnum" ]] || { refind_skip "UEFI entry not found after creating it."; return 0; }

    order=$(sed -n 's/^BootOrder: //p' <<<"$entries" | tr ',' '\n' | grep -vix "$bootnum" | paste -sd, - || true)
    efibootmgr_cmd -o "${bootnum}${order:+,$order}" >/dev/null \
        || echo "${YELLOW}Could not put rEFInd first, set the boot order in the firmware.${NORMAL}"

    sudo systemctl restart refind-config.service \
        || echo "${YELLOW}refind-config failed, check: systemctl status refind-config${NORMAL}"
    echo "${GREEN}rEFInd installed and set as first boot entry.${NORMAL}"
}

download_assets() {
    echo
    echo "Some assets (GIF, audio) are not part of this repo and are downloaded"
    echo "from their original sources for private use only."
    ask_yes "Download them?" || return 0

    mkdir -p "$ASSETS_DIR"
    for entry in "${ASSETS[@]}"; do
        echo -n "  ${entry##*|} ... "
        nix shell nixpkgs#curl --command curl -fsSL "${entry%%|*}" -o "$ASSETS_DIR/${entry##*|}" \
            && echo "${GREEN}ok${NORMAL}" || echo "${RED}failed${NORMAL}"
    done
    for entry in "${AUDIO_ASSETS[@]}"; do
        echo -n "  ${entry##*|} ... "
        nix shell nixpkgs#ffmpeg --command ffmpeg -i "${entry%%|*}" -vn -acodec libmp3lame -q:a 0 \
            "$ASSETS_DIR/${entry##*|}" -y -loglevel quiet \
            && echo "${GREEN}ok${NORMAL}" || echo "${RED}failed${NORMAL}"
    done
}

setup_home() {
    mkdir -p ~/Music ~/Documents ~/Games ~/Pictures/wallpapers/others
    cp wallpapers/wallpaper.png ~/Pictures/wallpapers/
    cp -r wallpapers/others/* ~/Pictures/wallpapers/others/
}

build() {
    echo
    if ask_yes "Start the system build?"; then
        sudo NIX_CONFIG="$NIX_CONFIG" nixos-rebuild switch --flake ".#${HOSTNAME}"
        BUILT=true
    else
        echo "${YELLOW}Build skipped. Run it later with: sudo nixos-rebuild switch --flake .#${HOSTNAME}${NORMAL}"
    fi
}

main() {
    print_header
    check_env
    get_keyboard
    get_timezone
    get_username
    get_host
    detect_hardware
    set_username
    write_device
    setup_secureboot
    download_assets
    setup_home
    build
    setup_refind
}

main
