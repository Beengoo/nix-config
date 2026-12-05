# Canonical-signed boot chain repackaged unmodified from Ubuntu 26.04 (resolute).
# Nothing here may be stripped, patched or re-compressed: every .efi, the kernel
# and every .ko carry Canonical/Microsoft signatures over their exact bytes.
#
# Updating: bump `abi`, the nvidia branch and the hashes from
#   http://archive.ubuntu.com/ubuntu/dists/resolute-updates/{main,restricted}/binary-amd64/Packages.xz
{
  lib,
  stdenv,
  stdenvNoCC,
  fetchurl,
  runCommand,
  dpkg,
  kmod,
}:
let
  version = "7.0.0";
  abi = "44";
  modDirVersion = "${version}-${abi}-generic";
  nvidiaBranch = "595";
  nvidiaVersion = "595.112.07";

  pool = "http://archive.ubuntu.com/ubuntu/pool";

  debs = {
    image = fetchurl {
      url = "${pool}/main/l/linux-signed/linux-image-${modDirVersion}_${version}-${abi}.${abi}_amd64.deb";
      sha256 = "b4f0f6cc3c75e77cb26666a37dff17133b9f299ae089342587a63dfe4d7320c0";
    };
    modules = fetchurl {
      url = "${pool}/main/l/linux/linux-modules-${modDirVersion}_${version}-${abi}.${abi}_amd64.deb";
      sha256 = "f337c0089e5cf7dcb9bc8bd5fd42bafac09a24cfdf24b6b3edebe0fd82714df2";
    };
    nvidia = fetchurl {
      url = "${pool}/restricted/l/linux-restricted-signatures/linux-modules-nvidia-${nvidiaBranch}-open-${modDirVersion}_${version}-${abi}.${abi}+1_amd64.deb";
      sha256 = "ef62aeafd7060219102b5738674974770e84cf4100f671ed0af92b596b25b32d";
    };
    shim = fetchurl {
      url = "${pool}/main/s/shim-signed/shim-signed_1.59+15.8-0ubuntu2_amd64.deb";
      sha256 = "f8ed71ce2d91a304b6d5eb84997f846f331b554578bc02dbfe78e13ad8ac81a9";
    };
    grub = fetchurl {
      url = "${pool}/main/g/grub2-signed/grub-efi-amd64-signed_1.215+2.14-2ubuntu1_amd64.deb";
      sha256 = "603fe7db065634780d9576bab48fce8143a0451697c5be75a6cdb1f6a5e39188";
    };
  };

  # Copy of readConfig from pkgs/os-specific/linux/kernel/build.nix
  readConfig =
    configfile:
    let
      matchLine =
        line:
        let
          match = lib.match "(CONFIG_[^=]+)=([ym])" line;
        in
        lib.optional (match != null) {
          name = lib.elemAt match 0;
          value = lib.elemAt match 1;
        };
    in
    lib.listToAttrs (lib.concatMap matchLine (lib.splitString "\n" (builtins.readFile configfile)));

  configfile = runCommand "ubuntu-kernel-config-${modDirVersion}" { nativeBuildInputs = [ dpkg ]; } ''
    dpkg-deb --fsys-tarfile ${debs.modules} | tar -xO ./boot/config-${modDirVersion} > $out
  '';

  prebuilt = {
    dontUnpack = true;
    dontConfigure = true;
    dontBuild = true;
    dontFixup = true; # no strip, no patchelf, no recompression
    nativeBuildInputs = [ dpkg ];
  };
