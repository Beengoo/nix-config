#!/usr/bin/env bash
# Checks the Easy Anti-Cheat Linux v2 boot requirements on the running system.
# Rough equivalent of CachyOS's eac-status. Run as root.

fail=0
ok() { printf '[ OK ] %s\n' "$1"; }
bad() { printf '[FAIL] %s\n' "$1"; fail=1; }
warn() { printf '[WARN] %s\n' "$1"; }

efivar() { od -An -t u1 "/sys/firmware/efi/efivars/$1-8be4df61-93ca-11d2-aa0d-00e098032b8c" 2>/dev/null | awk '{print $NF}'; }

[ "$(id -u)" = 0 ] || warn "not running as root, some checks will fail"

if [ "$(efivar SecureBoot)" = 1 ]; then ok "Secure Boot enabled"; else bad "Secure Boot disabled"; fi
if [ "$(efivar SetupMode)" = 0 ]; then ok "firmware not in Setup Mode"; else bad "firmware in Setup Mode (restore the factory/Microsoft keys)"; fi

if [ "$(cat /sys/class/tpm/tpm0/tpm_version_major 2>/dev/null)" = 2 ]; then ok "TPM 2.0 present"; else bad "no TPM 2.0"; fi
log=/sys/kernel/security/tpm0/binary_bios_measurements
if [ -r "$log" ]; then
  ok "TPM event log available (measured boot)"
else
  bad "no TPM event log at $log"
fi

if [ "$(uname -r)" = "@modDirVersion@" ]; then ok "running the signed Ubuntu kernel $(uname -r)"; else bad "running kernel $(uname -r), not @modDirVersion@ (boot the EAC entry)"; fi

case "$(cat /sys/kernel/security/lockdown 2>/dev/null)" in
  *"[integrity]"*) ok "kernel lockdown: integrity" ;;
  *"[confidentiality]"*) warn "kernel lockdown: confidentiality (EAC asks for integrity)" ;;
  *) bad "kernel lockdown off" ;;
esac

if [ "$(cat /proc/sys/kernel/kexec_load_disabled 2>/dev/null)" = 1 ]; then ok "kexec disabled"; else bad "kexec not disabled"; fi

if grep -qw bpf /sys/kernel/security/lsm 2>/dev/null; then ok "BPF LSM active ($(cat /sys/kernel/security/lsm))"; else bad "BPF LSM not active"; fi

if [ -n "$(ls -A /sys/class/iommu 2>/dev/null)" ]; then
  if grep -qvx identity /sys/kernel/iommu_groups/*/type 2>/dev/null; then
    ok "IOMMU enabled, translation on"
  else
    bad "IOMMU in passthrough mode"
  fi
else
  bad "IOMMU disabled (enable VT-d in firmware)"
fi

# Taint bit 13 (E) = an unsigned module was loaded at some point.
if (( $(cat /proc/sys/kernel/tainted) & 8192 )); then
  bad "an unsigned kernel module was loaded"
else
  ok "no unsigned kernel modules loaded"
fi
for m in /sys/module/*/taint; do
  case "$(cat "$m")" in *E*) printf '       unsigned: %s\n' "$(basename "$(dirname "$m")")" ;; esac
done

if [ -r "$log" ]; then
  echo "Certificates named in the TPM event log (informational):"
  strings -n 10 "$log" | grep -E 'CA|Authority|Certificate' | sort -u | sed 's/^/       /' || true
fi

echo
if [ "$fail" = 0 ]; then echo "All checks passed"; else echo "Some checks failed"; fi
exit "$fail"
