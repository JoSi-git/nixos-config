{ ... }:

# Vesktop: Discord client with Vencord built in.
# Replaces the official discord package (1.0.171 broke on NixOS: the legacy
# module loader was removed, so discord_desktop_core could not be found).
# Colors come from stylix (targets.vesktop, auto-enabled).
{
  programs.vesktop = {
    enable = true;

    # Settings changed in the app persist; the values below are merged in on
    # every rebuild and take precedence.
    mutableSettings = true;
    vencord.mutableSettings = true;

    vencord.settings = {
      plugins = {
        NoTrack = {
          enabled = true;
          disableAnalytics = true;   # block Discord telemetry/Sentry
        };
        ClearURLs.enabled = true;    # strip tracking params from links
      };
    };
  };
}
