# Desktop: COSMIC, session environment, fonts, audio.
{ pkgs, ... }:

{
  # COSMIC desktop
  services.desktopManager.cosmic.enable = true;
  services.displayManager.cosmic-greeter.enable = true;

  # Session-wide environment variables, Wayland first.
  environment.sessionVariables = {
    # Prefer Wayland, but keep the X11 fallback for older toolkits.
    GDK_BACKEND = "wayland,x11";
    QT_QPA_PLATFORM = "wayland;xcb";
    MOZ_ENABLE_WAYLAND = "1";
    NIXOS_OZONE_WL = "1";
    ELECTRON_OZONE_PLATFORM_HINT = "auto";

    # Default applications
    BROWSER = "firefox";
    EDITOR = "hx";
    VISUAL = "hx";

    # Intel media / Level Zero
    LIBVA_DRIVER_NAME = "iHD";
    ZET_ENABLE_PROGRAM_DEBUGGING = "0";

    # COSMIC
    XCURSOR_THEME = "Adwaita";
    COSMIC_DATA_CONTROL_ENABLED = "1";
  };

  # Fonts
  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
    liberation_ttf
    fira-code
    fira-code-symbols
    dina-font
    proggyfonts
    font-awesome
    meslo-lgs-nf
    ubuntu-classic
    nerd-fonts.fira-code
    nerd-fonts.droid-sans-mono
  ];

  # Audio (PipeWire)
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };
}
