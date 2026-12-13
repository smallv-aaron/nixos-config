{ ... }:

{
  # Stirling PDF, reached through Caddy at https://stirling-pdf.home.arpa.
  # Lenovo and Acer use it in the browser rather than the desktop app,
  # which built the whole app from source on every nixpkgs update.
  flake.nixosModules.stirlingPdf =
    { pkgs, ... }:
    {
      services.stirling-pdf = {
        enable = true;
        # Two of its integration tests (EnterpriseProcessingHttpIntegrationTest)
        # time out in the sandbox and it isn't in the binary cache, so skip them.
        package = pkgs.stirling-pdf.overrideAttrs { doCheck = false; };

        environment = {
          SERVER_ADDRESS = "127.0.0.1";
          # 8080 is taken by qBittorrent.
          SERVER_PORT = 8085;
        };
      };
    };
}
