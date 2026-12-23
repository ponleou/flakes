{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    btop
    smartmontools
    fastfetch
  ];
}
