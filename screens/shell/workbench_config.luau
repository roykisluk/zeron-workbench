--!strict
-- zeron-workbench: your settings. The template's only file meant to differ
-- between people; install.sh keeps yours when it updates the rest.

return {
	-- New project (⌘⇧N): picking a device opens this folder straight away,
	-- instead of Home and the drives (a path typed, `/` or `~/`, still goes
	-- anywhere; Esc goes back to the devices). nil: Zeron's own picker.
	-- Example: "~/code" (best at the same place on every device).
	new_project_folder = nil :: string?,
}
