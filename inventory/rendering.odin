package inventory

import "core:strings"
import rl "vendor:raylib"

TextureRegistry: map[ID]rl.Texture
TexturePathRegistry: map[ID]string

register_texture_from_file :: proc(id: ID, path: string) {
	path_c := strings.clone_to_cstring(path)
	defer delete(path_c)
	tex := rl.LoadTexture(path_c)
	TextureRegistry[id] = tex
	TexturePathRegistry[id] = path
}

delete_texture_registry :: proc() {
	clear_texture_registry()
	delete(TextureRegistry)
	delete(TexturePathRegistry)
}

clear_texture_registry :: proc() {
	for _, v in TextureRegistry {
		rl.UnloadTexture(v)
	}
}
