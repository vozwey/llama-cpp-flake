{
  description = "llama.cpp: home-manager module with declarative router presets";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }: {
    homeManagerModules.default = import ./module.nix;
    homeManagerModules.llama-cpp = self.homeManagerModules.default;
  };
}
