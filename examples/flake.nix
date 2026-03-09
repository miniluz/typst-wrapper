{
  description = "Example usage of typst-wrapper";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    typst-wrapper = {
      url = "path:..";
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
            "${pkgs.roboto}/share/fonts/truetype"
            "${pkgs.source-sans-pro}/share/fonts/truetype"
            "${pkgs.source-sans}/share/fonts/opentype"
            "${pkgs.font-awesome}/share/fonts/opentype"
            "${pkgs.arkpandora_ttf}/share/fonts/truetype"
          ];

          typstDependencies = [
            {
              name = "modern-cv";
              version = "0.9.0";
              hash = "sha256-zCv2UABp3lBBbYthrSXD4OXWaiIjMdwRPQbq5a8AlUk=";
            }
            {
              name = "fontawesome";
              version = "0.6.0";
              hash = "sha256-dgb+YAYLEKgMMEWa8yelMvRdEoesPj5HI+70w3mCUcQ=";
            }
            {
              name = "linguify";
              version = "0.4.2";
              hash = "sha256-kuoK0r29kvc0rvDIQWELp/fZUm3Bzxc5W8M/YMU3lvg=";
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
              typst compile resume.typ resume.pdf
              runHook postBuild
            '';

            installPhase = ''
              runHook preInstall
              cp resume.pdf $out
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
            allowSubstitutes = false;
            packages = [ wrappedTypst ];

            shellHook = ''
              echo "Typst wrapper dev shell"
              echo "Run 'typst compile resume.typ' to build the resume"
              typst --version
            '';
          };
        }
      );
    };
}
