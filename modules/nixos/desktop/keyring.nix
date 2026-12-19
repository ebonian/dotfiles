{
  # GNOME Keyring -- the Secret Service (org.freedesktop.secrets) provider.
  #
  # Electron stores credentials through safeStorage, which on Linux needs a
  # real keyring backend. T3 Code refuses to write its connection catalog
  # without one ("Desktop secure storage is unavailable in this system
  # context"). It is NOT a backend-selection problem: t3code already appends
  # --password-store=gnome-libsecret for us, because Electron's own detection
  # only trusts GNOME/KDE/XFCE/... and XDG_CURRENT_DESKTOP is Hyprland here.
  # Nothing was simply answering on the session bus -- before this,
  # `busctl --user list --activatable` had no org.freedesktop.secrets at all.
  #
  # The module wires PAM unlocking for the `login` service only. We log in
  # through SDDM, so without the second line the keyring stays locked and
  # every app gets a gcr unlock prompt; this unlocks it with the login
  # password instead.
  services.gnome.gnome-keyring.enable = true;
  security.pam.services.sddm.enableGnomeKeyring = true;
}
