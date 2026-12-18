# nixos-config

NixOS and Home Manager configuration for four machines, as one flake on
nixos-26.11.

## Hosts

| Host      | What it is                         | Role      | Runs                                                                 |
| --------- | ---------------------------------- | --------- | -------------------------------------------------------------------- |
| `acer`    | Main workstation (two monitors)    | `desktop` | Video production (OBS, Kdenlive, Kinoklip, VoiceStudio), `sau`       |
| `lenovo`  | Laptop (Broadcom Wi-Fi)            | `desktop` |                                                                      |
| `beelink` | Home server on the LAN             | `server`  | Immich, Jellyfin, Paperless, Postiz, AdGuard Home, Caddy, restic, ELSEWHERE (public through a Cloudflare Tunnel), ... |
| `vps`     | Hetzner Cloud CX22                 | `base`    | ELSEWHERE at smallv.fyi, behind Caddy                                |

Each host's `nix/hosts/<host>/default.nix` lists the modules it uses, so it
is the place to see what a machine runs.

## Layout

```
flake.nix        inputs only; outputs are every module under nix/
nix/
  roles/         base (every host), desktop, server
  services/      one file per service
  desktop/       COSMIC, Niri, fcitx5, local CA, desktop packages
  hosts/<host>/  host config; _hardware*.nix, _disko.nix
  users/ lan.nix overlays/ packages/ hardware/ virtualisation/
home/            Home Manager modules and the dotfiles they install
doom/            Doom Emacs config, linked to ~/.config/doom on desktops
secrets/         sops-encrypted YAML; recipients in .sops.yaml
```

- **Every `.nix` file under `nix/` is loaded automatically** as a flake-parts
  module ([import-tree](https://github.com/denful/import-tree)). A new
  service is a new file defining `flake.nixosModules.<name>`, which a host
  then lists. Paths containing `/_` are skipped, which is how hardware and
  disk files stay plain NixOS modules that hosts import by path.
- **`home/` holds plain Home Manager modules,** not flake-parts ones. Roles
  and hosts import them by path: `common.nix` and `editors.nix` everywhere,
  `desktop-profile.nix` on desktops, `beam.nix` on servers.

## Conventions

- Per-host values are `my.*` options, set in the host file: `my.lan`
  (`nix/lan.nix`), `my.sshFrom` (`nix/users/smallv.nix`) and `my.elsewhere`
  (`nix/services/elsewhere.nix`).
- A temporary workaround says what it works around and when to delete it,
  such as an upstream pull request reaching the nixos-26.11 branch.
- Comments explain why, not what.

## Commands

```sh
nixos-rebuild switch --flake ~/nixos-config#<host>        # apply
nixos-rebuild build --flake .#<host>                      # build only
nix flake update                                          # bump inputs
sops secrets/secrets.yaml                                 # edit a secret
```

`vps` was installed with nixos-anywhere; the command is at the top of
`nix/hosts/vps/default.nix`.
