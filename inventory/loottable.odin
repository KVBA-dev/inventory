package inventory

import "core:math/rand"

LootTableItemCount :: union {
	int,
	[2]int,
}

LootTable :: []LootTableRule

LootTableRule :: struct {
	id: string,
	count: LootTableItemCount,
	weight: int,
}

evaluate_loot_table :: proc(container: Container, table: LootTable) {
	maxWeight := 0
	for ltr in table {
		maxWeight += ltr.weight
	}
	for &st in container {
		w := rand.int_max(maxWeight)
		for ltr in table {
			if w >= ltr.weight {
				w -= ltr.weight
				continue
			}
			switch c in ltr.count {
			case int:
				st.count = c
			case [2]int:
				st.count = rand.int_range(c.x, c.y + 1)
			}
			if st.count > 0 {
				st.item = get_item(ltr.id)
				if st.item == get_item("") {
					st.count = 0
				}
			}
			break
		}
	}
}
