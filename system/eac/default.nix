# Easy Anti-Cheat Linux v2 boot entry.
#
# EAC v2 only trusts kernels and modules signed with distro keys it knows
# (Canonical, Fedora, ...), so this boots NixOS userspace on Ubuntu's unmodified,
# Canonical-signed kernel and NVIDIA open modules, through Microsoft-signed shim
# and Canonical-signed GRUB:
#
#   firmware -> EFI/nixos-eac/shimx64.efi -> grubx64.efi (Ubuntu, signed)
#     -> NixOS's own /boot/grub/grub.cfg (same menu, theme and generations)
#
# Normal NixOS kernels are signed on every rebuild with a Machine Owner Key
# (MOK) that shim trusts once enrolled, so every entry boots with Secure Boot
# on. Only the "Easy Anti-Cheat" entry (second, after the default) passes EAC:
# Ubuntu's kernel is signed by Canonical, our own kernels only by the MOK.
#
# One-time MOK enrollment after the first rebuild:
#   sudo mokutil --import /var/lib/eac-mok/MOK.der   (asks for a one-time password)
#   reboot -> shim's blue MokManager screen -> Enroll MOK -> Continue -> Yes -> password
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.eac;
  ubuntu = pkgs.callPackage ./ubuntu.nix { };
  esp = config.boot.loader.efi.efiSysMountPoint;
  espDir = "EFI/nixos-eac";
  label = "NixOS";
  loader = "\\${builtins.replaceStrings [ "/" ] [ "\\" ] espDir}\\shimx64.efi";
  entryName = "Easy Anti-Cheat (Secure Boot)";
  mokDir = "/var/lib/eac-mok";

  eac-check = pkgs.writeShellApplication {
    name = "eac-check";
    runtimeInputs = with pkgs; [
      coreutils
      gnugrep
      gawk
      binutils
    ];
    text = builtins.replaceStrings [ "@modDirVersion@" ] [ ubuntu.modDirVersion ] (
      builtins.readFile ./eac-check.sh
    );
  };

  # One-time reboot into the EAC entry through GRUB's next_entry (the NixOS
  # grub.cfg consumes and clears it). A real reboot, so the firmware, shim and
  # TPM measure the signed chain; kexec would skip that and fail EAC.
  eac-reboot = pkgs.writeShellApplication {
    name = "eac-reboot";
    runtimeInputs = [
      pkgs.grub2_efi
      pkgs.gawk
      pkgs.coreutils
      pkgs.systemd
    ];
    text = ''
      if [ "$(id -u)" != 0 ]; then exec sudo "$0" "$@"; fi
      if [ "$(od -An -t u1 /sys/firmware/efi/efivars/SecureBoot-8be4df61-93ca-11d2-aa0d-00e098032b8c 2>/dev/null | awk '{print $NF}')" != 1 ]; then
        echo "warning: Secure Boot is off, the EAC entry will boot but won't pass EAC" >&2
      fi
      grub-editenv ${esp}/grub/grubenv set next_entry="NixOS - ${entryName}"
      echo "Rebooting into: NixOS - ${entryName}"
      systemctl reboot
    '';
  };
