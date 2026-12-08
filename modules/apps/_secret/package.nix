# astahmer/secret-cli built for Linux. Upstream ships macOS-only builds; the
# Linux patch is neolectron/nixfiles' packages/secret/linux.patch (spawn/socket
# types, no Keychain/Touch ID, atomic writes), rebased onto 2.7.0 so the
# 1Password backend and `secret mcp` (used by DSH's Secret Catalog) are included.
{
  stdenv,
  fetchFromGitHub,
  swift,
  swiftpm,
  swiftPackages,
  autoPatchelfHook,
  makeWrapper,
  # 1Password vault for new items; upstream defaults to "Private", which this
  # account doesn't have. "Harness" is the vault kept for DSH's secrets.
  onePasswordVault ? "Harness",
}:
stdenv.mkDerivation {
  pname = "secret";
  version = "2.7.0";

  src = fetchFromGitHub {
    owner = "astahmer";
    repo = "secret-cli";
    rev = "517365f531ae54ec12cede187728baed75f4409e";
    hash = "sha256-z4IGxiGHYloe+UcwZ4vgU40IZWsE20ul1JfZWIInZSo=";
  };
  patches = [
    ./linux.patch
    # Upstream bug: `op item create` has no --password flag and reads stdin as a
    # JSON template when it isn't a terminal, so `secret set` always failed.
    # Pipe the password in a template instead, and read titles containing "/"
    # (all of secret's titles) with `op item get` rather than an op:// path.
    # Sent upstream as astahmer/secret-cli#3; drop once merged.
    ./op-create.patch
  ];

  nativeBuildInputs = [
    swift
    swiftpm
    autoPatchelfHook
    makeWrapper
  ];
  # The binary's RUNPATH only records the Swift stdlib; autoPatchelfHook adds
  # Foundation and Dispatch so they stay in the runtime closure.
  buildInputs = [
    swiftPackages.swift-corelibs-foundation
    swiftPackages.swift-corelibs-libdispatch
    swiftPackages.swift-foundation
  ];
  dontConfigure = true;

  buildPhase = ''
    runHook preBuild
    export HOME="$TMPDIR/build-home"
    mkdir -p "$HOME"
    swift build --package-path secret --scratch-path "$NIX_BUILD_TOP/.build" -c release
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    install -Dm755 "$NIX_BUILD_TOP/.build/release/secret" "$out/bin/secret"
    install -Dm644 secret/secret.1 "$out/share/man/man1/secret.1"
    # Only the setgid `op` in /run/wrappers can talk to the 1Password app; some
    # environments (DSH's shells) list the plain store copy first in PATH.
    wrapProgram "$out/bin/secret" --prefix PATH : /run/wrappers/bin \
      --set-default SECRET_ONEPASSWORD_VAULT ${onePasswordVault}
    runHook postInstall
  '';

  meta = {
    description = "Scoped secret aliases (1Password/Bitwarden) for agents and shells";
    homepage = "https://github.com/astahmer/secret-cli";
    mainProgram = "secret";
    platforms = [ "x86_64-linux" ];
  };
}
