# Starts the application as a desktop user next to an emulated USB reader and a
# virtual card. The network is unavailable, so ministry servers are not reached.
{
  name = "adalet-eimza";

  nodes.machine =
    { pkgs, ... }:
    {
      imports = [ ./module.nix ];

      programs.adalet-eimza.enable = true;
      security.polkit.enable = true;

      services.pcscd.readerConfigs = [
        (builtins.readFile "${pkgs.vsmartcard-vpcd}/etc/reader.conf.d/vpcd")
      ];
      systemd.services.vicc = {
        serviceConfig.Restart = "on-failure";
        script = "exec ${pkgs.vsmartcard-vpcd}/bin/vicc --type iso7816 --hostname localhost";
      };

      services.xserver = {
        enable = true;
        displayManager.lightdm.enable = true;
        windowManager.icewm.enable = true;
      };
      services.displayManager = {
        defaultSession = "none+icewm";
        autoLogin = {
          enable = true;
          user = "alice";
        };
      };
      users.users.alice.isNormalUser = true;

      environment.systemPackages = [ pkgs.pcsc-tools ];

      virtualisation = {
        cores = 4;
        memorySize = 3072;
        qemu.options = [
          "-device qemu-xhci,id=xhci"
          "-device usb-ccid,bus=xhci.0"
        ];
      };
    };

  testScript = ''
    as_alice = "systemd-run --machine=alice@.host --user "
    bin = "/run/current-system/sw/bin/"
    certificates = "curl -sf http://127.0.0.1:5975/api/v1/signature/getCertificates"

    machine.wait_for_unit("graphical.target")
    machine.wait_until_succeeds("pgrep -u alice icewm")

    with subtest("A desktop user reaches the USB reader"):
        machine.succeed("systemctl start pcscd.service vicc.service")
        machine.wait_until_succeeds(
            as_alice + "--wait --pipe " + bin + "pcsc_scan -r | grep 'CCID Interface'"
        )

    with subtest("The application finds the inserted card"):
        machine.succeed(
            as_alice
            + "--setenv=DISPLAY=:0 --setenv=XAUTHORITY=/home/alice/.Xauthority "
            + bin
            + "adalet-eimza"
        )
        machine.wait_until_succeeds(certificates + " | grep 'Virtual PCD'")

    # The application accepts every subdomain, so this one does not have to exist.
    with subtest("Only the portals may use it from a browser"):
        machine.succeed(certificates + " -H 'Origin: https://portal.uyap.gov.tr'")
        machine.fail(certificates + " -H 'Origin: https://example.com'")
  '';
}
