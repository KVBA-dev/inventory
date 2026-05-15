package inventory

Funnel :: struct {
	from: Container,
	to: Container,
	ticks: int,
	tick_speed: int,
}

tick_funnel :: proc(f: ^Funnel) {
	if f.ticks > 0 {
		f.ticks -= 1
	}
	if f.ticks == 0 {
		f.ticks = f.tick_speed
	}
}
