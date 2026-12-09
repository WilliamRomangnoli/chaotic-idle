class_name ExploreLocalTextures
extends RefCounted
static func textura(path: String) -> Texture2D:
	return load(path) as Texture2D
static func pronta(t: Texture2D) -> bool:
	return t != null
