extends TestCase
## The sky shader must compile in the Compatibility renderer too, the one
## phones and browsers draw with. There TIME is declared only inside sky()
## itself: a helper function that reads it fails the whole shader, and the
## sky draws black (as it did on phones with Full detail on, and in the
## browser).

const SKY := "res://assets/shaders/sky.gdshader"


## [param code] without its comments.
static func strip_comments(code: String) -> String:
	var re := RegEx.new()
	re.compile("(?s)/\\*.*?\\*/|//[^\\n]*")
	return re.sub(code, "", true)


## The body of each top-level function in [param code], by name.
static func functions(code: String) -> Dictionary:
	var out := {}
	var head := RegEx.new()
	head.compile("(?m)^\\w+\\s+(\\w+)\\s*\\([^)]*\\)\\s*\\{")
	for m in head.search_all(code):
		var depth := 1
		var i := m.get_end()
		while i < code.length() and depth > 0:
			if code[i] == "{":
				depth += 1
			elif code[i] == "}":
				depth -= 1
			i += 1
		out[m.get_string(1)] = code.substr(m.get_end(), i - m.get_end() - 1)
	return out


func test_sky_helper_functions_never_read_time() -> void:
	# Arrange
	var code := strip_comments(FileAccess.get_file_as_string(SKY))
	var time := RegEx.new()
	time.compile("\\bTIME\\b")
	# Act
	var fns := functions(code)
	var readers: Array[String] = []
	for name: String in fns:
		if name != "sky" and time.search(fns[name]) != null:
			readers.append(name)
	# Assert
	check(fns.has("sky"), "the shader has its sky() function")
	check(fns.size() > 1, "its helpers were found (%d functions)" % fns.size())
	check(readers.is_empty(), "helpers reading TIME, which draws the sky black on phones and in browsers: %s"
		% ", ".join(readers))
