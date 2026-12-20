_:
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
