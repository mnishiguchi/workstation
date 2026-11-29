# Alacritty

The shared font size is 10 pt. To override it, create
`${XDG_CONFIG_HOME:-$HOME/.config}/alacritty/local.toml`:

```toml
[font]
size = 14.0
```

The installer leaves `local.toml` under your control. Run
`./install.sh --only other` to link the shared configuration and restart
Alacritty to check the result.
