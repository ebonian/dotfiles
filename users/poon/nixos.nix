# poon's account. Home-manager side: ./home.nix.
{
  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.poon = {
    isNormalUser = true;
    description = "Poon";
    extraGroups = ["networkmanager" "wheel" "docker" "plugdev" "dialout"];
    initialPassword = "password";
  };
  users.extraUsers.poon.extraGroups = ["audio"];
}
