# ast-outline (Apache-2.0) is not in nixpkgs, and neither are most of the
# tree-sitter Python grammars it needs, so unpack its prebuilt PyPI wheels.
#
# wheels.json pins them for x86_64-linux and nixpkgs' default python3. To update,
# with a pip that runs on that Python:
#   pip install --dry-run --ignore-installed --only-binary=:all: \
#     --report report.json ast-outline==<version>
#   jq '[.install[].download_info | {url, sha256: .archive_info.hashes.sha256}] | sort_by(.url)' \
#     report.json > wheels.json
{
  lib,
  stdenvNoCC,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  stdenv,
  unzip,
  python3,
}:

let
  wheels = map fetchurl (lib.importJSON ./wheels.json);
in
stdenvNoCC.mkDerivation {
  pname = "ast-outline";
  version = "1.9.0";

  dontUnpack = true;
  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
    unzip
  ];
  buildInputs = [ stdenv.cc.cc.lib ];

  installPhase = ''
    runHook preInstall
    site=$out/${python3.sitePackages}
    mkdir -p "$site"
    for wheel in ${toString wheels}; do
      unzip -qo "$wheel" -d "$site"
    done
    entry=$(sed -n 's/^ast-outline *= *//p' "$site"/ast_outline-*.dist-info/entry_points.txt)
    mkdir -p "$out/bin"
    makeWrapper ${python3.interpreter} "$out/bin/ast-outline" \
      --set PYTHONPATH "$site" \
      --set PYTHONDONTWRITEBYTECODE 1 \
      --add-flags "-P -c 'import sys; sys.argv[0] = \"ast-outline\"; from ''${entry%%:*} import ''${entry##*:} as main; sys.exit(main())'"
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    printf 'export class Foo {\n  bar(): void {}\n}\n' > t.ts
    $out/bin/ast-outline t.ts | grep -q bar
  '';

  meta = {
    description = "Tree-sitter CLI that outlines code structure for agents";
    homepage = "https://github.com/ast-outline/ast-outline";
    license = lib.licenses.asl20;
    platforms = [ "x86_64-linux" ];
    mainProgram = "ast-outline";
  };
}