in
rec {
  inherit modDirVersion nvidiaVersion;

  # Shaped like a nixpkgs kernel so linuxPackagesFor and the NixOS kernel module
  # accept it. The override arguments are accepted and ignored: this kernel
  # cannot be patched without losing its signature.
  kernel = lib.makeOverridable (
    {
      kernelPatches ? [ ],
      randstructSeed ? "",
      features ? { },
    }:
    let
      config =
        let
          attrName = attr: "CONFIG_" + attr;
          parsed = readConfig configfile;
        in
        {
          isSet = attr: lib.hasAttr (attrName attr) parsed;
          getValue = attr: if config.isSet attr then lib.getAttr (attrName attr) parsed else null;
          isYes = attr: (config.getValue attr) == "y";
          isNo = attr: (config.getValue attr) == "n";
          isModule = attr: (config.getValue attr) == "m";
          isEnabled = attr: (config.isModule attr) || (config.isYes attr);
          isDisabled = attr: (!(config.isSet attr)) || (config.isNo attr);
        }
        // parsed;
    in
    lib.warnIf (kernelPatches != [ ])
      "eac: boot.kernelPatches are ignored for the signed Ubuntu kernel"
      stdenvNoCC.mkDerivation
      (
        prebuilt
        // {
          pname = "linux-ubuntu-signed";
          nativeBuildInputs = [
            dpkg
            kmod
          ];
          version = "${version}-${abi}";

          installPhase = ''
            dpkg-deb -x ${debs.image} image
            dpkg-deb -x ${debs.modules} modules
            mkdir -p $out/lib
            cp image/boot/vmlinuz-${modDirVersion} $out/bzImage
            cp modules/boot/System.map-${modDirVersion} $out/System.map
            cp ${configfile} $out/config
            cp -r modules/usr/lib/modules $out/lib/modules
            # The deb leaves depmod to postinst. modules.cer is what nixpkgs'
            # module aggregator expects from its own kernels; ours has none.
            depmod -b $out -a ${modDirVersion}
            touch $out/lib/modules/${modDirVersion}/modules.cer
          '';

          passthru = {
            inherit
              modDirVersion
              config
              configfile
              kernelPatches
              ;
            # Feature flags NixOS modules look at, derived from Ubuntu's config.
            features = {
              ia32Emulation = config.isYes "IA32_EMULATION";
              netfilterRPFilter = config.isEnabled "IP_NF_MATCH_RPFILTER";
              efiBootStub = config.isYes "EFI_STUB";
            }
            // features;
            version = version;
            baseVersion = version;
            kernelOlder = lib.versionOlder version;
            kernelAtLeast = lib.versionAtLeast version;
            target = "bzImage";
            buildDTBs = false;
            # linuxPackagesFor builds out-of-tree packages with kernel.stdenv.
            inherit stdenv;
            isZen = false;
            withRust = false;
          };

          meta = {
            description = "Ubuntu ${modDirVersion} kernel, signed by Canonical";
            license = lib.licenses.gpl2Only;
            platforms = [ "x86_64-linux" ];
          };
        }
      )
  ) { };

  # Canonical-signed NVIDIA open modules built for exactly this kernel.
  nvidiaOpen = stdenvNoCC.mkDerivation (
    prebuilt
    // {
      pname = "nvidia-open-ubuntu-signed";
      version = "${nvidiaVersion}-${modDirVersion}";
      installPhase = ''
        dpkg-deb -x ${debs.nvidia} nv
        mkdir -p $out/lib/modules/${modDirVersion}
        cp -r nv/lib/modules/${modDirVersion}/kernel $out/lib/modules/${modDirVersion}/kernel
        # Empty per-module certificates for nixpkgs' module aggregator.
        for ko in $out/lib/modules/${modDirVersion}/kernel/*/*.ko; do touch "$ko.cer"; done
      '';
      meta.license = lib.licenses.unfree;
    }
  );

  # Microsoft-signed shim (dual-signed with the 2011 and 2023 UEFI CAs) and
  # Canonical-signed GRUB. GRUB reads grub.cfg from its own directory.
  efi = stdenvNoCC.mkDerivation (
    prebuilt
    // {
      pname = "ubuntu-signed-efi";
      version = "26.04";
      installPhase = ''
        dpkg-deb -x ${debs.shim} shim
        dpkg-deb -x ${debs.grub} grub
        mkdir -p $out
        cp shim/usr/lib/shim/shimx64.efi.dualsigned $out/shimx64.efi
        cp shim/usr/lib/shim/mmx64.efi $out/mmx64.efi
        cp grub/usr/lib/grub/x86_64-efi-signed/grubx64.efi.signed $out/grubx64.efi
      '';
    }
  );
}
