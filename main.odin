package main

import rl "vendor:raylib"
import inv "inventory"
import "core:mem"
import "core:fmt"
import "core:strings"

main :: proc() {
	when ODIN_DEBUG {
		track_alloc: mem.Tracking_Allocator
		mem.tracking_allocator_init(&track_alloc, context.allocator)
		context.allocator = mem.tracking_allocator(&track_alloc)

		defer {
			if len(track_alloc.allocation_map) > 0 {
				fmt.eprintf("ALLOCATIONS NOT FREED: %v\n", len(track_alloc.allocation_map))
				for _, entry in track_alloc.allocation_map {
					fmt.eprintf("- %v bytes @ %v\n", entry.size, entry.location)
				}
			}
			if len(track_alloc.bad_free_array) > 0 {
				fmt.eprintf("BAD FREES: %v\n", len(track_alloc.bad_free_array))
				for entry in track_alloc.bad_free_array {
					fmt.eprintf("- %p @ %v\n", entry.memory, entry.location)
				}
			}
			mem.tracking_allocator_destroy(&track_alloc)
		}
	}
	rl.SetTraceLogLevel(.WARNING)
	rl.InitWindow(1440, 900, "inventory system")
	defer rl.CloseWindow()

	inv.init()
	defer inv.destroy()

	assert(inv.load_registry_from_file("inv.json"))
	defer inv.save_registry_to_file("inv.json")

	container := inv.make_container(20)
	container2 := inv.make_container(40)
	mouse_c := inv.make_container(1)
	defer {
		inv.destroy_container(container)
		inv.destroy_container(container2)
		inv.destroy_container(mouse_c)
	}

	container[0] = inv.ItemStack {
		item = inv.get_item("item1"),
		count = 30,
	}

	container[5] = inv.ItemStack {
		item = inv.get_item("item2"),
		count = 15,
	}
	container[8] = inv.ItemStack {
		item = inv.get_item("item1"),
		count = 15,
	}

	loot_table := inv.LootTable {
		{
			id = "",
			count = 0,
			weight = 10,
		},
		{
			id = "item1",
			count = [2]int{2, 8},
			weight = 3,
		},
		{
			id = "item2",
			count = [2]int{0, 6},
			weight = 3,
		},
		{
			id = "item3",
			count = [2]int{0, 6},
			weight = 2,
		},
		{
			id = "item4",
			count = 1,
			weight = 1,
		},
		{
			id = "item5",
			count = 1,
			weight = 1,
		},
	}

	inv.evaluate_loot_table(container2, loot_table)

	for !rl.WindowShouldClose() {
		handle_container(container, mouse_c, 4, 5, {SLOT_W, SLOT_H})
		handle_container(container2, mouse_c, 5, 8, {SLOT_W + 800, SLOT_H + 400})

		rl.BeginDrawing()
		{
			rl.ClearBackground(rl.WHITE)

			draw_container(container, 4, 5, {SLOT_W, SLOT_H})
			draw_container(container2, 5, 8, {SLOT_W + 800, SLOT_H + 400})
			mousepos := rl.GetMousePosition()
			draw_item_stack(rl.Rectangle{mousepos.x - (SLOT_W - 5) / 2, mousepos.y - (SLOT_H - 5) / 2, SLOT_W - 5, SLOT_H - 5}, mouse_c[0])
		}
		rl.EndDrawing()
		free_all(context.temp_allocator)
	}
}

SLOT_W :: 50
SLOT_H :: 50
TEXT_SIZE :: 20

handle_container :: proc(container: inv.Container, mouse: inv.Container, rows, cols: int, startPos: rl.Vector2) {
	assert (len(container) == rows * cols, "incorrect dimensions")
	for x in 0..<cols {
		for y in 0..<rows {
			idx := cols * y + x
			rx := (SLOT_W + 5) * x + int(startPos.x)
			ry := (SLOT_H + 5) * y + int(startPos.y)
			if mouse_over_rect(rl.Rectangle{f32(rx), f32(ry), SLOT_W - 5, SLOT_H - 5}) && rl.IsMouseButtonPressed(.LEFT) {
				rem, add_ok := inv.add_to_slot(mouse[0], {container = container, idx = idx})
				if add_ok {
					mouse[0] = rem
				}
				else {
					inv.swap_slots({container = container, idx = idx}, {container = mouse, idx = 0})
				}
			}
			if mouse_over_rect(rl.Rectangle{f32(rx), f32(ry), SLOT_W - 5, SLOT_H - 5}) && rl.IsMouseButtonPressed(.RIGHT) && mouse[0].item == inv.get_item("") {
				item := inv.take_from_slot({container = container, idx = idx}, (container[idx].count + 1)/ 2)
				mouse[0].item = item.item
				inv.add_to_slot(item, {container = mouse, idx = 0})
			}
		}
	}
}

draw_container :: proc(container: inv.Container, rows, cols: int, startPos: rl.Vector2) {
	assert (len(container) == rows * cols, "incorrect dimensions")
	for x in 0..<cols {
		for y in 0..<rows {
			idx := cols * y + x
			rx := (SLOT_W + 5) * x + int(startPos.x)
			ry := (SLOT_H + 5) * y + int(startPos.y)
			if draw_slot(rl.Rectangle {f32(rx), f32(ry), SLOT_W - 5, SLOT_H - 5}, inv.Slot {container = container, idx = idx}) {
				draw_tooltip(container[idx].item)
			}
		}
	}
}

draw_tooltip :: proc(item: ^inv.Item) {
	if item == nil {
		return
	}

	name := strings.clone_to_cstring(item.name, context.temp_allocator)
}

draw_slot :: proc(rect: rl.Rectangle, slot: inv.Slot, draw_bg: bool = true) -> (hovering: bool) {
	hovering = mouse_over_rect(rect)
	if draw_bg {
		col := rl.GRAY
		if hovering {
			col = rl.LIGHTGRAY
		}
		rl.DrawRectangleRec(rect, col)
	}

	draw_item_stack(rect, slot.container[slot.idx])
	return
}

draw_item_stack :: proc(rect: rl.Rectangle, stack: inv.ItemStack) {
	if stack.item == nil {
		return
	}
	item_id := stack.item.id
	if item_id > 0 {
		tex, tex_ok := inv.TextureRegistry[item_id]
		if !tex_ok {
			rl.DrawRectangleRec({rect.x + 5, rect.y + 5, rect.width - 10, rect.height - 10}, rl.Color{255, 0, 255, 255})
		}
		else {
			rl.DrawTexturePro(tex, {0, 0, 16, 16}, rect, {0, 0}, 0, rl.WHITE)
		}
	}

	count_text := rl.TextFormat("%d", stack.count)
	text_width := rl.MeasureText(count_text, TEXT_SIZE) + 5

	if stack.count > 1 {
		rl.DrawText(count_text, i32(rect.x + rect.width - f32(text_width)), i32(rect.y + rect.height - TEXT_SIZE), TEXT_SIZE, rl.WHITE)
	}
}

mouse_over_rect :: proc(rect: rl.Rectangle) -> bool {
	mpos := rl.GetMousePosition()
	mpos -= rl.Vector2{rect.x, rect.y}
	return mpos.x > 0 && mpos.y > 0 && mpos.x < rect.width && mpos.y < rect.height
}
