{ ... }:

{
  flake.nixosModules.caddy =
    { config, ... }:
    let
      lan = config.my.lan.address;
    in
    {
      services.caddy = {
        enable = true;

        extraConfig = ''
          adguard.home.arpa {
            bind ${lan}
            tls internal
            reverse_proxy 127.0.0.1:3000
          }

          # ELSEWHERE is public at smallv.fyi (elsewhere-tunnel.nix); its old
          # LAN name sends visitors there.
          elsewhere.home.arpa {
            bind ${lan}
            tls internal
            redir https://smallv.fyi{uri} permanent
          }

          # The tunnel sends www.smallv.fyi here, to land on the bare domain.
          http://www.smallv.fyi:8088 {
            bind 127.0.0.1
            redir https://smallv.fyi{uri} permanent
          }

          homepage.home.arpa {
            bind ${lan}
            tls internal
            reverse_proxy 127.0.0.1:3001
          }

          immich.home.arpa {
            bind ${lan}
            tls internal
            reverse_proxy 127.0.0.1:2283
          }

          jellyfin.home.arpa {
            bind ${lan}
            tls internal
            reverse_proxy 127.0.0.1:8096
          }


          miniflux.home.arpa {
            bind ${lan}
            tls internal
            reverse_proxy 127.0.0.1:8090
          }

          paperless.home.arpa {
            bind ${lan}
            tls internal
            reverse_proxy 127.0.0.1:28981
          }

          # Postiz is public through the tunnel (postiz.nix), which caps an
          # upload at 100 MB. At home and on the tailnet, an AdGuard rewrite
          # (set in its UI) points postiz.smallv.fyi here instead, so uploads
          # skip Cloudflare. The internal CA is trusted by the desktops
          # (local-ca.nix).
          postiz.smallv.fyi {
            bind ${lan}
            tls internal
            reverse_proxy 127.0.0.1:4007
          }

          qbittorrent.home.arpa {
            bind ${lan}
            tls internal
            reverse_proxy 127.0.0.1:8080
          }

          stirling-pdf.home.arpa {
            bind ${lan}
            tls internal
            reverse_proxy 127.0.0.1:8085
          }

          syncthing.home.arpa {
            bind ${lan}
            tls internal
            reverse_proxy 127.0.0.1:8384 {
              header_up Host localhost
            }
          }
        '';
      };

      networking.firewall.allowedTCPPorts = [
        80
        443
      ];
    };
}
