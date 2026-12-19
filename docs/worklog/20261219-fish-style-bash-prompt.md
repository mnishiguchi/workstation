# Fish-style Bash prompt

Ported the Fish branch/status palette and abbreviated parent directories to Bash.
Kept porcelain v2 status collection and deferred prompt expansion; conflicts have
an independent count. Git colors use literal Readline nonprinting markers.
Local Bash regression tests cover mixed status, clean state, path shortening and
color markers. Interactive ble.sh rendering remains to be validated on the target.

Follow-up: removed path abbreviation and restored native Bash `\w` to preserve
complete directory components in copied terminal logs. Updated the prompt test.
