# UDP per process for the network column of the system monitor: video calls,
# games and the QUIC half of the web. The kernel has no counter for it, so a
# small BPF program (udp-counter/) adds up what processes send and receive.
#
# It runs only while the monitor is open: scripts/sysmon.py connects to the
# socket, which starts it, and half a minute after the last connection it is
# gone again. Only the user of the desktop may connect. Not root: a throwaway
# user with the two capabilities that loading the program takes.
# Off: systemd.sockets.isola-udp-counter.enable = false; the monitor then
# counts TCP alone.
{ config, lib, pkgs, ... }:

lib.mkIf config.sukashi.enable {
  systemd.sockets.isola-udp-counter = {
    description = "UDP traffic per process";
    wantedBy = [ "sockets.target" ];
    socketConfig = {
      ListenStream = "/run/isola-udp-counter.sock";
      SocketUser = config.sukashi.user;
      SocketMode = "0600";
    };
  };
  systemd.services.isola-udp-counter = {
    description = "UDP traffic per process";
    serviceConfig = {
      ExecStart = lib.getExe (pkgs.callPackage ../udp-counter/package.nix { });
      DynamicUser = true;
      AmbientCapabilities = [ "CAP_BPF" "CAP_PERFMON" ];
      CapabilityBoundingSet = [ "CAP_BPF" "CAP_PERFMON" ];
      # What it needs beyond that is nothing
      ProtectSystem = "strict";
      ProtectHome = true;
      PrivateDevices = true;
      PrivateNetwork = true;
      ProtectClock = true;
      ProtectKernelTunables = true;
      ProtectKernelModules = true;
      ProtectControlGroups = true;
      ProtectHostname = true;
      ProtectProc = "invisible";
      RestrictAddressFamilies = "AF_UNIX";
      RestrictNamespaces = true;
      LockPersonality = true;
      MemoryDenyWriteExecute = true;
      SystemCallArchitectures = "native";
      SystemCallFilter = [ "@system-service" "bpf" "perf_event_open" ];
      MemoryMax = "64M";
    };
  };
}
