package inventory
import "core:fmt"
import rl "vendor:raylib"

ID :: distinct u64

max_id: ID = ID(0)
ID_Map: map[string]ID
ID_Rev_Map: map[ID]string
ItemRegistry: map[ID]Item

Item :: struct {
	id: ID,
	name: string,
	max_stack: int,
}

ItemStack :: struct {
	item: ^Item,
	count: int,
}

Item_Empty: ^Item

init :: proc() {
	ID_Map = make(map[string]ID)
	ID_Rev_Map = make(map[ID]string)
	ItemRegistry = make(map[ID]Item)
	TextureRegistry = make(map[ID]rl.Texture)
	TexturePathRegistry = make(map[ID]string)
	init_arena()
	register("", {})
}

destroy :: proc() {
	delete(ID_Map)
	delete(ID_Rev_Map)
	delete(ItemRegistry)
	delete_texture_registry()
	destroy_arena()
}

clear_registry :: proc() {
	max_id = 0
	clear(&ItemRegistry)
	clear(&ID_Map)
	clear(&ID_Rev_Map)
	register("", {})
}

register :: proc(id: string, item: Item, texture: string = "") -> bool {
	_, ok := ID_Map[id]
	if ok {
		when ODIN_DEBUG {
			fmt.println("id already exists in ID_Map")
		}
		return false
	}
	_id := max_id
	_, r_ok := ID_Rev_Map[_id]
	if r_ok {
		when ODIN_DEBUG {
			fmt.println("id", _id, "already exists in ID_Rev_Map")
			fmt.println(ID_Rev_Map)
		}
		return false
	}
	ID_Map[id] = max_id
	ID_Rev_Map[max_id] = id
	_item := item
	_item.id = max_id
	ItemRegistry[_id] = _item
	if texture != "" {
		register_texture_from_file(max_id, texture)
	}
	max_id += 1
	return true
}

get_item :: proc {
	get_item_from_string_id,
	get_item_from_id,
}

get_item_from_string_id :: proc(id: string) -> ^Item {
	_id: ID
	ok: bool
	if _id, ok = ID_Map[id]; !ok {
		return nil
	}
	return get_item_from_id(_id)
}

get_item_from_id :: proc(id: ID) -> ^Item {
	if item, ok := ItemRegistry[id]; ok {
		return &ItemRegistry[id]
	}
	return nil
}
