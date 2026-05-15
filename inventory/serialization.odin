package inventory

import "core:strings"
import "core:io"
import "core:encoding/json"
import "core:os"
import "core:fmt"
import "core:mem"
import "base:runtime"

SerializationContext :: struct {
	items: []SerializedItem,
}

SerializedItem :: struct {
	id: string,
	name: string,
	max_stack: int,
	texture: string,
}

arena_data: []u8
arena: mem.Arena
arena_alloc: runtime.Allocator

init_arena :: proc() {
	arena_data = make([]u8, mem.Megabyte)
	mem.arena_init(&arena, arena_data)
	arena_alloc = mem.arena_allocator(&arena)
}

destroy_arena :: proc() {
	free_all(arena_alloc)
	delete(arena_data)
}

load_registry_from_file :: proc(file: string, append: bool = false) -> bool {
	if !append {
		clear_registry()
	}

	s: mem.Scratch
	mem.scratch_allocator_init(&s, mem.Megabyte)
	s_alloc := mem.scratch_allocator(&s)
	defer {
		free_all(s_alloc)
		mem.scratch_allocator_destroy(&s)
	}

	c_alloc := context.allocator
	context.allocator = s_alloc
	defer context.allocator = c_alloc

	data, data_err := os.read_entire_file(file, s_alloc)
	if data_err != nil {
		fmt.println("error on reading file:", data_err)
		return false
	}
	defer delete(data)

	ctx := SerializationContext{}
	json_err := json.unmarshal(data, &ctx)
	if json_err != nil {
		fmt.println("error on parsing json:", json_err)
		return false
	}
	defer delete(ctx.items)

	for i in ctx.items {
		name := strings.clone(i.name, arena_alloc)
		id := strings.clone(i.id, arena_alloc)
		texture := strings.clone(i.texture, arena_alloc)
		register(id, {name = name, max_stack = i.max_stack}, texture = texture)
	}
	return true
}

save_registry_to_file :: proc(file: string) -> bool {
	ctx := SerializationContext {}
	ctx.items = make([]SerializedItem, max_id - 1)
	defer delete(ctx.items)

	for idx in 1..<max_id {
		ctx.items[idx - 1] = SerializedItem {
			id = ID_Rev_Map[ID(idx)],
			max_stack = get_item(ID(idx)).max_stack,
			name = get_item(ID(idx)).name,
			texture = TexturePathRegistry[ID(idx)]
		}
	}

	file, file_err := os.open(file, {.Write, .Create}, {.Read_Other, .Write_Other, .Read_User, .Write_User, .Read_Group, .Write_Group})
	if file_err != nil {
		fmt.println("error on opening file:", file_err)
		return false
	}
	defer os.close(file)
	writer := os.to_writer(file)

	opt := json.Marshal_Options {
		pretty = true,
	}
	json_err := json.marshal_to_writer(writer, ctx, &opt)
	if json_err != nil {
		fmt.println("error on writing to file:", file_err)
		return false
	}

	return true
}
