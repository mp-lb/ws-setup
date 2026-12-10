# The files this kind writes: "<path>|<contents>" (contents use printf escapes).
files=(
  "/etc/sysctl.d/60-inotify.conf|fs.inotify.max_user_watches = 524288\nfs.inotify.max_user_instances = 1024\n"
  # Kill the biggest swap user in the session once swap is 90% full. It goes
  # on the session's root slice, not user@.service: both report the same
  # cgroup to oomd, and the session's report replaces the service's.
  "/etc/systemd/user/-.slice.d/90-oomd-swap.conf|[Slice]\nManagedOOMSwap=kill\n"
  # Fedora waits for 80% memory pressure over 20s, by which point the desktop
  # has long frozen. Act at 50% over 10s instead.
  "/etc/systemd/user/slice.d/90-oomd-pressure.conf|[Slice]\nManagedOOMMemoryPressureLimit=50%%\n"
  "/etc/systemd/oomd.conf.d/90-oomd-duration.conf|[OOM]\nDefaultMemoryPressureDurationSec=10s\n"
)
