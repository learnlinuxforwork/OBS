# OBS Studio for NixOS 26.05 - Learn Linux for Work.
#
# setup/nixos-26.05.sh copies this file to /etc/nixos/obs.nix, writes
# /etc/nixos/obs-settings.nix next to it and adds ./obs.nix to the imports in
# configuration.nix. You can also import it by hand and set the options yourself.
{ config, lib, pkgs, ... }:

let
  cfg = config.learnlinuxforwork.obs;
in
{
  imports = lib.optional (builtins.pathExists ./obs-settings.nix) ./obs-settings.nix;

  options.learnlinuxforwork.obs = {
    cpuEncoder = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Skip the Intel GPU media drivers and record with x264 on the CPU.";
    };
    virtualCamera = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Set up the OBS Virtual Camera (v4l2loopback).";
    };
  };

  config = {
    # nixpkgs' OBS is built with QuickSync (QSV) and FDK AAC, matching the
    # tested Ubuntu settings. QSV needs the Intel media driver and VPL runtime.
    programs.obs-studio = {
      enable = true;
      enableVirtualCamera = cfg.virtualCamera;
      # Webcam background removal (black background behind the webcam).
      plugins = [ pkgs.obs-studio-plugins.obs-backgroundremoval ];
    };
    # Intel QuickSync is x86_64-only; ARM computers record with x264.
    hardware.graphics = lib.mkIf (!cfg.cpuEncoder && pkgs.stdenv.hostPlatform.isx86_64) {
      enable = true;
      extraPackages = with pkgs; [ intel-media-driver vpl-gpu-rt ];
    };
    environment.systemPackages = with pkgs; [ libva-utils v4l-utils ffmpeg ];
  };
}
