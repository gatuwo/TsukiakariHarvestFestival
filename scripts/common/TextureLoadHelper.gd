extends RefCounted


static func load_texture_from_res(res_path: String) -> Texture2D:
	if not ResourceLoader.exists(res_path):
		push_error("[TextureLoadHelper] Missing texture: %s" % res_path)
		return null

	var texture := ResourceLoader.load(res_path)
	if texture is Texture2D:
		return texture

	push_error("[TextureLoadHelper] Failed to load texture: %s" % res_path)
	return null
