{ pkgs, config, lib, ... }:
let
  # The EAC specialisation boots Ubuntu's signed kernel: it has no headers to
  # build out-of-tree modules against, and lockdown would refuse them anyway.
  isEac = lib.elem "eac" config.system.nixos.tags;
in {
  boot = {
    extraModulePackages = with config.boot.kernelPackages;
      lib.optionals (!isEac) [ v4l2loopback ] ++ [ /* rtw88 */ ];
    # Only needed with the out-of-tree rtw88 above; otherwise it blocks the in-tree driver.
    # blacklistedKernelModules = [ "rtw88_8822ce" "rtw88_8822c" ];
    # kernelModules = [ "rtw88_8822ce" ];
    # Virtual camera (OBS virtual cam etc.) at /dev/video10.
    kernelModules = lib.optionals (!isEac) [ "v4l2loopback" ];
    extraModprobeConfig = lib.optionalString (!isEac) ''
      options v4l2loopback devices=1 video_nr=10 card_label="Virtual Camera" exclusive_caps=1
    '';
    kernelPackages = pkgs.linuxPackages_latest;
    tmp.cleanOnBoot = true;
    loader = {
      efi.canTouchEfiVariables = true;
      grub = {
        enable = true;
        device = "nodev";
        efiSupport = true;
        # os-prober hung on the old ARCH_LINUX partition during installs; the
        # only other OS is Windows, so its entry is fixed (same as os-prober made).
        useOSProber = false;
        extraEntries = ''
          menuentry "Windows Boot Manager" --class windows --class os --id windows {
            insmod part_gpt
            insmod fat
            search --no-floppy --fs-uuid --set=root 0E5D-EB23
            chainloader /efi/Microsoft/Boot/bootmgfw.efi
          }
        '';
        gfxmodeEfi = "1920x1080";
      };
      timeout = 5;
    };
    plymouth = {
      enable = true;
      themePackages = with pkgs;
        [
          (adi1090x-plymouth-themes.override { selected_themes = [ "rings" ]; })
        ];
    };

    consoleLogLevel = 0;
    kernelParams = [
      "quiet"
      "splash"
      "boot.shell_on_fail"
      "loglevel=3"
      "rd.systemd.show_status=false"
      "rd.udev.log_level=3"
      "udev.log_priority=3"
      "resume_offset=51200"
      "xhci_hcd.quirks=270336"
      "nvidia-drm.modeset=1"
      "uinput"
    ];
    resumeDevice = "/dev/disk/by-uuid/1973ccd4-dc8a-44fc-8491-e723eac6629e";

  };

  # Hibrnation
  powerManagement.enable = true;
  swapDevices = [{
    device = "/var/lib/swapfile";
    size = 16 * 1024;
  }];
}
