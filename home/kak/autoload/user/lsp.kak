provide-module config-lsp %{
  evaluate-commands %sh{kak-lsp}

  # LSP progress report
  define-command -hidden -params 6 -override lsp-handle-progress %{
    set-option global lsp_modeline_progress %sh{
      if ! "$6"; then
        echo "$2${5:+" ($5%)"}${4:+": $4"}"
      fi
    }
  }

  # Nix: nixd, with NixOS and Home Manager options from this repo's flake
  # (Acer's configuration). kakoune-lsp only applies its own defaults when
  # lsp_servers is still empty.
  hook -group config-lsp-nix global BufSetOption filetype=nix %{
    set-option buffer lsp_servers %{
      [nixd]
      root_globs = ["flake.nix", "shell.nix", ".git", ".hg"]
      settings_section = "nixd"
      [nixd.settings.nixd]
      nixpkgs.expr = 'import (builtins.getFlake "/home/smallv/nixos-config").inputs.nixpkgs { }'
      formatting.command = ["nixfmt"]
      options.nixos.expr = '(builtins.getFlake "/home/smallv/nixos-config").nixosConfigurations.acer.options'
      options.home_manager.expr = '(builtins.getFlake "/home/smallv/nixos-config").nixosConfigurations.acer.options.home-manager.users.type.getSubOptions [ ]'
    }
  }

  # Nushell: kakoune-lsp has no default server; use Nushell's built-in one.
  hook -group config-lsp-nu global BufSetOption filetype=nu %{
    set-option buffer lsp_servers %{
      [nu]
      root_globs = [".git"]
      command = "nu"
      args = ["--lsp"]
    }
  }

  # Keybindings
  # Full kakoune-lsp mode: rename (R), format (f), diagnostics (e), symbols (s/S), ...
  map global user L ':enter-user-mode lsp<ret>' -docstring 'LSP commands'

  # Frequent actions
  map global user k ':lsp-hover<ret>' -docstring 'LSP hover'
  map global user a ':lsp-code-actions<ret>' -docstring 'LSP code actions'

  map global goto d '<esc>: lsp-definition<ret>' -docstring 'LSP definition'
  map global goto r '<esc>: lsp-references<ret>' -docstring 'LSP references'
  map global goto y '<esc>: lsp-type-definition<ret>' -docstring 'LSP type definition'

  lsp-enable
}