in
{
  options.eac.enable = lib.mkEnableOption "a Secure Boot entry that meets Easy Anti-Cheat Linux v2 requirements";

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [
      eac-check
      eac-reboot
      pkgs.mokutil
    ];

    specialisation.eac.configuration =
      { config, ... }:
      {
        system.nixos.tags = [ "eac" ];
        # Shown as "NixOS - ${entryName}" in the GRUB menu.
        boot.loader.grub.configurationName = entryName;

        boot.kernelPackages = lib.mkForce (
          (pkgs.linuxPackagesFor ubuntu.kernel).extend (
            _: _: {
              # Userspace tools built from kernel sources; any version works.
              inherit (pkgs.linuxPackages) cpupower;
            }
          )
        );

        # Same userspace driver as the normal boot, but load Canonical's
        # signed open modules instead of building our own.
        hardware.nvidia.open = lib.mkForce true;
        hardware.nvidia.package = lib.mkForce (
          config.boot.kernelPackages.nvidiaPackages.production.overrideAttrs (old: {
            passthru = old.passthru // {
              open = ubuntu.nvidiaOpen;
            };
          })
        );

        boot.kernelParams = [
          "lockdown=integrity"
          "intel_iommu=on"
          "iommu.passthrough=0"
          "sysctl.kernel.kexec_load_disabled=1"
        ];
        # Becomes lsm=...; Ubuntu's default order, BPF LSM last.
        security.lsm = lib.mkForce [
          "landlock"
          "lockdown"
          "yama"
          "integrity"
          "apparmor"
          "bpf"
        ];

        # Lockdown blocks resume from hibernation anyway.
        boot.resumeDevice = lib.mkForce "";

        assertions = [
          {
            assertion = config.hardware.nvidia.package.version == ubuntu.nvidiaVersion;
            message = "eac: NixOS NVIDIA driver ${config.hardware.nvidia.package.version} does not match Ubuntu's signed modules ${ubuntu.nvidiaVersion}; update system/eac/ubuntu.nix";
          }
        ];
      };

    assertions = [
      {
        assertion = esp == "/boot";
        message = "eac: shim's GRUB loads /grub/grub.cfg from the EFI partition, so it must be mounted at /boot";
      }
    ];

    # Specialisations re-import this module; only the parent installs the entry.
    boot.loader.grub.extraInstallCommands = lib.optionalString (config.specialisation ? eac) ''
      dir=${esp}/${espDir}
      mkdir -p "$dir"
      for f in shimx64.efi mmx64.efi grubx64.efi; do
        install -m644 ${ubuntu.efi}/$f "$dir/$f"
      done
      # Left over from when this had its own kernel copy and menu.
      rm -f "$dir/vmlinuz" "$dir/initrd"

      cat > "$dir/grub.cfg.tmp" <<'EOF'
      search --no-floppy --file --set=root /grub/grub.cfg
      set prefix=($root)/grub
      configfile ($root)/grub/grub.cfg
      EOF
      mv "$dir/grub.cfg.tmp" "$dir/grub.cfg"

      # Sign the kernels NixOS copied to /boot/kernels with our MOK so shim
      # accepts them. Already signed ones (Ubuntu's) are left alone: a second
      # signature would show up in EAC's view of the boot.
      if [ ! -e ${mokDir}/MOK.key ]; then
        mkdir -p ${mokDir}
        chmod 700 ${mokDir}
        ${pkgs.openssl}/bin/openssl req -new -x509 -newkey rsa:2048 -nodes -days 36500 -sha256 \
          -subj "/CN=NixOS kernel signing ($(cat /etc/hostname 2>/dev/null || echo nixos))/" \
          -keyout ${mokDir}/MOK.key -out ${mokDir}/MOK.crt
        ${pkgs.openssl}/bin/openssl x509 -in ${mokDir}/MOK.crt -outform DER -out ${mokDir}/MOK.der
        chmod 600 ${mokDir}/MOK.key
      fi
      for k in ${esp}/kernels/*-bzImage; do
        if ${pkgs.sbsigntool}/bin/sbverify --list "$k" 2>&1 | ${pkgs.gnugrep}/bin/grep -q 'No signature table'; then
          ${pkgs.sbsigntool}/bin/sbsign --key ${mokDir}/MOK.key --cert ${mokDir}/MOK.crt \
            --output "$k.tmp" "$k" && mv "$k.tmp" "$k"
        fi
      done

      ${lib.optionalString config.boot.loader.efi.canTouchEfiVariables ''
        efibootmgr=${pkgs.efibootmgr}/bin/efibootmgr
        sed=${pkgs.gnused}/bin/sed
        grep=${pkgs.gnugrep}/bin/grep
        # Find our entry by its loader path; recreate it if the label changed.
        entry=$($efibootmgr | $grep -iF '${loader}' | $sed -n 's/^Boot\([0-9A-F]\{4\}\)\*\{0,1\} \(.*\)\t.*/\1 \2/p' | head -n1)
        if [ -n "$entry" ] && [ "''${entry#* }" != "${label}" ]; then
          $efibootmgr --quiet --delete-bootnum --bootnum "''${entry%% *}"
          entry=
        fi
        if [ -z "$entry" ]; then
          part=$(${pkgs.util-linux}/bin/findmnt -no SOURCE ${esp})
          disk=/dev/$(${pkgs.util-linux}/bin/lsblk -no PKNAME "$part")
          partnum=$(cat "/sys/class/block/$(basename "$part")/partition")
          $efibootmgr --quiet --create --disk "$disk" --part "$partnum" --label "${label}" --loader '${loader}'
          entry=$($efibootmgr | $grep -iF '${loader}' | $sed -n 's/^Boot\([0-9A-F]\{4\}\).*/\1 x/p' | head -n1)
        fi
        # Keep it first: grub-install moves NixOS-boot to the front on every
        # rebuild. NixOS-boot stays behind it as a fallback.
        num=''${entry%% *}
        order=$($efibootmgr | $sed -n 's/^BootOrder: //p')
        rest=$(echo "$order" | tr ',' '\n' | $grep -vx "$num" | paste -sd, -)
        $efibootmgr --quiet --bootorder "$num''${rest:+,$rest}"
      ''}
    '';
  };
}
