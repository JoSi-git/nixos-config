{ lib, config, username, ... }:
{
  options.my.onepassword.enable = lib.mkEnableOption "1Password";

  config = lib.mkIf config.my.onepassword.enable {
    programs._1password.enable = true;
    programs._1password-gui = {
      enable = true;
      polkitPolicyOwners = [ username ];
    };
  };
}
