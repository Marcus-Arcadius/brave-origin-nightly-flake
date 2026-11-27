# Brave Origin on the nightly channel. nixpkgs has no nightly-channel Brave:
# pkgs/applications/networking/browsers/brave exposes `brave` and `brave-origin`,
# both from the release channel.
#
# Nightly is NOT just a version bump of `brave-origin`: the deb lays itself out
# under a different name everywhere, so upstream's `--replace-fail`-heavy
# installPhase would abort rather than silently misbuild:
#
#   /opt/brave.com/brave-origin-nightly/            (vs .../brave-origin/)
#   product_logo_<size>_nightly.png                 (vs product_logo_<size>.png)
#   brave-origin-nightly.desktop
#   com.brave.Origin.nightly.desktop                (vs com.brave.Origin.desktop)
#   Exec=/usr/bin/brave-origin-nightly              (vs .../brave-origin-stable)
#
# make-brave.nix is upstream's file with those turned into arguments (see its
# header); the data below is the nightly counterpart of upstream's `flavorData`.
#
# The version and the hash of its .deb are in sources.json, which update.sh
# writes and the Update workflow commits.
{
  callPackage,
  lib,
}: let
  sources = lib.importJSON ./sources.json;

  flavorData = {
    optStem = "brave-origin-nightly";
    fileStem = "brave-origin-nightly";
    appIdStem = "com.brave.Origin.nightly";
    darwinStem = "Brave Origin Nightly";
    changelogFile = "CHANGELOG_DESKTOP_ORIGIN.md";
    homepage = "https://brave.com/origin/";
    # Inner ELF inside /opt is plain `brave` on every channel and flavor.
    innerBinary = "brave";
    # Nightly ships no "-stable" suffix on its Exec= target.
    upstreamBin = "brave-origin-nightly";
    iconSuffix = "_nightly";
    channelLabel = "Nightly";
  };

  # sources.json keeps each sha256 in hex, as GitHub reports it.
  archives =
    lib.mapAttrs (_system: archive: {
      inherit (archive) url;
      hash = builtins.convertHash {
        hash = archive.sha256;
        hashAlgo = "sha256";
        toHashFormat = "sri";
      };
    })
    sources.archives;
in
  callPackage ((import ./make-brave.nix) ({
      pname = "brave-origin-nightly";
      inherit (sources) version;
      flavor = "origin";
      inherit archives;
    }
    // flavorData)) {}
