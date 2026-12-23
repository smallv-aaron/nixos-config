# libdrmtap: reads the screen straight from DRM/KMS. RustDesk dlopens it in
# its root service to capture Wayland sessions without a portal (needed on
# niri, which has no RemoteDesktop portal). Pinned to the commit RustDesk's
# build.py pins (LIBDRMTAP_SHA_PINNED, v0.6.1), built the way build.py builds
# it: shared library only, no privileged helper, EGL detiling required.
{
  lib,
  stdenv,
  fetchFromGitHub,
  meson,
  ninja,
  pkg-config,
  libdrm,
  libGL,
  libva,
}:

stdenv.mkDerivation {
  pname = "libdrmtap";
  version = "0.6.1";

  src = fetchFromGitHub {
    owner = "rustdesk-org";
    repo = "libdrmtap";
    rev = "12600215d37ae66417a8dcef1e56c01ccf2933ac";
    hash = "sha256-GIUlV15ihiZ1sler4YZCCWpWRixRPVyPzCYBFILVX5o=";
  };

  nativeBuildInputs = [
    meson
    ninja
    pkg-config
  ];

  buildInputs = [
    libdrm
    libGL
    libva
  ];

  # The EGL detiler dlopens libEGL/libGLESv2 by bare soname, which a NixOS
  # root service cannot resolve. Point it at libglvnd, which then finds the
  # system's Mesa driver through /run/opengl-driver.
  postPatch = ''
    substituteInPlace src/gpu_egl.c \
      --replace-fail '"libEGL.so.1"' '"${lib.getLib libGL}/lib/libEGL.so.1"' \
      --replace-fail '"libGLESv2.so.2"' '"${lib.getLib libGL}/lib/libGLESv2.so.2"'
  '';

  mesonFlags = [
    # The root service already has CAP_SYS_ADMIN; the helper is a fork/exec
    # path RustDesk never uses (and build.py refuses a .so that has it).
    (lib.mesonEnable "helper" false)
    (lib.mesonEnable "egl" true)
  ];

  # Mirror build.py's check: the .so must carry no helper fallback.
  postInstall = ''
    if grep -qa -e socketpair -e /usr/libexec/drmtap-helper $out/lib/libdrmtap.so.0.*; then
      echo "libdrmtap still carries the privileged-helper fallback" >&2
      exit 1
    fi
  '';

  meta = {
    description = "Screen capture straight from DRM/KMS, used by RustDesk on Wayland";
    homepage = "https://github.com/rustdesk-org/libdrmtap";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
  };
}
