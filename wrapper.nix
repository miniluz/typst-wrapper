{
  lib,
  symlinkJoin,
  makeWrapper,
  typst,
  fetchurl,
  runCommand,

  fontPaths ? [ ],
  emojiFont ? null,
  virtualPaths ? [ ],
  typstPackageCachePath ? null,
  # List of packages to fetch from https://packages.typst.org
  # Example: [{ name = "cetz"; version = "0.3.4"; hash = "sha256-..."; }]
  typstDependencies ? [ ],
}:
symlinkJoin {
  name = "typst-wrapped";

  paths = [ typst ];

  buildInputs = [ makeWrapper ];

  postBuild =
    let
      # Combine emoji font path with other font paths
      allFontPaths = fontPaths ++ (lib.optionals (emojiFont != null) [ emojiFont ]);

      # Fetch packages if typstDependencies is provided
      fetchTypstPackages = import ./fetchTypstPackages.nix {
        inherit
          lib
          symlinkJoin
          fetchurl
          runCommand
          ;
      };
      fetchedPackages = if typstDependencies != [ ] then fetchTypstPackages typstDependencies else null;

      # Determine package cache path
      packageCache = if fetchedPackages != null then fetchedPackages else typstPackageCachePath;

      # Build font paths string
      fontPathsStr = lib.concatStringsSep ":" allFontPaths;

    in
    ''
      wrapProgram $out/bin/typst \
        ${
          lib.optionalString (allFontPaths != [ ]) "--set TYPST_FONT_PATHS ${lib.escapeShellArg fontPathsStr}"
        } \
        ${
          lib.optionalString (
            packageCache != null
          ) "--set TYPST_PACKAGE_CACHE_PATH ${lib.escapeShellArg packageCache}"
        } \
        ${lib.optionalString (virtualPaths != [ ])
          "--set TYPST_ROOT ${
            lib.escapeShellArg (symlinkJoin {
              name = "typst-virtual-paths";
              paths = map (
                vp:
                if builtins.isAttrs vp then
                  lib.linkFarm vp.dest [
                    {
                      name = ".";
                      path = vp.src;
                    }
                  ]
                else
                  vp
              ) virtualPaths;
            })
          }"
        }
    '';

  meta = typst.meta // {
    description = "Wrapped typst with custom fonts, packages, and virtual paths";
  };
}
