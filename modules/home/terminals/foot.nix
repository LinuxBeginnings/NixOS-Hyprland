# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Foot terminal emulator configuration.
# Configured for dynamic theming via Hyprland-Dots and Quickshell Control Center.
{pkgs, ...}: {
  programs.foot = {
    enable = true;

    # Do not define `settings = { ... };` here.
    # Leaving `settings` empty prevents Home Manager from generating an
    # immutable read-only symlink at ~/.config/foot/foot.ini.
    # This allows:
    #   1. Quickshell Control Center (ThemesView.qml) to edit ~/.config/hypr/UserConfigs/foot.ini
    #   2. Foot_themes.sh to change themes and Wallust color palettes dynamically
    #   3. Live OSC color sequence reloads across open Foot instances

    # Approach B: Foot server daemon is managed by Hyprland-Dots / Quickshell
    # via ~/.config/hypr/UserConfigs/user_startup.lua and FootServer.sh.
    server.enable = false;
  };

  # Ensure foot package and its packaged themes are available
  home.packages = with pkgs; [
    foot
  ];
}
