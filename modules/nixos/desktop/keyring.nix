{
  # Secret Service for Electron safeStorage (T3 Code won't save without it).
  # The module only unlocks via the `login` PAM service; we log in through SDDM.
  services.gnome.gnome-keyring.enable = true;
  security.pam.services.sddm.enableGnomeKeyring = true;
}
