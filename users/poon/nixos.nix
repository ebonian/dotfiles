# Home-manager side: ./home.nix.
{
  users.users.poon = {
    isNormalUser = true;
    description = "Poon";
    extraGroups = ["networkmanager" "wheel" "docker" "plugdev" "dialout"];
    initialPassword = "password";
  };
  users.extraUsers.poon.extraGroups = ["audio"];
}
