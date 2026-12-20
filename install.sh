#!/usr/bin/env bash
set -euo pipefail

export NIX_CONFIG="experimental-features = nix-command flakes"

NORMAL=$(tput sgr0)
RED=$(tput setaf 1)
GREEN=$(tput setaf 2)
YELLOW=$(tput setaf 3)
BLUE=$(tput setaf 4)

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
    [[ $REPLY =~ ^[Yy]$ ]] || exit 0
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

get_username() {
    echo -en "Enter your ${GREEN}username${NORMAL}: $YELLOW"
    read -r username
    echo -en "$NORMAL"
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
    DEVICE_DIR="./hosts/devices/${HOSTNAME}"
    echo -en "Use ${YELLOW}${HOSTNAME}${NORMAL} (${ROLE})? "
    confirm
}

set_username() {
    sed -i "s/username = \"[^\"]*\";/username = \"${username}\";/" ./flake.nix
    sed -i "s|/home/[^/]*/nixos-config|/home/${username}/nixos-config|" ./modules/home/rofi/config.rasi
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

    echo -e "\n${BLUE}Detected hardware:${NORMAL}"
    echo "  ASUS:        ${YELLOW}${ASUS}${NORMAL}"
    echo "  Intel Wi-Fi: ${YELLOW}${INTEL_WIFI}${NORMAL}"
    echo "  NVIDIA:      ${YELLOW}${NVIDIA_MODE}${NORMAL}"
    if [[ "$NVIDIA_MODE" == "hybrid" ]]; then
        echo "  PRIME:       ${YELLOW}nvidia ${NVIDIA_BUS}, amdgpu ${AMD_BUS}${NORMAL}"
    fi
    echo -en "Use these values? "
    confirm

    SECUREBOOT=false
    if [[ "$ROLE" != "vm" ]]; then
        echo -en "Enable ${GREEN}Secure Boot${NORMAL} (lanzaboote)? [${GREEN}y${NORMAL}/${RED}n${NORMAL}]: "
        read -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            SECUREBOOT=true
        fi
    fi
}

write_device() {
    if [[ -e "$DEVICE_DIR" ]]; then
        echo "${RED}${DEVICE_DIR} already exists.${NORMAL}"
        exit 1
    fi
    mkdir -p "$DEVICE_DIR"

    echo -e "\n${BLUE}Generating hardware configuration...${NORMAL}"
    sudo nixos-generate-config --show-hardware-config > "${DEVICE_DIR}/hardware-configuration.nix"

    {
        echo "{ ... }:"
        echo "{"
        echo "  imports = ["
        echo "    ../../${ROLE}"
        echo "    ./hardware-configuration.nix"
        echo "  ];"
        if [[ "$ASUS" == true || "$INTEL_WIFI" == true || "$NVIDIA_MODE" != "none" ]]; then
            echo
        fi
        if [[ "$ASUS" == true ]]; then
            echo "  my.hardware.asus.enable = true;"
        fi
        if [[ "$INTEL_WIFI" == true ]]; then
            echo "  my.hardware.intelWifi.enable = true;"
        fi
        if [[ "$NVIDIA_MODE" != "none" ]]; then
            echo "  my.hardware.nvidia.mode = \"${NVIDIA_MODE}\";"
        fi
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
        echo "}"
    } > "${DEVICE_DIR}/default.nix"

    echo
    echo "${YELLOW}Created ${DEVICE_DIR}${NORMAL} - add extra disks or swap there if needed."
    echo "Nix flakes only see files known to git, so the new folder has to be added."
    echo -en "Run ${YELLOW}git add -N ${DEVICE_DIR}${NORMAL} now? [${GREEN}y${NORMAL}/${RED}n${NORMAL}]: "
    read -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        git add -N "$DEVICE_DIR"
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
    sudo nix run nixpkgs#sbctl -- create-keys
}

download_assets() {
    echo
    echo "Some assets (GIF, audio) are not part of this repo and are downloaded"
    echo "from their original sources for private use only."
    echo -en "Download them? "
    read -n 1 -r
    echo
    [[ $REPLY =~ ^[Yy]$ ]] || return 0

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
    echo -en "\nStart the system build? "
    confirm
    sudo NIX_CONFIG="$NIX_CONFIG" nixos-rebuild switch --flake ".#${HOSTNAME}"
}

main() {
    print_header
    check_env
    get_username
    get_host
    set_username
    detect_hardware
    write_device
    setup_secureboot
    download_assets
    setup_home
    build
}

main
