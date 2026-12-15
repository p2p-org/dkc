{ self, ... }: {
  perSystem =
    {
      pkgs,
      self',
      inputs',
      ...
    }:
    let
      # bls ships the libmcl it was built against (its mcl submodule): link that
      # one. The standalone mcl package is a different release and lacks symbols
      # libbls384_256 needs (mcl_c5_*, mcl::bint::g_cpuType).
      inherit (inputs'.ethereum-nix.packages) bls;
      pname = "dkc";
      # The last release tag without its `v`: bump it with every release.
      baseVersion = "1.2.3";
      # Pure flake eval cannot see git tags, only the checked-out revision:
      # suffix the base version with it so binaries are traceable to a commit.
      # shortRev exists for clean trees, dirtyShortRev for dirty ones.
      version = "${baseVersion}+${self.shortRev or self.dirtyShortRev or "unknown"}";
      dkc = pkgs.buildGoModule {
        inherit pname version;
        src = ../.;

        vendorHash = "sha256-uNZSnzOqRaCcRSyVC8nmOfosj4nrfzD+k/IemTUOAUE=";

        buildInputs = [ bls ];

        env.CGO_LDFLAGS = "-lmcl";

        ldflags = [
          "-s"
          "-w"
          "-X github.com/p2p-org/dkc/cmd.ReleaseVersion=${version}"
        ];
      };
    in
    {
      packages.dkc = dkc;
      # `nix flake check` (CI) builds the package, so a go.mod change without
      # a matching vendorHash fails the pull request instead of main.
      checks.dkc = dkc;
      packages.default = self'.packages.dkc;
      apps.dkc = {
        type = "app";
        program = "${self'.packages.default}/bin/dkc";
      };
      apps.default = self'.apps.dkc;
    };
}
