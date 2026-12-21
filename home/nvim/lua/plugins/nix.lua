return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        -- nixd from Nix (editors.nix), not Mason. Completes NixOS and Home
        -- Manager options from this repo's flake (Acer's configuration).
        nil_ls = { enabled = false },
        nixd = {
          mason = false,
          settings = {
            nixd = {
              nixpkgs = { expr = 'import (builtins.getFlake "/home/smallv/nixos-config").inputs.nixpkgs { }' },
              formatting = { command = { "nixfmt" } },
              options = {
                nixos = { expr = '(builtins.getFlake "/home/smallv/nixos-config").nixosConfigurations.acer.options' },
                home_manager = { expr = '(builtins.getFlake "/home/smallv/nixos-config").nixosConfigurations.acer.options.home-manager.users.type.getSubOptions [ ]' },
              },
            },
          },
        },
      },
    },
  },
  {
    "stevearc/conform.nvim",
    opts = {
      formatters_by_ft = {
        nix = { "nixfmt" },
      },
    },
  },
  {
    "nvim-treesitter/nvim-treesitter",
    opts = {
      ensure_installed = { "nix" },
    },
  },
}
