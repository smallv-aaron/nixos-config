{ ... }:

{
  # ELSEWHERE on the public internet at https://smallv.fyi, through a
  # Cloudflare Tunnel: cloudflared keeps an outgoing connection to Cloudflare,
  # so no port is open on the router or this host. Cloudflare terminates
  # HTTPS and passes requests here with X-Forwarded-Proto: https.
  #
  # The tunnel `elsewhere` was created with `cloudflared tunnel create` and its
  # DNS records (smallv.fyi, www.smallv.fyi, postiz.smallv.fyi) with `cloudflared tunnel route
  # dns`. Its credentials are in secrets/cloudflared.yaml.
  flake.nixosModules.elsewhereTunnel =
    { config, ... }:
    let
      tunnel = "3c31eee2-2124-4aaa-a89a-521d2a72badc";
    in
    {
      sops.secrets."cloudflared-elsewhere" = {
        sopsFile = ../../secrets/cloudflared.yaml;
        key = "elsewhere-credentials";
      };

      services.cloudflared = {
        enable = true;
        tunnels.${tunnel} = {
          credentialsFile = config.sops.secrets."cloudflared-elsewhere".path;
          ingress = {
            "smallv.fyi" = "http://127.0.0.1:${toString config.my.elsewhere.port}";
            # A Caddy site that redirects to the bare domain (caddy.nix).
            "www.smallv.fyi" = "http://127.0.0.1:8088";
            # Postiz (postiz.nix).
            "postiz.smallv.fyi" = "http://127.0.0.1:4007";
          };
          default = "http_status:404";
        };
      };
    };
}
