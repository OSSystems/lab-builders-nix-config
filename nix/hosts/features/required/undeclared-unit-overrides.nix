# systemd reads unit files and drop-ins from directories that this
# configuration does not write. A file there replaces a declared unit until
# someone finds it.
{ pkgs, ... }:

let
  find = "${pkgs.findutils}/bin/find";
  persistent = "/etc/systemd/system.control";
  runtime = [
    "/run/systemd/system.control"
    "/run/systemd/system"
  ];
in
{
  # Runs before systemd loads the units, at boot and at each switch. Thus a
  # reboot cannot start a service from an override that outlived its purpose.
  system.activationScripts.removeUndeclaredUnitOverrides = ''
    if [ -n "$(${find} ${persistent} -mindepth 1 -print -quit 2>/dev/null)" ]; then
      echo "removing systemd overrides that the configuration does not declare:"
      ${find} ${persistent} -mindepth 1 ! -type d -print
      rm -rf ${persistent}
    fi
  '';

  # The runtime directories do not outlive a reboot, and a debug session can
  # use them. Thus they are reported, not removed.
  systemd.services.undeclared-unit-overrides = {
    description = "Report systemd overrides that the configuration does not declare";
    startAt = "hourly";
    serviceConfig.Type = "oneshot";
    script = ''
      found=$(${find} ${persistent} ${toString runtime} -mindepth 1 ! -type d 2>/dev/null || true)
      if [ -n "$found" ]; then
        echo "systemd overrides that the configuration does not declare:"
        echo "$found"
        exit 1
      fi
    '';
  };
}
