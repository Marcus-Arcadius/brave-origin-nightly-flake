# brave-origin-nightly-flake

An unofficial Nix flake for [Brave Origin](https://brave.com/origin/) on the
nightly channel, which nixpkgs does not package. A scheduled workflow moves it
to each new nightly, so updating the flake input is what updates the browser.

It is for `x86_64-linux` only, the one Linux build Brave publishes for this
channel. The browser itself is downloaded from
[Brave's releases](https://github.com/brave/brave-browser/releases) when the
package is built; nothing of it is kept here. This project is not affiliated
with Brave Software.

## Use

Add the input:

```nix
inputs.brave-origin-nightly = {
  url = "github:Marcus-Arcadius/brave-origin-nightly-flake";
  inputs.nixpkgs.follows = "nixpkgs";
};
```

Then apply the overlay and install `pkgs.brave-origin-nightly`:

```nix
nixpkgs.overlays = [inputs.brave-origin-nightly.overlays.default];
environment.systemPackages = [pkgs.brave-origin-nightly];
```

The overlay builds the browser against your own nixpkgs. Without it,
`inputs.brave-origin-nightly.packages.x86_64-linux.default` is the same package
built against this flake's nixpkgs.

To try it without installing:

```sh
nix run github:Marcus-Arcadius/brave-origin-nightly-flake
```

The nightly keeps its own profile (`~/.config/BraveSoftware/Brave-Origin-Nightly`),
window class (`brave-origin-nightly`) and desktop entry
(`brave-origin-nightly.desktop`), so it runs alongside a release-channel Brave.

## Updates

The [Update workflow](.github/workflows/update.yml) runs every three hours. When
Brave has published a newer nightly it writes the version and the sha256 of its
`.deb` to `sources.json`, builds the package against the current nixos-unstable,
and commits only if that build passes. Pick the new version up with:

```sh
nix flake update brave-origin-nightly
```

To stay on one nightly, lock the input to the commit that has it. To build a
particular version from a checkout, run `./update.sh 1.102.42`.

## Licence

MIT. `make-brave.nix` is adapted from
[nixpkgs](https://github.com/NixOS/nixpkgs/blob/master/pkgs/applications/networking/browsers/brave/make-brave.nix).
