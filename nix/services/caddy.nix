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

          elsewhere.home.arpa {
            bind ${lan}
            tls internal
            reverse_proxy 127.0.0.1:4001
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


          paperless.home.arpa {
            bind ${lan}
            tls internal
            reverse_proxy 127.0.0.1:28981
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
