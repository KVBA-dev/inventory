package inventory

Container :: #type []ItemStack

Slot :: struct {
	container: Container,
	idx: int,
}

GraphicalContainer :: struct {
	container: Container,
	handler: proc(c: Container, data: rawptr),
	renderer: proc(c: Container, data: rawptr),
	data: rawptr,
}

make_container :: proc(capacity: int) -> Container {
	c := make(Container, capacity)
	clear_container(c)
	return c
}

destroy_container :: proc(c: Container) {
	delete(c)
}

clear_container :: proc(c: Container) {
	for &stack in c {
		stack = ItemStack {item = get_item(""), count = 0}
	}
}

swap_slots :: proc(s_src, s_dst: Slot) {
	temp := s_src.container[s_src.idx]
	s_src.container[s_src.idx] = s_dst.container[s_dst.idx]
	s_dst.container[s_dst.idx] = temp
}

add_to_slot :: proc(item: ItemStack, dst: Slot) -> (remainder: ItemStack, ok: bool) {
	dst_item := &dst.container[dst.idx]
	if dst_item.item.id != item.item.id {
		return {}, false
	}

	dst_item.count += item.count
	if dst_item.count > dst_item.item.max_stack {
		remainder.item = item.item
		remainder.count = dst_item.count - dst_item.item.max_stack
		dst_item.count = dst_item.item.max_stack
		ok = true
		return
	}
	remainder = ItemStack{
		item = get_item(""),
		count = 0,
	}
	ok = true
	return
}

take_from_slot :: proc(src: Slot, amount: int) -> ItemStack {
	item := ItemStack {
		item = get_item(""),
		count = 0,
	}

	src_item := &src.container[src.idx]
	item.item = src_item.item
	if src_item.count < amount {
		item.count = src_item.count
		src_item.count = 0
		src_item.item = get_item("")
		return item
	}
	src_item.count -= amount
	item.count = amount
	if src_item.count == 0 {
		src_item.item = get_item("")
	}

	return item
}
