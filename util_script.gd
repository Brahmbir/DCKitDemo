extends Node

const ADDON_PATH: String = "res://addons/dckit"


static func addon_export(
	addon_path: String,
	output_zip: String,
	extra_files: Dictionary = { },
) -> Error:
	var output_dir := output_zip.get_base_dir()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))

	var zipper := ZIPPacker.new()
	var added_files := { }

	var err := zipper.open(output_zip)
	if err != OK:
		return err

	err = _zip_directory(zipper, addon_path, added_files)
	if err != OK:
		zipper.close()
		return err

	for source in extra_files:
		err = _zip_file(zipper, source, extra_files[source], added_files)
		if err != OK:
			zipper.close()
			return err

	zipper.close()
	return OK


#region helper methods
static func _get_plugin_version() -> String:
	var cfg := ConfigFile.new()

	if cfg.load(ADDON_PATH + "/plugin.cfg") != OK:
		return "0.0.0"

	return cfg.get_value("plugin", "version", "0.0.0")


static func _set_plugin_version(version_str: String) -> Error:
	var cfg := ConfigFile.new()

	var err := cfg.load(ADDON_PATH + "/plugin.cfg")
	if err != OK:
		return err

	cfg.set_value("plugin", "version", version_str)
	return cfg.save(ADDON_PATH + "/plugin.cfg")


static func _compare_versions(a: String, b: String) -> int:
	var pa := _parse_version(a)
	var pb := _parse_version(b)

	var count := maxi(pa.numbers.size(), pb.numbers.size())

	for i in count:
		var av: int = pa.numbers[i] if i < pa.numbers.size() else 0
		var bv: int = pb.numbers[i] if i < pb.numbers.size() else 0

		if av < bv:
			return -1
		elif av > bv:
			return 1

	var order := { "alpha": 0, "beta": 1, "rc": 2, "": 3 }

	var ar: int = order.get(pa.suffix, -1)
	var br: int = order.get(pb.suffix, -1)

	if ar < br:
		return -1
	elif ar > br:
		return 1

	if pa.suffix_number < pb.suffix_number:
		return -1
	elif pa.suffix_number > pb.suffix_number:
		return 1

	return 0


static func _zip_directory(zipper: ZIPPacker, directory: String, added_files: Dictionary) -> Error:
	var dir := DirAccess.open(directory)
	if dir == null:
		return ERR_CANT_OPEN

	dir.list_dir_begin()

	while true:
		var filename := dir.get_next()

		if filename.is_empty():
			break

		var full_path := directory.path_join(filename)

		if dir.current_is_dir():
			var err := _zip_directory(zipper, full_path, added_files)
			if err != OK:
				dir.list_dir_end()
				return err
		else:
			var file := FileAccess.open(full_path, FileAccess.READ)
			if file == null:
				dir.list_dir_end()
				return ERR_CANT_OPEN

			var archive_path := full_path.trim_prefix("res://")

			if added_files.has(archive_path):
				file.close()
				continue

			var err := zipper.start_file(archive_path)
			if err != OK:
				file.close()
				dir.list_dir_end()
				return err

			err = zipper.write_file(file.get_buffer(file.get_length()))
			file.close()

			if err != OK:
				dir.list_dir_end()
				return err

			added_files[archive_path] = true

	dir.list_dir_end()
	return OK


static func _zip_file(
	zipper: ZIPPacker,
	source: String,
	destination: String,
	added_files: Dictionary,
) -> Error:
	if not FileAccess.file_exists(source):
		DCKit.log_warn("Extra file not found: %s" % source)
		return OK

	if added_files.has(destination):
		return OK

	var file := FileAccess.open(source, FileAccess.READ)
	if file == null:
		return ERR_CANT_OPEN

	var err := zipper.start_file(destination)
	if err != OK:
		file.close()
		return err

	err = zipper.write_file(file.get_buffer(file.get_length()))
	file.close()

	if err == OK:
		added_files[destination] = true

	return err


static func _parse_version(version_str: String) -> Dictionary:
	var split := version_str.split("-", false)

	var numbers: Array[int] = []

	for s in split[0].split("."):
		numbers.append(s.to_int())

	var suffix := ""
	var suffix_number := 0

	if split.size() > 1:
		var prerelease := split[1].split(".", false)
		suffix = prerelease[0].to_lower()

		if prerelease.size() > 1:
			suffix_number = prerelease[1].to_int()

	return { "numbers": numbers, "suffix": suffix, "suffix_number": suffix_number }


func _ready() -> void:
	DCKit.register_method(
		"exportAddonZip",
		export_addon_zip,
		"Exports a Godot addon as a ZIP archive.",
	)
	var param = DCKit.get_param("exportAddonZip", 0)
	if param:
		param.describe("Addon version (e.g. '0.0.1', '0.9.0-rc.3' or '0.9.0-alpha').")
		param.name = "version"
		param.completions(_version_completions)


