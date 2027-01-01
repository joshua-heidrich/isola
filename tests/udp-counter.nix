# =============================================================================
# Is UDP counted, for the right process and only once? Sends known amounts
# every way there is and compares, through scripts/sysmon.py's own client.
#   nix build .#checks.x86_64-linux.udp-counter -L
# =============================================================================
{ pkgs, kernelPackages ? pkgs.linuxPackages_latest }:

let
  probe = pkgs.writeText "probe.py" ''
    import importlib.util, os, socket, sys, time
    sys.argv = ["sysmon.py"]
    spec = importlib.util.spec_from_file_location("sysmon", "${../scripts/sysmon.py}")
    sysmon = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(sysmon)

    N, SIZE = 500, 1000
    me = str(os.getpid())
    A4, A6 = "192.0.2.1", "2001:db8::1"        # addresses of this machine, not loopback

    def counted():
        out = sysmon.UDP.bytes()
        assert out is not None, "no answer from the service"
        return out.get(me, 0)

    def pair(family, bind):
        s = socket.socket(family, socket.SOCK_DGRAM)
        s.bind((bind, 0))
        s.settimeout(2)
        return s, s.getsockname()[1]

    def case(name, family, bind, to, connected, expect, peek=False):
        inbox, port = pair(family, bind)
        out = socket.socket(family, socket.SOCK_DGRAM)
        if connected:
            out.connect((to, port))
        before = counted()
        for _ in range(N):
            out.send(b"x" * SIZE) if connected else out.sendto(b"x" * SIZE, (to, port))
            if peek:
                inbox.recvfrom(SIZE, socket.MSG_PEEK)
            inbox.recvfrom(SIZE)
        got = counted() - before
        print(f"{name}: {got} of {expect}", flush=True)
        assert got == expect, name

    for _ in range(20):                         # the service is starting
        if sysmon.UDP.bytes() is not None:
            break
        time.sleep(0.25)
    both = 2 * N * SIZE                         # sent and received by this process
    I4, I6 = socket.AF_INET, socket.AF_INET6
    case("IPv4", I4, A4, A4, False, both)
    case("IPv4 connected", I4, A4, A4, True, both)
    case("IPv4 peeked", I4, A4, A4, False, both, peek=True)
    case("IPv6", I6, A6, A6, False, both)
    case("IPv6 connected", I6, A6, A6, True, both)
    case("IPv4 through IPv6 sockets", I6, "::", "::ffff:" + A4, False, both)
    case("IPv4 through IPv6 sockets, connected", I6, "::", "::ffff:" + A4, True, both)
    case("loopback IPv4", I4, "127.0.0.1", "127.0.0.1", False, 0)
    case("loopback IPv4 connected", I4, "127.0.0.1", "127.0.0.1", True, 0)
    case("loopback IPv6", I6, "::1", "::1", False, 0)
    case("loopback IPv4 through IPv6 sockets", I6, "::", "::ffff:127.0.0.1", False, 0)

    # Another process gets its own sum
    before = counted()
    child = os.fork()
    if child == 0:
        s = socket.socket(I4, socket.SOCK_DGRAM)
        for _ in range(N):
            s.sendto(b"x" * SIZE, (A4, 9))
        time.sleep(3)
        os._exit(0)
    time.sleep(1.5)
    assert sysmon.UDP.bytes().get(str(child)) == N * SIZE, "child"
    assert counted() == before, "the parent is charged for the child"
    os.waitpid(child, 0)

    # And it arrives in the table
    first = sysmon.Procs()
    s = socket.socket(I4, socket.SOCK_DGRAM)
    for _ in range(N):
        s.sendto(b"x" * SIZE, (A4, 9))
    time.sleep(0.5)
    now = sysmon.Procs()
    row = next(r for r in now.rows(first) if r["pid"] == os.getpid())
    rate = N * SIZE / (now.t - first.t)
    assert abs(row["net"] - rate) < 2, (row, rate)
    print("all counted", flush=True)
  '';
in
pkgs.testers.runNixOSTest {
  name = "isola-udp-counter";
  skipTypeCheck = true;

  nodes.machine = { lib, ... }: {
    # The module alone, without the desktop
    options.sukashi = {
      enable = lib.mkOption { default = true; };
      user = lib.mkOption { default = "alice"; };
    };
    imports = [ ../modules/udp-counter.nix ];
    config = {
      boot.kernelPackages = kernelPackages;
      users.users.alice.isNormalUser = true;
      users.users.bob.isNormalUser = true;
      networking.firewall.enable = false;
      networking.interfaces.eth1.ipv4.addresses = [ { address = "192.0.2.1"; prefixLength = 24; } ];
      networking.interfaces.eth1.ipv6.addresses = [ { address = "2001:db8::1"; prefixLength = 64; } ];
      environment.systemPackages = [ pkgs.python3 ];
    };
  };

  testScript = ''
    machine.wait_for_unit("multi-user.target")
    machine.wait_until_succeeds("ip -6 addr show dev eth1 | grep 2001:db8::1 | grep -v tentative", timeout=20)

    with subtest("it does not run on its own"):
        machine.fail("systemctl is-active isola-udp-counter.service")

    with subtest("every byte is counted once"):
        print(machine.succeed("su alice -c 'python3 ${probe}' 2>&1 || { journalctl -u isola-udp-counter --no-pager; exit 1; }"))

    with subtest("not root, and with two capabilities only"):
        pid = machine.succeed("systemctl show -P MainPID isola-udp-counter").strip()
        status = machine.succeed(f"cat /proc/{pid}/status")
        assert "Uid:\t0\t" not in status
        assert "CapEff:\t000000c000000000" in status, status

    with subtest("other users stay out"):
        machine.fail("su bob -c 'python3 -c \"import socket; socket.socket(socket.AF_UNIX).connect(\\\"/run/isola-udp-counter.sock\\\")\"'")

    with subtest("it leaves when nobody asks any more"):
        machine.wait_until_succeeds("systemctl show -P ActiveState isola-udp-counter | grep inactive", timeout=45)
        machine.succeed("systemctl is-active isola-udp-counter.socket")
  '';
}
