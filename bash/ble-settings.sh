# Interactive editing preferences recovered from the 2024 configuration.
bleopt complete_limit=100
bleopt complete_timeout_auto=1000
bleopt edit_abell=

# Preserve ordinary aliases for plain Bash; expand them visibly with ble.sh.
for _workstation_abbr in ga gaa gb gba gc gC gcn gc0 gco gd gdca gf glog gloga gp gpf gpF 2desk codium; do
  if _workstation_expansion=$(alias "$_workstation_abbr" 2>/dev/null); then
    # alias output is shell-quoted; decode only the trusted alias definition.
    eval "_workstation_expansion=${_workstation_expansion#*=}"
    ble-sabbrev "$_workstation_abbr=$_workstation_expansion"
  fi
done
unset _workstation_abbr _workstation_expansion
