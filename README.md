# Typst Wrapper

A Nix flake that wraps the Typst executable with custom configuration for fonts, packages, and virtual paths.
Provides the same options as [typix](https://loqusion.github.io/typix/) through a simple wrapper.

## Features

- **Font Paths**: Add custom font directories via `TYPST_FONT_PATHS`.
- **Emoji Fonts**: Specify custom emoji font paths.
- **Package Fetching**: Automatically fetch packages from <https://packages.typst.org>.
- **Virtual Paths**: Map local directories for Typst to access.

## Usage

### For a dev shell and packaging

You can see a full example on the [examples folder](./examples).

```nix
{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    typst-wrapper = {
      url = "github:miniluz/typst-wrapper";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      nixpkgs,
      typst-wrapper,
      ...
    }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
      wrapTypst =
        pkgs:
        typst-wrapper.lib.${pkgs.stdenv.hostPlatform.system}.wrapTypst {
          fontPaths = [
            "${pkgs.font-awesome}/share/fonts/opentype"
          ];

          typstDependencies = [
            {
              name = "fontawesome";
              version = "0.6.0";
              hash = "sha256-dgb+YAYLEKgMMEWa8yelMvRdEoesPj5HI+70w3mCUcQ=";
            }
          ];
        };
    in
    {
      packages = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          wrappedTypst = wrapTypst pkgs;
        in
        {
          default = pkgs.stdenvNoCC.mkDerivation {
            name = "resume";
            src = ./.;

            nativeBuildInputs = [ wrappedTypst ];

            buildPhase = ''
              runHook preBuild
              typst compile main.typ main.pdf
              runHook postBuild
            '';

            installPhase = ''
              runHook preInstall
              cp main.pdf $out
              runHook postInstall
            '';
          };

          typst-wrapped = wrappedTypst;
        }
      );

      devShells = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          wrappedTypst = wrapTypst pkgs;
        in
        {
          default = pkgs.mkShellNoCC {
            packages = [ wrappedTypst ];

            shellHook = ''
              echo "Typst wrapper dev shell"
              echo "Run 'typst compile main.typ' to build the resume"
              typst --version
            '';
          };
        }
      );
    };
}
```

### Available Options

```nix
wrapTypst {
  # List of font directory paths
  fontPaths ? [];

  # Path to emoji font (added to fontPaths)
  emojiFont ? null;

  # Virtual path mappings for local files
  # Can be a list of paths or attribute sets with {dest, src}
  virtualPaths ? [];

  # List of packages to fetch from https://packages.typst.org
  # Each package needs: name, version, and hash
  # Note: transitive dependencies must be manually specified
  typstDependencies ? [];

  # Alternative: custom package cache path (if you manage packages yourself)
  typstPackageCachePath ? null;
}
```

## How It Works

The wrapper uses `makeWrapper` to set environment variables that Typst recognizes:

- `TYPST_FONT_PATHS` - Colon-separated list of font directories
- `TYPST_PACKAGE_CACHE_PATH` - Directory containing downloaded packages
- `TYPST_ROOT` - Root directory for virtual paths

Packages are fetched from the Typst registry at build time and cached in the Nix store, ensuring reproducible builds.

## Finding Package Hashes

To get the hash for a Typst package:

```bash
# Method 1: Use nix-prefetch-url
nix-prefetch-url --type sha256 https://packages.typst.org/preview/cetz-0.3.4.tar.gz

# Method 2: Use a fake hash and Nix will tell you the correct one
# In your flake, use hash = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
# Then run nix build and it will show the expected hash
```

## Development

```bash
# Check the flake
nix flake check

# Build the default package
nix build

# Run the wrapped typst
nix run

# Test with the examples
cd examples && nix build
```