func export_addon_zip(version: String = "") -> Variant:
	if not OS.has_feature("editor"):
		return DCResult.fail("This command is only available when running from the Godot editor.")

	var plugin_version := _get_plugin_version()
	if not version.is_empty():
		var regex := RegEx.create_from_string(
			"^\\d+(?:\\.\\d+)*(?:-(?:alpha|beta|rc)(?:\\.\\d+)?)?$"
		)
		if not regex.search(version):
			return DCResult.fail(
				"Invalid version. Expected MAJOR.MINOR.PATCH[-alpha|-beta|-rc[.N]], e.g. 0.0.1-rc.2."
			)
		if _compare_versions(version, plugin_version) > 0:
			if _set_plugin_version(version) != OK:
				return DCResult.fail("Couldn't update plugin.cfg.")
			plugin_version = version

	var output_zip := "res://tmp/DCKit-v%s.zip" % plugin_version
	var err := addon_export(ADDON_PATH, output_zip)
	if err != OK:
		return DCResult.fail("Failed to export addon (Error %d)." % err)
	return DCResult.say(
		"Addon exported successfully. Output: [i]%s[/i]"
		% ProjectSettings.globalize_path(output_zip)
	)


func _version_completions() -> Callable:
	var current := _get_plugin_version().split("-")[0] # e.g. "1.0.0"

	# Static candidates based on the current plugin version
	var static_out: Array[String] = [current]
	for suffix in ["alpha", "beta", "rc"]:
		static_out.append("%s-%s" % [current, suffix])
		for n in range(1, 4):
			static_out.append("%s-%s.%d" % [current, suffix, n])

	return func(prefix: String, _suffix: String) -> Array[String]:
		# 1. Prefer static list when the prefix matches any of them
		var filtered: Array[String] = []
		for v in static_out:
			if v.begins_with(prefix):
				filtered.append(v)
		if not filtered.is_empty():
			return filtered

		# 2. Generate candidates from the typed partial version
		#    Handles cases like: "2", "2.", "1.2", "1.2.", "1.0.0-", "1.0.0-rc"
		var candidates := _generate_partial_versions(prefix)
		if not candidates.is_empty():
			return candidates

		# 3. Fallback
		return static_out


func _generate_partial_versions(prefix: String) -> Array[String]:
	var result: Array[String] = []

	# Strip trailing dots / hyphens for easier parsing, but keep the original intent
	var clean := prefix.strip_edges()
	if clean.is_empty():
		return result

	# Case A: pure major / major.minor / major.minor.patch (with optional trailing dot)
	# Examples: "2", "2.", "1.2", "1.2.", "1.0.0"
	var version_part := clean
	var has_trailing_dot := version_part.ends_with(".")
	if has_trailing_dot:
		version_part = version_part.trim_suffix(".")

	var parts := version_part.split(".")

	# Only treat as a version number if every segment is a non-negative integer
	var is_numeric := true
	for p in parts:
		if not p.is_valid_int() or int(p) < 0:
			is_numeric = false
			break

	if is_numeric and parts.size() <= 3:
		var major := parts[0] if parts.size() > 0 else "0"
		var minor := parts[1] if parts.size() > 1 else "0"
		var patch := parts[2] if parts.size() > 2 else "0"

		# Build the base version string according to how much the user typed
		var base: String
		match parts.size():
			1:
				base = major + ".0.0"
				# Also offer the next common minors
				result.append(major + ".0.0")
				result.append(major + ".1.0")
				result.append(major + ".0.1")
			2:
				base = major + "." + minor + ".0"
				result.append(base)
				result.append(major + "." + minor + ".1")
			3:
				base = major + "." + minor + "." + patch
				result.append(base)

		# Pre-release variants of the base
		for s in ["alpha", "beta", "rc"]:
			result.append(base + "-" + s)
			for n in range(1, 4):
				result.append("%s-%s.%d" % [base, s, n])

		return result

	# Case B: version + pre-release suffix already started
	# Examples: "1.0.0-", "1.0.0-rc", "1.0.0-beta."
	if clean.contains("-"):
		var split := clean.split("-", true, 1)
		var ver := split[0]
		var pre := split[1] if split.size() > 1 else ""

		# Validate the version part
		var ver_parts := ver.split(".")
		var ver_ok := true
		for p in ver_parts:
			if not p.is_valid_int():
				ver_ok = false
				break
		if not ver_ok or ver_parts.is_empty():
			return result

		# Suggest common pre-release tags that start with what the user typed
		var tags := ["alpha", "beta", "rc"]
		for tag in tags:
			if tag.begins_with(pre) or pre.is_empty():
				result.append(ver + "-" + tag)
				for n in range(1, 4):
					result.append("%s-%s.%d" % [ver, tag, n])

		return result

	return result
