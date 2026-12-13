# OpenAI's own release package for Codex CLI, used while nixpkgs lags behind.
# The ChatGPT backend hides models from clients older than a model's
# `minimal_client_version`, so an old Codex never sees the newest models.
#
# The tarball already has the layout Codex validates (bin/, codex-path/rg,
# codex-resources/bwrap, codex-package.json), with static musl binaries; the
# optional voice host is dynamically linked and runs through nix-ld. To update:
# bump `version`, then `nix hash file --sri` on the new tarball.
{
  lib,
  stdenvNoCC,
  fetchurl,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "codex";
  version = "0.177.4";

  src = fetchurl {
    url = "https://github.com/openai/codex/releases/download/rust-v${finalAttrs.version}/codex-package-x86_64-unknown-linux-musl.tar.gz";
    hash = "sha256-VyPFHHFTLtSxT4QqE3ixZi7IkxZGE/Y5qmGmvbEySOk=";
  };

  sourceRoot = ".";
  dontBuild = true;
  # Codex checks the running binary against the packaged one; keep them byte-identical.
  dontStrip = true;
  dontPatchELF = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out"
    cp -r bin codex-path codex-resources codex-package.json "$out/"
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    $out/bin/codex --version | grep -qF ${finalAttrs.version}
  '';

  meta = {
    description = "OpenAI Codex CLI (upstream release package)";
    homepage = "https://github.com/openai/codex";
    license = lib.licenses.asl20;
    mainProgram = "codex";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
  };
})
