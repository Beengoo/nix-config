# Easy Anti-Cheat Linux v2 boot entry.
#
# EAC v2 only trusts kernels and modules signed with distro keys it knows
# (Canonical, Fedora, ...), so this boots NixOS userspace on Ubuntu's unmodified,
# Canonical-signed kernel and NVIDIA open modules, through Microsoft-signed shim
# and Canonical-signed GRUB:
#
#   firmware (Secure Boot) -> EFI/nixos-eac/shimx64.efi -> grubx64.efi
#     -> vmlinuz (Ubuntu signed) + NixOS initrd -> specialisation "eac"
#
# The same specialisation also shows up in the normal NixOS GRUB menu, which is
# handy for testing the kernel with Secure Boot still off.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.eac;
  ubuntu = pkgs.callPackage ./ubuntu.nix { };
  eacSystem = config.specialisation.eac.configuration.system.build.toplevel;
  esp = config.boot.loader.efi.efiSysMountPoint;
  espDir = "EFI/nixos-eac";
  label = "NixOS EAC";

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
in
{
  options.eac.enable = lib.mkEnableOption "a Secure Boot entry that meets Easy Anti-Cheat Linux v2 requirements";

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ eac-check ];

    specialisation.eac.configuration =
      { config, ... }:
      {
        system.nixos.tags = [ "eac" ];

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

    # Specialisations re-import this module; only the parent installs the entry.
    boot.loader.grub.extraInstallCommands = lib.optionalString (config.specialisation ? eac) ''
      dir=${esp}/${espDir}
      mkdir -p "$dir"
      for f in shimx64.efi mmx64.efi grubx64.efi; do
        install -m644 ${ubuntu.efi}/$f "$dir/$f"
      done
      # Dereference the store symlinks; bytes stay identical so the signature holds.
      install -m644 ${eacSystem}/kernel "$dir/vmlinuz"
      install -m644 ${eacSystem}/initrd "$dir/initrd.tmp" && mv "$dir/initrd.tmp" "$dir/initrd"

      cat > "$dir/grub.cfg.tmp" <<EOF
      set timeout=5
      set default=0
      search --no-floppy --file --set=root /${espDir}/vmlinuz

      menuentry "NixOS EAC (Ubuntu signed kernel ${ubuntu.modDirVersion})" {
        linux /${espDir}/vmlinuz init=${eacSystem}/init $(cat ${eacSystem}/kernel-params)
        initrd /${espDir}/initrd
      }
      menuentry "NixOS (normal GRUB, needs Secure Boot off)" {
        chainloader /EFI/NixOS-boot/grubx64.efi
      }
      menuentry "UEFI firmware settings" {
        fwsetup
      }
      EOF
      mv "$dir/grub.cfg.tmp" "$dir/grub.cfg"

      ${lib.optionalString config.boot.loader.efi.canTouchEfiVariables ''
        if ! ${pkgs.efibootmgr}/bin/efibootmgr | ${pkgs.gnugrep}/bin/grep -q "${label}"; then
          part=$(${pkgs.util-linux}/bin/findmnt -no SOURCE ${esp})
          disk=/dev/$(${pkgs.util-linux}/bin/lsblk -no PKNAME "$part")
          partnum=$(cat "/sys/class/block/$(basename "$part")/partition")
          ${pkgs.efibootmgr}/bin/efibootmgr --quiet --create --disk "$disk" --part "$partnum" \
            --label "${label}" --loader '\${builtins.replaceStrings [ "/" ] [ "\\" ] espDir}\shimx64.efi'
          # --create puts the new entry first; keep the normal NixOS entry as default.
          ${pkgs.efibootmgr}/bin/efibootmgr --quiet --bootorder \
            "$(${pkgs.efibootmgr}/bin/efibootmgr | ${pkgs.gnused}/bin/sed -n 's/^BootOrder: //p' | ${pkgs.gnused}/bin/sed -E 's/^([0-9A-F]{4}),(.*)$/\2,\1/')"
        fi
      ''}
    '';
  };
}
