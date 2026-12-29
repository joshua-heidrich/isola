{ stdenv, llvmPackages, bpftools, pkg-config, libbpf, linuxHeaders, lib }:

stdenv.mkDerivation {
  name = "isola-udp-counter";
  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [ ./count.bpf.c ./main.c ];
  };
  nativeBuildInputs = [ llvmPackages.clang-unwrapped bpftools pkg-config ];
  buildInputs = [ libbpf ];
  # The C compiler of stdenv for main.c, the bare clang for the BPF half: the
  # flags NixOS hardens programs with do not exist there
  buildPhase = ''
    ${llvmPackages.clang-unwrapped}/bin/clang -target bpf -mcpu=v3 -O2 -g -Wall -Werror \
      -I${linuxHeaders}/include $(pkg-config --cflags libbpf) -c count.bpf.c -o count.bpf.o
    bpftool gen skeleton count.bpf.o name count_bpf > count.skel.h
    $CC -O2 -Wall -Werror main.c -o isola-udp-counter $(pkg-config --cflags --libs libbpf)
  '';
  installPhase = "install -Dm755 -t $out/bin isola-udp-counter";
  meta.mainProgram = "isola-udp-counter";
}
