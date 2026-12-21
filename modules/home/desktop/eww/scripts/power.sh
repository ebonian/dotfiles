#!/usr/bin/env bash
# Session actions from the left island's panel. Lock happens at once; the rest
# go through a confirm dialog.
#   power.sh ask lock|logout|reboot|poweroff   open the dialog for that action
#                                              (lock: just lock)
#   power.sh run lock|logout|reboot|poweroff   the dialog's confirm button
#   power.sh cancel                            close the dialog
# The dialog sits over a dimmed full-screen backdrop; clicking the backdrop
# cancels too.

# eww kills a click's command after 200ms (the widget's :timeout), and every
# eww call here takes ~35ms, so this could die halfway (it used to, before even
# reaching hyprlock). Re-run detached; EWW_DETACHED keeps nested calls in order.
[[ -n $EWW_DETACHED ]] || EWW_DETACHED=1 exec setsid -f "$0" "$@"

valid() { [[ $1 =~ ^(lock|logout|reboot|poweroff)$ ]]; }
open() { eww active-windows | grep -q "^$1:"; }

close_dialog() {
    local ws=()
    open power_dialog && ws+=(power_dialog)
    open dialog_backdrop && ws+=(dialog_backdrop)
    ((${#ws[@]})) && eww close "${ws[@]}"
}

case $1 in
    ask)
        valid "$2" || exit 1
        [[ $2 == lock ]] && exec "$0" run lock # nothing to lose, no need to ask
        "$(dirname "$0")/panel.sh" close
        eww update power_ask="$2"
        open dialog_backdrop || eww open dialog_backdrop
        open power_dialog || eww open power_dialog
        ;;
    run)
        valid "$2" || exit 1
        "$(dirname "$0")/panel.sh" close
        close_dialog
        eww update power_ask=
        case $2 in
            # let the panel / dialog fade first, so it isn't on the lock screen's snapshot
            lock) sleep 0.3 && { pidof hyprlock >/dev/null || exec hyprlock >/dev/null 2>&1; } ;;
            logout) hyprctl dispatch 'hl.dsp.exit()' ;;
            reboot) systemctl reboot ;;
            poweroff) systemctl poweroff ;;
        esac
        ;;
    cancel)
        close_dialog
        eww update power_ask=
        ;;
    *)
        echo "usage: $0 ask|run ACTION | cancel" >&2
        exit 1
        ;;
esac
